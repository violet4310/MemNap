import AppKit
import MemNapCore
import SwiftUI

/// Owns Nappy's floating, borderless, transparent, non-activating panel.
@MainActor
final class PetWindowController {
    static let shared = PetWindowController()

    static let petSize = CGSize(width: 288, height: 278)
    private let margin: CGFloat = 28
    private var panel: NSPanel?
    private weak var controller: AppController?

    private init() {}

    func syncVisibility(with controller: AppController) {
        guard controller.config.showDesktopPet else { hide(); return }
        let panel = ensurePanel(for: controller)
        guard !panel.isVisible else { return }
        panel.setFrameOrigin(restoredOrigin(from: controller.config))
        panel.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    // MARK: - Private

    private func ensurePanel(for controller: AppController) -> NSPanel {
        if let panel, self.controller === controller { return panel }
        panel?.orderOut(nil)
        self.controller = controller

        let p = PetFloatingPanel(
            contentRect: NSRect(origin: .zero, size: Self.petSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.isFloatingPanel = true
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true
        p.isMovable = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let hooks = PetWindowHooks(
            frame: { [weak self] in self?.panel?.frame },
            moveTo: { [weak self] origin in self?.panel?.setFrameOrigin(origin) },
            commit: { [weak self] in self?.commitPosition() }
        )
        let host = PetHostingView(rootView: DesktopPetView(controller: controller, hooks: hooks))
        host.frame = NSRect(origin: .zero, size: Self.petSize)
        host.autoresizingMask = [.width, .height]
        p.contentView = host

        panel = p
        return p
    }

    private func commitPosition() {
        guard let panel else { return }
        let visible = (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame
        let origin = clamp(panel.frame.origin, in: visible)
        if origin != panel.frame.origin {
            panel.setFrame(NSRect(origin: origin, size: panel.frame.size), display: true, animate: true)
        }
        controller?.savePetPosition(origin)
    }

    private func restoredOrigin(from config: MemNapConfig) -> CGPoint {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        guard let x = config.petPositionX, let y = config.petPositionY else {
            return CGPoint(x: visible.maxX - Self.petSize.width - margin, y: visible.minY + margin)
        }
        return clamp(CGPoint(x: x, y: y), in: visible)
    }

    private func clamp(_ point: CGPoint, in visible: NSRect) -> CGPoint {
        let s = Self.petSize
        return CGPoint(
            x: min(max(point.x, visible.minX), visible.maxX - s.width),
            y: min(max(point.y, visible.minY), visible.maxY - s.height)
        )
    }
}

/// Borderless non-activating panel that can still become key for first-click SwiftUI controls inside the bubble.
private final class PetFloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Lets the very first click land on Nappy even though the panel never activates the app.
private final class PetHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
