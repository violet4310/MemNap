import AppKit
import CoreAudio
import Darwin
import Foundation

public struct InstalledAppInfo: Sendable, Equatable, Identifiable {
    public var id: String { bundleId.lowercased() }
    public let bundleId: String
    public let name: String
    public let bundlePath: String
    public let isProtectedSystemApp: Bool

    public init(bundleId: String, name: String, bundlePath: String, isProtectedSystemApp: Bool) {
        self.bundleId = bundleId
        self.name = name
        self.bundlePath = bundlePath
        self.isProtectedSystemApp = isProtectedSystemApp
    }
}

public final class ProcessInspector: @unchecked Sendable {
    private struct CpuSample {
        let startTimeSec: Int64
        let totalTimeNs: UInt64
        let sampledAt: TimeInterval
    }

    private let cpuLock = NSLock()
    private var prevCpu: [Int32: CpuSample] = [:]
    private var lastCpuSampleAt: TimeInterval = 0
    private let selfPid = ProcessInfo.processInfo.processIdentifier
    private let selfBundleId = Bundle.main.bundleIdentifier?.lowercased() ?? "dev.memnap.app"
    private let timebaseNumer: UInt64
    private let timebaseDenom: UInt64

    /// Hardcoded macOS core processes / apps that MemNap will NEVER freeze or quit.
    public static let protectedBundlePrefixes: [String] = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.loginwindow",
        "com.apple.systemuiserver",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui",
        "com.apple.windowmanager",
        "com.apple.inputmethod.",
        "com.apple.security.",
        "com.apple.universalcontrol",
        "dev.memnap.",
    ]

    public init() {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        self.timebaseNumer = info.numer > 0 ? UInt64(info.numer) : 1
        self.timebaseDenom = info.denom > 0 ? UInt64(info.denom) : 1
    }

    public static func isProtectedSystemBundle(_ bundleId: String, bundlePath: String = "") -> Bool {
        let low = bundleId.lowercased()
        if low.isEmpty { return true }
        if protectedBundlePrefixes.contains(where: { low.hasPrefix($0) }) { return true }
        if bundlePath.hasPrefix("/System/Library/CoreServices/") { return true }
        if bundlePath.hasPrefix("/System/Library/Input Methods/") { return true }
        return false
    }

    public func inspectRunningApps(now: TimeInterval = Date().timeIntervalSince1970) -> [AppSnapshot] {
        let rawProcs = readAllProcesses(now: now)
        let audioPids = activeAudioPids()

        // Build ppid -> children adjacency map
        var childrenByParent: [Int32: [Int32]] = [:]
        var procByPid: [Int32: RawProc] = [:]
        for p in rawProcs {
            procByPid[p.pid] = p
            childrenByParent[p.ppid, default: []].append(p.pid)
        }

        let guiApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.processIdentifier > 1 && !$0.isTerminated
        }
        let frontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1

        // Map bundlePath prefixes to capture launchd-reparented helpers inside the same .app bundle
        var results: [AppSnapshot] = []
        var claimedPids = Set<Int32>()

        for app in guiApps {
            let rootPid = app.processIdentifier
            if rootPid == selfPid { continue }
            guard let rootRaw = procByPid[rootPid] else { continue }

            let bundleId = (app.bundleIdentifier ?? rootRaw.name).trimmingCharacters(in: .whitespacesAndNewlines)
            if bundleId.lowercased() == selfBundleId { continue }
            let bundlePath = app.bundleURL?.path ?? ""
            let bundleContentsPrefix = bundlePath.isEmpty ? "" : bundlePath + "/Contents/"

            // BFS from rootPid
            var memberPids = Set<Int32>([rootPid])
            var queue: [Int32] = [rootPid]
            while !queue.isEmpty {
                let cur = queue.removeFirst()
                for child in childrenByParent[cur] ?? [] {
                    if child != selfPid && !memberPids.contains(child) {
                        memberPids.insert(child)
                        queue.append(child)
                    }
                }
            }

            // Also include helpers launched under same .app/Contents/ that were reparented to PID 1
            if !bundleContentsPrefix.isEmpty {
                for p in rawProcs where p.pid != selfPid && !memberPids.contains(p.pid) && !claimedPids.contains(p.pid) {
                    if p.execPath.hasPrefix(bundleContentsPrefix) {
                        memberPids.insert(p.pid)
                        // Also walk descendants of reparented helper
                        var hq = [p.pid]
                        while !hq.isEmpty {
                            let cur = hq.removeFirst()
                            for child in childrenByParent[cur] ?? [] {
                                if child != selfPid && !memberPids.contains(child) {
                                    memberPids.insert(child)
                                    hq.append(child)
                                }
                            }
                        }
                    }
                }
            }

            for mp in memberPids { claimedPids.insert(mp) }

            let members: [ProcessMember] = memberPids.compactMap { pid in
                guard let r = procByPid[pid] else { return nil }
                return ProcessMember(
                    pid: r.pid,
                    ppid: r.ppid,
                    startTimeSec: r.startTimeSec,
                    name: r.name,
                    footprintMB: r.footprintMB,
                    cpuPercent: r.cpuPercent,
                    diskIOBytes: r.diskIOBytes,
                    isStopped: r.isStopped
                )
            }.sorted { $0.footprintMB > $1.footprintMB }

            let playingAudio = memberPids.contains { audioPids.contains($0) }
            let isProtected = Self.isProtectedSystemBundle(bundleId, bundlePath: bundlePath)

            results.append(AppSnapshot(
                bundleId: bundleId,
                name: app.localizedName ?? rootRaw.name,
                rootPid: rootPid,
                rootStartTimeSec: rootRaw.startTimeSec,
                bundlePath: bundlePath,
                isFrontmost: rootPid == frontPid || app.isActive,
                isPlayingAudio: playingAudio,
                isProtectedSystemApp: isProtected,
                members: members
            ))
        }

        return results.sorted { $0.totalFootprintMB > $1.totalFootprintMB }
    }

    public static func readProcessStartTimeAndStopped(_ pid: Int32) -> (startTimeSec: Int64, isStopped: Bool)? {
        var bsd = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsd, size) == size else { return nil }
        return (Int64(bsd.pbi_start_tvsec), bsd.pbi_status == UInt32(SSTOP))
    }

    /// Scans `/Applications`, `/System/Applications`, `/System/Applications/Utilities`, and `~/Applications`
    /// so users can configure policies for ALL installed Mac apps (even when not currently running).
    public static func scanInstalledApps() -> [InstalledAppInfo] {
        let fm = FileManager.default
        let roots: [URL] = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications/Utilities", isDirectory: true),
            fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true),
        ]

        var byId: [String: InstalledAppInfo] = [:]
        for root in roots {
            guard let items = try? fm.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            for url in items where url.pathExtension.lowercased() == "app" {
                let plistURL = url.appendingPathComponent("Contents/Info.plist")
                guard let plist = NSDictionary(contentsOf: plistURL),
                      let bundleId = (plist["CFBundleIdentifier"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !bundleId.isEmpty else {
                    continue
                }
                let key = bundleId.lowercased()
                if byId[key] != nil { continue }
                let protected = isProtectedSystemBundle(bundleId, bundlePath: url.path)
                if protected || key.hasPrefix("dev.memnap.") { continue }

                let fallbackName = url.deletingPathExtension().lastPathComponent
                let displayName = fm.displayName(atPath: url.path)
                    .replacingOccurrences(of: ".app", with: "", options: [.anchored, .backwards])
                let rawName = (plist["CFBundleDisplayName"] as? String)
                    ?? (plist["CFBundleName"] as? String)
                    ?? fallbackName
                let name = displayName.isEmpty ? rawName : displayName

                byId[key] = InstalledAppInfo(
                    bundleId: bundleId,
                    name: name,
                    bundlePath: url.path,
                    isProtectedSystemApp: protected
                )
            }
        }
        return byId.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private struct RawProc {
        let pid: Int32
        let ppid: Int32
        let startTimeSec: Int64
        let name: String
        let execPath: String
        let footprintMB: Double
        let cpuPercent: Double
        let diskIOBytes: UInt64
        let isStopped: Bool
    }

    private func readAllProcesses(now: TimeInterval) -> [RawProc] {
        // proc_listallpids returns the NUMBER of PIDs (not bytes!)
        let estimated = Int(proc_listallpids(nil, 0))
        let capacity = max(estimated + 256, 2048)
        var pids = [Int32](repeating: 0, count: capacity)
        let returnedCount = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<Int32>.size)))
        if returnedCount <= 0 { return [] }
        let actualCount = min(pids.count, returnedCount)
        let myUid = getuid()
        var out: [RawProc] = []
        out.reserveCapacity(actualCount)
        cpuLock.lock()
        let prevSnapshot = prevCpu
        cpuLock.unlock()
        var nextCpu: [Int32: CpuSample] = [:]
        nextCpu.reserveCapacity(actualCount)

        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let bsdSize = Int32(MemoryLayout<proc_bsdinfo>.size)
        let taskSize = Int32(MemoryLayout<proc_taskinfo>.size)

        for i in 0..<actualCount {
            let pid = pids[i]
            if pid <= 1 { continue }
            var bsd = proc_bsdinfo()
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsd, bsdSize) == bsdSize else { continue }
            // Only inspect current user's processes (cannot signal other users anyway)
            if bsd.pbi_uid != myUid { continue }

            let name = withUnsafeBytes(of: bsd.pbi_name) { raw -> String in
                let bytes = raw.prefix { $0 != 0 }
                return String(decoding: bytes, as: UTF8.self)
            }

            let pathLen = proc_pidpath(pid, &pathBuf, UInt32(pathBuf.count))
            let execPath = pathLen > 0
                ? String(decoding: pathBuf.prefix(Int(pathLen)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
                : ""

            var footprintMB = 0.0
            var diskIO: UInt64 = 0
            var ri = rusage_info_v4()
            let rrc = withUnsafeMutablePointer(to: &ri) { ptr in
                ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rptr in
                    proc_pid_rusage(pid, RUSAGE_INFO_V4, rptr)
                }
            }
            if rrc == 0 {
                footprintMB = Double(ri.ri_phys_footprint) / 1_048_576.0
                // Count ONLY real disk writes — never `ri_diskio_bytesread` (which includes Swap page-in thrashing!)
                diskIO = ri.ri_diskio_byteswritten
            }

            var cpuPercent = 0.0
            let startSec = Int64(bsd.pbi_start_tvsec)
            var tinfo = proc_taskinfo()
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &tinfo, taskSize) == taskSize {
                // On Apple Silicon macOS, mach_timebase_info is 125/3 ns per tick or 1/1; use exact timebase!
                let totalNs = ticksToNanoseconds(tinfo.pti_total_user &+ tinfo.pti_total_system)
                if let prev = prevSnapshot[pid], prev.startTimeSec == startSec, now > prev.sampledAt, totalNs >= prev.totalTimeNs {
                    let dtNs = (now - prev.sampledAt) * 1_000_000_000.0
                    if dtNs > 10_000_000 { // > 10ms
                        cpuPercent = (Double(totalNs - prev.totalTimeNs) / dtNs) * 100.0
                    }
                }
                nextCpu[pid] = CpuSample(startTimeSec: startSec, totalTimeNs: totalNs, sampledAt: now)
            }

            out.append(RawProc(
                pid: pid,
                ppid: Int32(bsd.pbi_ppid),
                startTimeSec: startSec,
                name: name.isEmpty ? (execPath as NSString).lastPathComponent : name,
                execPath: execPath,
                footprintMB: footprintMB,
                cpuPercent: cpuPercent,
                diskIOBytes: diskIO,
                isStopped: bsd.pbi_status == UInt32(SSTOP)
            ))
        }

        // Atomically replace CPU history only if this scan is at least as recent as the last published baseline
        cpuLock.lock()
        if now >= lastCpuSampleAt {
            prevCpu = nextCpu
            lastCpuSampleAt = now
        }
        cpuLock.unlock()
        return out
    }

    private func ticksToNanoseconds(_ ticks: UInt64) -> UInt64 {
        let (q, r) = ticks.quotientAndRemainder(dividingBy: timebaseDenom)
        return q &* timebaseNumer &+ (r &* timebaseNumer) / timebaseDenom
    }

    /// Queries macOS 14+ CoreAudio for PIDs currently playing audio output OR capturing microphone input (zero permissions).
    private func activeAudioPids() -> Set<Int32> {
        var result = Set<Int32>()
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize) == noErr,
              dataSize > 0 else {
            return result
        }
        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        var objects = [AudioObjectID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize, &objects) == noErr else {
            return result
        }
        var outAddr = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyIsRunningOutput,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var inAddr = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyIsRunningInput,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var pidAddr = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyPID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        for obj in objects {
            var isOut: UInt32 = 0
            var isIn: UInt32 = 0
            var outSize = UInt32(MemoryLayout<UInt32>.size)
            var inSize = UInt32(MemoryLayout<UInt32>.size)
            let outActive = AudioObjectGetPropertyData(obj, &outAddr, 0, nil, &outSize, &isOut) == noErr && isOut != 0
            let inActive = AudioObjectGetPropertyData(obj, &inAddr, 0, nil, &inSize, &isIn) == noErr && isIn != 0
            if outActive || inActive {
                var pid: pid_t = 0
                var pidSize = UInt32(MemoryLayout<pid_t>.size)
                if AudioObjectGetPropertyData(obj, &pidAddr, 0, nil, &pidSize, &pid) == noErr, pid > 0 {
                    result.insert(pid)
                }
            }
        }
        return result
    }
}
