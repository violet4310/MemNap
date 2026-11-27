import CoreGraphics
import Foundation

/// Pure screen/surface geometry helpers for click-to-thaw classification (fully unit-testable).
public enum ClickGeometry {
    public struct ScreenMetrics: Sendable, Equatable {
        public let frame: CGRect
        public let visibleFrame: CGRect

        public init(frame: CGRect, visibleFrame: CGRect) {
            self.frame = frame
            self.visibleFrame = visibleFrame
        }
    }

    public enum ScreenEdgeZone: Sendable, Equatable {
        case menuBar
        case dockStrip
        case contentArea
    }

    /// Classifies an AppKit-coordinate point (origin bottom-left) against the containing screen's frame & visibleFrame.
    /// Strictly NEVER overlaps standard app windows (zero `+12px` overflow into bottom app inputs!).
    public static func classifyZone(point: CGPoint, screens: [ScreenMetrics]) -> ScreenEdgeZone {
        guard let screen = screens.first(where: { $0.frame.contains(point) }) else {
            return .contentArea
        }
        let f = screen.frame
        let vf = screen.visibleFrame

        // 1) Visible top macOS menu bar strip ONLY when macOS actually reserves top chrome (`vf.maxY < f.maxY`).
        //    When menu bar is auto-hidden or absent on a secondary display (`vf.maxY == f.maxY`), never invent a dead band
        //    that would swallow direct desktop-window click-to-thaw!
        if vf.maxY < f.maxY && point.y >= vf.maxY && point.y <= f.maxY {
            return .menuBar
        }

        // 2) Permanently visible Dock strip (strictly outside visibleFrame — never overlaps app windows!)
        if vf.minY > f.minY && point.y < vf.minY {
            return .dockStrip
        }
        if vf.minX > f.minX && point.x < vf.minX {
            return .dockStrip
        }
        if vf.maxX < f.maxX && point.x > vf.maxX {
            return .dockStrip
        }

        return .contentArea
    }

    /// Determines whether zero-permission Dock stall fallback is allowed to arm.
    /// Explicitly blocks right-clicks and clicks that landed on a standard application window!
    public static func shouldArmZeroPermDockFallback(
        isLeftClick: Bool,
        zone: ScreenEdgeZone,
        hitStandardAppWindow: Bool,
        hitAutoHiddenDockBar: Bool,
        accessibilityTrusted: Bool
    ) -> Bool {
        guard isLeftClick, !accessibilityTrusted, !hitStandardAppWindow else { return false }
        return zone == .dockStrip || hitAutoHiddenDockBar
    }
}
