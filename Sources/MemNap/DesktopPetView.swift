import AppKit
import MemNapCore
import SwiftUI

enum PetBubbleMode: Equatable {
    case hidden
    case popup(PetPopupEvent)
    case hub
}

/// Minimal Equatable snapshot of the desktop pet's visible state so `DesktopPetView` NEVER re-renders
/// on 5-second background telemetry polls unless a visual property of the pet actually changes!
struct PetRenderState: Equatable {
    var persona: PetPersona = .cyberBot
    var theme: AppTheme = .radiant
    var sleeping: Bool = false
    var stressed: Bool = false
    var clamshellActive: Bool = false
    var hasAlertDot: Bool = false
    var residualSleepDetected: Bool = false
    var screenAsleep: Bool = false
}

/// Reference-type ViewModel owned by `PetWindowController` so native AppKit click/drag/menu
/// handlers always mutate live state directly — with ZERO idle background timers, ZERO TimelineViews,
/// and ZERO idle poll view invalidations!
@MainActor
final class PetViewModel: ObservableObject {
    @Published var renderState = PetRenderState()
    @Published var isDragging = false
    @Published var tilt: Double = 0
    @Published var popLift: CGFloat = 0
    @Published var popScale: CGFloat = 1.0
    @Published var bubbleMode: PetBubbleMode = .hidden
    @Published var bubbleToken = 0
    @Published var hoveringBubble = false

    private var hopGeneration = 0

    func updateRenderState(_ next: PetRenderState) {
        if renderState != next {
            renderState = next
        }
        if next.screenAsleep && bubbleMode != .hidden {
            hideBubble()
        }
    }

    func tap() {
        quickHop(lift: -16, peakScale: 1.08)
        withAnimation(.spring(response: 0.30, dampingFraction: 0.78)) {
            bubbleMode = (bubbleMode == .hub) ? .hidden : .hub
        }
        if bubbleMode != .hidden { bubbleToken += 1 }
    }

    func showPopup(_ evt: PetPopupEvent) {
        guard !renderState.screenAsleep else { return }
        quickHop(lift: evt.kind == .alert ? -14 : -9, peakScale: 1.06)
        withAnimation(.spring(response: 0.30, dampingFraction: 0.78)) {
            bubbleMode = .popup(evt)
        }
        bubbleToken += 1
    }

    func hideBubble() {
        guard bubbleMode != .hidden else { return }
        withAnimation(.easeOut(duration: 0.16)) {
            bubbleMode = .hidden
        }
    }

    func dragBegan() {
        withAnimation(.spring(response: 0.22, dampingFraction: 0.68)) {
            isDragging = true
            bubbleMode = .hidden
        }
    }

    func dragVelocity(_ vx: CGFloat) {
        tilt = tilt * 0.75 + max(-14, min(14, -vx * 1.5)) * 0.25
    }

    func dragEnded() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.56)) {
            isDragging = false
            tilt = 0
        }
        quickHop(lift: -6, peakScale: 1.04)
    }

    func quickHop(lift: CGFloat = -10, peakScale: CGFloat = 1.05) {
        hopGeneration += 1
        let gen = hopGeneration
        withAnimation(.easeOut(duration: 0.11)) {
            popLift = lift
            popScale = peakScale
        }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(115))
            guard let self, self.hopGeneration == gen else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.58)) {
                self.popLift = 0
                self.popScale = 1.0
            }
        }
    }
}

/// Ultra-lightweight 0.00% idle-CPU Desktop Pet view.
/// Does NOT observe `AppController` at the root — only observes `PetViewModel` (which skips no-op polls!),
/// mounting `PetHubBubbleView(controller:)` ONLY during the brief seconds the user opens the recall hub.
struct DesktopPetView: View {
    let controller: AppController
    @ObservedObject var viewModel: PetViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let canvas = CGSize(width: 288, height: 278)
    private let petCenter = CGPoint(x: 144, y: 222)

    private var st: PetRenderState { viewModel.renderState }
    private var palette: ThemePalette { st.theme.palette }

    var body: some View {
        ZStack {
            // 1) Crisp 2D Anime/Manga Character (0.00% idle CPU, native AppKit PetHitSurfaceView sits above)
            ZStack {
                // Near-invisible 1/255 alpha cushion strictly behind the pet body so WindowServer
                // never drops clicks on thin ear tips / hair clips while keeping the upper bubble zone click-through.
                Capsule()
                    .fill(Color.black.opacity(0.004))
                    .frame(width: 88, height: 96)

                PetCharacterArt(
                    persona: st.persona,
                    theme: st.theme,
                    sleeping: st.sleeping,
                    stressed: st.stressed,
                    isDragging: viewModel.isDragging,
                    clamshellActive: st.clamshellActive
                )
                .scaleEffect(reduceMotion ? 1.0 : viewModel.popScale, anchor: .bottom)
                .offset(y: reduceMotion ? 0 : viewModel.popLift)
                .rotationEffect(.degrees(viewModel.tilt), anchor: .bottom)
            }
            .frame(width: 96, height: 100)
            .position(petCenter)
            .allowsHitTesting(false)

            // 2) Unread alert dot on pet's top-right when bubble is hidden
            if viewModel.bubbleMode == .hidden && st.hasAlertDot {
                Circle()
                    .fill(palette.alertFg)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                    .shadow(color: palette.alertFg.opacity(0.75), radius: 3)
                    .position(x: petCenter.x + 30, y: petCenter.y - 36)
                    .allowsHitTesting(false)
            }

            // 3) Floating Speech Bubble strictly in the upper zone (y: 5..163, above PetHitSurfaceView!)
            if viewModel.bubbleMode != .hidden {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bubbleCard
                        .onHover { inside in
                            viewModel.hoveringBubble = inside
                            if !inside { viewModel.bubbleToken += 1 }
                        }
                }
                .frame(width: 268, height: 158, alignment: .bottom)
                .position(x: canvas.width / 2, y: 84)
                .transition(.scale(scale: 0.78, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .task(id: viewModel.bubbleToken) { await bubbleTimeout() }
    }

    // MARK: - Smart Speech Bubble (Auto-Popups & Click-to-Recall Hub)

    @ViewBuilder
    private var bubbleCard: some View {
        let r = palette.effectiveRadius(14)
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        let hasHard = palette.hardShadowOffset != .zero
        VStack(alignment: .leading, spacing: 6) {
            switch viewModel.bubbleMode {
            case .hidden:
                EmptyView()
            case .popup(let evt):
                popupContent(evt)
            case .hub:
                PetHubBubbleView(controller: controller, viewModel: viewModel)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .frame(maxWidth: 264, alignment: .leading)
        .background {
            ZStack {
                if !hasHard { shape.fill(.ultraThinMaterial) }
                shape.fill(palette.cardElevatedFill.opacity(palette.isDark ? 0.94 : 0.97))
            }
            .shadow(
                color: hasHard ? palette.cardShadow : .black.opacity(palette.isDark ? 0.34 : 0.14),
                radius: hasHard ? 0 : 8,
                x: hasHard ? palette.hardShadowOffset.width : 0,
                y: hasHard ? palette.hardShadowOffset.height : 3
            )
        }
        .overlay(shape.strokeBorder(palette.cardBorderGradient, lineWidth: max(1.0, palette.cardBorderWidth)))
        .fontDesign(palette.fontDesign)
        .preferredColorScheme(palette.colorScheme)
    }

    private func popupContent(_ evt: PetPopupEvent) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: popupIcon(evt.kind))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(evt.kind == .alert ? palette.alertFg : palette.accentPrimary)
                Text(evt.title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(2)
                Spacer(minLength: 2)
                Button {
                    viewModel.hideBubble()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(palette.textTertiary)
                        .padding(2)
                }
                .buttonStyle(.plain)
            }

            if let detail = evt.detail, !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(2)
            }

            if let alert = evt.alert {
                HStack(spacing: 6) {
                    if alert.suggestRestart {
                        PetHudPillButton(title: "温和重启", icon: "arrow.clockwise", tint: palette.alertFg, viewModel: viewModel) {
                            controller.restartApp(bundleId: alert.bundleId)
                            viewModel.hideBubble()
                        }
                    }
                    PetHudPillButton(title: "忽略", icon: "checkmark", tint: palette.textSecondary, viewModel: viewModel) {
                        controller.dismissAlert(alert.id)
                        viewModel.hideBubble()
                    }
                    Spacer()
                    PetHudPillButton(title: "主界面", icon: "macwindow", tint: palette.accentPrimary, viewModel: viewModel) {
                        AppWindowRouter.shared.openDashboard(controller: controller)
                    }
                }
            } else if st.residualSleepDetected {
                PetHudPillButton(title: "一键恢复正常休眠", icon: "moon.zzz.fill", tint: palette.alertFg, viewModel: viewModel) {
                    controller.restoreResidualSleep()
                    viewModel.hideBubble()
                }
            }
        }
    }

    private func popupIcon(_ kind: PetPopupEvent.Kind) -> String {
        switch kind {
        case .alert: return "exclamationmark.triangle.fill"
        case .freeze: return "snowflake"
        case .clamshell: return "moon.zzz.fill"
        case .info: return "sparkles"
        }
    }

    private func bubbleTimeout() async {
        guard viewModel.bubbleMode != .hidden else { return }
        let waitSec: Double = if case .popup = viewModel.bubbleMode { 7.5 } else { 7.0 }
        guard (try? await Task.sleep(for: .seconds(waitSec))) != nil else { return }
        guard !viewModel.hoveringBubble else { return }
        withAnimation(.easeInOut(duration: 0.22)) { viewModel.bubbleMode = .hidden }
    }
}

/// Mounted ONLY while the user opens the pet's click-to-recall hub bubble, so live telemetry updates
/// never invalidate the idle pet view when the bubble is closed!
private struct PetHubBubbleView: View {
    @ObservedObject var controller: AppController
    let viewModel: PetViewModel

    private var palette: ThemePalette { controller.config.theme.palette }

    var body: some View {
        let s = controller.system
        let pct = s.totalRAMGB > 0 ? Int((s.usedRAMGB / s.totalRAMGB * 100).rounded()) : 0

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Circle().fill(palette.pressureColor(s.pressure)).frame(width: 6.5, height: 6.5)
                Text("RAM \(pct)% · Swap \(s.swapUsedGB, format: .number.precision(.fractionLength(1)))G")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if !controller.frozenRecords.isEmpty {
                    Text("冻 \(controller.frozenRecords.count)")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 5).padding(.vertical, 1.5)
                        .background(palette.frozenBg, in: Capsule())
                        .foregroundStyle(palette.frozenFg)
                }
            }

            if controller.clamshellStatus.active {
                HStack(spacing: 5) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(palette.clamshellFg)
                    Text(clamshellShortLabel)
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.clamshellFg)
                    Spacer()
                    PetHudPillButton(title: "关闭", icon: "xmark", tint: palette.clamshellFg, viewModel: viewModel) {
                        controller.disableClosedLid()
                    }
                }
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(palette.clamshellBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else if controller.clamshellStatus.residualSleepDisabledDetected {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(palette.alertFg)
                    Text("合盖休眠残留禁用")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(palette.alertFg)
                    Spacer()
                    PetHudPillButton(title: "恢复", icon: "moon.fill", tint: palette.alertFg, viewModel: viewModel) {
                        controller.restoreResidualSleep()
                    }
                }
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(palette.alertBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if let alert = controller.alerts.first {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Image(systemName: alert.kind == .runawayCPU ? "flame.fill" : "exclamationmark.circle.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(palette.alertFg)
                        Text(alert.title)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                        if controller.alerts.count > 1 {
                            Text("+\(controller.alerts.count - 1)")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(palette.alertFg)
                        }
                    }
                    HStack(spacing: 5) {
                        if alert.suggestRestart {
                            PetHudPillButton(title: "温和重启", icon: "arrow.clockwise", tint: palette.alertFg, viewModel: viewModel) {
                                controller.restartApp(bundleId: alert.bundleId)
                            }
                        }
                        PetHudPillButton(title: "忽略", icon: "xmark", tint: palette.textSecondary, viewModel: viewModel) {
                            controller.dismissAlert(alert.id)
                        }
                    }
                }
                .padding(.horizontal, 7).padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.alertBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 5) {
                PetHudPillButton(title: "冻结后台", icon: "snowflake", tint: palette.frozenFg, viewModel: viewModel) {
                    controller.freezeEligibleNow()
                }
                PetHudPillButton(title: "全唤醒", icon: "sun.max.fill", tint: palette.accentPrimary, viewModel: viewModel) {
                    controller.thawAll()
                }
                Spacer(minLength: 0)
                PetHudPillButton(title: "主界面", icon: "macwindow", tint: palette.textSecondary, viewModel: viewModel) {
                    AppWindowRouter.shared.openDashboard(controller: controller)
                }
            }
        }
    }

    private var clamshellShortLabel: String {
        if let exp = controller.clamshellStatus.expiresAt {
            let rem = max(0, Int(exp - Date().timeIntervalSince1970))
            return "合盖运行 · 剩 \(rem / 3600)h\(String(format: "%02d", (rem % 3600) / 60))m"
        }
        return "合盖运行护航中"
    }
}

private struct PetHudPillButton: View {
    let title: String
    let icon: String
    let tint: Color
    let viewModel: PetViewModel
    let action: () -> Void

    var body: some View {
        Button {
            action()
            viewModel.quickHop(lift: -8, peakScale: 1.04)
            viewModel.bubbleToken += 1
        } label: {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 8.5, weight: .bold))
                Text(title)
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
            }
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(tint.opacity(0.18)))
            .foregroundStyle(tint)
        }
        .buttonStyle(.plain)
    }
}
