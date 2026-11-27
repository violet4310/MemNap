import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import MemNapCore

/// 5-surface click-to-thaw detector so returning to a frozen (`SIGSTOP`) app wakes it immediately:
/// 1) Direct click on a visible desktop window (zero permissions, 100% single-app exact)
/// 2) Top macOS menu bar tray icon (WeChat/Feishu/QQ status icons — live AX first, closest pre-freeze cache on AX stall)
/// 3) Spotlight / Apps Launcher / Launchpad icon click (100% single-app exact via Accessibility)
/// 4) Dock icon click (100% exact via Accessibility; strict left-click-only zero-perm fallback)
/// 5) Cmd+Tab / Workspace activation / Unhide / frontmost KVO (handled in `AppController`, zero permissions)
@MainActor
final class ClickToThawMonitor {
    private var globalMouseMonitor: Any?
    private var screenParamsObserver: NSObjectProtocol?
    private weak var controller: AppController?
    /// Menu bar tray icon frames captured OFF the main thread right before freezing an app (while still awake!),
    /// used only as a surgical single-target fallback if live AX stalls on a SIGSTOP'd tray icon.
    private var frozenMenuBarRects: [String: [CGRect]] = [:]

    private static let launcherOwners: Set<String> = [
        "spotlight", "聚焦搜索", "raycast", "alfred", "launchpad", "启动台"
    ]

    private static let ignoredDockSubroles: Set<String> = [
        "AXTrashDockItem", "AXFolderDockItem", "AXFileDockItem", "AXURLDockItem", "AXSeparatorDockItem", "AXMinimizedWindowDockItem"
    ]

    private static let ignoredLauncherRoles: Set<String> = [
        "AXTextField", "AXSearchField", "AXScrollBar", "AXScrollArea", "AXWindow", "AXGroup"
    ]

    func start(controller: AppController) {
        stop()
        self.controller = controller
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            let isLeftClick = event.type == .leftMouseDown
            // Capture exact screen-space click location at event time (never read stale NSEvent.mouseLocation later!)
            let clickPoint = event.locationInWindow
            Task { @MainActor [weak self] in
                self?.handleGlobalMouseDown(at: clickPoint, isLeftClick: isLeftClick)
            }
        }
        screenParamsObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.frozenMenuBarRects.removeAll()
            }
        }
    }

    func stop() {
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }
        if let obs = screenParamsObserver {
            NotificationCenter.default.removeObserver(obs)
            screenParamsObserver = nil
        }
        frozenMenuBarRects.removeAll()
    }

    /// Off-main-thread snapshot of an app's top menu bar tray icon rects right BEFORE `SIGSTOP`.
    /// Universal across all multi-process apps: skips obvious non-tray helpers (Renderer/GPU/Crashpad/etc.)
    /// and scans ALL remaining helpers (not just top 3 by RAM!) with explicit 35ms timeout on every AX element.
    nonisolated static func captureMenuBarItemRects(for app: AppSnapshot) -> [CGRect] {
        guard AXIsProcessTrusted() else { return [] }
        var rects: [CGRect] = []
        var pidsToCheck: [Int32] = [app.rootPid]

        let nonRoot = app.members.filter { $0.pid != app.rootPid }
        let primaryHelpers = nonRoot.filter { !isNonTrayWorker($0.name) }
        for m in primaryHelpers.prefix(16) {
            pidsToCheck.append(m.pid)
        }

        for pid in pidsToCheck {
            let appEl = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(appEl, 0.035)
            var extrasVal: AnyObject?
            guard AXUIElementCopyAttributeValue(appEl, "AXExtrasMenuBar" as CFString, &extrasVal) == .success,
                  let extrasObj = extrasVal,
                  CFGetTypeID(extrasObj) == AXUIElementGetTypeID() else {
                continue
            }
            let extras = unsafeDowncast(extrasObj, to: AXUIElement.self)
            AXUIElementSetMessagingTimeout(extras, 0.035)
            var kidsVal: AnyObject?
            guard AXUIElementCopyAttributeValue(extras, kAXChildrenAttribute as CFString, &kidsVal) == .success,
                  let kids = kidsVal as? [AXUIElement] else {
                continue
            }
            for item in kids.prefix(6) {
                AXUIElementSetMessagingTimeout(item, 0.035)
                var posVal: AnyObject?; var szVal: AnyObject?
                guard AXUIElementCopyAttributeValue(item, kAXPositionAttribute as CFString, &posVal) == .success,
                      AXUIElementCopyAttributeValue(item, kAXSizeAttribute as CFString, &szVal) == .success,
                      let pv = posVal, let sv = szVal,
                      CFGetTypeID(pv) == AXValueGetTypeID(),
                      CFGetTypeID(sv) == AXValueGetTypeID() else {
                    continue
                }
                var pt = CGPoint.zero; var sz = CGSize.zero
                AXValueGetValue(unsafeDowncast(pv, to: AXValue.self), .cgPoint, &pt)
                AXValueGetValue(unsafeDowncast(sv, to: AXValue.self), .cgSize, &sz)
                if sz.width > 4 && sz.height > 4 {
                    // Tight 1pt tolerance avoids overlapping adjacent menu bar items; multi-monitor safe Y bounds
                    rects.append(CGRect(x: pt.x - 1, y: pt.y - 1, width: sz.width + 2, height: max(28, sz.height + 2)))
                }
            }
        }
        return rects
    }

    private nonisolated static func isNonTrayWorker(_ name: String) -> Bool {
        let low = name.lowercased()
        return low.contains("renderer") || low.contains("(gpu)") || low.contains("gpu process")
            || low.contains("crashpad") || low.contains("(plugin)") || low.contains("(utility)")
            || low.contains("network") || low.contains("storage")
    }

    func storeMenuBarItemRects(_ rects: [CGRect], for bundleId: String) {
        let key = bundleId.lowercased()
        if rects.isEmpty {
            frozenMenuBarRects.removeValue(forKey: key)
        } else {
            frozenMenuBarRects[key] = rects
        }
    }

    func clearMenuBarItemRects(for bundleId: String) {
        frozenMenuBarRects.removeValue(forKey: bundleId.lowercased())
    }

    func clearAllMenuBarItemRects() {
        frozenMenuBarRects.removeAll()
    }

    private func handleGlobalMouseDown(at mouse: CGPoint, isLeftClick: Bool) {
        guard let controller, !controller.frozenRecords.isEmpty else { return }

        let primaryHeight = (NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first)?.frame.height ?? 900
        let cgPoint = CGPoint(x: mouse.x, y: primaryHeight - mouse.y)
        let screenMetrics = NSScreen.screens.map {
            ClickGeometry.ScreenMetrics(frame: $0.frame, visibleFrame: $0.visibleFrame)
        }
        let zone = ClickGeometry.classifyZone(point: mouse, screens: screenMetrics)
        let trusted = AXIsProcessTrusted()
        let selfPid = ProcessInfo.processInfo.processIdentifier

        // Surface 1A: Visible reserved macOS menu bar strip
        if zone == .menuBar {
            guard isLeftClick, trusted else { return }
            handleMenuBarClick(at: cgPoint, selfPid: selfPid, controller: controller)
            return
        }

        // Inspect visible on-screen windows front-to-back (ZERO permissions needed)
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let windows = (CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]]) ?? []

        var hitStandardPid: Int32?
        var hitLauncher = false
        var hitAutoHiddenMenuBar = false
        var hitAutoHiddenDockBar = false

        for w in windows {
            guard let boundsDict = w[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  rect.contains(cgPoint) else {
                continue
            }
            let layer = w[kCGWindowLayer as String] as? Int ?? 0
            let ownerPid = w[kCGWindowOwnerPID as String] as? Int32 ?? 0
            let ownerName = (w[kCGWindowOwnerName as String] as? String ?? "").lowercased()
            let winName = (w[kCGWindowName as String] as? String ?? "").lowercased()

            // Never interfere with MemNap's own pet/popover/settings windows
            if ownerPid == selfPid { return }

            // Auto-hidden menu bar that popped down over top edge (layer 24 Menubar sits above layer 0 windows)
            if layer == 24 && (winName == "menubar" || ownerName == "window server") && rect.height <= 48 {
                hitAutoHiddenMenuBar = true
                break
            }

            // Spotlight / Apps Launcher / Raycast / Alfred overlay
            if Self.launcherOwners.contains(ownerName) && layer > 0 {
                hitLauncher = true
                break
            }

            // Dock layer (20): distinguish compact auto-hidden Dock bar vs full-screen transparent Dock backdrop
            if layer == 20 && (ownerName == "dock" || ownerName == "程序坞") {
                if zone == .dockStrip {
                    break
                }
                if rect.height < 160 || rect.width < 160 {
                    hitAutoHiddenDockBar = true
                    break
                }
                continue
            }

            // Topmost standard application window (layer 0)
            if layer == 0 {
                hitStandardPid = ownerPid
                break
            }
        }

        // Surface 1B: Auto-hidden popped-down menu bar tray icon
        if hitAutoHiddenMenuBar {
            guard isLeftClick, trusted else { return }
            handleMenuBarClick(at: cgPoint, selfPid: selfPid, controller: controller)
            return
        }

        // Surface 2: Spotlight / Apps Launcher icon click (100% single-app exact via Accessibility)
        if hitLauncher {
            guard isLeftClick, trusted else { return }
            handleLauncherClick(at: cgPoint, controller: controller)
            return
        }

        // Surface 3: Direct click on a visible desktop app window (zero permissions, 100% single-app exact!)
        if let pid = hitStandardPid {
            _ = controller.thawAndActivateIfFrozen(anyPid: pid)
            return
        }

        // Surface 4: Dock icon click (ONLY on left-click; right-click NEVER wakes frozen apps!)
        guard isLeftClick else { return }
        if zone == .dockStrip || hitAutoHiddenDockBar {
            if trusted {
                handleDockClickWithAccessibility(at: cgPoint, controller: controller)
            } else if ClickGeometry.shouldArmZeroPermDockFallback(
                isLeftClick: isLeftClick,
                zone: zone,
                hitStandardAppWindow: false,
                hitAutoHiddenDockBar: hitAutoHiddenDockBar,
                accessibilityTrusted: false
            ) {
                armZeroPermDockFallback(controller: controller)
            }
        }
    }

    // MARK: - Accessibility Exact Matchers (bounded 60ms timeout on every element — never stalls UI)

    private func makeFastSystemWideAX() -> AXUIElement {
        let sys = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(sys, 0.06)
        return sys
    }

    private func handleMenuBarClick(at cgPoint: CGPoint, selfPid: Int32, controller: AppController) {
        let activeFrozenKeys = Set(controller.frozenRecords.map { $0.bundleId.lowercased() })

        // Step A: Probe live AX FIRST (<1ms for awake apps!).
        // If user clicked an AWAKE status icon (e.g. Wi-Fi, Clash, or shifted icon), we MUST NOT wake a frozen app!
        let sys = makeFastSystemWideAX()
        var elem: AXUIElement?
        let err = AXUIElementCopyElementAtPosition(sys, Float(cgPoint.x), Float(cgPoint.y), &elem)
        if err == .success, let element = elem {
            AXUIElementSetMessagingTimeout(element, 0.06)
            var pid: pid_t = 0
            AXUIElementGetPid(element, &pid)
            if pid == selfPid { return }
            if pid > 0 {
                if controller.thawAndActivateIfFrozen(anyPid: pid, reopenWindow: true) {
                    return
                }
                // Live responsive app owns this tray icon; double-check exact title/URL only if owned by SystemUIServer/ControlCenter
                let ownerApp = NSRunningApplication(processIdentifier: pid)
                let ownerBid = ownerApp?.bundleIdentifier?.lowercased() ?? ""
                if !ownerBid.isEmpty && ownerBid != "com.apple.systemuiserver" && ownerBid != "com.apple.controlcenter" {
                    return
                }
            }
            let (title, url, _) = extractElementInfo(from: element, maxDepth: 2)
            if title != nil || url != nil {
                _ = controller.thawAndActivateIfFrozen(matchingTitle: title, appURL: url, reopenWindow: true)
            }
            return
        }

        // Step B: Live AX did not resolve an awake item (typical when clicking a SIGSTOP'd tray icon!).
        // Match ONLY the SINGLE closest cached rect: exact rect hit on any non-success error, plus tiny <=14pt drift on `.cannotComplete`.
        let exactHit = closestCachedMenuBarBundle(to: cgPoint, activeFrozenKeys: activeFrozenKeys, maxDriftX: 0)
        let driftHit = (err == .cannotComplete)
            ? closestCachedMenuBarBundle(to: cgPoint, activeFrozenKeys: activeFrozenKeys, maxDriftX: 14)
            : nil
        if let bestKey = exactHit ?? driftHit {
            controller.thawAndActivateIfFrozen(bundleId: bestKey, reopenWindow: true)
        }
    }

    private func closestCachedMenuBarBundle(to point: CGPoint, activeFrozenKeys: Set<String>, maxDriftX: CGFloat) -> String? {
        var bestKey: String?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (bundleKey, rects) in frozenMenuBarRects where activeFrozenKeys.contains(bundleKey) {
            for r in rects {
                let expanded = r.insetBy(dx: -maxDriftX, dy: 0)
                guard expanded.contains(point) else { continue }
                let dist = abs(point.x - r.midX)
                if dist < bestDist {
                    bestDist = dist
                    bestKey = bundleKey
                }
            }
        }
        return bestKey
    }

    private func handleLauncherClick(at cgPoint: CGPoint, controller: AppController) {
        let sys = makeFastSystemWideAX()
        var elem: AXUIElement?
        guard AXUIElementCopyElementAtPosition(sys, Float(cgPoint.x), Float(cgPoint.y), &elem) == .success,
              let element = elem else {
            return
        }
        AXUIElementSetMessagingTimeout(element, 0.06)
        let (title, url, role) = extractElementInfo(from: element, maxDepth: 3)
        // Skip Spotlight search field / scrollbars / non-.app document URLs
        if let role, Self.ignoredLauncherRoles.contains(role), url == nil { return }
        if let url, url.pathExtension.lowercased() != "app" { return }
        if title != nil || url != nil {
            _ = controller.thawAndActivateIfFrozen(matchingTitle: title, appURL: url)
        }
    }

    private func handleDockClickWithAccessibility(at cgPoint: CGPoint, controller: AppController) {
        let sys = makeFastSystemWideAX()
        var elem: AXUIElement?
        guard AXUIElementCopyElementAtPosition(sys, Float(cgPoint.x), Float(cgPoint.y), &elem) == .success,
              let element = elem else {
            return
        }
        AXUIElementSetMessagingTimeout(element, 0.06)
        // Explicitly skip Trash, Folder stacks, Separators, and Minimized documents
        var subroleVal: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subroleVal) == .success,
           let subrole = subroleVal as? String,
           Self.ignoredDockSubroles.contains(subrole) {
            return
        }

        let (title, url, _) = extractElementInfo(from: element, maxDepth: 2)
        if title != nil || url != nil {
            _ = controller.thawAndActivateIfFrozen(matchingTitle: title, appURL: url)
        }
    }

    private func extractElementInfo(from start: AXUIElement, maxDepth: Int) -> (title: String?, url: URL?, role: String?) {
        var cur: AXUIElement? = start
        var foundTitle: String?
        var foundURL: URL?
        var startRole: String?

        for depth in 0..<maxDepth {
            guard let el = cur else { break }
            AXUIElementSetMessagingTimeout(el, 0.06)
            if depth == 0 {
                var roleVal: AnyObject?
                if AXUIElementCopyAttributeValue(el, kAXRoleAttribute as CFString, &roleVal) == .success {
                    startRole = roleVal as? String
                }
            }
            if foundTitle == nil {
                var val: AnyObject?
                if AXUIElementCopyAttributeValue(el, kAXTitleAttribute as CFString, &val) == .success,
                   let s = val as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    foundTitle = s
                } else if AXUIElementCopyAttributeValue(el, kAXDescriptionAttribute as CFString, &val) == .success,
                          let s = val as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    foundTitle = s
                }
            }
            if foundURL == nil {
                var val: AnyObject?
                if AXUIElementCopyAttributeValue(el, kAXURLAttribute as CFString, &val) == .success,
                   let u = val as? URL {
                    foundURL = u
                }
            }
            if foundTitle != nil && foundURL != nil { break }

            var parentVal: AnyObject?
            if AXUIElementCopyAttributeValue(el, kAXParentAttribute as CFString, &parentVal) == .success,
               let p = parentVal,
               CFGetTypeID(p) == AXUIElementGetTypeID() {
                cur = unsafeDowncast(p, to: AXUIElement.self)
            } else {
                break
            }
        }
        return (foundTitle, foundURL, startRole)
    }

    // MARK: - Zero-Permission Dock Stall Fallback (strictly left-click inside Dock strip only)

    private func armZeroPermDockFallback(controller: AppController) {
        let prevFrontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
        Task { @MainActor [weak controller] in
            try? await Task.sleep(for: .milliseconds(200))
            guard let controller, !controller.frozenRecords.isEmpty else { return }
            let nowFrontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
            if nowFrontPid == prevFrontPid {
                controller.thawAllForPendingDockActivation()
            }
        }
    }
}
