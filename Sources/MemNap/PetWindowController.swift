import AppKit
import MemNapCore
import SwiftUI

/// Owns Nappy's floating, borderless, transparent, non-activating panel,
/// dedicated `PetViewModel`, and native AppKit hit-surface sitting directly above Nappy
/// so left-click, drag, and right-click NEVER get swallowed by SwiftUI layout or animations.
@MainActor
final class PetWindowController {
    static let shared = PetWindowController()

    static let petSize = CGSize(width: 288, height: 278)
    /// AppKit coordinates (bottom-left origin) matching Nappy's SwiftUI center `(144, 222)` in a `288×278` canvas.
    static let petHitRect = NSRect(x: 92, y: 4, width: 104, height: 108)

    private let margin: CGFloat = 28
    private var panel: PetPanel?
    private var viewModel: PetViewModel?
    private weak var controller: AppController?
    private var menuActionBoxes: [MenuActionBox] = []

    private init() {}

    func syncVisibility(with controller: AppController) {
        guard controller.config.showDesktopPet else { hide(); return }
        let panel = ensurePanel(for: controller)
        syncRenderState(from: controller)
        if !panel.isVisible {
            panel.setFrameOrigin(restoredOrigin(from: controller.config))
        }
        panel.orderFrontRegardless()
    }

    func syncRenderState(from controller: AppController) {
        guard let vm = viewModel else { return }
        let stressed: Bool = if case .normal = controller.system.pressure { false } else { true }
        vm.updateRenderState(PetRenderState(
            persona: controller.config.petPersona,
            theme: controller.config.theme,
            sleeping: !controller.frozenRecords.isEmpty,
            stressed: stressed,
            clamshellActive: controller.clamshellStatus.active,
            hasAlertDot: !controller.alerts.isEmpty || controller.clamshellStatus.residualSleepDisabledDetected,
            residualSleepDetected: controller.clamshellStatus.residualSleepDisabledDetected,
            screenAsleep: controller.screenAsleep
        ))
    }

    func showPopup(_ evt: PetPopupEvent) {
        viewModel?.showPopup(evt)
    }

    func hide() {
        viewModel?.hideBubble()
        panel?.orderOut(nil)
    }

    // MARK: - Private

    private func ensurePanel(for controller: AppController) -> PetPanel {
        if let panel, self.controller === controller { return panel }
        panel?.orderOut(nil)
        self.controller = controller

        let p = PetPanel(
            contentRect: NSRect(origin: .zero, size: Self.petSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        // Float reliably above standard app windows and floating inspectors (just like companion pets)
        p.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 2)
        p.hidesOnDeactivate = false
        p.isMovable = false
        p.isReleasedWhenClosed = false
        p.animationBehavior = .none
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let vm = PetViewModel()
        self.viewModel = vm

        let container = NSView(frame: NSRect(origin: .zero, size: Self.petSize))
        container.autoresizingMask = [.width, .height]

        let host = PetHostingView(rootView: DesktopPetView(controller: controller, viewModel: vm))
        host.sizingOptions = []
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]

        let hitSurface = PetHitSurfaceView(frame: Self.petHitRect)
        hitSurface.onClick = { [weak vm] in
            vm?.tap()
        }
        hitSurface.onDragBegan = { [weak vm] in
            vm?.dragBegan()
        }
        hitSurface.onDragVelocity = { [weak vm] vx in
            vm?.dragVelocity(vx)
        }
        hitSurface.onDragEnded = { [weak self, weak vm] in
            self?.commitPosition()
            vm?.dragEnded()
        }
        hitSurface.onRightClick = { [weak self] event, view in
            self?.popContextMenu(event: event, in: view)
        }

        // Order matters: hitSurface is added AFTER host, strictly over Nappy's 104×108 rect.
        // Upper bubble area (y: 112..278) passes straight through to PetHostingView for SwiftUI buttons!
        container.addSubview(host)
        container.addSubview(hitSurface)
        p.contentView = container

        panel = p
        return p
    }

    private func popContextMenu(event: NSEvent, in view: NSView) {
        guard let controller else { return }
        let isRadiant: Bool = if case .radiant = controller.config.theme { true } else { false }
        menuActionBoxes.removeAll()
        let menu = NSMenu()

        menu.addItem(makeMenuItem("打开 MemNap 主界面") {
            AppWindowRouter.shared.openDashboard(controller: controller)
        })
        menu.addItem(makeMenuItem("全部应用规则与设置…") {
            AppWindowRouter.shared.openSettings(controller: controller, tab: .apps)
        })
        menu.addItem(.separator())

        let personaItem = NSMenuItem(title: "切换桌宠形象", action: nil, keyEquivalent: "")
        let personaSub = NSMenu()
        for persona in PetPersona.allCases {
            let item = makeMenuItem("\(persona.displayName) · \(persona.subtitle)") { [weak self] in
                controller.setPetPersona(persona)
                self?.viewModel?.quickHop()
            }
            item.state = controller.config.petPersona == persona ? .on : .off
            personaSub.addItem(item)
        }
        personaItem.submenu = personaSub
        menu.addItem(personaItem)

        let themeItem = NSMenuItem(title: "切换界面主题", action: nil, keyEquivalent: "")
        let themeSub = NSMenu()
        let radItem = makeMenuItem("✦ 绚烂 · 极光科技") { [weak self] in
            controller.setTheme(.radiant)
            self?.viewModel?.quickHop()
        }
        radItem.state = isRadiant ? .on : .off
        let serItem = makeMenuItem("◯ 宁静 · 宣纸浅瓷") { [weak self] in
            controller.setTheme(.serene)
            self?.viewModel?.quickHop()
        }
        serItem.state = isRadiant ? .off : .on
        themeSub.addItem(radItem)
        themeSub.addItem(serItem)
        themeItem.submenu = themeSub
        menu.addItem(themeItem)

        menu.addItem(.separator())
        menu.addItem(makeMenuItem("立即冻结闲置后台") { [weak self] in
            controller.freezeEligibleNow()
            self?.viewModel?.quickHop()
        })
        menu.addItem(makeMenuItem("全部唤醒") { [weak self] in
            controller.thawAll()
            self?.viewModel?.quickHop()
        })
        menu.addItem(.separator())
        menu.addItem(makeMenuItem("隐藏桌面小宠物") {
            controller.setShowDesktopPet(false)
            PetWindowController.shared.hide()
        })

        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    private func makeMenuItem(_ title: String, action: @escaping @MainActor () -> Void) -> NSMenuItem {
        let box = MenuActionBox(action: action)
        menuActionBoxes.append(box)
        let item = NSMenuItem(title: title, action: #selector(MenuActionBox.invoke), keyEquivalent: "")
        item.target = box
        item.representedObject = box
        return item
    }

    private func commitPosition() {
        guard let panel else { return }
        let visible = (panel.screen ?? screenContaining(panel.frame.origin) ?? NSScreen.main)?.visibleFrame ?? panel.frame
        let origin = clamp(panel.frame.origin, in: visible)
        if origin != panel.frame.origin {
            panel.setFrame(NSRect(origin: origin, size: panel.frame.size), display: true, animate: true)
        }
        controller?.savePetPosition(origin)
    }

    private func restoredOrigin(from config: MemNapConfig) -> CGPoint {
        if let x = config.petPositionX, let y = config.petPositionY {
            let saved = CGPoint(x: x, y: y)
            let screen = screenContaining(saved) ?? NSScreen.main ?? NSScreen.screens.first
            let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            return clamp(saved, in: visible)
        }
        let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return CGPoint(x: visible.maxX - Self.petSize.width - margin, y: visible.minY + margin)
    }

    private func screenContaining(_ origin: CGPoint) -> NSScreen? {
        let center = CGPoint(x: origin.x + Self.petSize.width / 2, y: origin.y + Self.petSize.height / 2)
        return NSScreen.screens.first { $0.frame.contains(center) || $0.frame.contains(origin) }
    }

    private func clamp(_ point: CGPoint, in visible: NSRect) -> CGPoint {
        let s = Self.petSize
        return CGPoint(
            x: min(max(point.x, visible.minX), visible.maxX - s.width),
            y: min(max(point.y, visible.minY), visible.maxY - s.height)
        )
    }
}

// MARK: - Native AppKit Panel, Hosting View & Hit Surface

/// Non-activating borderless panel that never steals focus or keyboard from the user's active app.
private final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// First-click responsive SwiftUI host for the speech bubble buttons.
private final class PetHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var needsPanelToBecomeKey: Bool { false }
}

@MainActor
private final class MenuActionBox: NSObject {
    let action: @MainActor () -> Void
    init(action: @escaping @MainActor () -> Void) { self.action = action }
    @objc func invoke() { action() }
}

/// Pure AppKit mouse surface permanently pinned over Nappy's body (never managed or torn down by SwiftUI).
private final class PetHitSurfaceView: NSView {
    var onClick: @MainActor () -> Void = {}
    var onDragBegan: @MainActor () -> Void = {}
    var onDragVelocity: @MainActor (CGFloat) -> Void = { _ in }
    var onDragEnded: @MainActor () -> Void = {}
    var onRightClick: @MainActor (NSEvent, NSView) -> Void = { _, _ in }

    private var downAt: NSPoint?
    private var originAtDown: NSPoint?
    private var lastX: CGFloat = 0
    private var dragging = false

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var needsPanelToBecomeKey: Bool { false }

    override func mouseDown(with event: NSEvent) {
        let m = NSEvent.mouseLocation
        downAt = m
        lastX = m.x
        originAtDown = window?.frame.origin
        dragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = downAt, let origin = originAtDown, let window else { return }
        let now = NSEvent.mouseLocation
        let dx = now.x - start.x
        let dy = now.y - start.y
        if !dragging {
            guard hypot(dx, dy) >= 4 else { return }
            dragging = true
            onDragBegan()
        }
        window.setFrameOrigin(NSPoint(x: origin.x + dx, y: origin.y + dy))
        let vx = now.x - lastX
        lastX = now.x
        onDragVelocity(vx)
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            downAt = nil
            originAtDown = nil
        }
        guard downAt != nil else { return }
        if dragging {
            dragging = false
            onDragEnded()
        } else {
            onClick()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClick(event, self)
    }
}
