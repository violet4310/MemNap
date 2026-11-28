import Foundation

public enum AppTheme: String, Codable, CaseIterable, Sendable {
    case radiant = "radiant"
    case serene = "serene"
    case pixel = "pixel"
    case sakura = "sakura"
    case sketch = "sketch"
    case terminal = "terminal"
    case wukong = "wukong"
    case yuzu = "yuzu"
    case tarot = "tarot"

    public var displayName: String {
        switch self {
        case .radiant: return "赛博极光"
        case .serene: return "水墨瓷韵"
        case .pixel: return "像素掌机"
        case .sakura: return "绯樱漫格"
        case .sketch: return "暖纸手账"
        case .terminal: return "极客终端"
        case .wukong: return "齐天大圣"
        case .yuzu: return "柚子温泉"
        case .tarot: return "塔罗星穹"
        }
    }

    public var shortName: String {
        switch self {
        case .radiant: return "赛博"
        case .serene: return "水墨"
        case .pixel: return "像素"
        case .sakura: return "漫格"
        case .sketch: return "手账"
        case .terminal: return "终端"
        case .wukong: return "大圣"
        case .yuzu: return "温泉"
        case .tarot: return "星穹"
        }
    }

    public var iconName: String {
        switch self {
        case .radiant: return "sparkles"
        case .serene: return "leaf"
        case .pixel: return "square.grid.2x2.fill"
        case .sakura: return "camera.macro"
        case .sketch: return "pencil.and.outline"
        case .terminal: return "terminal.fill"
        case .wukong: return "flame.fill"
        case .yuzu: return "sun.max.fill"
        case .tarot: return "moon.stars.fill"
        }
    }

    public var subtitle: String {
        switch self {
        case .radiant: return "深空霓虹玻璃 · 浮空机甲无人机"
        case .serene: return "宣纸青岚国风 · 青瓷茶杯水墨猫"
        case .pixel: return "复古 8-Bit 街机 · 像素小精灵"
        case .sakura: return "日系网点漫格 · 赛璐珞狐巫女"
        case .sketch: return "暖纸方格手账 · 绘本围巾柴犬"
        case .terminal: return "黑底荧光绿 CRT · ASCII 迷你电脑"
        case .wukong: return "玄墨红金水墨 · 三段变身齐天大圣"
        case .yuzu: return "奶油柚子温泉 · 佛系顶橘卡皮巴拉"
        case .tarot: return "午夜皇家星盘 · 占星新月猫头鹰"
        }
    }

    public var defaultPersona: PetPersona {
        switch self {
        case .radiant: return .cyberBot
        case .serene: return .inkCat
        case .pixel: return .pixelBuddy
        case .sakura: return .mangaKitsune
        case .sketch: return .sketchShiba
        case .terminal: return .retroCRT
        case .wukong: return .monkeyKing
        case .yuzu: return .capybara
        case .tarot: return .astralOwl
        }
    }
}

public enum PetPersona: String, Codable, CaseIterable, Sendable {
    case cyberBot = "cyber_bot"
    case inkCat = "ink_cat"
    case pixelBuddy = "pixel_buddy"
    case mangaKitsune = "manga_kitsune"
    case sketchShiba = "sketch_shiba"
    case retroCRT = "retro_crt"
    case monkeyKing = "monkey_king"
    case capybara = "capybara"
    case astralOwl = "astral_owl"

    public var displayName: String {
        switch self {
        case .cyberBot: return "机甲浮空核"
        case .inkCat: return "青瓷水墨猫"
        case .pixelBuddy: return "8-Bit 像素灵"
        case .mangaKitsune: return "绯樱狐巫女"
        case .sketchShiba: return "手账围巾柴"
        case .retroCRT: return "复古终端机"
        case .monkeyKing: return "齐天大圣"
        case .capybara: return "佛系卡皮巴拉"
        case .astralOwl: return "星穹占星枭"
        }
    }

    public var subtitle: String {
        switch self {
        case .cyberBot: return "硬核科幻 · LED 面罩无人机"
        case .inkCat: return "东方国风 · 茶碗朱印小墨猫"
        case .pixelBuddy: return "复古掌机 · 锐利点阵史莱姆"
        case .mangaKitsune: return "日系动漫 · 赛璐珞樱簪狐娘"
        case .sketchShiba: return "温暖绘本 · 格子围巾咖啡柴"
        case .retroCRT: return "极客终端 · 绿屏 ASCII 小电脑"
        case .monkeyKing: return "暗黑水墨 · 隐雾/金环/破魔三形态"
        case .capybara: return "治愈萌宠 · 顶柚子温泉水豚"
        case .astralOwl: return "午夜星穹 · 魔法帽新月猫头鹰"
        }
    }

    public var pairedTheme: AppTheme {
        switch self {
        case .cyberBot: return .radiant
        case .inkCat: return .serene
        case .pixelBuddy: return .pixel
        case .mangaKitsune: return .sakura
        case .sketchShiba: return .sketch
        case .retroCRT: return .terminal
        case .monkeyKing: return .wukong
        case .capybara: return .yuzu
        case .astralOwl: return .tarot
        }
    }

    public static func fromRawOrLegacy(_ raw: String) -> PetPersona? {
        switch raw.lowercased() {
        case "cyber_bot", "mecha", "neko": return .cyberBot
        case "ink_cat", "mochi": return .inkCat
        case "pixel_buddy": return .pixelBuddy
        case "manga_kitsune", "kitsune", "usagi": return .mangaKitsune
        case "sketch_shiba": return .sketchShiba
        case "retro_crt": return .retroCRT
        case "monkey_king", "wukong": return .monkeyKing
        case "capybara", "yuzu": return .capybara
        case "astral_owl", "tarot": return .astralOwl
        default: return nil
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
    public var petPersona: PetPersona = .cyberBot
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
           let parsedPersona = PetPersona.fromRawOrLegacy(rawPersona) {
            self.petPersona = parsedPersona
        } else {
            self.petPersona = self.theme.defaultPersona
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

public struct SavedMenuBarRect: Codable, Sendable, Equatable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var minX: Double { x }
    public var maxX: Double { x + width }
    public var midX: Double { x + width * 0.5 }
}

/// Persisted top menu bar geometry & 1D neighbor topology captured right before freezing an app.
/// Enables shift-invariant click-to-thaw even when system icons (Focus, VPN, Screen Recording, badges)
/// push the entire menu bar sideways by arbitrary distances, and survives across MemNap restarts.
public struct FrozenMenuBarMetadata: Codable, Sendable, Equatable {
    public let rects: [SavedMenuBarRect]
    /// Lowercased bundleIds of nearest menu bar items immediately to the LEFT (closest first).
    public let leftNeighbors: [String]
    /// Lowercased bundleIds of nearest menu bar items immediately to the RIGHT (closest first).
    public let rightNeighbors: [String]
    /// Recorded center X of this app's tray icon (used to order consecutive frozen apps left-to-right).
    public let orderX: Double
    /// Recorded width of this app's tray icon (used to proportionally split multi-app frozen gaps).
    public let width: Double
    /// Recorded center X of neighboring menu bar items keyed by lowercased bundleId (for shift-delta fallback).
    public let neighborAnchorX: [String: Double]

    public init(
        rects: [SavedMenuBarRect],
        leftNeighbors: [String] = [],
        rightNeighbors: [String] = [],
        orderX: Double,
        width: Double,
        neighborAnchorX: [String: Double] = [:]
    ) {
        self.rects = rects
        self.leftNeighbors = leftNeighbors
        self.rightNeighbors = rightNeighbors
        self.orderX = orderX
        self.width = width
        self.neighborAnchorX = neighborAnchorX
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
    public let menuBar: FrozenMenuBarMetadata?

    public init(
        bundleId: String,
        name: String,
        rootPid: Int32,
        rootStartTimeSec: Int64,
        frozenAt: TimeInterval,
        footprintMB: Double,
        members: [FrozenPidEntry],
        menuBar: FrozenMenuBarMetadata? = nil
    ) {
        self.bundleId = bundleId
        self.name = name
        self.rootPid = rootPid
        self.rootStartTimeSec = rootStartTimeSec
        self.frozenAt = frozenAt
        self.footprintMB = footprintMB
        self.members = members
        self.menuBar = menuBar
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
