import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import MemNapCore

/// 4-layer instant click-to-thaw detector so clicking a frozen (`SIGSTOP`) app's desktop window
/// OR its Dock icon wakes and activates it immediately — even when WindowServer is waiting on
/// the frozen app's Mach port and hasn't fired `didActivateApplicationNotification` yet.
@MainActor
final class ClickToThawMonitor {
    private var globalMouseMonitor: Any?
    private weak var controller: AppController?

    func start(controller: AppController) {
        stop()
        self.controller = controller
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleGlobalMouseDown()
            }
        }
    }

    func stop() {
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }
    }

    private func handleGlobalMouseDown() {
        guard let controller, !controller.frozenRecords.isEmpty else { return }

        let mouse = NSEvent.mouseLocation
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 900
        let cgPoint = CGPoint(x: mouse.x, y: primaryHeight - mouse.y)

        // 1) Inspect visible on-screen windows from front to back (ZERO permissions needed!)
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let windows = (CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]]) ?? []

        // Check if click landed on the Dock first (Dock sits at layer 20)
        var clickedDock = isPointInDockStrip(mouse)
        var hitFrozenPid: Int32?

        for w in windows {
            guard let boundsDict = w[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  rect.contains(cgPoint) else {
                continue
            }
            let layer = w[kCGWindowLayer as String] as? Int ?? 0
            let ownerPid = w[kCGWindowOwnerPID as String] as? Int32 ?? 0
            let ownerName = (w[kCGWindowOwnerName as String] as? String ?? "").lowercased()

            // Skip MemNap's own windows and menu bar / notification overlays
            if ownerPid == ProcessInfo.processInfo.processIdentifier { return }
            if layer == 20 && (ownerName == "dock" || ownerName == "程序坞") {
                clickedDock = true
                // Only treat as Dock click if inside the Dock edge strip (Dock owns a full-screen transparent backdrop)
                if isPointInDockStrip(mouse) {
                    break
                }
                continue
            }
            if layer != 0 { continue }

            // Found the topmost standard application window under the cursor!
            hitFrozenPid = ownerPid
            break
        }

        // Layer 1: Direct click on a visible frozen app window -> instant thaw + activate (<1ms, ZERO permissions!)
        if let pid = hitFrozenPid, controller.thawAndActivateIfFrozen(anyPid: pid) {
            return
        }

        // Layer 2: Click on a Dock icon
        if clickedDock {
            handleDockClick(at: cgPoint, controller: controller)
        }
    }

    private func handleDockClick(at cgPoint: CGPoint, controller: AppController) {
        // Layer 2A: Exact Dock icon match via Accessibility (when already trusted — zero permission prompt!)
        if AXIsProcessTrusted() {
            let systemWide = AXUIElementCreateSystemWide()
            var elem: AXUIElement?
            if AXUIElementCopyElementAtPosition(systemWide, Float(cgPoint.x), Float(cgPoint.y), &elem) == .success,
               let element = elem {
                var titleVal: AnyObject?
                var urlVal: AnyObject?
                AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleVal)
                AXUIElementCopyAttributeValue(element, kAXURLAttribute as CFString, &urlVal)
                let title = titleVal as? String
                let url = urlVal as? URL
                if title != nil || url != nil {
                    _ = controller.thawAndActivateIfFrozen(matchingTitle: title, appURL: url)
                    // Exact Dock icon was identified via Accessibility -> never fall through to blind fallback
                    return
                }
            }
        }

        // Layer 2B: Zero-permission Dock stall fallback!
        // When user clicks a frozen app's Dock icon without Accessibility, Dock's `SetFrontProcess` Apple Event
        // stalls on the frozen app's Mach port so frontmostApplication does NOT change within 180ms.
        // Thawing frozen apps lets the queued Dock Apple Event deliver immediately and pop the clicked app to front!
        let prevFrontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
        Task { @MainActor [weak controller] in
            try? await Task.sleep(for: .milliseconds(180))
            guard let controller, !controller.frozenRecords.isEmpty else { return }
            let nowFrontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
            if nowFrontPid == prevFrontPid {
                controller.thawAllForPendingDockActivation()
            }
        }
    }

    /// Checks whether an AppKit screen point lies within the Dock strip of the screen containing it.
    private func isPointInDockStrip(_ appKitPoint: CGPoint) -> Bool {
        for screen in NSScreen.screens where screen.frame.contains(appKitPoint) {
            let f = screen.frame
            let vf = screen.visibleFrame
            // Dock at bottom (difference between frame.minY and visibleFrame.minY, plus hover buffer)
            let bottomMargin = max(84, vf.minY - f.minY + 12)
            if appKitPoint.y <= f.minY + bottomMargin { return true }
            // Dock on left
            if vf.minX > f.minX && appKitPoint.x <= vf.minX + 12 { return true }
            // Dock on right
            if vf.maxX < f.maxX && appKitPoint.x >= vf.maxX - 12 { return true }
        }
        return false
    }
}
