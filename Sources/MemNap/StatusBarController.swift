import AppKit
import MemNapCore
import SwiftUI

/// Native AppKit menu bar status item + on-demand `NSPopover`.
/// Replaces SwiftUI's `MenuBarExtra(.window)` so that when the popover is closed, the entire
/// SwiftUI `MenuBarView` hosting controller and AttributeGraph are torn down (`contentViewController = nil`) —
/// eliminating 100% of hidden background layout CPU and `PropertyList.Element` / `PlatformItemList` memory growth!
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private weak var controller: AppController?
    private var outsideClickMonitor: Any?

    private var lastIconName: String = ""
    private var lastTitle: String = ""

    private override init() {
        super.init()
    }

    func start(controller: AppController) {
        self.controller = controller
        if statusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            if let button = item.button {
                button.imagePosition = .imageLeading
                button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
                button.target = self
                button.action = #selector(togglePopover(_:))
                button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            }
            statusItem = item
        }
        syncLabel(from: controller)
    }

    func stop() {
        closePopover()
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
        lastIconName = ""
        lastTitle = ""
    }

    /// Lightweight AppKit-only label diff: updates `NSStatusBarButton` ONLY when symbol or text changes.
    func syncLabel(from controller: AppController) {
        guard let button = statusItem?.button else { return }
        let iconName = Self.iconName(for: controller)
        let title = Self.labelText(for: controller)
        guard iconName != lastIconName || title != lastTitle else { return }

        if iconName != lastIconName {
            let cfg = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            let img = NSImage(systemSymbolName: iconName, accessibilityDescription: "MemNap")?
                .withSymbolConfiguration(cfg)
            img?.isTemplate = true
            button.image = img
            lastIconName = iconName
        }
        if title != lastTitle {
            button.title = " " + title
            lastTitle = title
        }
    }

    /// Keeps an open popover's arrow appearance aligned when switching between dark and light themes.
    func syncAppearance(from controller: AppController) {
        guard let popover, popover.isShown else { return }
        popover.appearance = Self.appearance(for: controller.config.theme)
    }

    func closePopover() {
        removeOutsideClickMonitor()
        if let pop = popover {
            if pop.isShown {
                pop.performClose(nil)
            } else {
                tearDownPopover()
            }
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let controller, let button = statusItem?.button else { return }
        if let pop = popover, pop.isShown {
            closePopover()
            return
        }

        controller.refreshAccessibilityStatus()

        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = true
        pop.delegate = self
        pop.appearance = Self.appearance(for: controller.config.theme)

        let host = NSHostingController(rootView: MenuBarView(controller: controller))
        host.sizingOptions = [.preferredContentSize]
        pop.contentViewController = host

        self.popover = pop
        pop.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        pop.contentViewController?.view.window?.makeKey()

        installOutsideClickMonitor()
    }

    // MARK: - NSPopoverDelegate

    func popoverDidClose(_ notification: Notification) {
        tearDownPopover()
    }

    // MARK: - Private

    private func tearDownPopover() {
        removeOutsideClickMonitor()
        popover?.contentViewController = nil
        popover?.delegate = nil
        popover = nil
    }

    private func installOutsideClickMonitor() {
        removeOutsideClickMonitor()
        // Global monitor only fires for events targeting OTHER applications (never our own popover/menus).
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.closePopover()
            }
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }

    private static func appearance(for theme: AppTheme) -> NSAppearance? {
        NSAppearance(named: theme.palette.colorScheme == .dark ? .darkAqua : .aqua)
    }

    private static func iconName(for controller: AppController) -> String {
        if controller.clamshellStatus.residualSleepDisabledDetected {
            return "exclamationmark.triangle.fill"
        }
        if controller.clamshellStatus.active {
            return "moon.zzz.fill"
        }
        if !controller.config.enabled {
            return "pause.circle"
        }
        if !controller.alerts.isEmpty {
            return "exclamationmark.circle.fill"
        }
        return "sparkles"
    }

    private static func labelText(for controller: AppController) -> String {
        if !controller.config.enabled {
            return "暂停"
        }
        let swap = controller.system.swapUsedGB
        if swap >= 0.05 {
            return String(format: "%.1fG", swap)
        }
        let pct = controller.system.totalRAMGB > 0
            ? Int((controller.system.usedRAMGB / controller.system.totalRAMGB * 100.0).rounded())
            : 0
        return "\(pct)%"
    }
}
