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

/// Manages native AppKit windows for MemNap Dashboard & Settings so both the MenuBarExtra
/// AND the standalone floating Desktop Pet (`NSPanel`) can reliably jump straight into the app.
@MainActor
final class AppWindowRouter {
    static let shared = AppWindowRouter()

    private var dashboardWindow: NSWindow?
    private var settingsWindow: NSWindow?

    private init() {}

    func openDashboard(controller: AppController) {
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
        win.setContentSize(NSSize(width: 416, height: 670))
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.dashboardWindow = win
    }

    func openSettings(controller: AppController, tab: SettingsTab = .general) {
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
        win.setContentSize(NSSize(width: 540, height: 640))
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.settingsWindow = win
    }
}
