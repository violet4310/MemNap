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
    private weak var controller: AppController?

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
    }

    func stop() {
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }
    }

    /// Off-main-thread snapshot of an app's top menu bar tray icon rects + 1D neighbor topology right BEFORE `SIGSTOP`.
    /// Universal across all multi-process apps: skips non-tray workers (Renderer/GPU/Crashpad/etc.), spans full top
    /// menu bar height (`y = 0`, no 2px Fitts's Law dead band), and records surrounding menu bar bundleIds so clicks
    /// still match 100% accurately even when system/app icons later shift the bar sideways by arbitrary distances!
    nonisolated static func captureMenuBarMetadata(
        for app: AppSnapshot,
        allApps: [AppSnapshot],
        existingFrozen: [FrozenAppRecord]
    ) -> FrozenMenuBarMetadata? {
        guard AXIsProcessTrusted() else { return nil }
        let ownRects = readExtrasMenuBarRects(for: app)
        guard !ownRects.isEmpty else { return nil }

        let targetKey = app.bundleId.lowercased()
        let primaryRect = ownRects.max(by: { $0.width < $1.width }) ?? ownRects[0]
        let targetMidX = primaryRect.midX

        // Gather 1D menu bar layout from awake apps + already-frozen records + nearby system menu bar agents
        struct BarSlot {
            let bundleId: String
            let minX: Double
            let maxX: Double
            var midX: Double { (minX + maxX) * 0.5 }
        }

        var slots: [BarSlot] = []
        let frozenKeys = Set(existingFrozen.map { $0.bundleId.lowercased() })

        // 1) Already-frozen apps (read from persisted metadata — zero AX calls to SIGSTOP'd processes!)
        for rec in existingFrozen {
            let key = rec.bundleId.lowercased()
            guard key != targetKey, let meta = rec.menuBar, let r = meta.rects.first else { continue }
            slots.append(BarSlot(bundleId: key, minX: r.minX, maxX: r.maxX))
        }

        // 2) Awake running apps (skip frozen apps so we never wait on SIGSTOP timeouts)
        var seenAwakePids: Set<Int32> = []
        for other in allApps {
            let key = other.bundleId.lowercased()
            if key == targetKey || frozenKeys.contains(key) || other.isFrozen { continue }
            seenAwakePids.insert(other.rootPid)
            for r in readExtrasMenuBarRects(for: other) {
                slots.append(BarSlot(bundleId: key, minX: r.minX, maxX: r.maxX))
            }
        }
        // Include MemNap itself as a stable awake anchor
        let selfPid = ProcessInfo.processInfo.processIdentifier
        if !seenAwakePids.contains(selfPid), let selfBid = Bundle.main.bundleIdentifier?.lowercased() {
            for r in readExtrasMenuBarRects(pids: [selfPid]) {
                slots.append(BarSlot(bundleId: selfBid, minX: r.minX, maxX: r.maxX))
            }
        }

        // 3) Lightweight probe immediately left & right of this icon to pick up system agents
        //    (TextInputMenuAgent, MenuBarAgent, SystemUIServer, ControlCenter, etc.)
        let probeY = max(10.0, min(18.0, primaryRect.height * 0.45))
        let nearbyLeft = probeAwakeNeighborsNonisolated(
            startX: primaryRect.minX - 10.0,
            y: probeY,
            step: -20.0,
            maxDistance: 160.0,
            maxItems: 4
        )
        let nearbyRight = probeAwakeNeighborsNonisolated(
            startX: primaryRect.maxX + 10.0,
            y: probeY,
            step: 20.0,
            maxDistance: 180.0,
            maxItems: 4
        )
        for n in nearbyLeft + nearbyRight where n.bundleId != targetKey {
            slots.append(BarSlot(bundleId: n.bundleId, minX: n.minX, maxX: n.maxX))
        }

        // Sort all slots left-to-right and deduplicate by bundleId keeping the slot closest to targetMidX
        var leftBest: [String: BarSlot] = [:]
        var rightBest: [String: BarSlot] = [:]
        for s in slots where s.bundleId != targetKey {
            if s.maxX <= primaryRect.minX + 4.0 {
                if let prev = leftBest[s.bundleId] {
                    if s.midX > prev.midX { leftBest[s.bundleId] = s }
                } else {
                    leftBest[s.bundleId] = s
                }
            } else if s.minX >= primaryRect.maxX - 4.0 {
                if let prev = rightBest[s.bundleId] {
                    if s.midX < prev.midX { rightBest[s.bundleId] = s }
                } else {
                    rightBest[s.bundleId] = s
                }
            }
        }

        let sortedLeft = leftBest.values.sorted { $0.midX > $1.midX }.prefix(5)   // closest first
        let sortedRight = rightBest.values.sorted { $0.midX < $1.midX }.prefix(5) // closest first

        var anchorX: [String: Double] = [:]
        for s in sortedLeft { anchorX[s.bundleId] = s.midX }
        for s in sortedRight { anchorX[s.bundleId] = s.midX }

        return FrozenMenuBarMetadata(
            rects: ownRects,
            leftNeighbors: sortedLeft.map(\.bundleId),
            rightNeighbors: sortedRight.map(\.bundleId),
            orderX: targetMidX,
            width: primaryRect.width,
            neighborAnchorX: anchorX
        )
    }

    private nonisolated static func readExtrasMenuBarRects(for app: AppSnapshot) -> [SavedMenuBarRect] {
        var pidsToCheck: [Int32] = [app.rootPid]
        let nonRoot = app.members.filter { $0.pid != app.rootPid }
        let primaryHelpers = nonRoot.filter { !isNonTrayWorker($0.name) }
        for m in primaryHelpers.prefix(16) {
            pidsToCheck.append(m.pid)
        }
        return readExtrasMenuBarRects(pids: pidsToCheck)
    }

    private nonisolated static func readExtrasMenuBarRects(pids: [Int32]) -> [SavedMenuBarRect] {
        var rects: [SavedMenuBarRect] = []
        for pid in pids {
            let appEl = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(appEl, 0.03)
            var extrasVal: AnyObject?
            guard AXUIElementCopyAttributeValue(appEl, "AXExtrasMenuBar" as CFString, &extrasVal) == .success,
                  let extrasObj = extrasVal,
                  CFGetTypeID(extrasObj) == AXUIElementGetTypeID() else {
                continue
            }
            let extras = unsafeDowncast(extrasObj, to: AXUIElement.self)
            AXUIElementSetMessagingTimeout(extras, 0.03)
            var kidsVal: AnyObject?
            guard AXUIElementCopyAttributeValue(extras, kAXChildrenAttribute as CFString, &kidsVal) == .success,
                  let kids = kidsVal as? [AXUIElement] else {
                continue
            }
            for item in kids.prefix(6) {
                AXUIElementSetMessagingTimeout(item, 0.03)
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
                    // Start at y = 0 so Fitts's Law clicks at the very top 0..2px of the screen always hit!
                    let fullHeight = max(36.0, Double(pt.y + sz.height) + 6.0)
                    rects.append(SavedMenuBarRect(
                        x: Double(pt.x) - 1.0,
                        y: 0.0,
                        width: Double(sz.width) + 2.0,
                        height: fullHeight
                    ))
                }
            }
        }
        return rects
    }

    private nonisolated static func probeAwakeNeighborsNonisolated(
        startX: Double,
        y: Double,
        step: Double,
        maxDistance: Double,
        maxItems: Int
    ) -> [AwakeMenuBarNeighbor] {
        let sys = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(sys, 0.035)
        var results: [AwakeMenuBarNeighbor] = []
        var seenKeys: Set<String> = []
        var x = startX
        var traveled = 0.0
        var emptyHits = 0

        while traveled <= maxDistance && results.count < maxItems {
            var elem: AXUIElement?
            let err = AXUIElementCopyElementAtPosition(sys, Float(x), Float(y), &elem)
            if err == .success, let el = elem {
                AXUIElementSetMessagingTimeout(el, 0.035)
                var roleVal: AnyObject?
                _ = AXUIElementCopyAttributeValue(el, kAXRoleAttribute as CFString, &roleVal)
                let role = roleVal as? String ?? ""

                if role == "AXMenuBar" {
                    // Empty menu bar background — if stepping left and we've hit wide empty bar, stop early
                    emptyHits += 1
                    if step < 0 && emptyHits >= 2 { break }
                    x += step
                    traveled += abs(step)
                    continue
                }

                var pid: pid_t = 0
                AXUIElementGetPid(el, &pid)
                var posVal: AnyObject?; var szVal: AnyObject?
                if pid > 0,
                   AXUIElementCopyAttributeValue(el, kAXPositionAttribute as CFString, &posVal) == .success,
                   AXUIElementCopyAttributeValue(el, kAXSizeAttribute as CFString, &szVal) == .success,
                   let pv = posVal, let sv = szVal,
                   CFGetTypeID(pv) == AXValueGetTypeID(),
                   CFGetTypeID(sv) == AXValueGetTypeID() {
                    var pt = CGPoint.zero; var sz = CGSize.zero
                    AXValueGetValue(unsafeDowncast(pv, to: AXValue.self), .cgPoint, &pt)
                    AXValueGetValue(unsafeDowncast(sv, to: AXValue.self), .cgSize, &sz)
                    if sz.width > 4 && sz.width < 400 {
                        let bid = (NSRunningApplication(processIdentifier: pid)?.bundleIdentifier ?? "pid:\(pid)").lowercased()
                        if !seenKeys.contains(bid) {
                            seenKeys.insert(bid)
                            results.append(AwakeMenuBarNeighbor(
                                bundleId: bid,
                                minX: Double(pt.x),
                                maxX: Double(pt.x + sz.width)
                            ))
                        }
                        // Jump cleanly past this item's frame so we don't re-probe the same wide icon
                        let nextX = (step < 0) ? (Double(pt.x) - 8.0) : (Double(pt.x + sz.width) + 8.0)
                        let advance = abs(nextX - x)
                        traveled += max(abs(step), advance)
                        x = (step < 0) ? min(x + step, nextX) : max(x + step, nextX)
                        continue
                    }
                }
            }
            x += step
            traveled += abs(step)
        }
        return results
    }

    private nonisolated static func isNonTrayWorker(_ name: String) -> Bool {
        let low = name.lowercased()
        return low.contains("renderer") || low.contains("(gpu)") || low.contains("gpu process")
            || low.contains("crashpad") || low.contains("(plugin)") || low.contains("(utility)")
            || low.contains("network") || low.contains("storage")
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
        // Step A: Probe live AX FIRST (<1ms for awake apps & empty menu bar space!).
        // If user clicked an AWAKE status icon (e.g. Wi-Fi, Clash, Focus) or empty bar, NEVER wake a frozen app!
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

        // Step B: Live AX failed (e.g. -25204 `.cannotComplete` or -25201 `.illegalArgument` on a SIGSTOP'd tray icon!).
        // Probe immediate awake left/right neighbors and resolve via shift-invariant 1D neighbor-bracket topology!
        let probeY = max(10.0, min(18.0, Double(cgPoint.y)))
        let leftAwake = Self.probeAwakeNeighborsNonisolated(
            startX: Double(cgPoint.x) - 14.0,
            y: probeY,
            step: -20.0,
            maxDistance: 240.0,
            maxItems: 3
        )
        let rightAwake = Self.probeAwakeNeighborsNonisolated(
            startX: Double(cgPoint.x) + 14.0,
            y: probeY,
            step: 20.0,
            maxDistance: 240.0,
            maxItems: 3
        )

        if let matchedBundle = MenuBarTopologyMatcher.resolve(
            clickX: Double(cgPoint.x),
            clickY: Double(cgPoint.y),
            leftAwake: leftAwake,
            rightAwake: rightAwake,
            frozenRecords: controller.frozenRecords
        ) {
            controller.thawAndActivateIfFrozen(bundleId: matchedBundle, reopenWindow: true)
        }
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
