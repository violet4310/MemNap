import Foundation
import IOKit.pwr_mgt

public struct ClamshellStatus: Codable, Sendable, Equatable {
    public let active: Bool
    public let expiresAt: TimeInterval?
    public let minBatteryPercent: Int
    public let requireACPower: Bool
    public let residualSleepDisabledDetected: Bool

    public init(
        active: Bool,
        expiresAt: TimeInterval?,
        minBatteryPercent: Int,
        requireACPower: Bool,
        residualSleepDisabledDetected: Bool
    ) {
        self.active = active
        self.expiresAt = expiresAt
        self.minBatteryPercent = minBatteryPercent
        self.requireACPower = requireACPower
        self.residualSleepDisabledDetected = residualSleepDisabledDetected
    }
}

/// Manages both:
/// 1) Zero-permission Open-Lid Keep-Awake (IOPMAssertion)
/// 2) Safe Closed-Lid Mode (`pmset -a disablesleep 1`) using a per-session sentinel PID
///    so turning off, expiring, low-battery protection, or App exit/crash ALL auto-restore
///    `pmset -a disablesleep 0` WITHOUT asking for admin password a second time AND without
///    trusting any user-writable /tmp paths as root.
public final class ClamshellController: @unchecked Sendable {
    private let lock = NSLock()
    private let metrics = SystemMetricsCollector()

    // Open-lid keep-awake (no admin needed)
    private var openLidAssertion: IOPMAssertionID = 0
    private var _openLidKeepAwake: Bool = false
    public var openLidKeepAwake: Bool {
        lock.lock()
        defer { lock.unlock() }
        return _openLidKeepAwake
    }

    // Closed-lid session (sentinel child PID owned by MemNap; killing it signals root watchdog to restore sleep=0)
    private var sentinelProc: Process?
    private var rootOsascriptProc: Process?
    private var launching: Bool = false
    private var expiresAt: TimeInterval?
    private var disabledAt: TimeInterval?
    private var minBatteryPercent: Int = 20
    private var requireACPower: Bool = false

    public init() {}

    deinit {
        disableAll()
    }

    public func status(currentSleepDisabled: Bool? = nil) -> ClamshellStatus {
        let sleepOff = currentSleepDisabled ?? metrics.readSleepDisabled()
        let now = Date().timeIntervalSince1970
        lock.lock()
        let running = sentinelProc?.isRunning == true && rootOsascriptProc?.isRunning == true
        let isLaunching = launching
        let exp = (running || isLaunching) ? expiresAt : nil
        let minBatt = minBatteryPercent
        let reqAC = requireACPower
        if !running && !isLaunching {
            sentinelProc = nil
            rootOsascriptProc = nil
            expiresAt = nil
        }
        if !sleepOff {
            disabledAt = nil
        }
        // Grace window (6s) after user/app explicitly turns off closed-lid mode while root watchdog restores SleepDisabled=0
        let inShutdownGrace = disabledAt.map { now - $0 < 6.0 } ?? false
        lock.unlock()

        return ClamshellStatus(
            active: running && sleepOff,
            expiresAt: exp,
            minBatteryPercent: minBatt,
            requireACPower: reqAC,
            residualSleepDisabledDetected: !running && !isLaunching && sleepOff && !inShutdownGrace
        )
    }

    public func setOpenLidKeepAwake(_ enabled: Bool) {
        lock.lock()
        defer { lock.unlock() }
        if enabled == _openLidKeepAwake { return }
        if enabled {
            var id: IOPMAssertionID = 0
            let rc = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "MemNap Open-Lid Keep Awake" as CFString,
                &id
            )
            if rc == kIOReturnSuccess {
                openLidAssertion = id
                _openLidKeepAwake = true
            }
        } else {
            if openLidAssertion != 0 {
                IOPMAssertionRelease(openLidAssertion)
                openLidAssertion = 0
            }
            _openLidKeepAwake = false
        }
    }

    /// Enables safe closed-lid mode for `durationSeconds` (0 = until manually turned off / AC unplugged / low battery).
    /// Prompts macOS native Touch ID / admin password ONCE; restoring needs ZERO password.
    public func enableClosedLid(
        durationSeconds: Int,
        minBatteryPercent: Int = 20,
        requireACPower: Bool = false,
        completion: @escaping @Sendable (Result<Void, Error>) -> Void
    ) {
        disableClosedLid()

        // 1) Spawn unprivileged sentinel child process (`sleep`) owned by MemNap.
        //    Killing this sentinel (or MemNap exiting) immediately triggers the root watchdog to restore sleep!
        let sentinel = Process()
        sentinel.executableURL = URL(fileURLWithPath: "/bin/sleep")
        sentinel.arguments = [String(max(durationSeconds > 0 ? durationSeconds + 120 : 86400 * 7, 300))]
        sentinel.standardOutput = FileHandle.nullDevice
        sentinel.standardError = FileHandle.nullDevice
        do {
            try sentinel.run()
        } catch {
            completion(.failure(error))
            return
        }
        let sentinelPid = sentinel.processIdentifier
        let parentPid = ProcessInfo.processInfo.processIdentifier
        let deadlineEpoch = durationSeconds > 0 ? Int(Date().timeIntervalSince1970) + durationSeconds : 0
        let safeMinBatt = max(5, min(80, minBatteryPercent))

        // 2) Pure self-contained root watchdog: touches NO user-writable files (immune to symlink attacks).
        //    Restores `pmset -a disablesleep 0` in trap EXIT on ANY stop condition.
        let shellScript = Self.buildWatchdogShellScript(
            sentinelPid: sentinelPid,
            parentPid: parentPid,
            deadlineEpoch: deadlineEpoch,
            minBatteryPercent: safeMinBatt,
            requireACPower: requireACPower
        )
        let appleScript = Self.buildAppleScriptCommand(
            shellScript: shellScript,
            prompt: "MemNap 需要管理员权限开启合盖运行（到期、低电或退出时自动免密恢复休眠）"
        )

        let osa = Process()
        osa.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        osa.arguments = ["-e", appleScript]
        let errPipe = Pipe()
        osa.standardOutput = FileHandle.nullDevice
        osa.standardError = errPipe

        let wasAlreadyDisabled = metrics.readSleepDisabled()
        if wasAlreadyDisabled {
            sentinel.terminate()
            completion(.failure(NSError(
                domain: "MemNap.Clamshell",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "系统当前已处于 SleepDisabled=1 残留状态，请先点击「一键恢复正常休眠」后再重新开启"]
            )))
            return
        }

        lock.lock()
        self.sentinelProc = sentinel
        self.rootOsascriptProc = osa
        self.launching = true
        self.expiresAt = durationSeconds > 0 ? Date().timeIntervalSince1970 + Double(durationSeconds) : nil
        self.disabledAt = nil
        self.minBatteryPercent = safeMinBatt
        self.requireACPower = requireACPower
        lock.unlock()

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let clearLaunchState = {
                guard let self else { return }
                self.lock.lock()
                self.launching = false
                if self.sentinelProc === sentinel {
                    self.sentinelProc = nil
                    self.rootOsascriptProc = nil
                    self.expiresAt = nil
                }
                self.lock.unlock()
            }

            do {
                try osa.run()
            } catch {
                sentinel.terminate()
                clearLaunchState()
                completion(.failure(error))
                return
            }

            // `osa` is now running; clear launching flag so `status()` checks live `isRunning` normally
            if let self {
                self.lock.lock()
                self.launching = false
                self.lock.unlock()
            }

            // Wait up to 45s for Touch ID / password auth and confirmed 0 -> 1 SleepDisabled transition
            let authDeadline = Date().addingTimeInterval(45.0)
            while osa.isRunning && Date() < authDeadline {
                if self?.metrics.readSleepDisabled() == true {
                    completion(.success(()))
                    return
                }
                usleep(250_000)
            }
            if !osa.isRunning {
                sentinel.terminate()
                clearLaunchState()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let msg = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "管理员授权已取消或失败"
                completion(.failure(NSError(domain: "MemNap.Clamshell", code: Int(osa.terminationStatus), userInfo: [NSLocalizedDescriptionKey: msg])))
            } else {
                // Auth timed out without SleepDisabled transitioning to 1 -> clean up sentinel
                sentinel.terminate()
                osa.terminate()
                clearLaunchState()
                completion(.failure(NSError(
                    domain: "MemNap.Clamshell",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "管理员授权超时，合盖运行未开启"]
                )))
            }
        }
    }

    /// Instantly disables closed-lid mode with ZERO password prompt by ending our sentinel process.
    public func disableClosedLid() {
        lock.lock()
        let s = sentinelProc
        if s != nil {
            disabledAt = Date().timeIntervalSince1970
        }
        sentinelProc = nil
        expiresAt = nil
        lock.unlock()

        if let s, s.isRunning {
            s.terminate()
        }
    }

    /// One-click recovery when a residual `SleepDisabled = 1` from a previous crash/command is detected on startup.
    public func restoreResidualSleep(completion: @escaping @Sendable (Result<Void, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let osa = Process()
            osa.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            osa.arguments = ["-e", "do shell script \"/usr/bin/pmset -a disablesleep 0\" with administrator privileges with prompt \"MemNap 检测到系统合盖休眠处于关闭状态，授权以恢复正常休眠\""]
            let errPipe = Pipe()
            osa.standardOutput = FileHandle.nullDevice
            osa.standardError = errPipe
            do {
                try osa.run()
                osa.waitUntilExit()
                if osa.terminationStatus == 0 {
                    completion(.success(()))
                } else {
                    let msg = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "恢复失败"
                    completion(.failure(NSError(domain: "MemNap.Clamshell", code: Int(osa.terminationStatus), userInfo: [NSLocalizedDescriptionKey: msg])))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }

    public func disableAll() {
        setOpenLidKeepAwake(false)
        disableClosedLid()
    }

    /// Builds a valid, self-contained POSIX `/bin/sh` root watchdog script (zero user-writable temp files).
    public static func buildWatchdogShellScript(
        sentinelPid: Int32,
        parentPid: Int32,
        deadlineEpoch: Int,
        minBatteryPercent: Int,
        requireACPower: Bool
    ) -> String {
        let safeMinBatt = max(5, min(80, minBatteryPercent))
        let acFlag = requireACPower ? 1 : 0
        return """
        cleanup() { trap - INT TERM EXIT; /usr/bin/pmset -a disablesleep 0 >/dev/null 2>&1 || true; }
        trap cleanup INT TERM EXIT
        /usr/bin/pmset -a disablesleep 1 || exit 1
        while /bin/kill -0 \(sentinelPid) 2>/dev/null && /bin/kill -0 \(parentPid) 2>/dev/null; do
          if [ \(deadlineEpoch) -gt 0 ] && [ "$(/bin/date +%s)" -ge \(deadlineEpoch) ]; then break; fi
          BATT=$(/usr/bin/pmset -g batt 2>/dev/null || true)
          ON_AC=0
          echo "$BATT" | /usr/bin/grep -q "AC Power" && ON_AC=1
          if [ \(acFlag) -eq 1 ] && [ $ON_AC -eq 0 ]; then break; fi
          if [ $ON_AC -eq 0 ]; then
            PCT=$(echo "$BATT" | /usr/bin/grep -Eo "[0-9]+%" | /usr/bin/head -n1 | /usr/bin/tr -d "%")
            if [ -n "$PCT" ] && [ "$PCT" -le \(safeMinBatt) ]; then break; fi
          fi
          /bin/sleep 2
        done
        """
    }

    /// Wraps a multiline shell script cleanly into an AppleScript `do shell script ... with administrator privileges` string.
    public static func buildAppleScriptCommand(shellScript: String, prompt: String) -> String {
        let escapedScript = shellScript
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        let escapedPrompt = prompt
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "do shell script \"\(escapedScript)\" with administrator privileges with prompt \"\(escapedPrompt)\""
    }
}
