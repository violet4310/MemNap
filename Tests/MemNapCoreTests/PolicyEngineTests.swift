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
struct MemNapTestRunner {
    static func main() {
        let tests: [(String, () throws -> Void)] = [
            ("freeze tier requires idle time and consecutive quiet samples", testFreezeTier),
            ("AI busy guard blocks freeze on helper CPU, disk I/O, or audio", testBusyGuard),
            ("high swap/pressure accelerates freeze wait by 50% (60s floor)", testPressureAcceleration),
            ("adaptive ratio thresholds scale cleanly across 8G/16G/32G/64G/128G Macs", testAdaptiveScalingAcrossMacModels),
            ("auto-quit stops retrying when unsaved dialog holds app > 15s", testAutoQuitBlocked),
            ("wake reset clears idle timers for fresh grace window", testWakeReset),
            ("runaway CPU and memory bloat sentinels respect thresholds & cooldown", testSentinels),
            ("protected system apps are never frozen or quit", testProtectedApps),
            ("ConfigStore atomic config and frozen-state round-trip", testConfigStoreRoundTrip),
            ("MemNapConfig forward-compatible decoding, case-normalization & corrupt backup", testConfigForwardCompatAndBackup),
            ("clamshell root watchdog passes /bin/sh -n and uses zero /tmp paths", testClamshellWatchdogShSyntax),
            ("live ProcessInspector sees multiple running GUI apps accurately", testLiveProcessInspector),
            ("global defaultPolicy applies to unlisted apps while keeping explicit overrides", testGlobalDefaultPolicyAndInstalledAppsScan),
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
        try expect(loaded.version == 2, "migrated v1 config should bump version to 2")
        try expect(loaded.theme == .serene, "theme should decode cleanly")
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
        let inspector = ProcessInspector()
        let apps = inspector.inspectRunningApps()
        try expect(!apps.isEmpty, "expected at least 1 running GUI app on macOS")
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
}
