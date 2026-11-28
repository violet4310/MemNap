import AppKit
import MemNapCore
import SwiftUI

public enum SettingsTab: String, CaseIterable, Sendable {
    case general
    case apps

    public var title: String {
        switch self {
        case .general: return "常规与护航"
        case .apps: return "全部应用规则"
        }
    }
}

/// Manages native AppKit windows for MemNap Dashboard & Settings so both the StatusBar popover
/// AND the standalone floating Desktop Pet (`NSPanel`) can reliably jump straight into the app.
/// Tears down `contentViewController` immediately on `windowWillClose` so closed windows retain
/// ZERO SwiftUI view graphs or background `AppController` subscriptions!
@MainActor
final class AppWindowRouter: NSObject, NSWindowDelegate {
    static let shared = AppWindowRouter()

    private var dashboardWindow: NSWindow?
    private var settingsWindow: NSWindow?

    private override init() {
        super.init()
    }

    func openDashboard(controller: AppController) {
        StatusBarController.shared.closePopover()
        controller.refreshAccessibilityStatus()
        if let win = dashboardWindow {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let content = MenuBarView(controller: controller)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        let host = NSHostingController(rootView: content)
        let win = NSWindow(contentViewController: host)
        win.title = "MemNap 控制台"
        win.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.setContentSize(NSSize(width: 416, height: 670))
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.dashboardWindow = win
    }

    func openSettings(controller: AppController, tab: SettingsTab = .general) {
        StatusBarController.shared.closePopover()
        controller.refreshAccessibilityStatus()
        controller.selectedSettingsTab = tab
        if tab == .apps {
            controller.refreshInstalledApps()
        }
        if let win = settingsWindow {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let host = NSHostingController(rootView: SettingsView(controller: controller))
        let win = NSWindow(contentViewController: host)
        win.title = "MemNap 偏好设置"
        win.styleMask = [.titled, .closable, .miniaturizable]
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.setContentSize(NSSize(width: 540, height: 640))
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.settingsWindow = win
    }

    func windowWillClose(_ notification: Notification) {
        guard let win = notification.object as? NSWindow else { return }
        win.contentViewController = nil
        win.delegate = nil
        if win === dashboardWindow {
            dashboardWindow = nil
        }
        if win === settingsWindow {
            settingsWindow = nil
        }
    }
}
