import Foundation

public enum AppTheme: String, Codable, CaseIterable, Sendable {
    case radiant = "radiant"
    case serene = "serene"

    public var displayName: String {
        switch self {
        case .radiant: return "绚烂"
        case .serene: return "宁静"
        }
    }

    public var subtitle: String {
        switch self {
        case .radiant: return "极光科技 · 深邃霓虹"
        case .serene: return "淡雅宁静 · 晨雾瓷韵"
        }
    }
}

public enum PetPersona: String, Codable, CaseIterable, Sendable {
    case neko = "neko"
    case kitsune = "kitsune"
    case usagi = "usagi"
    case mecha = "mecha"
    case mochi = "mochi"

    public var displayName: String {
        switch self {
        case .neko: return "星野猫娘"
        case .kitsune: return "绯樱狐巫女"
        case .usagi: return "月见垂耳兔"
        case .mecha: return "极光机娘"
        case .mochi: return "经典团子"
        }
    }

    public var subtitle: String {
        switch self {
        case .neko: return "赛博水手结 · 元气猫耳"
        case .kitsune: return "和风狐耳 · 绯红樱花簪"
        case .usagi: return "软萌垂耳 · 弯月星夜披肩"
        case .mecha: return "霓虹耳翼 · 赛博晶体瞳"
        case .mochi: return "经典极光 / 宣纸小团子"
        }
    }
}

public enum PolicyTier: String, Codable, CaseIterable, Sendable {
    case keepAlive = "keep_alive"
    case freeze = "freeze"
    case autoQuit = "auto_quit"
    case observe = "observe"

    public var displayName: String {
        switch self {
        case .keepAlive: return "永活"
        case .freeze: return "冻结"
        case .autoQuit: return "自动退"
        case .observe: return "观望"
        }
    }

    public var englishName: String {
        switch self {
        case .keepAlive: return "Keep Alive"
        case .freeze: return "Freeze"
        case .autoQuit: return "Auto Quit"
        case .observe: return "Observe"
        }
    }
}

public enum MemoryPressureLevel: String, Codable, Sendable {
    case normal
    case warning
    case critical

    public var displayName: String {
        switch self {
        case .normal: return "正常"
        case .warning: return "偏紧"
        case .critical: return "吃紧"
        }
    }
}

public struct ProcessMember: Codable, Sendable, Equatable {
    public let pid: Int32
    public let ppid: Int32
    public let startTimeSec: Int64
    public let name: String
    public let footprintMB: Double
    public let cpuPercent: Double
    public let diskIOBytes: UInt64
    public let isStopped: Bool

    public init(
        pid: Int32,
        ppid: Int32,
        startTimeSec: Int64,
        name: String,
        footprintMB: Double,
        cpuPercent: Double,
        diskIOBytes: UInt64 = 0,
        isStopped: Bool = false
    ) {
        self.pid = pid
        self.ppid = ppid
        self.startTimeSec = startTimeSec
        self.name = name
        self.footprintMB = footprintMB
        self.cpuPercent = cpuPercent
        self.diskIOBytes = diskIOBytes
        self.isStopped = isStopped
    }
}

public struct AppSnapshot: Sendable, Equatable {
    public let bundleId: String
    public let name: String
    public let rootPid: Int32
    public let rootStartTimeSec: Int64
    public let bundlePath: String
    public let isFrontmost: Bool
    public let isPlayingAudio: Bool
    public let isProtectedSystemApp: Bool
    public let members: [ProcessMember]

    public var totalFootprintMB: Double {
        members.reduce(0) { $0 + $1.footprintMB }
    }

    public var totalCpuPercent: Double {
        members.reduce(0) { $0 + $1.cpuPercent }
    }

    public var maxMemberCpuPercent: Double {
        members.map(\.cpuPercent).max() ?? 0
    }

    public var totalDiskIOBytes: UInt64 {
        members.reduce(0) { $0 &+ $1.diskIOBytes }
    }

    public var isFrozen: Bool {
        members.first(where: { $0.pid == rootPid })?.isStopped ?? false
    }

    public init(
        bundleId: String,
        name: String,
        rootPid: Int32,
        rootStartTimeSec: Int64,
        bundlePath: String = "",
        isFrontmost: Bool = false,
        isPlayingAudio: Bool = false,
        isProtectedSystemApp: Bool = false,
        members: [ProcessMember]
    ) {
        self.bundleId = bundleId
        self.name = name
        self.rootPid = rootPid
        self.rootStartTimeSec = rootStartTimeSec
        self.bundlePath = bundlePath
        self.isFrontmost = isFrontmost
        self.isPlayingAudio = isPlayingAudio
        self.isProtectedSystemApp = isProtectedSystemApp
        self.members = members
    }
}

public struct BatterySnapshot: Codable, Sendable, Equatable {
    public let present: Bool
    public let percent: Int
    public let onACPower: Bool

    public init(present: Bool, percent: Int, onACPower: Bool) {
        self.present = present
        self.percent = percent
        self.onACPower = onACPower
    }
}

public struct SystemSnapshot: Codable, Sendable, Equatable {
    public let totalRAMGB: Double
    public let usedRAMGB: Double
    public let compressedRAMGB: Double
    public let swapUsedGB: Double
    public let swapTotalGB: Double
    public let pressure: MemoryPressureLevel
    public let sleepDisabled: Bool
    public let battery: BatterySnapshot

    public init(
        totalRAMGB: Double,
        usedRAMGB: Double,
        compressedRAMGB: Double,
        swapUsedGB: Double,
        swapTotalGB: Double,
        pressure: MemoryPressureLevel,
        sleepDisabled: Bool = false,
        battery: BatterySnapshot = BatterySnapshot(present: false, percent: 100, onACPower: true)
    ) {
        self.totalRAMGB = totalRAMGB
        self.usedRAMGB = usedRAMGB
        self.compressedRAMGB = compressedRAMGB
        self.swapUsedGB = swapUsedGB
        self.swapTotalGB = swapTotalGB
        self.pressure = pressure
        self.sleepDisabled = sleepDisabled
        self.battery = battery
    }
}

public struct MemNapConfig: Codable, Sendable, Equatable {
    public var version: Int = 3
    public var theme: AppTheme = .radiant
    public var enabled: Bool = true
    public var pollIntervalSeconds: Double = 5.0
    public var freezeAfterSeconds: Double = 300.0
    public var autoQuitAfterSeconds: Double = 1800.0
    public var busyCpuPercent: Double = 4.0
    public var busyMemberCpuPercent: Double = 2.5
    /// Write-only disk I/O threshold per poll tick (64 KB). Excludes Swap page-in reads (`bytesread`).
    public var busyDiskIOBytesPerTick: UInt64 = 65_536 // 64 KB
    public var quietSamplesRequired: Int = 2
    public var pressureAccelerate: Bool = true
    /// Adaptive Swap threshold as a ratio of total physical RAM (default 0.75: 8G->6G, 16G->12G, 24G->18G, 32G->24G, clamped [2G, 32G]).
    public var pressureSwapRatio: Double = 0.75
    public var runawayCpuPercent: Double = 85.0
    public var runawayCpuSeconds: Double = 180.0
    /// Adaptive single-app bloat threshold as a ratio of total physical RAM (default 0.35: 8G->2.8G, 16G->5.6G, 32G->11.2G, clamped [1.5G, 24G]).
    public var memoryBloatRamRatio: Double = 0.35
    public var bloatAlertCooldownSeconds: Double = 7200.0
    public var allowOptionalAutoRestartOnBloat: Bool = false
    public var clamshellMinBatteryPercent: Int = 20
    public var clamshellRequireACPower: Bool = false
    public var showDesktopPet: Bool = true
    public var petPersona: PetPersona = .neko
    public var petPositionX: Double? = nil
    public var petPositionY: Double? = nil
    /// Default policy for any app not explicitly configured in `appPolicies`.
    public var defaultPolicy: PolicyTier = .observe
    /// Map of lowercased bundleId -> PolicyTier
    public var appPolicies: [String: PolicyTier] = [:]

    private enum CodingKeys: String, CodingKey {
        case version, theme, enabled, pollIntervalSeconds, freezeAfterSeconds, autoQuitAfterSeconds
        case busyCpuPercent, busyMemberCpuPercent, busyDiskIOBytesPerTick, quietSamplesRequired
        case pressureAccelerate, pressureSwapRatio, runawayCpuPercent, runawayCpuSeconds
        case memoryBloatRamRatio, bloatAlertCooldownSeconds, allowOptionalAutoRestartOnBloat
        case clamshellMinBatteryPercent, clamshellRequireACPower, showDesktopPet, petPersona, petPositionX, petPositionY
        case defaultPolicy, appPolicies
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case pressureSwapThresholdGB
        case memoryBloatMB
    }

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
        let d = MemNapConfig()
        let hostRAMGB = max(4.0, Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0)

        let decodedVersion = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        self.version = max(decodedVersion, d.version)
        if let rawTheme = try c.decodeIfPresent(String.self, forKey: .theme),
           let parsedTheme = AppTheme(rawValue: rawTheme.lowercased()) {
            self.theme = parsedTheme
        } else {
            self.theme = d.theme
        }
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? d.enabled
        self.pollIntervalSeconds = try c.decodeIfPresent(Double.self, forKey: .pollIntervalSeconds) ?? d.pollIntervalSeconds
        self.freezeAfterSeconds = try c.decodeIfPresent(Double.self, forKey: .freezeAfterSeconds) ?? d.freezeAfterSeconds
        self.autoQuitAfterSeconds = try c.decodeIfPresent(Double.self, forKey: .autoQuitAfterSeconds) ?? d.autoQuitAfterSeconds
        self.busyCpuPercent = try c.decodeIfPresent(Double.self, forKey: .busyCpuPercent) ?? d.busyCpuPercent
        self.busyMemberCpuPercent = try c.decodeIfPresent(Double.self, forKey: .busyMemberCpuPercent) ?? d.busyMemberCpuPercent
        if let decodedDisk = try c.decodeIfPresent(UInt64.self, forKey: .busyDiskIOBytesPerTick) {
            // Migrate untouched legacy v1/v2 256 KB read+write default cleanly to 64 KB write-only default (never overrides v3+)
            self.busyDiskIOBytesPerTick = (decodedVersion < 3 && decodedDisk == 262_144) ? d.busyDiskIOBytesPerTick : decodedDisk
        } else {
            self.busyDiskIOBytesPerTick = d.busyDiskIOBytesPerTick
        }
        self.quietSamplesRequired = try c.decodeIfPresent(Int.self, forKey: .quietSamplesRequired) ?? d.quietSamplesRequired
        self.pressureAccelerate = try c.decodeIfPresent(Bool.self, forKey: .pressureAccelerate) ?? d.pressureAccelerate

        if let ratio = try c.decodeIfPresent(Double.self, forKey: .pressureSwapRatio) {
            self.pressureSwapRatio = min(max(0.10, ratio), 1.20)
        } else if let legacyGB = try legacy.decodeIfPresent(Double.self, forKey: .pressureSwapThresholdGB) {
            // Untouched v1 default (6.0 GB) adopts the new cross-Mac default ratio cleanly
            if abs(legacyGB - 6.0) < 0.01 {
                self.pressureSwapRatio = d.pressureSwapRatio
            } else {
                self.pressureSwapRatio = min(max(0.10, legacyGB / hostRAMGB), 1.20)
            }
        } else {
            self.pressureSwapRatio = d.pressureSwapRatio
        }

        self.runawayCpuPercent = try c.decodeIfPresent(Double.self, forKey: .runawayCpuPercent) ?? d.runawayCpuPercent
        self.runawayCpuSeconds = try c.decodeIfPresent(Double.self, forKey: .runawayCpuSeconds) ?? d.runawayCpuSeconds

        if let ratio = try c.decodeIfPresent(Double.self, forKey: .memoryBloatRamRatio) {
            self.memoryBloatRamRatio = min(max(0.10, ratio), 0.70)
        } else if let legacyMB = try legacy.decodeIfPresent(Double.self, forKey: .memoryBloatMB) {
            // Untouched v1 default (2800 MB) adopts the new cross-Mac default ratio cleanly
            if abs(legacyMB - 2800.0) < 1.0 {
                self.memoryBloatRamRatio = d.memoryBloatRamRatio
            } else {
                self.memoryBloatRamRatio = min(max(0.10, legacyMB / (hostRAMGB * 1024.0)), 0.70)
            }
        } else {
            self.memoryBloatRamRatio = d.memoryBloatRamRatio
        }

        self.bloatAlertCooldownSeconds = try c.decodeIfPresent(Double.self, forKey: .bloatAlertCooldownSeconds) ?? d.bloatAlertCooldownSeconds
        self.allowOptionalAutoRestartOnBloat = try c.decodeIfPresent(Bool.self, forKey: .allowOptionalAutoRestartOnBloat) ?? d.allowOptionalAutoRestartOnBloat
        self.clamshellMinBatteryPercent = try c.decodeIfPresent(Int.self, forKey: .clamshellMinBatteryPercent) ?? d.clamshellMinBatteryPercent
        self.clamshellRequireACPower = try c.decodeIfPresent(Bool.self, forKey: .clamshellRequireACPower) ?? d.clamshellRequireACPower
        self.showDesktopPet = try c.decodeIfPresent(Bool.self, forKey: .showDesktopPet) ?? d.showDesktopPet
        if let rawPersona = try c.decodeIfPresent(String.self, forKey: .petPersona),
           let parsedPersona = PetPersona(rawValue: rawPersona.lowercased()) {
            self.petPersona = parsedPersona
        } else {
            self.petPersona = d.petPersona
        }
        self.petPositionX = try c.decodeIfPresent(Double.self, forKey: .petPositionX)
        self.petPositionY = try c.decodeIfPresent(Double.self, forKey: .petPositionY)

        if let rawDefault = try c.decodeIfPresent(String.self, forKey: .defaultPolicy),
           let parsedDefault = PolicyTier(rawValue: rawDefault.lowercased()) {
            self.defaultPolicy = parsedDefault
        } else {
            self.defaultPolicy = d.defaultPolicy
        }

        if let rawPolicies = try c.decodeIfPresent([String: String].self, forKey: .appPolicies) {
            var normalized: [String: PolicyTier] = [:]
            for (k, v) in rawPolicies {
                if let tier = PolicyTier(rawValue: v.lowercased()), tier != self.defaultPolicy {
                    normalized[k.lowercased()] = tier
                }
            }
            self.appPolicies = normalized
        } else {
            self.appPolicies = d.appPolicies
        }
    }

    public static let swapCapGB: Double = 32.0
    public static let bloatCapMB: Double = 24_576.0 // 24 GB

    /// Adaptive Swap acceleration threshold in GB for a Mac with `totalRAMGB` physical memory.
    /// Scales linearly with RAM and clamps to [2.0 GB, 32.0 GB].
    public func effectiveSwapThresholdGB(totalRAMGB: Double) -> Double {
        let safeRAM = max(4.0, totalRAMGB)
        let raw = safeRAM * min(max(0.10, pressureSwapRatio), 1.20)
        return min(max(2.0, raw), Self.swapCapGB)
    }

    public func isSwapThresholdCapped(totalRAMGB: Double) -> Bool {
        max(4.0, totalRAMGB) * min(max(0.10, pressureSwapRatio), 1.20) > Self.swapCapGB + 0.01
    }

    /// Adaptive single-app memory bloat alert threshold in MB for a Mac with `totalRAMGB` physical memory.
    /// Scales linearly with RAM and clamps to [1536 MB (1.5 GB), 24576 MB (24 GB)].
    public func effectiveMemoryBloatMB(totalRAMGB: Double) -> Double {
        let safeRAM = max(4.0, totalRAMGB)
        let raw = safeRAM * 1024.0 * min(max(0.10, memoryBloatRamRatio), 0.70)
        return min(max(1536.0, raw), Self.bloatCapMB)
    }

    public func isMemoryBloatCapped(totalRAMGB: Double) -> Bool {
        max(4.0, totalRAMGB) * 1024.0 * min(max(0.10, memoryBloatRamRatio), 0.70) > Self.bloatCapMB + 1.0
    }

    public func policy(for bundleId: String) -> PolicyTier {
        appPolicies[bundleId.lowercased()] ?? defaultPolicy
    }

    public func hasCustomPolicy(for bundleId: String) -> Bool {
        appPolicies[bundleId.lowercased()] != nil
    }

    public mutating func setPolicy(_ tier: PolicyTier, for bundleId: String) {
        let key = bundleId.lowercased()
        if tier == defaultPolicy {
            appPolicies.removeValue(forKey: key)
        } else {
            appPolicies[key] = tier
        }
    }

    /// Suggested preset for 8GB/16GB AI power users (opt-in via one button in UI).
    public static let aiPowerUserRecommendations: [String: PolicyTier] = [
        // Keep Alive: IM, proxy, local assistant
        "com.electron.lark": .keepAlive,
        "com.bytedance.macos.feishu": .keepAlive,
        "com.tencent.xinwechat": .keepAlive,
        "com.tencent.qq": .keepAlive,
        "io.github.clash-verge-rev.clash-verge-rev": .keepAlive,
        "one.cyto.sagevox.desktop-robot": .keepAlive,
        // Freeze (Nap in background, instant thaw on switch back)
        "com.anthropic.claudefordesktop": .freeze,
        "com.openai.chat": .freeze,
        "com.google.geminimacos": .freeze,
        "com.google.gemini": .freeze,
        "com.google.antigravity": .freeze,
        "com.todesktop.230313mzl4w4u92": .freeze, // Cursor
        "com.microsoft.vscode": .freeze,
        "notion.id": .freeze,
        // Auto Quit when idle
        "com.kingsoft.wpsoffice.mac": .autoQuit,
        "com.apple.calculator": .autoQuit,
        "com.apple.preview": .autoQuit,
        "com.apple.systempreferences": .autoQuit,
    ]
}

public struct FrozenPidEntry: Codable, Sendable, Equatable {
    public let pid: Int32
    public let startTimeSec: Int64

    public init(pid: Int32, startTimeSec: Int64) {
        self.pid = pid
        self.startTimeSec = startTimeSec
    }
}

public struct FrozenAppRecord: Codable, Sendable, Equatable {
    public let bundleId: String
    public let name: String
    public let rootPid: Int32
    public let rootStartTimeSec: Int64
    public let frozenAt: TimeInterval
    public let footprintMB: Double
    public let members: [FrozenPidEntry]

    public init(
        bundleId: String,
        name: String,
        rootPid: Int32,
        rootStartTimeSec: Int64,
        frozenAt: TimeInterval,
        footprintMB: Double,
        members: [FrozenPidEntry]
    ) {
        self.bundleId = bundleId
        self.name = name
        self.rootPid = rootPid
        self.rootStartTimeSec = rootStartTimeSec
        self.frozenAt = frozenAt
        self.footprintMB = footprintMB
        self.members = members
    }
}

public struct FrozenStateFile: Codable, Sendable, Equatable {
    public var version: Int = 1
    public var updatedAt: TimeInterval
    public var records: [FrozenAppRecord]

    public init(updatedAt: TimeInterval, records: [FrozenAppRecord]) {
        self.updatedAt = updatedAt
        self.records = records
    }
}

public enum PolicyAction: Sendable, Equatable {
    case freeze(bundleId: String, name: String, reason: String)
    case autoQuit(bundleId: String, name: String, idleSeconds: Double)
    case alertRunawayCPU(bundleId: String, name: String, culpritPid: Int32, culpritName: String, cpuPercent: Double)
    case alertMemoryBloat(bundleId: String, name: String, footprintMB: Double, suggestRestart: Bool)
}
