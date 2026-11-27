import AppKit
import MemNapCore
import SwiftUI

/// Window plumbing injected by `PetWindowController`, so the view never touches `NSPanel` directly.
struct PetWindowHooks {
    var frame: @MainActor () -> CGRect?
    var moveTo: @MainActor (CGPoint) -> Void
    var commit: @MainActor () -> Void
}

private enum PetBubbleMode: Equatable {
    case hidden
    case popup(PetPopupEvent)
    case hub
}

struct DesktopPetView: View {
    @ObservedObject var controller: AppController
    let hooks: PetWindowHooks

    @State private var blinking = false
    @State private var breathingUp = false
    @State private var isDragging = false
    @State private var tilt: Double = 0
    @State private var bounceKind: Bounce = .jump
    @State private var bounceTrigger = 0
    @State private var burstStart: Date?
    @State private var gazeOffset: CGSize = .zero
    @State private var bubbleMode: PetBubbleMode = .hidden
    @State private var bubbleToken = 0
    @State private var hoveringBubble = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let canvas = CGSize(width: 288, height: 278)
    private let petCenter = CGPoint(x: 144, y: 222)

    private var palette: ThemePalette { controller.config.theme.palette }
    private var radiant: Bool { if case .radiant = controller.config.theme { true } else { false } }
    private var sleeping: Bool { !controller.frozenRecords.isEmpty }
    private var stressed: Bool { if case .normal = controller.system.pressure { false } else { true } }

    var body: some View {
        // Stable permanent ZStack: NEVER wrap the interactive pet inside `if/else TimelineView`
        // so clicking NEVER tears down the view subtree or cancels animations/gestures!
        ZStack {
            // 1) Isolated click-burst particles (TimelineView runs ONLY for 0.9s after click, zero hit-testing)
            if !reduceMotion, let start = burstStart {
                PetBurstLayer(start: start, radiant: radiant)
                    .position(petCenter)
                    .allowsHitTesting(false)
            }

            // 2) Interactive Pet body (zero-CPU GPU CoreAnimation breathing when idle)
            petView
                .position(petCenter)

            // 3) Isolated Zzz floating layer (zero hit-testing)
            if sleeping && !isDragging {
                PetZzzLayer(color: palette.frozenFg, reduceMotion: reduceMotion)
                    .position(petCenter)
                    .allowsHitTesting(false)
            }

            // 4) Isolated orbiting moon layer for active Clamshell mode (zero hit-testing)
            if controller.clamshellStatus.active {
                PetMoonLayer(
                    center: petCenter,
                    color: palette.clamshellFg,
                    radiant: radiant,
                    reduceMotion: reduceMotion
                )
                .allowsHitTesting(false)
            }

            // 5) Unread alert dot on pet's top-right when bubble is hidden
            if bubbleMode == .hidden && (!controller.alerts.isEmpty || controller.clamshellStatus.residualSleepDisabledDetected) {
                Circle()
                    .fill(palette.alertFg)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                    .shadow(color: palette.alertFg.opacity(0.8), radius: 4)
                    .position(x: petCenter.x + 28, y: petCenter.y - 34)
                    .allowsHitTesting(false)
            }

            // 6) Floating Speech Bubble strictly positioned in the upper zone (NEVER overlaps pet hitbox!)
            if bubbleMode != .hidden {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bubbleCard
                        .onHover { inside in
                            hoveringBubble = inside
                            if !inside { bubbleToken += 1 }
                        }
                }
                .frame(width: 268, height: 158, alignment: .bottom)
                .position(x: canvas.width / 2, y: 84)
                .transition(.scale(scale: 0.72, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                breathingUp = true
            }
        }
        .onChange(of: controller.latestPetPopup?.id) { _, _ in
            guard let evt = controller.latestPetPopup else { return }
            bounce(evt.kind == .alert ? .jump : .hop)
            if evt.kind == .alert {
                burstStart = Date()
                scheduleBurstClear()
            }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.76)) {
                bubbleMode = .popup(evt)
            }
            bubbleToken += 1
        }
        .task { await blinkLoop() }
        .task { await gazeLoop() }
        .task(id: stressed) { await hopLoop() }
        .task(id: bubbleToken) { await bubbleTimeout() }
    }

    // MARK: - Smart Speech Bubble (Auto-Popups & Click-to-Recall Hub)

    @ViewBuilder
    private var bubbleCard: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 6) {
            switch bubbleMode {
            case .hidden:
                EmptyView()
            case .popup(let evt):
                popupContent(evt)
            case .hub:
                hubContent
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .frame(maxWidth: 264, alignment: .leading)
        .background {
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(radiant ? Color(hex: 0x0D1122, opacity: 0.88) : Color(hex: 0xFAF8F4, opacity: 0.95))
            }
        }
        .overlay(shape.strokeBorder(palette.accentPrimary.opacity(0.45), lineWidth: 0.85))
        .shadow(color: .black.opacity(radiant ? 0.36 : 0.14), radius: 10, y: 4)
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
                    withAnimation(.easeOut(duration: 0.18)) { bubbleMode = .hidden }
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
                        hudButton("温和重启", icon: "arrow.clockwise", tint: palette.alertFg) {
                            controller.restartApp(bundleId: alert.bundleId)
                            withAnimation { bubbleMode = .hidden }
                        }
                    }
                    hudButton("忽略", icon: "checkmark", tint: palette.textSecondary) {
                        controller.dismissAlert(alert.id)
                        withAnimation { bubbleMode = .hidden }
                    }
                    Spacer()
                    hudButton("主界面", icon: "macwindow", tint: palette.accentPrimary) {
                        AppWindowRouter.shared.openDashboard(controller: controller)
                    }
                }
            } else if controller.clamshellStatus.residualSleepDisabledDetected {
                hudButton("一键恢复正常休眠", icon: "moon.zzz.fill", tint: palette.alertFg) {
                    controller.restoreResidualSleep()
                    withAnimation { bubbleMode = .hidden }
                }
            }
        }
    }

    private var hubContent: some View {
        let s = controller.system
        let pct = s.totalRAMGB > 0 ? Int((s.usedRAMGB / s.totalRAMGB * 100).rounded()) : 0

        return VStack(alignment: .leading, spacing: 6) {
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
                    hudButton("关闭", icon: "xmark", tint: palette.clamshellFg) {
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
                    hudButton("恢复", icon: "moon.fill", tint: palette.alertFg) {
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
                            hudButton("温和重启", icon: "arrow.clockwise", tint: palette.alertFg) {
                                controller.restartApp(bundleId: alert.bundleId)
                            }
                        }
                        hudButton("忽略", icon: "xmark", tint: palette.textSecondary) {
                            controller.dismissAlert(alert.id)
                        }
                    }
                }
                .padding(.horizontal, 7).padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.alertBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 5) {
                hudButton("冻结后台", icon: "snowflake", tint: palette.frozenFg) { _ = controller.freezeEligibleNow() }
                hudButton("全唤醒", icon: "sun.max.fill", tint: palette.accentPrimary) { controller.thawAll() }
                Spacer(minLength: 0)
                hudButton("主界面", icon: "macwindow", tint: palette.textSecondary) {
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

    private func popupIcon(_ kind: PetPopupEvent.Kind) -> String {
        switch kind {
        case .alert: return "exclamationmark.triangle.fill"
        case .freeze: return "snowflake"
        case .clamshell: return "moon.zzz.fill"
        case .info: return "sparkles"
        }
    }

    private func hudButton(_ title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            action()
            bounce(.hop)
            bubbleToken += 1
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

    // MARK: - Pet Character

    private var petView: some View {
        let breathe: Double = reduceMotion ? 0 : (breathingUp ? 1.0 : -1.0)
        let floatY = radiant ? 2.6 * breathe - 2 : 1.5 * breathe

        return ZStack {
            Ellipse()
                .fill(RadialGradient(colors: [shadowTint, shadowTint.opacity(0)], center: .center, startRadius: 0, endRadius: 26))
                .frame(width: 54, height: 10)
                .scaleEffect(1 - 0.06 * breathe)
                .offset(y: 37)
            ZStack {
                if radiant { radiantBody(breathe: breathe) } else { sereneBody(breathe: breathe) }
                face(gaze: isDragging || sleeping || reduceMotion ? .zero : gazeOffset).offset(y: 4)
                if stressed {
                    SweatDrop()
                        .fill(LinearGradient(colors: [.white, Color(red: 0.55, green: 0.82, blue: 1)], startPoint: .top, endPoint: .bottom))
                        .overlay(SweatDrop().stroke(Color.white.opacity(0.7), lineWidth: 0.5))
                        .frame(width: 6, height: 9)
                        .offset(x: 25, y: -17 + breathe * 1.2)
                }
            }
            .frame(width: 64, height: 66)
            .scaleEffect(x: 1 - 0.012 * breathe, y: 1 + 0.018 * breathe, anchor: .bottom)
            .rotationEffect(.degrees(tilt), anchor: .bottom)
            .keyframeAnimator(initialValue: PetMotion(), trigger: bounceTrigger) { view, m in
                view.scaleEffect(x: m.sx, y: m.sy, anchor: .bottom).offset(y: m.y)
            } keyframes: { _ in
                let s = bounceKind.spec
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: 0.09)
                    CubicKeyframe(s.lift, duration: 0.2)
                    CubicKeyframe(0, duration: 0.17)
                    SpringKeyframe(0, duration: 0.36)
                }
                KeyframeTrack(\.sy) {
                    CubicKeyframe(s.squash, duration: 0.09)
                    SpringKeyframe(s.stretch, duration: 0.2)
                    CubicKeyframe(1, duration: 0.17)
                    CubicKeyframe(s.land, duration: 0.08)
                    SpringKeyframe(1, duration: 0.28, spring: .bouncy)
                }
                KeyframeTrack(\.sx) {
                    CubicKeyframe(2 - s.squash, duration: 0.09)
                    SpringKeyframe(2 - s.stretch, duration: 0.2)
                    CubicKeyframe(1, duration: 0.17)
                    CubicKeyframe(2 - s.land, duration: 0.08)
                    SpringKeyframe(1, duration: 0.28, spring: .bouncy)
                }
            }
            .offset(y: floatY)
        }
        .frame(width: 96, height: 100)
        .overlay {
            PetMouseSurface(
                onClick: { tap() },
                onDragBegan: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                        isDragging = true
                        bubbleMode = .hidden
                    }
                },
                onDragVelocity: { vx in
                    tilt = tilt * 0.75 + max(-16, min(16, -vx * 1.8)) * 0.25
                },
                onDragEnded: {
                    hooks.commit()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
                        isDragging = false
                        tilt = 0
                    }
                    bounce(.land)
                },
                onRightClick: { event, view in
                    popContextMenu(event: event, in: view)
                }
            )
        }
    }

    private var shadowTint: Color { radiant ? Color.napCyan.opacity(0.32) : Color.black.opacity(0.14) }

    private func radiantBody(breathe: Double) -> some View {
        ZStack {
            Capsule()
                .fill(LinearGradient(colors: [.napCyan.opacity(0.9), .napViolet.opacity(0.3)], startPoint: .top, endPoint: .bottom))
                .frame(width: 1.6, height: 10).offset(y: -38)
            Circle()
                .fill(RadialGradient(colors: [.white, .napCyan], center: .center, startRadius: 0, endRadius: 4))
                .frame(width: 7, height: 7)
                .shadow(color: .napCyan, radius: 4)
                .offset(y: -45 + breathe * 1.4)
            MochiShape()
                .fill(RadialGradient(colors: [Color(red: 0.8, green: 0.98, blue: 1), .napCyan, .napViolet, Color(red: 0.36, green: 0.24, blue: 0.82)],
                                     center: UnitPoint(x: 0.36, y: 0.3), startRadius: 1, endRadius: 64))
                .overlay(MochiShape().stroke(LinearGradient(colors: [.white.opacity(0.85), .napViolet.opacity(0.25)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
                .shadow(color: .napViolet.opacity(0.45), radius: 12, y: 2)
                .shadow(color: .napCyan.opacity(0.35 + 0.12 * breathe), radius: 6)
            GlossArc()
                .stroke(LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0)], startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 30, height: 10).offset(x: -7, y: -21)
            Circle().fill(Color.white.opacity(0.85)).frame(width: 3.5, height: 3.5).offset(x: 14, y: -21)
        }
    }

    private func sereneBody(breathe: Double) -> some View {
        ZStack {
            ZStack {
                Capsule().fill(Color.napSage).frame(width: 1.4, height: 7).offset(y: 3)
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(red: 0.74, green: 0.82, blue: 0.7), .napSage], startPoint: .top, endPoint: .bottom))
                        .frame(width: 10, height: 5.5)
                        .rotationEffect(.degrees(-28 * side))
                        .offset(x: 5 * side, y: -1)
                }
            }
            .rotationEffect(.degrees(breathe * 5), anchor: .bottom)
            .offset(y: -37)
            MochiShape()
                .fill(LinearGradient(colors: [.napCream, .napCreamDeep], startPoint: .top, endPoint: .bottom))
                .overlay(MochiShape().stroke(Color.napSage.opacity(0.75), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
            GlossArc()
                .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 26, height: 9).offset(x: -8, y: -21)
        }
    }

    private func face(gaze: CGSize) -> some View {
        let ink: Color = radiant ? .white : .napInk
        let blush: Color = radiant ? .napMagenta : .napPeach
        let a = stressed ? 0.8 : 0.45
        return ZStack {
            ZStack {
                eye(left: true, ink: ink).offset(x: -11, y: -4)
                eye(left: false, ink: ink).offset(x: 11, y: -4)
            }
            .offset(gaze)
            ForEach([-19.0, 19.0], id: \.self) { x in
                Ellipse()
                    .fill(RadialGradient(colors: [blush.opacity(a), blush.opacity(0)], center: .center, startRadius: 0, endRadius: stressed ? 7 : 5.5))
                    .frame(width: stressed ? 14 : 11, height: stressed ? 8 : 6)
                    .offset(x: x, y: 5)
            }
            if stressed || isDragging {
                Ellipse().fill(ink.opacity(0.85)).frame(width: 4, height: 3.6).offset(y: 6)
            } else {
                SmileArc().stroke(ink.opacity(0.85), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                    .frame(width: 6, height: 2.5).offset(y: 5)
            }
        }
    }

    @ViewBuilder private func eye(left: Bool, ink: Color) -> some View {
        if isDragging {
            Chevron(pointsRight: left)
                .stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: 5.5, height: 8)
        } else if sleeping {
            SmileArc().stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 9, height: 3.5)
        } else if radiant {
            Capsule().fill(Color.white).frame(width: 6.5, height: 11)
                .shadow(color: .napCyan, radius: 3)
                .scaleEffect(y: blinking ? 0.12 : 1)
        } else {
            Ellipse().fill(Color.napInk).frame(width: 7, height: 8)
                .overlay(Circle().fill(Color.white).frame(width: 2.2, height: 2.2).offset(x: 1.4, y: -1.6))
                .scaleEffect(y: blinking ? 0.12 : 1)
        }
    }

    private func gaze() -> CGSize {
        guard let f = hooks.frame() else { return .zero }
        let m = NSEvent.mouseLocation
        let dx = m.x - (f.minX + petCenter.x), dy = (f.maxY - petCenter.y) - m.y
        let d = hypot(dx, dy)
        guard d > 1, d < 360 else { return .zero }
        let k = min(d / 140, 1) * 2.6 / d
        return CGSize(width: dx * k, height: dy * k)
    }

    // MARK: - Native AppKit Context Menu (guaranteed on borderless NSPanel)

    private func popContextMenu(event: NSEvent, in view: NSView) {
        let menu = NSMenu()

        menu.addItem(makeMenuItem("打开 MemNap 主界面") {
            AppWindowRouter.shared.openDashboard(controller: controller)
        })
        menu.addItem(makeMenuItem("全部应用规则与设置…") {
            AppWindowRouter.shared.openSettings(controller: controller, tab: .apps)
        })
        menu.addItem(.separator())

        let themeItem = NSMenuItem(title: "切换主题", action: nil, keyEquivalent: "")
        let themeSub = NSMenu()
        let radItem = makeMenuItem("✦ 绚烂 · 极光科技") { switchTheme(.radiant) }
        radItem.state = radiant ? .on : .off
        let serItem = makeMenuItem("◯ 宁静 · 宣纸浅瓷") { switchTheme(.serene) }
        serItem.state = radiant ? .off : .on
        themeSub.addItem(radItem)
        themeSub.addItem(serItem)
        themeItem.submenu = themeSub
        menu.addItem(themeItem)

        menu.addItem(.separator())
        menu.addItem(makeMenuItem("立即冻结闲置后台") {
            _ = controller.freezeEligibleNow()
            bounce(.hop)
        })
        menu.addItem(makeMenuItem("全部唤醒") {
            controller.thawAll()
            bounce(.hop)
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
        let item = NSMenuItem(title: title, action: #selector(MenuActionBox.invoke), keyEquivalent: "")
        item.target = box
        item.representedObject = box // retains target while menu is open
        return item
    }

    // MARK: - Interaction

    private func tap() {
        bounce(.jump)
        burstStart = Date()
        scheduleBurstClear()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.74)) {
            if bubbleMode == .hub {
                bubbleMode = .hidden
            } else {
                bubbleMode = .hub
            }
        }
        if bubbleMode != .hidden { bubbleToken += 1 }
    }

    private func scheduleBurstClear() {
        let startStamp = burstStart
        Task {
            try? await Task.sleep(for: .milliseconds(950))
            if burstStart == startStamp { burstStart = nil }
        }
    }

    private func bounce(_ kind: Bounce) {
        guard !reduceMotion else { return }
        bounceKind = kind
        bounceTrigger += 1
    }

    private func switchTheme(_ theme: AppTheme) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { controller.setTheme(theme) }
        bounce(.hop)
    }

    private func blinkLoop() async {
        while await nap(Double.random(in: 2.8...5.0)) {
            guard !reduceMotion else { continue }
            await blinkOnce()
            if Double.random(in: 0...1) < 0.25, await nap(0.14) { await blinkOnce() }
        }
    }

    private func blinkOnce() async {
        withAnimation(.easeIn(duration: 0.07)) { blinking = true }
        _ = await nap(0.09)
        withAnimation(.easeOut(duration: 0.12)) { blinking = false }
    }

    private func gazeLoop() async {
        while await nap(0.22) {
            guard !reduceMotion, !isDragging, !sleeping else {
                if gazeOffset != .zero {
                    withAnimation(.easeOut(duration: 0.2)) { gazeOffset = .zero }
                }
                continue
            }
            let next = gaze()
            if abs(next.width - gazeOffset.width) > 0.15 || abs(next.height - gazeOffset.height) > 0.15 {
                withAnimation(.easeOut(duration: 0.18)) { gazeOffset = next }
            }
        }
    }

    private func hopLoop() async {
        guard stressed else { return }
        while await nap(Double.random(in: 3.2...5.5)) {
            if !isDragging && !reduceMotion {
                bounce(.hop)
            }
        }
    }

    private func bubbleTimeout() async {
        guard bubbleMode != .hidden else { return }
        let waitSec: Double = if case .popup = bubbleMode { 7.5 } else { 7.0 }
        guard await nap(waitSec) else { return }
        guard !hoveringBubble else { return }
        withAnimation(.easeInOut(duration: 0.25)) { bubbleMode = .hidden }
    }

    private func nap(_ seconds: Double) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}

// MARK: - Isolated Animated Effect Subviews (never unmount the pet!)

private struct PetBurstLayer: View {
    let start: Date
    let radiant: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 32.0)) { ctx in
            let p = ctx.date.timeIntervalSince(start) / 0.9
            if p >= 0, p < 1 {
                let e = 1 - pow(1 - p, 3)
                if radiant {
                    ZStack {
                        Circle().stroke(Color.napCyan.opacity(0.8 * (1 - p)), lineWidth: 2.5 * (1 - p) + 0.3)
                            .frame(width: 30 + 90 * e, height: 30 + 90 * e)
                        ForEach(0..<10, id: \.self) { i in
                            let a = Double(i) / 10 * .pi * 2 + 0.35
                            let r = (16 + 40 * e) * (i.isMultiple(of: 2) ? 1 : 0.78)
                            let c = [Color.napCyan, .napViolet, .napMagenta][i % 3]
                            Circle().fill(c).frame(width: 5 * (1 - p) + 1.5, height: 5 * (1 - p) + 1.5)
                                .shadow(color: c, radius: 4)
                                .offset(x: cos(a) * r, y: sin(a) * r)
                                .opacity(1 - p * p)
                        }
                    }
                } else {
                    ZStack {
                        ForEach(0..<2, id: \.self) { k in
                            let q = min(max((p - Double(k) * 0.22) / 0.78, 0), 1)
                            Ellipse().stroke(Color.napSage.opacity((1 - q) * 0.75), lineWidth: 1.3)
                                .frame(width: 40 + 90 * q, height: (40 + 90 * q) * 0.3)
                        }
                    }
                    .offset(y: 37)
                }
            }
        }
    }
}

private struct PetZzzLayer: View {
    let color: Color
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 : (1.0 / 12.0))) { ctx in
            let t = reduceMotion ? 0 : ctx.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let ph = ((reduceMotion ? 0.45 : t * 0.38) + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                    Text(i == 2 ? "Z" : "z")
                        .font(.system(size: 8 + ph * 7, weight: .heavy, design: .rounded))
                        .foregroundStyle(color)
                        .offset(x: 22 + ph * 14 + sin(ph * 6) * 2, y: -38 - ph * 34)
                        .opacity(sin(ph * .pi))
                }
            }
        }
    }
}

private struct PetMoonLayer: View {
    let center: CGPoint
    let color: Color
    let radiant: Bool
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 : (1.0 / 12.0))) { ctx in
            let t = reduceMotion ? 0 : ctx.date.timeIntervalSinceReferenceDate
            let a = t * 1.05
            Image(systemName: "moon.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
                .rotationEffect(.degrees(-20 + sin(a) * 12))
                .shadow(color: radiant ? .napCyan : .white, radius: 4)
                .scaleEffect(0.88 + 0.12 * sin(a))
                .position(x: center.x + cos(a) * 34, y: center.y - 52 + sin(a) * 6)
        }
    }
}

// MARK: - Native AppKit Mouse Surface (guaranteed first-click, drag, and right-click on borderless NSPanel)

@MainActor
private final class MenuActionBox: NSObject {
    let action: @MainActor () -> Void
    init(action: @escaping @MainActor () -> Void) { self.action = action }
    @objc func invoke() { action() }
}

private struct PetMouseSurface: NSViewRepresentable {
    var onClick: () -> Void
    var onDragBegan: () -> Void
    var onDragVelocity: (CGFloat) -> Void
    var onDragEnded: () -> Void
    var onRightClick: (NSEvent, NSView) -> Void

    final class SurfaceView: NSView {
        var onClick: () -> Void = {}
        var onDragBegan: () -> Void = {}
        var onDragVelocity: (CGFloat) -> Void = { _ in }
        var onDragEnded: () -> Void = {}
        var onRightClick: (NSEvent, NSView) -> Void = { _, _ in }

        private var downAt: NSPoint?
        private var originAtDown: NSPoint?
        private var lastX: CGFloat = 0
        private var dragging = false

        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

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

    func makeNSView(context: Context) -> SurfaceView {
        let v = SurfaceView()
        sync(v)
        return v
    }

    func updateNSView(_ nsView: SurfaceView, context: Context) {
        sync(nsView)
    }

    private func sync(_ v: SurfaceView) {
        v.onClick = onClick
        v.onDragBegan = onDragBegan
        v.onDragVelocity = onDragVelocity
        v.onDragEnded = onDragEnded
        v.onRightClick = onRightClick
    }
}

// MARK: - Support types

private struct PetMotion { var y: CGFloat = 0; var sx: CGFloat = 1; var sy: CGFloat = 1 }

private enum Bounce {
    case jump, hop, land
    var spec: (lift: CGFloat, squash: CGFloat, stretch: CGFloat, land: CGFloat) {
        switch self {
        case .jump: (-28, 0.8, 1.14, 0.86)
        case .hop: (-12, 0.9, 1.06, 0.93)
        case .land: (0, 0.82, 1.04, 0.95)
        }
    }
}

private struct MochiShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + h * 0.64), control1: CGPoint(x: r.minX + w * 0.86, y: r.minY), control2: CGPoint(x: r.maxX, y: r.minY + h * 0.3))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.maxX, y: r.minY + h * 0.93), control2: CGPoint(x: r.minX + w * 0.8, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.minX, y: r.minY + h * 0.64), control1: CGPoint(x: r.minX + w * 0.2, y: r.maxY), control2: CGPoint(x: r.minX, y: r.minY + h * 0.93))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY), control1: CGPoint(x: r.minX, y: r.minY + h * 0.3), control2: CGPoint(x: r.minX + w * 0.14, y: r.minY))
        return p
    }
}

private struct GlossArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.35), control: CGPoint(x: r.midX - r.width * 0.1, y: r.minY - r.height * 0.2))
        }
    }
}

private struct SmileArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + r.height * 2))
        }
    }
}

private struct Chevron: Shape {
    var pointsRight: Bool
    func path(in r: CGRect) -> Path {
        Path { p in
            let tip = pointsRight ? r.maxX : r.minX, base = pointsRight ? r.minX : r.maxX
            p.move(to: CGPoint(x: base, y: r.minY))
            p.addLine(to: CGPoint(x: tip, y: r.midY))
            p.addLine(to: CGPoint(x: base, y: r.maxY))
        }
    }
}

private struct SweatDrop: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.maxX + r.width * 0.1, y: r.midY), control2: CGPoint(x: r.maxX, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.minY), control1: CGPoint(x: r.minX, y: r.maxY), control2: CGPoint(x: r.minX - r.width * 0.1, y: r.midY))
        }
    }
}

private extension Color {
    static let napCyan = Color(red: 0.36, green: 0.92, blue: 1.0)
    static let napViolet = Color(red: 0.58, green: 0.42, blue: 1.0)
    static let napMagenta = Color(red: 1.0, green: 0.42, blue: 0.86)
    static let napCream = Color(red: 1.0, green: 0.976, blue: 0.94)
    static let napCreamDeep = Color(red: 0.95, green: 0.9, blue: 0.83)
    static let napSage = Color(red: 0.55, green: 0.62, blue: 0.56)
    static let napPeach = Color(red: 1.0, green: 0.66, blue: 0.58)
    static let napInk = Color(red: 0.17, green: 0.16, blue: 0.18)
}
