import AppKit
import ApplicationServices
import Foundation
import MemNapCore
import ServiceManagement
import UserNotifications

public struct SentinelAlert: Identifiable, Equatable, Sendable {
    public enum Kind: String, Sendable {
        case runawayCPU
        case memoryBloat
    }

    public let id: UUID
    public let kind: Kind
    public let bundleId: String
    public let appName: String
    public let title: String
    public let detail: String
    public let suggestRestart: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: Kind,
        bundleId: String,
        appName: String,
        title: String,
        detail: String,
        suggestRestart: Bool,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.bundleId = bundleId
        self.appName = appName
        self.title = title
        self.detail = detail
        self.suggestRestart = suggestRestart
        self.createdAt = createdAt
    }
}

public struct PetPopupEvent: Identifiable, Equatable, Sendable {
    public enum Kind: String, Sendable {
        case alert
        case freeze
        case clamshell
        case info
    }

    public let id: UUID
    public let kind: Kind
    public let title: String
    public let detail: String?
    public let alert: SentinelAlert?
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: Kind,
        title: String,
        detail: String? = nil,
        alert: SentinelAlert? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.alert = alert
        self.createdAt = createdAt
    }
}

@MainActor
public final class AppController: ObservableObject {
    public static let shared = AppController()

    @Published public var system: SystemSnapshot = SystemSnapshot(
        totalRAMGB: Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0,
        usedRAMGB: 0,
        compressedRAMGB: 0,
        swapUsedGB: 0,
        swapTotalGB: 0,
        pressure: .normal
    )
    @Published public var apps: [AppSnapshot] = []
    @Published public var installedApps: [InstalledAppInfo] = []
    @Published public var frozenRecords: [FrozenAppRecord] = [] {
        didSet { PetWindowController.shared.syncRenderState(from: self) }
    }
    @Published public var clamshellStatus: ClamshellStatus = ClamshellStatus(
        active: false,
        expiresAt: nil,
        minBatteryPercent: 20,
        requireACPower: false,
        residualSleepDisabledDetected: false
    ) {
        didSet { PetWindowController.shared.syncRenderState(from: self) }
    }
    @Published public var openLidKeepAwake: Bool = false
    @Published public var config: MemNapConfig
    @Published public var alerts: [SentinelAlert] = [] {
        didSet { PetWindowController.shared.syncRenderState(from: self) }
    }
    @Published public var latestPetPopup: PetPopupEvent?
    @Published public var selectedSettingsTab: SettingsTab = .general
    @Published public var lastStatusMessage: String?
    @Published public var launchAtLogin: Bool = false
    @Published public var clamshellBusy: Bool = false
    @Published public var accessibilityTrusted: Bool = AXIsProcessTrusted()
    @Published public var dismissedAccessibilityBanner: Bool = false
    @Published public var screenAsleep: Bool = false
    private var notifiedResidualSleep = false

    private let store: ConfigStore
    private let metrics = SystemMetricsCollector()
    private let inspector = ProcessInspector()
    private let policyEngine = PolicyEngine()
    private let freezeController: FreezeController
    private let clamshellController = ClamshellController()
    private let clickToThawMonitor = ClickToThawMonitor()
    private let samplerQueue = DispatchQueue(label: "dev.memnap.sampler", qos: .utility)

    private var timer: Timer?
    private var isSampling = false
    private var workspaceObservers: [NSObjectProtocol] = []
    private var frontmostObservation: NSKeyValueObservation?
    private let notificationsSupported: Bool

    private init() {
        let store = ConfigStore()
        self.store = store
        self.config = store.loadConfig()
        self.freezeController = FreezeController(store: store)
        self.notificationsSupported = Bundle.main.bundleURL.pathExtension == "app"
            && Bundle.main.bundleIdentifier != nil

        // Crash safety: thaw any orphaned frozen processes left by an unexpected crash or kill -9
        let recovered = freezeController.recoverOrphanedFrozenFromDisk()
        if recovered > 0 {
            self.lastStatusMessage = "安全恢复：启动时已自动解冻 \(recovered) 个残留冻结进程"
        }

        if notificationsSupported {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            self.launchAtLogin = SMAppService.mainApp.status == .enabled
        }

        registerWorkspaceObservers()
        startPolling()
        pollNow()
    }

    public func startClickToThawIfReady() {
        clickToThawMonitor.start(controller: self)
    }

    public func cleanupBeforeExit() {
        timer?.invalidate()
        timer = nil
        clickToThawMonitor.stop()
        frontmostObservation?.invalidate()
        frontmostObservation = nil
        _ = freezeController.thawAll()
        clamshellController.disableAll()
    }

    public func setTheme(_ theme: AppTheme, syncPairedPersona: Bool = true) {
        let personaChanged = syncPairedPersona && config.petPersona != theme.defaultPersona
        guard config.theme != theme || personaChanged else { return }
        config.theme = theme
        if syncPairedPersona {
            config.petPersona = theme.defaultPersona
        }
        saveConfig()
        PetWindowController.shared.syncRenderState(from: self)
        pushPetPopup(
            kind: .info,
            title: "已切换风格 → \(theme.displayName)",
            detail: "前端与桌宠已联动：\(config.petPersona.displayName)"
        )
    }

    public func setPetPersona(_ persona: PetPersona, syncTheme: Bool = false) {
        let themeChanged = syncTheme && config.theme != persona.pairedTheme
        guard config.petPersona != persona || themeChanged else { return }
        config.petPersona = persona
        if syncTheme {
            config.theme = persona.pairedTheme
        }
        saveConfig()
        PetWindowController.shared.syncRenderState(from: self)
        pushPetPopup(kind: .info, title: "已切换桌宠形象 → \(persona.displayName)", detail: persona.subtitle)
    }

    public func refreshAccessibilityStatus() {
        let trusted = AXIsProcessTrusted()
        if accessibilityTrusted != trusted {
            accessibilityTrusted = trusted
        }
    }

    public func requestAccessibilityPermission() {
        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        refreshAccessibilityStatus()
    }

    public func setShowDesktopPet(_ show: Bool) {
        if config.showDesktopPet != show {
            config.showDesktopPet = show
            saveConfig()
        }
        PetWindowController.shared.syncVisibility(with: self)
    }

    public func savePetPosition(_ origin: CGPoint) {
        config.petPositionX = Double(origin.x)
        config.petPositionY = Double(origin.y)
        saveConfig()
    }

    /// Freezes all currently quiet, non-frontmost apps configured in `.freeze` tier off the main thread
    /// (both AX tray-rect snapshotting and `SIGSTOP` run on `samplerQueue` so UI never stalls).
    public func freezeEligibleNow() {
        let candidates = apps.filter { app in
            !app.isProtectedSystemApp && !app.isFrontmost && !app.isFrozen && !app.isPlayingAudio
                && config.policy(for: app.bundleId) == .freeze
                && app.totalCpuPercent < config.busyCpuPercent
                && app.maxMemberCpuPercent < config.busyMemberCpuPercent
        }
        guard !candidates.isEmpty else {
            lastStatusMessage = "暂无可立即冻结的安静后台应用"
            return
        }
        let freezeRef = self.freezeController
        samplerQueue.async { [weak self] in
            let now = Date().timeIntervalSince1970
            var frozenRects: [(bundleId: String, rects: [CGRect])] = []
            for app in candidates {
                let rects = ClickToThawMonitor.captureMenuBarItemRects(for: app)
                if freezeRef.freeze(app: app, now: now) {
                    frozenRects.append((app.bundleId, rects))
                }
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                for item in frozenRects {
                    self.clickToThawMonitor.storeMenuBarItemRects(item.rects, for: item.bundleId)
                }
                self.frozenRecords = self.freezeController.currentRecords()
                PetWindowController.shared.syncRenderState(from: self)
                let count = frozenRects.count
                self.lastStatusMessage = count > 0 ? "已立即冻结 \(count) 个闲置应用" : "暂无可立即冻结的安静后台应用"
                if count > 0 { self.pollNow() }
            }
        }
    }

    public func openUserGuide() {
        var candidates: [URL] = []
        if let bundled = Bundle.main.url(forResource: "GUIDE", withExtension: "md") {
            candidates.append(bundled)
        }
        let fm = FileManager.default
        let bundleDir = Bundle.main.bundleURL.deletingLastPathComponent()
        candidates.append(contentsOf: [
            bundleDir.deletingLastPathComponent().appendingPathComponent("docs/GUIDE.md"),
            bundleDir.appendingPathComponent("GUIDE.md"),
            bundleDir.deletingLastPathComponent().appendingPathComponent("README.md"),
            URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("docs/GUIDE.md"),
        ])
        for url in candidates where fm.fileExists(atPath: url.path) {
            if NSWorkspace.shared.open(url) {
                return
            }
            // Fallback for clean macOS installs with no default Markdown handler
            let textEdit = URL(fileURLWithPath: "/System/Applications/TextEdit.app")
            if fm.fileExists(atPath: textEdit.path) {
                NSWorkspace.shared.open([url], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
                return
            }
            NSWorkspace.shared.activateFileViewerSelecting([url])
            return
        }
        lastStatusMessage = "使用说明书位于项目目录的 docs/GUIDE.md 与 README.md"
    }

    public func setPolicy(_ tier: PolicyTier, for bundleId: String) {
        config.setPolicy(tier, for: bundleId)
        saveConfig()
        if tier != .freeze && freezeController.isFrozen(bundleId: bundleId) {
            _ = freezeController.thaw(bundleId: bundleId)
            clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
            frozenRecords = freezeController.currentRecords()
        }
    }

    public func setDefaultPolicy(_ tier: PolicyTier) {
        guard config.defaultPolicy != tier else { return }
        config.defaultPolicy = tier
        // Prune redundant overrides matching the new global default
        config.appPolicies = config.appPolicies.filter { $0.value != tier }
        saveConfig()
        lastStatusMessage = "未单独配置的所有应用，现已默认设为「\(tier.displayName)」"
        pushPetPopup(kind: .info, title: "全局默认策略 → \(tier.displayName)")
    }

    public func clearCustomPolicies() {
        config.appPolicies.removeAll()
        saveConfig()
        lastStatusMessage = "已清空全部单独配置规则（全部回退至全局默认策略）"
    }

    public func refreshInstalledApps() {
        samplerQueue.async { [weak self] in
            let found = ProcessInspector.scanInstalledApps()
            Task { @MainActor [weak self] in
                self?.installedApps = found
            }
        }
    }

    public func pushPetPopup(kind: PetPopupEvent.Kind, title: String, detail: String? = nil, alert: SentinelAlert? = nil) {
        let evt = PetPopupEvent(kind: kind, title: title, detail: detail, alert: alert)
        latestPetPopup = evt
        PetWindowController.shared.showPopup(evt)
    }

    public func applyAIPowerUserPreset() {
        var added = 0
        for (bundleId, tier) in MemNapConfig.aiPowerUserRecommendations {
            if config.appPolicies[bundleId] == nil {
                config.appPolicies[bundleId] = tier
                added += 1
            }
        }
        saveConfig()
        lastStatusMessage = added > 0
            ? "已套用 AI 重度用户预设（新增 \(added) 条规则，可随时在列表中微调）"
            : "AI 预设规则已在当前配置中"
    }

    public func toggleEnabled() {
        config.enabled.toggle()
        saveConfig()
        if !config.enabled {
            let count = freezeController.thawAll()
            clickToThawMonitor.clearAllMenuBarItemRects()
            frozenRecords = freezeController.currentRecords()
            lastStatusMessage = count > 0 ? "已暂停自动管理，并唤醒 \(count) 个已冻结应用" : "已暂停自动管理"
        } else {
            policyEngine.resetIdleTimers(now: Date().timeIntervalSince1970)
            lastStatusMessage = "已恢复自动管理"
        }
    }

    public func freezeNow(app: AppSnapshot) {
        guard !app.isProtectedSystemApp, !app.isFrontmost else { return }
        let freezeRef = self.freezeController
        samplerQueue.async { [weak self] in
            let now = Date().timeIntervalSince1970
            let rects = ClickToThawMonitor.captureMenuBarItemRects(for: app)
            guard freezeRef.freeze(app: app, now: now) else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.clickToThawMonitor.storeMenuBarItemRects(rects, for: app.bundleId)
                self.frozenRecords = self.freezeController.currentRecords()
                PetWindowController.shared.syncRenderState(from: self)
                self.lastStatusMessage = "已冻结 \(app.name)（切回窗口将自动瞬时唤醒）"
                self.pushPetPopup(kind: .freeze, title: "已让 \(app.name) 打盹", detail: "切回窗口瞬时唤醒，不丢上下文")
                self.pollNow()
            }
        }
    }

    public func thawNow(bundleId: String) {
        var thawed = freezeController.thaw(bundleId: bundleId)
        if !thawed, let app = apps.first(where: { $0.bundleId.caseInsensitiveCompare(bundleId) == .orderedSame }), app.isFrozen {
            thawed = freezeController.thawStoppedMembers(of: app)
        }
        if thawed {
            clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
            policyEngine.markActivated(bundleId: bundleId, now: Date().timeIntervalSince1970)
            frozenRecords = freezeController.currentRecords()
            pollNow()
        }
    }

    public func thawAll() {
        let count = freezeController.thawAll()
        clickToThawMonitor.clearAllMenuBarItemRects()
        policyEngine.resetIdleTimers(now: Date().timeIntervalSince1970)
        frozenRecords = freezeController.currentRecords()
        lastStatusMessage = count > 0 ? "已一键唤醒全部 \(count) 个冻结应用" : "当前没有已冻结应用"
        pollNow()
    }

    /// Instant thaw + front activation when user clicks a frozen app's cached top menu bar tray icon.
    public func thawAndActivateIfFrozen(bundleId: String, reopenWindow: Bool = false) {
        guard let rec = freezeController.thawRecord(bundleId: bundleId) else { return }
        clickToThawMonitor.clearMenuBarItemRects(for: rec.bundleId)
        policyEngine.markActivated(bundleId: rec.bundleId, now: Date().timeIntervalSince1970)
        frozenRecords = freezeController.currentRecords()
        activateThawedApp(rootPid: rec.rootPid, reopenWindow: reopenWindow)
    }

    /// Instant thaw + front activation when user clicks directly on a frozen app's visible window or menu bar tray.
    @discardableResult
    public func thawAndActivateIfFrozen(anyPid: Int32, reopenWindow: Bool = false) -> Bool {
        guard let rec = freezeController.thaw(anyPid: anyPid) else { return false }
        clickToThawMonitor.clearMenuBarItemRects(for: rec.bundleId)
        policyEngine.markActivated(bundleId: rec.bundleId, now: Date().timeIntervalSince1970)
        frozenRecords = freezeController.currentRecords()
        activateThawedApp(rootPid: rec.rootPid, reopenWindow: reopenWindow)
        return true
    }

    /// Instant thaw + front activation when user clicks a frozen app's Dock or Spotlight icon (matched via Accessibility).
    @discardableResult
    public func thawAndActivateIfFrozen(matchingTitle title: String?, appURL: URL?, reopenWindow: Bool = false) -> Bool {
        guard let rec = freezeController.thaw(matchingTitle: title, appURL: appURL) else { return false }
        clickToThawMonitor.clearMenuBarItemRects(for: rec.bundleId)
        policyEngine.markActivated(bundleId: rec.bundleId, now: Date().timeIntervalSince1970)
        frozenRecords = freezeController.currentRecords()
        activateThawedApp(rootPid: rec.rootPid, reopenWindow: reopenWindow)
        return true
    }

    private func activateThawedApp(rootPid: Int32, reopenWindow: Bool) {
        guard let app = NSRunningApplication(processIdentifier: rootPid) else { return }
        app.unhide()
        app.activate()
        // For top menu bar tray clicks, macOS dropped the click while SIGSTOP'd — dispatch standard `reopen`
        // 40ms later so apps closed to tray (WeChat / Feishu / QQ) pop their main window open on the 1st click!
        if reopenWindow, let url = app.bundleURL {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                let cfg = NSWorkspace.OpenConfiguration()
                cfg.activates = true
                cfg.createsNewApplicationInstance = false
                NSWorkspace.shared.openApplication(at: url, configuration: cfg) { _, _ in }
            }
        }
    }

    /// Zero-permission fallback when a left-click strictly inside the Dock strip stalls on a SIGSTOP'd app.
    public func thawAllForPendingDockActivation() {
        guard freezeController.hasFrozenRecords() else { return }
        _ = freezeController.thawAll()
        clickToThawMonitor.clearAllMenuBarItemRects()
        policyEngine.resetIdleTimers(now: Date().timeIntervalSince1970)
        frozenRecords = freezeController.currentRecords()
    }

    public func activityStatus(for bundleId: String) -> PolicyEngine.AppActivityStatus? {
        guard config.enabled else { return nil }
        return policyEngine.activityStatus(for: bundleId)
    }

    public func delayApp(bundleId: String, minutes: Int = 30) {
        policyEngine.delayApp(bundleId: bundleId, by: Double(minutes * 60), now: Date().timeIntervalSince1970)
        if freezeController.isFrozen(bundleId: bundleId) {
            _ = freezeController.thaw(bundleId: bundleId)
            clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
            frozenRecords = freezeController.currentRecords()
        }
        lastStatusMessage = "已暂缓该应用 \(minutes) 分钟内不自动处理"
    }

    public func restartApp(bundleId: String) {
        guard let app = apps.first(where: { $0.bundleId.caseInsensitiveCompare(bundleId) == .orderedSame }) else {
            return
        }
        let appName = app.name
        let url = app.bundlePath.isEmpty ? nil : URL(fileURLWithPath: app.bundlePath)
        alerts.removeAll { $0.bundleId.caseInsensitiveCompare(bundleId) == .orderedSame }
        lastStatusMessage = "正在温和重启 \(appName)（等待安全退出后自动重新拉起）…"
        pushPetPopup(kind: .info, title: "正在温和重启 \(appName)…", detail: "大型应用退出需数秒，请稍候")

        freezeController.restartApp(
            bundleId: app.bundleId,
            rootPid: app.rootPid,
            bundleURL: url,
            activateAfterLaunch: true
        ) { [weak self] succeeded in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if succeeded {
                    self.lastStatusMessage = "已重新启动 \(appName)"
                    self.pushPetPopup(kind: .info, title: "\(appName) 已重新启动", detail: "内存已重新释放")
                } else {
                    self.lastStatusMessage = "\(appName) 退出超时或被弹窗拦截，未能自动拉起"
                    self.pushPetPopup(kind: .info, title: "\(appName) 未能自动重启", detail: "如有未保存弹窗请确认后再手动打开")
                }
                self.pollNow()
            }
        }
    }

    public func dismissAlert(_ id: UUID) {
        alerts.removeAll { $0.id == id }
    }

    public func setOpenLidKeepAwake(_ enabled: Bool) {
        clamshellController.setOpenLidKeepAwake(enabled)
        openLidKeepAwake = clamshellController.openLidKeepAwake
    }

    public func enableClosedLid(hours: Int) {
        guard !clamshellBusy else { return }
        clamshellBusy = true
        let durationSeconds = max(0, hours * 3600)
        let minBatt = config.clamshellMinBatteryPercent
        let reqAC = config.clamshellRequireACPower
        clamshellController.enableClosedLid(
            durationSeconds: durationSeconds,
            minBatteryPercent: minBatt,
            requireACPower: reqAC
        ) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.clamshellBusy = false
                switch result {
                case .success:
                    let label = hours > 0 ? "\(hours) 小时" : "手动关闭前"
                    self.lastStatusMessage = "合盖运行已开启（\(label) · 低电 ≤\(minBatt)% 自动恢复休眠）"
                    self.pushPetPopup(kind: .clamshell, title: "安全合盖护航已开启（\(label)）", detail: "低电 ≤\(minBatt)% 或退出自动免密恢复")
                    self.pollNow()
                case .failure(let err):
                    self.lastStatusMessage = "未能开启合盖运行：\(err.localizedDescription)"
                    self.pollNow()
                }
            }
        }
    }

    public func disableClosedLid() {
        clamshellController.disableClosedLid()
        lastStatusMessage = "已关闭合盖运行，系统正在免密恢复正常休眠…"
        pushPetPopup(kind: .clamshell, title: "合盖运行已关闭", detail: "系统正在免密恢复正常休眠")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.pollNow()
        }
    }

    public func restoreResidualSleep() {
        guard !clamshellBusy else { return }
        clamshellBusy = true
        clamshellController.restoreResidualSleep { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.clamshellBusy = false
                switch result {
                case .success:
                    self.lastStatusMessage = "已恢复系统正常合盖休眠（SleepDisabled = 0）"
                    self.pollNow()
                case .failure(let err):
                    self.lastStatusMessage = "恢复失败：\(err.localizedDescription)"
                }
            }
        }
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        guard notificationsSupported else {
            lastStatusMessage = "开机自启仅在打包后的 MemNap.app 中生效"
            return
        }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            lastStatusMessage = "设置开机自启失败：\(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    public func saveConfig() {
        do {
            try store.saveConfig(config)
        } catch {
            lastStatusMessage = "保存配置失败：\(error.localizedDescription)"
        }
        restartPollingIfNeeded()
    }

    public func openConfigInFinder() {
        if !FileManager.default.fileExists(atPath: store.configURL.path) {
            try? store.saveConfig(config)
        }
        NSWorkspace.shared.activateFileViewerSelecting([store.configURL])
    }

    public func pollNow() {
        guard !isSampling else { return }
        isSampling = true
        let metricsRef = self.metrics
        let inspectorRef = self.inspector
        let clamshellRef = self.clamshellController
        let freezeRef = self.freezeController

        samplerQueue.async { [weak self] in
            let now = Date().timeIntervalSince1970
            freezeRef.loadRecordsFromDisk()
            let sys = metricsRef.collect()
            let apps = inspectorRef.inspectRunningApps(now: now)
            let cs = clamshellRef.status(currentSleepDisabled: sys.sleepDisabled)

            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSampling = false
                self.applySample(system: sys, apps: apps, clamshell: cs, now: now)
            }
        }
    }

    // MARK: - Private

    private func startPolling() {
        timer?.invalidate()
        // While display is asleep (e.g. closed-lid mode), slow polling from 5s to 15s to save energy
        // while keeping battery/clamshell safety and background freeze fully operational.
        let base = max(2.0, config.pollIntervalSeconds)
        let interval = screenAsleep ? max(15.0, base * 3.0) : base
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollNow()
            }
        }
        if let timer {
            timer.tolerance = interval * 0.2
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func restartPollingIfNeeded() {
        startPolling()
    }

    private func applySample(system: SystemSnapshot, apps: [AppSnapshot], clamshell: ClamshellStatus, now: TimeInterval) {
        self.system = system
        self.apps = apps
        self.clamshellStatus = clamshell
        self.openLidKeepAwake = clamshellController.openLidKeepAwake
        self.frozenRecords = freezeController.currentRecords()
        self.refreshAccessibilityStatus()

        if clamshell.residualSleepDisabledDetected && !notifiedResidualSleep {
            notifiedResidualSleep = true
            pushPetPopup(kind: .alert, title: "检测到合盖休眠残留禁用", detail: "点桌宠或菜单栏即可一键恢复正常休眠")
        } else if !clamshell.residualSleepDisabledDetected {
            notifiedResidualSleep = false
        }

        let actions = policyEngine.evaluate(apps: apps, system: system, config: config, now: now)
        for action in actions {
            handlePolicyAction(action, apps: apps, now: now)
        }
        self.frozenRecords = freezeController.currentRecords()
        PetWindowController.shared.syncRenderState(from: self)
    }

    private func handlePolicyAction(_ action: PolicyAction, apps: [AppSnapshot], now: TimeInterval) {
        switch action {
        case let .freeze(bundleId, name, _):
            if let app = apps.first(where: { $0.bundleId.caseInsensitiveCompare(bundleId) == .orderedSame }) {
                let freezeRef = self.freezeController
                samplerQueue.async { [weak self] in
                    let rects = ClickToThawMonitor.captureMenuBarItemRects(for: app)
                    let frozen = freezeRef.freeze(app: app, now: now)
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if !frozen {
                            // Back off 2 minutes on EPERM/sandbox freeze failure so we never tight-loop every 10s
                            self.policyEngine.delayApp(bundleId: app.bundleId, by: 120, now: Date().timeIntervalSince1970)
                            return
                        }
                        // Guard against user clicking snooze / disabling / changing tier while async freeze was in flight
                        if !self.config.enabled
                            || self.config.policy(for: app.bundleId) != .freeze
                            || self.policyEngine.isDelayed(bundleId: app.bundleId) {
                            _ = self.freezeController.thaw(bundleId: app.bundleId)
                            self.clickToThawMonitor.clearMenuBarItemRects(for: app.bundleId)
                            self.frozenRecords = self.freezeController.currentRecords()
                            return
                        }
                        self.clickToThawMonitor.storeMenuBarItemRects(rects, for: app.bundleId)
                        self.frozenRecords = self.freezeController.currentRecords()
                        PetWindowController.shared.syncRenderState(from: self)
                        self.pushPetPopup(kind: .freeze, title: "已冻结后台闲置：\(name)", detail: "切回窗口将毫秒级自动唤醒")
                    }
                }
            }

        case let .autoQuit(bundleId, name, _):
            if let app = apps.first(where: { $0.bundleId.caseInsensitiveCompare(bundleId) == .orderedSame }) {
                if freezeController.gracefulQuit(bundleId: app.bundleId, rootPid: app.rootPid) {
                    lastStatusMessage = "已温和退出闲置应用：\(name)"
                    pushPetPopup(kind: .info, title: "已温和退出闲置：\(name)", detail: "已释放内存与 Swap")
                }
            }

        case let .alertRunawayCPU(bundleId, name, culpritPid, culpritName, cpuPercent):
            let title = "\(name) 后台 CPU 持续飙高"
            let detail = "子进程 \(culpritName) (PID \(culpritPid)) 已持续占用 \(Int(cpuPercent))% CPU"
            pushAlert(SentinelAlert(
                kind: .runawayCPU,
                bundleId: bundleId,
                appName: name,
                title: title,
                detail: detail,
                suggestRestart: true
            ))

        case let .alertMemoryBloat(bundleId, name, footprintMB, suggestRestart):
            let gb = String(format: "%.1f GB", footprintMB / 1024.0)
            if config.allowOptionalAutoRestartOnBloat
                && config.policy(for: bundleId) == .freeze
                && !policyEngine.isDelayed(bundleId: bundleId, now: now) {
                restartApp(bundleId: bundleId)
                sendNotification(title: "MemNap 已自动重启膨胀应用", body: "\(name) 内存达 \(gb)，已按设置自动温和重启。")
            } else {
                let title = "\(name) 内存膨胀至 \(gb)"
                let detail = "长时间运行导致常驻内存偏高，建议点此温和重启以释放内存与 Swap"
                pushAlert(SentinelAlert(
                    kind: .memoryBloat,
                    bundleId: bundleId,
                    appName: name,
                    title: title,
                    detail: detail,
                    suggestRestart: suggestRestart
                ))
            }
        }
    }

    private func pushAlert(_ alert: SentinelAlert) {
        // Deduplicate by (kind, bundleId)
        alerts.removeAll {
            $0.kind == alert.kind && $0.bundleId.caseInsensitiveCompare(alert.bundleId) == .orderedSame
        }
        alerts.insert(alert, at: 0)
        if alerts.count > 6 {
            alerts = Array(alerts.prefix(6))
        }
        pushPetPopup(kind: .alert, title: alert.title, detail: alert.detail, alert: alert)
        sendNotification(title: alert.title, body: alert.detail)
    }

    private func sendNotification(title: String, body: String) {
        guard notificationsSupported else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    private func registerWorkspaceObservers() {
        let ws = NSWorkspace.shared.notificationCenter

        // Instant thaw (<2ms) the moment user switches back to any frozen app (Cmd+Tab / Spotlight / Dock)
        let activateObs = ws.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let pid = app.processIdentifier
            let bundleId = app.bundleIdentifier
            Task { @MainActor [weak self] in
                guard let self else { return }
                let thawed = self.freezeController.thaw(rootPid: pid)
                if let bundleId {
                    self.clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
                    self.policyEngine.markActivated(bundleId: bundleId, now: Date().timeIntervalSince1970)
                }
                if thawed {
                    self.frozenRecords = self.freezeController.currentRecords()
                }
            }
        }
        workspaceObservers.append(activateObs)

        // Also thaw when a minimized/hidden frozen app is unhidden
        let unhideObs = ws.addObserver(
            forName: NSWorkspace.didUnhideApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let pid = app.processIdentifier
            let bundleId = app.bundleIdentifier
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.freezeController.thaw(rootPid: pid) {
                    if let bundleId {
                        self.clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
                        self.policyEngine.markActivated(bundleId: bundleId, now: Date().timeIntervalSince1970)
                    }
                    self.frozenRecords = self.freezeController.currentRecords()
                }
            }
        }
        workspaceObservers.append(unhideObs)

        // KVO fallback on frontmostApplication for rapid App Switcher / Space switches
        frontmostObservation = NSWorkspace.shared.observe(\.frontmostApplication, options: [.new]) { [weak self] _, change in
            guard let app = change.newValue ?? nil else { return }
            let pid = app.processIdentifier
            let bundleId = app.bundleIdentifier
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.freezeController.thaw(rootPid: pid) {
                    if let bundleId {
                        self.clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
                        self.policyEngine.markActivated(bundleId: bundleId, now: Date().timeIntervalSince1970)
                    }
                    self.frozenRecords = self.freezeController.currentRecords()
                }
            }
        }

        // Thaw all before system sleep so macOS sleep/wake never hangs on stopped Mach tasks.
        // Use cached clamshellStatus.active to avoid spawning `pmset` synchronously on main thread.
        let willSleepObs = ws.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if !self.clamshellStatus.active {
                    _ = self.freezeController.thawAll()
                    self.clickToThawMonitor.clearAllMenuBarItemRects()
                    self.frozenRecords = self.freezeController.currentRecords()
                }
            }
        }
        workspaceObservers.append(willSleepObs)

        // Thaw all before logout/shutdown so frozen apps can reply cleanly to loginwindow quit events
        let willPowerOffObs = ws.addObserver(
            forName: NSWorkspace.willPowerOffNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                _ = self.freezeController.thawAll()
                self.clickToThawMonitor.clearAllMenuBarItemRects()
                self.clamshellController.disableAll()
                self.frozenRecords = self.freezeController.currentRecords()
            }
        }
        workspaceObservers.append(willPowerOffObs)

        // Give apps a fresh grace window after wake so background apps don't get insta-frozen
        let didWakeObs = ws.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.policyEngine.resetIdleTimers(now: Date().timeIntervalSince1970)
                self?.pollNow()
            }
        }
        workspaceObservers.append(didWakeObs)

        // Throttle polling when display sleeps (closed-lid / screen off) and restore on wake
        let screenSleepObs = ws.addObserver(
            forName: NSWorkspace.screensDidSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.screenAsleep else { return }
                self.screenAsleep = true
                PetWindowController.shared.syncRenderState(from: self)
                self.startPolling()
            }
        }
        workspaceObservers.append(screenSleepObs)

        let screenWakeObs = ws.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.screenAsleep = false
                PetWindowController.shared.syncRenderState(from: self)
                self.startPolling()
                self.pollNow()
            }
        }
        workspaceObservers.append(screenWakeObs)

        // Drop stale frozen records when an app terminates
        let didTerminateObs = ws.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleId = app.bundleIdentifier else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.clickToThawMonitor.clearMenuBarItemRects(for: bundleId)
                if self.freezeController.thaw(bundleId: bundleId) {
                    self.frozenRecords = self.freezeController.currentRecords()
                }
            }
        }
        workspaceObservers.append(didTerminateObs)
    }
}
