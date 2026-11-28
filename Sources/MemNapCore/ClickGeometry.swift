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
    /// Uses closed screen bounds (`<= maxX`, `<= maxY`) so clicks at the exact top/right screen edges (Fitts's Law)
    /// are never dropped, while strictly NEVER overlapping standard app windows!
    public static func classifyZone(point: CGPoint, screens: [ScreenMetrics]) -> ScreenEdgeZone {
        guard let screen = screens.first(where: { s in
            let f = s.frame
            return point.x >= f.minX && point.x <= f.maxX && point.y >= f.minY && point.y <= f.maxY
        }) else {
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

/// Live awake menu bar status item discovered immediately to the left or right of a frozen dead-zone click.
public struct AwakeMenuBarNeighbor: Sendable, Equatable {
    public let bundleId: String
    public let minX: Double
    public let maxX: Double

    public init(bundleId: String, minX: Double, maxX: Double) {
        self.bundleId = bundleId.lowercased()
        self.minX = minX
        self.maxX = maxX
    }

    public var midX: Double { (minX + maxX) * 0.5 }
}

/// Shift-invariant, zero-hardcoding matcher for clicks that hit a frozen (`SIGSTOP`'d) top menu bar tray icon.
/// Because live AX succeeds on all awake icons AND empty menu bar space, this matcher is invoked ONLY when
/// live AX fails on a menu bar click — guaranteeing zero false wakes on awake icons or empty bar clicks.
public enum MenuBarTopologyMatcher {
    /// Resolves the single frozen app bundleId corresponding to a dead-zone menu bar click at `(clickX, clickY)`.
    ///
    /// Resolution priority:
    /// 1. **1D Active-Neighbor Bracket ("活跃邻居夹逼")**: Identifies the exact frozen app(s) sitting topologically
    ///    between the nearest live left and right awake menu bar neighbors (handling arbitrary sideways shifts
    ///    caused by any system or third-party icon appearing, disappearing, or resizing!). If `k >= 2` frozen apps
    ///    sit consecutively in the same dead gap, partitions `[gapLeft, gapRight]` proportionally by recorded widths.
    /// 2. **Anchor-Shift Delta Fallback**: Shifts cached rects by the median live displacement `Δx` of matching
    ///    awake neighbors and picks the single closest hit within `±24pt`.
    /// 3. **Direct Cached Rect Fallback**: Exact cached rect hit first, then closest within `±44pt`.
    public static func resolve(
        clickX: Double,
        clickY: Double,
        leftAwake: [AwakeMenuBarNeighbor],
        rightAwake: [AwakeMenuBarNeighbor],
        frozenRecords: [FrozenAppRecord]
    ) -> String? {
        let withMeta = frozenRecords.filter { $0.menuBar != nil }
        guard !withMeta.isEmpty else { return nil }

        var byKey: [String: FrozenAppRecord] = [:]
        for rec in withMeta {
            byKey[rec.bundleId.lowercased()] = rec
        }

        let leftSet = Set(leftAwake.map(\.bundleId))
        let rightSet = Set(rightAwake.map(\.bundleId))

        // Pass 1: Shift-invariant 1D topological bracket
        var bracket: [FrozenAppRecord] = []
        if !leftSet.isEmpty && !rightSet.isEmpty {
            bracket = withMeta.filter { rec in
                let key = rec.bundleId.lowercased()
                let reachesLeft = reaches(from: key, targets: leftSet, byKey: byKey, direction: .left)
                let reachesRight = reaches(from: key, targets: rightSet, byKey: byKey, direction: .right)
                guard reachesLeft && reachesRight else { return false }
                // Exclude apps strictly outside the bracket on either side
                let blockedLeft = reaches(from: key, targets: rightSet, byKey: byKey, direction: .left)
                let blockedRight = reaches(from: key, targets: leftSet, byKey: byKey, direction: .right)
                return !blockedLeft && !blockedRight
            }
        } else if leftSet.isEmpty && !rightSet.isEmpty {
            // Leftmost dead zone on the status bar (empty menu bar to the left)
            let raw = withMeta.filter { rec in
                let key = rec.bundleId.lowercased()
                let reachesRight = reaches(from: key, targets: rightSet, byKey: byKey, direction: .right)
                let blockedLeft = reaches(from: key, targets: rightSet, byKey: byKey, direction: .left)
                return reachesRight && !blockedLeft
            }
            let edgeOnly = raw.filter { rec in
                guard let m = rec.menuBar else { return false }
                return m.leftNeighbors.allSatisfy { byKey[$0] != nil }
            }
            bracket = edgeOnly.isEmpty ? raw : edgeOnly
        } else if !leftSet.isEmpty && rightSet.isEmpty {
            // Rightmost dead zone on the status bar
            let raw = withMeta.filter { rec in
                let key = rec.bundleId.lowercased()
                let reachesLeft = reaches(from: key, targets: leftSet, byKey: byKey, direction: .left)
                let blockedRight = reaches(from: key, targets: leftSet, byKey: byKey, direction: .right)
                return reachesLeft && !blockedRight
            }
            let edgeOnly = raw.filter { rec in
                guard let m = rec.menuBar else { return false }
                return m.rightNeighbors.allSatisfy { byKey[$0] != nil }
            }
            bracket = edgeOnly.isEmpty ? raw : edgeOnly
        }

        if !bracket.isEmpty {
            return pickFromBracket(
                bracket,
                clickX: clickX,
                leftEdgeX: leftAwake.first?.maxX,
                rightEdgeX: rightAwake.first?.minX
            )
        }

        // Pass 2: Median anchor-shift delta fallback (handles brand-new unknown neighbors on one side)
        let allAwake = leftAwake + rightAwake
        var deltas: [Double] = []
        for a in allAwake {
            for rec in withMeta {
                if let recordedX = rec.menuBar?.neighborAnchorX[a.bundleId] {
                    deltas.append(a.midX - recordedX)
                }
            }
        }
        if !deltas.isEmpty {
            deltas.sort()
            let shiftX = deltas[deltas.count / 2]
            if let hit = closestRectMatch(
                in: withMeta,
                clickX: clickX,
                clickY: clickY,
                shiftX: shiftX,
                toleranceX: 24.0
            ) {
                return hit
            }
        }

        // Pass 3: Direct cached rect fallback (exact hit first, then closest within ±44pt)
        if let exact = closestRectMatch(in: withMeta, clickX: clickX, clickY: clickY, shiftX: 0, toleranceX: 0) {
            return exact
        }
        return closestRectMatch(in: withMeta, clickX: clickX, clickY: clickY, shiftX: 0, toleranceX: 44.0)
    }

    private enum Direction { case left, right }

    private static func reaches(
        from startKey: String,
        targets: Set<String>,
        byKey: [String: FrozenAppRecord],
        direction: Direction
    ) -> Bool {
        var visited: Set<String> = [startKey]
        var queue: [String] = [startKey]
        var steps = 0

        while !queue.isEmpty && steps < 16 {
            let cur = queue.removeFirst()
            steps += 1
            guard let meta = byKey[cur]?.menuBar else { continue }
            let neighbors = (direction == .left) ? meta.leftNeighbors : meta.rightNeighbors
            for n in neighbors {
                let low = n.lowercased()
                if targets.contains(low) {
                    return true
                }
                if byKey[low] != nil && !visited.contains(low) {
                    visited.insert(low)
                    queue.append(low)
                }
            }
        }
        return false
    }

    private static func pickFromBracket(
        _ bracket: [FrozenAppRecord],
        clickX: Double,
        leftEdgeX: Double?,
        rightEdgeX: Double?
    ) -> String {
        let sorted = bracket.sorted { ($0.menuBar?.orderX ?? 0) < ($1.menuBar?.orderX ?? 0) }
        if sorted.count == 1 {
            return sorted[0].bundleId
        }
        let widths = sorted.map { max(20.0, $0.menuBar?.width ?? 32.0) }
        let totalW = widths.reduce(0, +)
        let gapLeft = leftEdgeX ?? (rightEdgeX.map { $0 - totalW } ?? (clickX - totalW * 0.5))
        let gapRight = rightEdgeX ?? (gapLeft + totalW)
        let span = max(1.0, gapRight - gapLeft)
        let t = min(max(0.0, (clickX - gapLeft) / span), 0.999999)

        var accum = 0.0
        for (idx, w) in widths.enumerated() {
            accum += w / totalW
            if t < accum {
                return sorted[idx].bundleId
            }
        }
        return sorted.last!.bundleId
    }

    private static func closestRectMatch(
        in records: [FrozenAppRecord],
        clickX: Double,
        clickY: Double,
        shiftX: Double,
        toleranceX: Double
    ) -> String? {
        var bestBundle: String?
        var bestDist = Double.greatestFiniteMagnitude
        for rec in records {
            guard let meta = rec.menuBar else { continue }
            for r in meta.rects {
                let maxY = max(44.0, r.y + r.height + 6.0)
                guard clickY >= 0 && clickY <= maxY else { continue }
                let minX = r.minX + shiftX - toleranceX
                let maxX = r.maxX + shiftX + toleranceX
                guard clickX >= minX && clickX <= maxX else { continue }
                let dist = abs(clickX - (r.midX + shiftX))
                if dist < bestDist {
                    bestDist = dist
                    bestBundle = rec.bundleId
                }
            }
        }
        return bestBundle
    }
}
