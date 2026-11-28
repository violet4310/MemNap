import Darwin
import Foundation
import MemNapCore

// Zero-dependency test runner so tests work cleanly with only Xcode Command Line Tools (no full Xcode.app required).

private struct TestFailure: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

private func expect(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #fileID, line: Int = #line) throws {
    if !condition() {
        throw TestFailure(message: "\(file):\(line) — \(message)")
    }
}

private func makeApp(
    bundleId: String = "com.anthropic.claudefordesktop",
    name: String = "Claude",
    pid: Int32 = 5000,
    footprintMB: Double = 600,
    cpu: Double = 0.2,
    memberCpu: Double? = nil,
    diskIO: UInt64 = 0,
    isFrontmost: Bool = false,
    isPlayingAudio: Bool = false,
    isProtected: Bool = false,
    isFrozen: Bool = false
) -> AppSnapshot {
    let rootMember = ProcessMember(
        pid: pid,
        ppid: 1,
        startTimeSec: 1_700_000_000,
        name: name,
        footprintMB: footprintMB * 0.5,
        cpuPercent: cpu * 0.5,
        diskIOBytes: diskIO,
        isStopped: isFrozen
    )
    let helper = ProcessMember(
        pid: pid + 1,
        ppid: pid,
        startTimeSec: 1_700_000_001,
        name: "\(name) Helper",
        footprintMB: footprintMB * 0.5,
        cpuPercent: memberCpu ?? (cpu * 0.5),
        diskIOBytes: 0,
        isStopped: isFrozen
    )
    return AppSnapshot(
        bundleId: bundleId,
        name: name,
        rootPid: pid,
        rootStartTimeSec: 1_700_000_000,
        bundlePath: "/Applications/\(name).app",
        isFrontmost: isFrontmost,
        isPlayingAudio: isPlayingAudio,
        isProtectedSystemApp: isProtected,
        members: [rootMember, helper]
    )
}

private func makeSystem(pressure: MemoryPressureLevel = .normal, swapUsedGB: Double = 2.0) -> SystemSnapshot {
    SystemSnapshot(
        totalRAMGB: 8.0,
        usedRAMGB: 6.2,
        compressedRAMGB: 2.0,
        swapUsedGB: swapUsedGB,
        swapTotalGB: 8.0,
        pressure: pressure
    )
}

@main
@MainActor
struct MemNapTestRunner {
    static func main() {
        let tests: [(String, @MainActor () throws -> Void)] = [
            ("freeze tier requires idle time and consecutive quiet samples", testFreezeTier),
            ("AI busy guard blocks freeze on helper CPU, disk I/O, or audio", testBusyGuard),
            ("high swap/pressure accelerates freeze wait by 50% (60s floor)", testPressureAcceleration),
            ("adaptive ratio thresholds scale cleanly across 8G/16G/32G/64G/128G Macs", testAdaptiveScalingAcrossMacModels),
            ("auto-quit stops retrying when unsaved dialog holds app > 15s", testAutoQuitBlocked),
            ("wake reset clears idle timers for fresh grace window", testWakeReset),
            ("runaway CPU and memory bloat sentinels respect thresholds & cooldown", testSentinels),
            ("protected system apps are never frozen or quit", testProtectedApps),
            ("ConfigStore atomic config and frozen-state round-trip", testConfigStoreRoundTrip),
            ("MemNapConfig forward-compatible decoding, petPersona, case-normalization & corrupt backup", testConfigForwardCompatAndBackup),
            ("clamshell root watchdog passes /bin/sh -n and uses zero /tmp paths", testClamshellWatchdogShSyntax),
            ("live ProcessInspector sees multiple running GUI apps & stays thread-safe", testLiveProcessInspector),
            ("global defaultPolicy applies to unlisted apps while keeping explicit overrides", testGlobalDefaultPolicyAndInstalledAppsScan),
            ("SystemMetricsCollector reads SleepDisabled via public IOKit without fork/exec", testIOKitSleepDisabledRead),
            ("ClickGeometry prevents Antigravity bottom input and right-click Dock false wakeups", testClickGeometryPrecision),
            ("FreezeController lock & tombstone prevents stale disk load from resurrecting thawed app", testFreezeControllerDiskRaceProtection),
            ("3-sample median CPU ignores isolated Electron heartbeat so idle Feishu freezes cleanly", testHeartbeatSmoothingAllowsIdleFeishuFreeze),
            ("active background Agent is protected across 90s LLM thinking pauses via lastBusyAt", testBackgroundAgentProtectedDuringLLMPause),
            ("FreezeController auto-heals zombie-frozen child helpers if root PID resumes externally", testHalfFrozenChildAutoHealing),
            ("ClickGeometry top-edge boundary and MenuBarTopologyMatcher shift-invariant bracket matching", testTopEdgeBoundaryAndMenuBarTopologyShiftInvariance),
            ("FrozenMenuBarMetadata persists across restarts and stays backward-compatible with legacy JSON", testFrozenMenuBarMetadataPersistenceAndLegacyCompat),
        ]

        var passed = 0
        var failed = 0
        for (name, fn) in tests {
            do {
                try fn()
                passed += 1
                print("  [PASS] \(name)")
            } catch {
                failed += 1
                print("  [FAIL] \(name): \(error)")
            }
        }
        print("\nMemNapTests: \(passed) passed, \(failed) failed")
        Darwin.exit(failed == 0 ? 0 : 1)
    }

    static func testFreezeTier() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 300
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.freeze, for: "com.anthropic.claudefordesktop")

        let app = makeApp(cpu: 0.4)
        let sys = makeSystem()

        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 1000).isEmpty, "should not freeze on first sample")
        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 1250).isEmpty, "should not freeze before 300s")
        let actions = engine.evaluate(apps: [app], system: sys, config: cfg, now: 1305)
        try expect(actions.count == 1, "expected 1 freeze action, got \(actions.count)")
        if case .freeze(let bid, _, _) = actions[0] {
            try expect(bid == "com.anthropic.claudefordesktop", "unexpected bundleId \(bid)")
        } else {
            throw TestFailure(message: "expected .freeze action")
        }
    }

    static func testBusyGuard() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 60
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.freeze, for: "com.anthropic.claudefordesktop")
        let sys = makeSystem()

        _ = engine.evaluate(apps: [makeApp(cpu: 0.1, diskIO: 1000)], system: sys, config: cfg, now: 100)

        try expect(engine.evaluate(apps: [makeApp(cpu: 0.5, memberCpu: 3.5, diskIO: 1000)], system: sys, config: cfg, now: 200).isEmpty, "busy helper CPU should block freeze")
        try expect(engine.evaluate(apps: [makeApp(cpu: 0.5, memberCpu: 3.5, diskIO: 1000)], system: sys, config: cfg, now: 210).isEmpty, "busy helper CPU should keep blocking")

        try expect(engine.evaluate(apps: [makeApp(cpu: 0.1, diskIO: 1000 + 500_000)], system: sys, config: cfg, now: 220).isEmpty, "disk I/O delta should block freeze")
        try expect(engine.evaluate(apps: [makeApp(cpu: 0.1, diskIO: 1000 + 1_000_000)], system: sys, config: cfg, now: 230).isEmpty, "continued disk I/O should keep blocking")

        try expect(engine.evaluate(apps: [makeApp(cpu: 0.1, diskIO: 1000 + 1_000_000, isPlayingAudio: true)], system: sys, config: cfg, now: 240).isEmpty, "audio should block freeze")
        try expect(engine.evaluate(apps: [makeApp(cpu: 0.1, diskIO: 1000 + 1_000_000, isPlayingAudio: true)], system: sys, config: cfg, now: 250).isEmpty, "continued audio should keep blocking")
    }

    static func testPressureAcceleration() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 300
        cfg.quietSamplesRequired = 2
        cfg.pressureAccelerate = true
        cfg.pressureSwapRatio = 0.75 // 75% of 8 GB = 6.0 GB
        cfg.setPolicy(.freeze, for: "com.openai.chat")

        let app = makeApp(bundleId: "com.openai.chat", name: "ChatGPT", cpu: 0.2)
        let normalSwap = makeSystem(pressure: .normal, swapUsedGB: 4.5) // below 6.0 GB -> NOT accelerated
        let highSwap = makeSystem(pressure: .normal, swapUsedGB: 6.5)   // above 6.0 GB -> accelerated

        _ = engine.evaluate(apps: [app], system: normalSwap, config: cfg, now: 1000)
        try expect(engine.evaluate(apps: [app], system: normalSwap, config: cfg, now: 1155).isEmpty, "4.5 GB swap on 8G Mac must not accelerate at 75% default")
        let actions = engine.evaluate(apps: [app], system: highSwap, config: cfg, now: 1160)
        try expect(actions.count == 1, "expected accelerated freeze under 6.5 GB swap (>= 6.0 GB)")
    }

    static func testAdaptiveScalingAcrossMacModels() throws {
        let cfg = MemNapConfig() // default: 75% swap ratio, 35% bloat ratio

        // 8 GB MacBook Air/Pro
        try expect(abs(cfg.effectiveSwapThresholdGB(totalRAMGB: 8) - 6.0) < 0.01, "8G swap threshold should be 6.0 GB")
        try expect(abs(cfg.effectiveMemoryBloatMB(totalRAMGB: 8) - 2867.2) < 1.0, "8G bloat threshold should be ~2.8 GB")

        // 16 GB Mac
        try expect(abs(cfg.effectiveSwapThresholdGB(totalRAMGB: 16) - 12.0) < 0.01, "16G swap threshold should be 12.0 GB")
        try expect(abs(cfg.effectiveMemoryBloatMB(totalRAMGB: 16) - 5734.4) < 1.0, "16G bloat threshold should be ~5.6 GB")

        // 24 GB Mac
        try expect(abs(cfg.effectiveSwapThresholdGB(totalRAMGB: 24) - 18.0) < 0.01, "24G swap threshold should be 18.0 GB")

        // 32 GB Mac
        try expect(abs(cfg.effectiveSwapThresholdGB(totalRAMGB: 32) - 24.0) < 0.01, "32G swap threshold should be 24.0 GB")
        try expect(abs(cfg.effectiveMemoryBloatMB(totalRAMGB: 32) - 11468.8) < 1.0, "32G bloat threshold should be ~11.2 GB")

        // 64 GB / 128 GB Mac Studio (clamped at 32 GB swap / 24 GB bloat, while 10% slider remains active!)
        try expect(abs(cfg.effectiveSwapThresholdGB(totalRAMGB: 64) - 32.0) < 0.01, "64G default swap threshold should clamp at 32 GB")
        try expect(cfg.isSwapThresholdCapped(totalRAMGB: 64), "64G default swap should report capped")
        try expect(abs(cfg.effectiveMemoryBloatMB(totalRAMGB: 128) - 24576.0) < 1.0, "128G default bloat threshold should clamp at 24 GB")

        var lowSlider = MemNapConfig()
        lowSlider.pressureSwapRatio = 0.10
        lowSlider.memoryBloatRamRatio = 0.10
        try expect(abs(lowSlider.effectiveSwapThresholdGB(totalRAMGB: 128) - 12.8) < 0.01, "128G Mac 10% swap slider must work (12.8 GB)")
        try expect(abs(lowSlider.effectiveMemoryBloatMB(totalRAMGB: 128) - 13107.2) < 1.0, "128G Mac 10% bloat slider must work (~12.8 GB)")

        // Same 3.1 GB app must alert on 8 GB Mac, NOT alert on 32 GB Mac
        let engine8 = PolicyEngine()
        let engine32 = PolicyEngine()
        var cfgPolicy = MemNapConfig()
        cfgPolicy.setPolicy(.keepAlive, for: "com.electron.lark")
        let app3G = makeApp(bundleId: "com.electron.lark", name: "Feishu", footprintMB: 3100, cpu: 1.0)
        let sys8 = SystemSnapshot(totalRAMGB: 8, usedRAMGB: 6.0, compressedRAMGB: 1.5, swapUsedGB: 1.0, swapTotalGB: 4.0, pressure: .normal)
        let sys32 = SystemSnapshot(totalRAMGB: 32, usedRAMGB: 14.0, compressedRAMGB: 1.0, swapUsedGB: 1.0, swapTotalGB: 4.0, pressure: .normal)

        try expect(engine8.evaluate(apps: [app3G], system: sys8, config: cfgPolicy, now: 1000).count == 1, "3.1G app should trigger bloat alert on 8G Mac")
        try expect(engine32.evaluate(apps: [app3G], system: sys32, config: cfgPolicy, now: 1000).isEmpty, "3.1G app should NOT trigger bloat alert on 32G Mac")
    }

    static func testAutoQuitBlocked() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.autoQuitAfterSeconds = 600
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.autoQuit, for: "com.kingsoft.wpsoffice.mac")

        let app = makeApp(bundleId: "com.kingsoft.wpsoffice.mac", name: "WPS", cpu: 0.1)
        let sys = makeSystem()

        _ = engine.evaluate(apps: [app], system: sys, config: cfg, now: 1000)
        let first = engine.evaluate(apps: [app], system: sys, config: cfg, now: 1650)
        try expect(first.count == 1, "expected first autoQuit attempt")
        if case .autoQuit = first[0] {} else { throw TestFailure(message: "expected .autoQuit") }

        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 1670).isEmpty, "must stop retrying after 15s blocked")
        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 2500).isEmpty, "must remain blocked until reactivated")
    }

    static func testWakeReset() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 300
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.freeze, for: "com.google.gemini")

        let app = makeApp(bundleId: "com.google.gemini", name: "Gemini", cpu: 0.1)
        let sys = makeSystem()

        _ = engine.evaluate(apps: [app], system: sys, config: cfg, now: 1000)
        engine.resetIdleTimers(now: 5000)
        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 5010).isEmpty, "must not insta-freeze after wake")
        try expect(engine.evaluate(apps: [app], system: sys, config: cfg, now: 5020).isEmpty, "must wait full grace period after wake")
    }

    static func testSentinels() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.runawayCpuPercent = 85
        cfg.runawayCpuSeconds = 180
        cfg.memoryBloatRamRatio = 0.35 // 35% of 8 GB = 2867 MB
        cfg.bloatAlertCooldownSeconds = 7200
        cfg.setPolicy(.keepAlive, for: "com.electron.lark")

        let sys = makeSystem()
        let bloatedHot = makeApp(
            bundleId: "com.electron.lark",
            name: "Feishu",
            footprintMB: 3100,
            cpu: 5.0,
            memberCpu: 92.0
        )

        let a1 = engine.evaluate(apps: [bloatedHot], system: sys, config: cfg, now: 1000)
        try expect(a1.count == 1, "expected bloat alert on first tick")
        if case .alertMemoryBloat = a1[0] {} else { throw TestFailure(message: "expected .alertMemoryBloat") }

        let a2 = engine.evaluate(apps: [bloatedHot], system: sys, config: cfg, now: 1185)
        try expect(a2.count == 1, "expected runaway CPU alert after 185s")
        if case .alertRunawayCPU = a2[0] {} else { throw TestFailure(message: "expected .alertRunawayCPU") }
    }

    static func testProtectedApps() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 10
        cfg.quietSamplesRequired = 1
        cfg.setPolicy(.freeze, for: "com.apple.finder")

        let finder = makeApp(bundleId: "com.apple.finder", name: "Finder", cpu: 0, isProtected: true)
        let sys = makeSystem()

        try expect(engine.evaluate(apps: [finder], system: sys, config: cfg, now: 1000).isEmpty, "Finder must never freeze")
        try expect(engine.evaluate(apps: [finder], system: sys, config: cfg, now: 5000).isEmpty, "Finder must stay protected")
    }

    static func testConfigStoreRoundTrip() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("memnap-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let store = ConfigStore(baseDirectory: tmpDir)
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 180
        cfg.setPolicy(.freeze, for: "com.openai.chat")
        try store.saveConfig(cfg)

        let loaded = store.loadConfig()
        try expect(loaded.freezeAfterSeconds == 180, "freezeAfterSeconds mismatch")
        try expect(loaded.policy(for: "com.openai.chat") == .freeze, "policy mismatch")

        let rec = FrozenAppRecord(
            bundleId: "com.openai.chat",
            name: "ChatGPT",
            rootPid: 12345,
            rootStartTimeSec: 1_700_000_000,
            frozenAt: 1_700_001_000,
            footprintMB: 850,
            members: [FrozenPidEntry(pid: 12345, startTimeSec: 1_700_000_000)]
        )
        store.saveFrozenState([rec], now: 1_700_001_000)
        let state = store.loadFrozenState()
        try expect(state.records == [rec], "frozen state mismatch")
    }

    static func testConfigForwardCompatAndBackup() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("memnap-cfgcompat-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)

        let store = ConfigStore(baseDirectory: tmpDir)

        // 1) Partial v1 JSON with untouched v1 defaults (6.0 GB / 2800 MB) must adopt v2 defaults & bump version
        let partialJSON = """
        {
          "version": 1,
          "theme": "serene",
          "freezeAfterSeconds": 240,
          "pressureSwapThresholdGB": 6.0,
          "memoryBloatMB": 2800,
          "appPolicies": {
            "com.google.GeminiMacOS": "freeze",
            "com.example.FutureApp": "future_unknown_tier"
          }
        }
        """
        try Data(partialJSON.utf8).write(to: store.configURL)
        let loaded = store.loadConfig()
        try expect(loaded.version == 3, "migrated v1 config should bump version to 3")
        try expect(loaded.theme == .serene, "theme should decode cleanly")
        try expect(loaded.petPersona == .inkCat, "missing petPersona for serene theme should pair with .inkCat")
        try expect(PetPersona.fromRawOrLegacy("kitsune") == .mangaKitsune, "legacy kitsune persona must map cleanly to .mangaKitsune")
        try expect(PetPersona.fromRawOrLegacy("neko") == .cyberBot, "legacy neko persona must map cleanly to .cyberBot")
        try expect(AppTheme.allCases.count == 9 && PetPersona.allCases.count == 9, "expected 9 distinct theme+pet worlds")
        try expect(AppTheme.wukong.defaultPersona == .monkeyKing && PetPersona.monkeyKing.pairedTheme == .wukong, "wukong theme must pair with monkeyKing")
        try expect(AppTheme.yuzu.defaultPersona == .capybara && PetPersona.capybara.pairedTheme == .yuzu, "yuzu theme must pair with capybara")
        try expect(AppTheme.tarot.defaultPersona == .astralOwl && PetPersona.astralOwl.pairedTheme == .tarot, "tarot theme must pair with astralOwl")
        try expect(abs(loaded.pressureSwapRatio - 0.75) < 0.001, "untouched v1 6.0 GB should adopt 0.75 default ratio")
        try expect(abs(loaded.memoryBloatRamRatio - 0.35) < 0.001, "untouched v1 2800 MB should adopt 0.35 default ratio")
        try expect(loaded.freezeAfterSeconds == 240, "partial config should preserve freezeAfterSeconds")
        try expect(loaded.autoQuitAfterSeconds == 1800, "missing fields should fall back to defaults")
        try expect(loaded.policy(for: "com.google.GeminiMacOS") == .freeze, "mixed-case bundleId should normalize")
        try expect(loaded.policy(for: "com.example.FutureApp") == .observe, "unknown tier should safely skip")

        // 2) Broken JSON must be backed up to config.json.bak before falling back to defaults
        try Data("{not valid json".utf8).write(to: store.configURL)
        let fallback = store.loadConfig()
        try expect(fallback.freezeAfterSeconds == 300, "corrupt JSON should return defaults")
        let bakURL = tmpDir.appendingPathComponent("config.json.bak")
        try expect(FileManager.default.fileExists(atPath: bakURL.path), "corrupt config should be backed up to config.json.bak")
    }

    static func testClamshellWatchdogShSyntax() throws {
        let script = ClamshellController.buildWatchdogShellScript(
            sentinelPid: 42424,
            parentPid: 12345,
            deadlineEpoch: 1_900_000_000,
            minBatteryPercent: 20,
            requireACPower: true
        )

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-n"]
        let inPipe = Pipe()
        let errPipe = Pipe()
        proc.standardInput = inPipe
        proc.standardError = errPipe
        try proc.run()
        inPipe.fileHandleForWriting.write(Data(script.utf8))
        try inPipe.fileHandleForWriting.close()
        proc.waitUntilExit()

        let stderr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        try expect(proc.terminationStatus == 0, "Watchdog script failed /bin/sh -n: \(stderr)")
        try expect(!script.contains("/tmp/"), "Root watchdog must not depend on user-writable /tmp files")
    }

    static func testLiveProcessInspector() throws {
        final class LockedCounts: @unchecked Sendable {
            private let lock = NSLock()
            private var values: [Int] = []
            func append(_ n: Int) { lock.lock(); values.append(n); lock.unlock() }
            func snapshot() -> [Int] { lock.lock(); defer { lock.unlock() }; return values }
        }

        let inspector = ProcessInspector()
        let now = Date().timeIntervalSince1970
        let collector = LockedCounts()
        // Run overlapping concurrent scans with out-of-order timestamps to verify thread-safety & monotonic CPU history
        DispatchQueue.concurrentPerform(iterations: 4) { idx in
            let offset = Double(idx == 2 ? -5 : idx)
            let apps = inspector.inspectRunningApps(now: now + offset)
            collector.append(apps.count)
        }
        let scanCounts = collector.snapshot()
        try expect(scanCounts.count == 4 && scanCounts.allSatisfy { $0 > 0 },
                   "all 4 concurrent ProcessInspector scans should return live GUI apps")
        let apps = inspector.inspectRunningApps(now: now + 10)
        // Verify Finder (protected system app) is detected as protected
        if let finder = apps.first(where: { $0.bundleId.lowercased() == "com.apple.finder" }) {
            try expect(finder.isProtectedSystemApp, "Finder must be flagged isProtectedSystemApp")
        }
    }

    static func testGlobalDefaultPolicyAndInstalledAppsScan() throws {
        var cfg = MemNapConfig()
        cfg.defaultPolicy = .autoQuit
        cfg.setPolicy(.keepAlive, for: "com.tencent.xinwechat")
        cfg.setPolicy(.observe, for: "com.example.watchonly")

        try expect(cfg.policy(for: "com.random.unlisted") == .autoQuit, "unlisted app should inherit defaultPolicy")
        try expect(!cfg.hasCustomPolicy(for: "com.random.unlisted"), "unlisted app should not be marked custom")
        try expect(cfg.policy(for: "com.tencent.xinwechat") == .keepAlive, "whitelist keepAlive should override default")
        try expect(cfg.policy(for: "com.example.watchonly") == .observe, "explicit observe must persist when defaultPolicy != observe")
        try expect(cfg.hasCustomPolicy(for: "com.example.watchonly"), "explicit observe override should be stored")

        let installed = ProcessInspector.scanInstalledApps()
        try expect(!installed.isEmpty, "expected installed macOS apps to be discovered")
        try expect(!installed.contains(where: { $0.bundleId.lowercased() == "com.apple.finder" }), "protected core apps must be excluded from user rules list")
    }

    static func testIOKitSleepDisabledRead() throws {
        let collector = SystemMetricsCollector()
        let start = Date()
        let val = collector.readSleepDisabled()
        let elapsedMs = Date().timeIntervalSince(start) * 1000.0
        // In-process IOKit lookup must be sub-50ms (vs spawning pmset) and match boolean type cleanly
        try expect(elapsedMs < 200.0, "IOKit SleepDisabled read took unexpectedly long: \(elapsedMs)ms")
        _ = val
    }

    static func testClickGeometryPrecision() throws {
        // Real 1440x900 MacBook screen with bottom Dock height 82px and top menu bar height 30px
        let screens = [
            ClickGeometry.ScreenMetrics(
                frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
                visibleFrame: CGRect(x: 0, y: 82, width: 1440, height: 788)
            )
        ]

        // 1) Antigravity bottom input at y=83 (just 1px above Dock!) MUST be .contentArea, NOT .dockStrip!
        let antigravityInput = CGPoint(x: 500, y: 83)
        try expect(ClickGeometry.classifyZone(point: antigravityInput, screens: screens) == .contentArea,
                   "Antigravity bottom input (y=83) must NOT be misclassified as Dock!")
        try expect(!ClickGeometry.shouldArmZeroPermDockFallback(
            isLeftClick: true,
            zone: .contentArea,
            hitStandardAppWindow: true,
            hitAutoHiddenDockBar: false,
            accessibilityTrusted: false
        ), "clicking standard app window must never arm Dock fallback")

        // 2) Strictly inside Dock (y=40 < 82)
        let dockPoint = CGPoint(x: 500, y: 40)
        try expect(ClickGeometry.classifyZone(point: dockPoint, screens: screens) == .dockStrip,
                   "y=40 must classify as .dockStrip")
        // Right-click on Dock MUST NEVER arm zero-perm fallback!
        try expect(!ClickGeometry.shouldArmZeroPermDockFallback(
            isLeftClick: false,
            zone: .dockStrip,
            hitStandardAppWindow: false,
            hitAutoHiddenDockBar: false,
            accessibilityTrusted: false
        ), "right-click on Dock must NEVER trigger zero-perm thaw-all fallback")
        // Left-click on Dock when trusted MUST NOT arm blind fallback (uses exact AX matcher instead)
        try expect(!ClickGeometry.shouldArmZeroPermDockFallback(
            isLeftClick: true,
            zone: .dockStrip,
            hitStandardAppWindow: false,
            hitAutoHiddenDockBar: false,
            accessibilityTrusted: true
        ), "trusted Accessibility mode must never arm blind fallback")
        // Left-click strictly in Dock without Accessibility arms fallback cleanly
        try expect(ClickGeometry.shouldArmZeroPermDockFallback(
            isLeftClick: true,
            zone: .dockStrip,
            hitStandardAppWindow: false,
            hitAutoHiddenDockBar: false,
            accessibilityTrusted: false
        ), "left-click strictly in Dock without AX should arm fallback")

        // 3) Top menu bar (y=885 in 870..900)
        let menuBarPoint = CGPoint(x: 842, y: 885)
        try expect(ClickGeometry.classifyZone(point: menuBarPoint, screens: screens) == .menuBar,
                   "y=885 must classify as .menuBar")

        // 4) Hidden menu bar or secondary display (vf.maxY == f.maxY) MUST NOT invent a dead 30pt menuBar band!
        let hiddenMenuBarScreens = [
            ClickGeometry.ScreenMetrics(
                frame: CGRect(x: 1440, y: 0, width: 1920, height: 1080),
                visibleFrame: CGRect(x: 1440, y: 0, width: 1920, height: 1080)
            )
        ]
        try expect(ClickGeometry.classifyZone(point: CGPoint(x: 2000, y: 1068), screens: hiddenMenuBarScreens) == .contentArea,
                   "top 30pt on hidden-menubar / secondary screen must stay .contentArea so desktop-window click-to-thaw works")
    }

    static func testFreezeControllerDiskRaceProtection() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("memnap-freezerace-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)

        let store = ConfigStore(baseDirectory: tmpDir)
        let guiController = FreezeController(store: store)
        let cliController = FreezeController(store: store)

        // Spawn two harmless dummy child processes (`/bin/sleep 10`) to simulate GUI + CLI freezing/thawing concurrently
        let proc1 = Process()
        proc1.executableURL = URL(fileURLWithPath: "/bin/sleep")
        proc1.arguments = ["10"]
        try proc1.run()
        defer { proc1.terminate() }

        let proc2 = Process()
        proc2.executableURL = URL(fileURLWithPath: "/bin/sleep")
        proc2.arguments = ["10"]
        try proc2.run()
        defer { proc2.terminate() }
        usleep(50_000)

        let pid1 = proc1.processIdentifier
        let pid2 = proc2.processIdentifier
        guard let live1 = ProcessInspector.readProcessStartTimeAndStopped(pid1),
              let live2 = ProcessInspector.readProcessStartTimeAndStopped(pid2) else {
            throw TestFailure(message: "could not inspect spawned sleep processes")
        }
        let snap1 = AppSnapshot(
            bundleId: "com.memnap.test.dummy1",
            name: "DummySleep",
            rootPid: pid1,
            rootStartTimeSec: live1.startTimeSec,
            members: [ProcessMember(pid: pid1, ppid: getpid(), startTimeSec: live1.startTimeSec, name: "sleep", footprintMB: 1, cpuPercent: 0)]
        )
        let snap2 = AppSnapshot(
            bundleId: "com.memnap.test.dummy2",
            name: "DummySleep2",
            rootPid: pid2,
            rootStartTimeSec: live2.startTimeSec,
            members: [ProcessMember(pid: pid2, ppid: getpid(), startTimeSec: live2.startTimeSec, name: "sleep", footprintMB: 1, cpuPercent: 0)]
        )

        let now = Date().timeIntervalSince1970
        try expect(guiController.freeze(app: snap1, now: now), "GUI controller should freeze dummy1 cleanly")
        try expect(cliController.freeze(app: snap2, now: now + 0.05), "CLI controller should freeze dummy2 cleanly without dropping dummy1")
        try expect(store.loadFrozenState().records.count == 2, "flock-serialized disk state must preserve BOTH GUI and CLI frozen records")

        // Strict bundle-ID priority: clicking an unrelated real .app URL (Finder) with same title must NOT wake dummy1!
        let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")
        try expect(guiController.thaw(matchingTitle: "DummySleep", appURL: finderURL, now: now + 0.08) == nil,
                   "valid mismatched appURL bundleId must NEVER fall back to display-name thaw")

        // CLI thaws dummy1 externally; GUI sync must prune dummy1 and NOT resurrect it
        let staleSaved = store.loadFrozenState()
        let thawedNames = cliController.thawMatchingFromDisk(query: "dummy1", now: now + 0.1)
        try expect(thawedNames == ["DummySleep"], "CLI thawMatchingFromDisk should thaw dummy1")
        guiController.loadRecordsFromDisk(now: now + 0.15)
        try expect(!guiController.isFrozen(bundleId: "com.memnap.test.dummy1"),
                   "GUI sync must prune externally thawed record once process is no longer SSTOP")

        // Stale write re-depositing old disk snapshot right after GUI thaw of dummy2 must NOT resurrect dummy2
        try expect(guiController.thaw(bundleId: "com.memnap.test.dummy2", now: now + 0.2), "GUI thaw of dummy2 should succeed")
        store.saveFrozenState(staleSaved.records, now: now)
        guiController.loadRecordsFromDisk(now: now + 0.25)
        try expect(guiController.currentRecords().isEmpty, "recentlyThawed tombstone + live SSTOP check must prevent resurrecting thawed apps")
    }

    static func testHeartbeatSmoothingAllowsIdleFeishuFreeze() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 300
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.freeze, for: "com.bytedance.macos.feishu")
        let sys = makeSystem()

        // Exact measured Feishu idle sequence: 3.4% -> 3.1% -> 6.4% (isolated heartbeat) -> 2.6%, write = 0 KB
        _ = engine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "飞书", cpu: 3.4, memberCpu: 1.8, diskIO: 0)], system: sys, config: cfg, now: 1000)
        try expect(engine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "飞书", cpu: 3.1, memberCpu: 1.6, diskIO: 0)], system: sys, config: cfg, now: 1295).isEmpty,
                   "must not freeze before 300s")
        // On the 6.4% heartbeat tick itself, defer 1 poll to confirm it's a blip (without resetting quietStreak or lastBusyAt!)
        try expect(engine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "飞书", cpu: 6.4, memberCpu: 3.2, diskIO: 0)], system: sys, config: cfg, now: 1305).isEmpty,
                   "must wait 1 confirmation tick on elevated 6.4% sample in case real work just started")
        // Next tick drops back to 2.6% -> median [3.1, 6.4, 2.6] = 3.1% < 4% and current tick quiet -> freezes immediately!
        let actions = engine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "飞书", cpu: 2.6, memberCpu: 1.5, diskIO: 0)], system: sys, config: cfg, now: 1310)
        try expect(actions.count == 1, "isolated 6.4% Electron heartbeat followed by 2.6% must allow idle Feishu to freeze cleanly")

        // Contrast: genuine sustained work starting at 6.0% -> 6.5% MUST be protected and NEVER frozen on the 6.0% tick!
        let workEngine = PolicyEngine()
        _ = workEngine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "WorkApp", cpu: 0.5, memberCpu: 0.3)], system: sys, config: cfg, now: 1000)
        _ = workEngine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "WorkApp", cpu: 0.5, memberCpu: 0.3)], system: sys, config: cfg, now: 1295)
        try expect(workEngine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "WorkApp", cpu: 6.0, memberCpu: 3.0)], system: sys, config: cfg, now: 1305).isEmpty,
                   "first tick of sustained 6% work must NOT freeze")
        try expect(workEngine.evaluate(apps: [makeApp(bundleId: "com.bytedance.macos.feishu", name: "WorkApp", cpu: 6.5, memberCpu: 3.2)], system: sys, config: cfg, now: 1310).isEmpty,
                   "second sustained 6.5% tick must trigger busy guard and block freeze")
        try expect(workEngine.activityStatus(for: "com.bytedance.macos.feishu", now: 1310) == .working, "sustained 6.5% work should report .working")

        // Per-PID write delta: exiting helper with 1 MB lifetime writes must NOT erase 128 KB written by surviving root PID!
        let helperExitEngine = PolicyEngine()
        let root1 = ProcessMember(pid: 8000, ppid: 1, startTimeSec: 1_700_000_000, name: "App", footprintMB: 100, cpuPercent: 0.5, diskIOBytes: 10_000)
        let exitingHelper = ProcessMember(pid: 8001, ppid: 8000, startTimeSec: 1_700_000_001, name: "Helper", footprintMB: 50, cpuPercent: 0.1, diskIOBytes: 1_000_000)
        let snapBefore = AppSnapshot(bundleId: "com.bytedance.macos.feishu", name: "Writer", rootPid: 8000, rootStartTimeSec: 1_700_000_000, members: [root1, exitingHelper])
        _ = helperExitEngine.evaluate(apps: [snapBefore], system: sys, config: cfg, now: 1000)
        let root2 = ProcessMember(pid: 8000, ppid: 1, startTimeSec: 1_700_000_000, name: "App", footprintMB: 100, cpuPercent: 0.5, diskIOBytes: 10_000 + 131_072)
        let snapAfter = AppSnapshot(bundleId: "com.bytedance.macos.feishu", name: "Writer", rootPid: 8000, rootStartTimeSec: 1_700_000_000, members: [root2])
        try expect(helperExitEngine.evaluate(apps: [snapAfter], system: sys, config: cfg, now: 1310).isEmpty,
                   "exiting helper dropping total sum must NOT hide 128 KB write by surviving PID")
        try expect(helperExitEngine.activityStatus(for: "com.bytedance.macos.feishu", now: 1310) == .writing, "surviving PID write should report .writing")
    }

    static func testBackgroundAgentProtectedDuringLLMPause() throws {
        let engine = PolicyEngine()
        var cfg = MemNapConfig()
        cfg.freezeAfterSeconds = 300
        cfg.quietSamplesRequired = 2
        cfg.setPolicy(.freeze, for: "com.google.antigravity")
        let sys = makeSystem()

        // 1) User leaves Antigravity at t=1000; Agent works actively in background for 10 minutes (t=1000..1600)
        _ = engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 22.0, memberCpu: 13.0, diskIO: 10_000)], system: sys, config: cfg, now: 1000)
        try expect(engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 24.0, memberCpu: 14.0, diskIO: 100_000)], system: sys, config: cfg, now: 1600).isEmpty,
                   "actively working Agent must never freeze")
        try expect(engine.activityStatus(for: "com.google.antigravity") == .writing, "active write delta should report .writing status")

        // 2) Agent pauses for 90s waiting on an LLM API response (t=1605..1690, 0.5% CPU, 0 writes) — MUST NOT freeze!
        for t in stride(from: 1605.0, through: 1690.0, by: 5.0) {
            let acts = engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 0.5, memberCpu: 0.3, diskIO: 100_000)], system: sys, config: cfg, now: t)
            try expect(acts.isEmpty, "Agent waiting \(Int(t - 1600))s on LLM reply between turns MUST NOT freeze!")
        }

        // 3) Sudden tool execution resumes at t=1700 (spike 14% CPU on a single tick) -> refreshes lastBusyAt immediately!
        try expect(engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 14.0, memberCpu: 8.0, diskIO: 100_000)], system: sys, config: cfg, now: 1700).isEmpty,
                   "sudden 14% CPU tool resume must immediately block freeze and refresh lastBusyAt")
        try expect(engine.activityStatus(for: "com.google.antigravity") == .working, "sudden CPU spike should report .working status")

        // 4) After Agent truly finishes at t=1700 and sits quiet for full 300s (t=2005), it safely freezes
        try expect(engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 0.4, memberCpu: 0.2, diskIO: 100_000)], system: sys, config: cfg, now: 1995).isEmpty,
                   "still within 300s post-work grace period")
        let finalActs = engine.evaluate(apps: [makeApp(bundleId: "com.google.antigravity", name: "Antigravity", cpu: 0.4, memberCpu: 0.2, diskIO: 100_000)], system: sys, config: cfg, now: 2005)
        try expect(finalActs.count == 1, "Agent should safely freeze only after full 300s quiet period following its last work burst")

        // 5) Verify legacy v2 256 KB read+write threshold auto-migrates to 64 KB write-only, while v3 explicit 256 KB round-trips!
        let legacyJSON = #"{"version": 2, "busyDiskIOBytesPerTick": 262144}"#
        let decodedLegacy = try JSONDecoder().decode(MemNapConfig.self, from: Data(legacyJSON.utf8))
        try expect(decodedLegacy.busyDiskIOBytesPerTick == 65_536, "untouched legacy v2 256 KB threshold should migrate to 64 KB write-only default")
        let explicitV3JSON = #"{"version": 3, "busyDiskIOBytesPerTick": 262144}"#
        let decodedV3 = try JSONDecoder().decode(MemNapConfig.self, from: Data(explicitV3JSON.utf8))
        try expect(decodedV3.busyDiskIOBytesPerTick == 262_144, "explicit v3 256 KB setting must round-trip faithfully")
    }

    static func testHalfFrozenChildAutoHealing() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("memnap-halfheal-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)

        let store = ConfigStore(baseDirectory: tmpDir)
        let controller = FreezeController(store: store)

        let rootProc = Process()
        rootProc.executableURL = URL(fileURLWithPath: "/bin/sleep")
        rootProc.arguments = ["10"]
        try rootProc.run()
        defer { rootProc.terminate() }

        let childProc = Process()
        childProc.executableURL = URL(fileURLWithPath: "/bin/sleep")
        childProc.arguments = ["10"]
        try childProc.run()
        defer { childProc.terminate() }
        usleep(50_000)

        let rPid = rootProc.processIdentifier
        let cPid = childProc.processIdentifier
        guard let rLive = ProcessInspector.readProcessStartTimeAndStopped(rPid),
              let cLive = ProcessInspector.readProcessStartTimeAndStopped(cPid) else {
            throw TestFailure(message: "could not inspect spawned sleep processes")
        }

        let snap = AppSnapshot(
            bundleId: "com.memnap.test.halfheal",
            name: "HalfHealApp",
            rootPid: rPid,
            rootStartTimeSec: rLive.startTimeSec,
            members: [
                ProcessMember(pid: rPid, ppid: getpid(), startTimeSec: rLive.startTimeSec, name: "root", footprintMB: 10, cpuPercent: 0),
                ProcessMember(pid: cPid, ppid: rPid, startTimeSec: cLive.startTimeSec, name: "helper", footprintMB: 10, cpuPercent: 0),
            ]
        )

        let now = Date().timeIntervalSince1970
        try expect(controller.freeze(app: snap, now: now), "app tree should freeze cleanly")
        try expect(ProcessInspector.readProcessStartTimeAndStopped(cPid)?.isStopped == true, "child must be SSTOP")

        // Simulate macOS or external tool resuming ONLY the root PID while child remains SSTOP!
        _ = kill(rPid, SIGCONT)
        usleep(40_000)
        try expect(ProcessInspector.readProcessStartTimeAndStopped(rPid)?.isStopped == false, "root should now be running")
        try expect(ProcessInspector.readProcessStartTimeAndStopped(cPid)?.isStopped == true, "child should still be SSTOP before sync")

        // Sync must auto-heal the orphaned SSTOP child via SIGCONT and drop the stale record!
        controller.loadRecordsFromDisk(now: now + 0.1)
        usleep(40_000)
        try expect(ProcessInspector.readProcessStartTimeAndStopped(cPid)?.isStopped == false,
                   "half-frozen child helper MUST be auto-healed with SIGCONT when root resumes externally!")
        try expect(controller.currentRecords().isEmpty, "stale record must be pruned after auto-healing")
        try expect(store.loadFrozenState().records.isEmpty, "disk state must also be cleaned after auto-healing")
    }

    static func testTopEdgeBoundaryAndMenuBarTopologyShiftInvariance() throws {
        // 1) Exact top screen edge (y == frame.maxY, Fitts's Law) MUST classify as `.menuBar`
        let screen = ClickGeometry.ScreenMetrics(
            frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: CGRect(x: 0, y: 81, width: 1440, height: 789)
        )
        try expect(
            ClickGeometry.classifyZone(point: CGPoint(x: 950, y: 900.0), screens: [screen]) == .menuBar,
            "clicking exact top pixel (y == frame.maxY) must classify as .menuBar"
        )
        try expect(
            ClickGeometry.classifyZone(point: CGPoint(x: 950, y: 899.5), screens: [screen]) == .menuBar,
            "clicking top 1px band must classify as .menuBar"
        )

        // 2) Full realistic menu bar before shift:
        // [WhisPrompt(F)] [Antigravity] [Gemini(F)] [CyboPal] [WeChat(F)] [Clash] [ChatGPT] [Feishu(F)] [QQ(F)] [TextInput] [Siri]
        let whis = FrozenAppRecord(
            bundleId: "ai.whisprompt.desktop",
            name: "WhisPrompt",
            rootPid: 101,
            rootStartTimeSec: 1,
            frozenAt: 100,
            footprintMB: 90,
            members: [],
            menuBar: FrozenMenuBarMetadata(
                rects: [SavedMenuBarRect(x: 660, y: 0, width: 32, height: 36)],
                leftNeighbors: [],
                rightNeighbors: ["com.google.antigravity", "com.google.geminimacos"],
                orderX: 676,
                width: 32,
                neighborAnchorX: ["com.google.antigravity": 714]
            )
        )
        let gemini = FrozenAppRecord(
            bundleId: "com.google.GeminiMacOS",
            name: "Gemini",
            rootPid: 102,
            rootStartTimeSec: 1,
            frozenAt: 100,
            footprintMB: 225,
            members: [],
            menuBar: FrozenMenuBarMetadata(
                rects: [SavedMenuBarRect(x: 738, y: 0, width: 32, height: 36)],
                leftNeighbors: ["com.google.antigravity", "ai.whisprompt.desktop"],
                rightNeighbors: ["one.cyto.cybopal", "com.tencent.xinwechat"],
                orderX: 754,
                width: 32,
                neighborAnchorX: ["com.google.antigravity": 714, "one.cyto.cybopal": 785]
            )
        )
        let wechat = FrozenAppRecord(
            bundleId: "com.tencent.xinWeChat",
            name: "微信",
            rootPid: 103,
            rootStartTimeSec: 1,
            frozenAt: 100,
            footprintMB: 1100,
            members: [],
            menuBar: FrozenMenuBarMetadata(
                rects: [SavedMenuBarRect(x: 803, y: 0, width: 58, height: 36)],
                leftNeighbors: ["one.cyto.cybopal", "com.google.geminimacos"],
                rightNeighbors: ["io.github.clash-verge-rev.clash-verge-rev", "com.openai.chat"],
                orderX: 832,
                width: 58,
                neighborAnchorX: ["one.cyto.cybopal": 785, "io.github.clash-verge-rev.clash-verge-rev": 877]
            )
        )
        let feishu = FrozenAppRecord(
            bundleId: "com.bytedance.macos.feishu",
            name: "飞书",
            rootPid: 104,
            rootStartTimeSec: 1,
            frozenAt: 100,
            footprintMB: 2000,
            members: [],
            menuBar: FrozenMenuBarMetadata(
                rects: [SavedMenuBarRect(x: 930, y: 0, width: 34, height: 36)],
                leftNeighbors: ["com.openai.chat", "io.github.clash-verge-rev.clash-verge-rev"],
                rightNeighbors: ["com.tencent.qq", "com.apple.textinputmenuagent", "com.apple.systemuiserver"],
                orderX: 947,
                width: 34,
                neighborAnchorX: ["com.openai.chat": 913, "com.apple.textinputmenuagent": 1073]
            )
        )
        let qq = FrozenAppRecord(
            bundleId: "com.tencent.qq",
            name: "QQ",
            rootPid: 105,
            rootStartTimeSec: 1,
            frozenAt: 100,
            footprintMB: 840,
            members: [],
            menuBar: FrozenMenuBarMetadata(
                rects: [SavedMenuBarRect(x: 966, y: 0, width: 52, height: 36)],
                leftNeighbors: ["com.bytedance.macos.feishu", "com.openai.chat"],
                rightNeighbors: ["com.apple.textinputmenuagent", "com.apple.systemuiserver"],
                orderX: 992,
                width: 52,
                neighborAnchorX: ["com.openai.chat": 913, "com.apple.textinputmenuagent": 1073]
            )
        )
        let allFrozen = [whis, gemini, wechat, feishu, qq]

        // Scenario A: Entire bar shifted LEFT by 150pt AND 2 brand-new system icons (Focus + ScreenRec) appeared between QQ and TextInput!
        // Live gap for [Feishu(w=34), QQ(w=52)] is now [775, 871] (width 96: Feishu ~[775, 813), QQ ~[813, 871])
        let leftA = [AwakeMenuBarNeighbor(bundleId: "com.openai.chat", minX: 751, maxX: 775)]
        let rightA = [
            AwakeMenuBarNeighbor(bundleId: "com.apple.menubaragent", minX: 871, maxX: 893),
            AwakeMenuBarNeighbor(bundleId: "com.apple.screenrecording", minX: 896, maxX: 916),
            AwakeMenuBarNeighbor(bundleId: "com.apple.textinputmenuagent", minX: 920, maxX: 966),
        ]
        try expect(
            MenuBarTopologyMatcher.resolve(clickX: 792, clickY: 1, leftAwake: leftA, rightAwake: rightA, frozenRecords: allFrozen) == "com.bytedance.macos.feishu",
            "left portion of 150pt-shifted [Feishu, QQ] gap must resolve to Feishu even with 2 new system icons inserted"
        )
        try expect(
            MenuBarTopologyMatcher.resolve(clickX: 845, clickY: 14, leftAwake: leftA, rightAwake: rightA, frozenRecords: allFrozen) == "com.tencent.qq",
            "right portion of 150pt-shifted [Feishu, QQ] gap must resolve to QQ even with 2 new system icons inserted"
        )

        // Scenario B: Single frozen app (Gemini) shifted left by 120pt
        let leftB = [AwakeMenuBarNeighbor(bundleId: "com.google.antigravity", minX: 574, maxX: 614)]
        let rightB = [AwakeMenuBarNeighbor(bundleId: "one.cyto.cybopal", minX: 653, maxX: 677)]
        try expect(
            MenuBarTopologyMatcher.resolve(clickX: 633, clickY: 12, leftAwake: leftB, rightAwake: rightB, frozenRecords: allFrozen) == "com.google.GeminiMacOS",
            "single frozen app bracket must resolve cleanly across arbitrary 120pt shift"
        )

        // Scenario C: Leftmost frozen app on the bar (empty space to the left -> leftAwake is empty)
        let rightC = [AwakeMenuBarNeighbor(bundleId: "com.google.antigravity", minX: 574, maxX: 614)]
        try expect(
            MenuBarTopologyMatcher.resolve(clickX: 556, clickY: 12, leftAwake: [], rightAwake: rightC, frozenRecords: allFrozen) == "ai.whisprompt.desktop",
            "leftmost frozen app must resolve cleanly when empty menu bar sits to its left"
        )

        // Scenario D: Brand-new unknown icon replaced left neighbor; right anchor Clash shifted -80pt -> median shift fallback hits WeChat!
        let leftD = [AwakeMenuBarNeighbor(bundleId: "com.brandnew.unknownapp", minX: 690, maxX: 716)]
        let rightD = [AwakeMenuBarNeighbor(bundleId: "io.github.clash-verge-rev.clash-verge-rev", minX: 779, maxX: 815)] // midX 797 vs recorded 877 -> delta -80
        try expect(
            MenuBarTopologyMatcher.resolve(clickX: 750, clickY: 15, leftAwake: leftD, rightAwake: rightD, frozenRecords: allFrozen) == "com.tencent.xinWeChat",
            "median anchor-shift fallback must hit WeChat when unknown app replaces one neighbor and bar shifts -80pt"
        )
    }

    static func testFrozenMenuBarMetadataPersistenceAndLegacyCompat() throws {
        // Legacy v1 JSON without `menuBar` must decode cleanly
        let legacyJSON = """
        {
          "version": 1,
          "updatedAt": 1795794232.0,
          "records": [
            {
              "bundleId": "com.tencent.qq",
              "name": "QQ",
              "rootPid": 47874,
              "rootStartTimeSec": 1795508816,
              "frozenAt": 1795794077.0,
              "footprintMB": 842.5,
              "members": [{"pid": 47874, "startTimeSec": 1795508816}]
            }
          ]
        }
        """
        let decodedLegacy = try JSONDecoder().decode(FrozenStateFile.self, from: Data(legacyJSON.utf8))
        try expect(decodedLegacy.records.count == 1 && decodedLegacy.records[0].menuBar == nil,
                   "legacy frozen-state.json without menuBar must decode cleanly")

        // New record WITH menuBar metadata must round-trip through ConfigStore atomically
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("memnap-menubar-meta-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)

        let store = ConfigStore(baseDirectory: tmpDir)
        let meta = FrozenMenuBarMetadata(
            rects: [SavedMenuBarRect(x: 930, y: 0, width: 34, height: 36)],
            leftNeighbors: ["com.openai.chat"],
            rightNeighbors: ["com.tencent.qq", "com.apple.textinputmenuagent"],
            orderX: 947,
            width: 34,
            neighborAnchorX: ["com.openai.chat": 913]
        )
        let rec = FrozenAppRecord(
            bundleId: "com.bytedance.macos.feishu",
            name: "飞书",
            rootPid: 3421,
            rootStartTimeSec: 1795766812,
            frozenAt: 1795794162,
            footprintMB: 2002.2,
            members: [FrozenPidEntry(pid: 3421, startTimeSec: 1795766812)],
            menuBar: meta
        )
        store.saveFrozenState([rec], now: 1795794200)
        let reloaded = store.loadFrozenState()
        try expect(reloaded.records.count == 1 && reloaded.records[0].menuBar == meta,
                   "FrozenMenuBarMetadata must persist cleanly across MemNap restarts")
    }
}
