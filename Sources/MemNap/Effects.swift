import AppKit
import MemNapCore
import SwiftUI

// MARK: - Tactile FX Button

struct TactileFXButton<Label: View>: View {
    private let palette: ThemePalette
    private let disabled: Bool
    private let action: () -> Void
    private let label: Label

    @State private var pressScale: CGFloat = 1
    @State private var hovering = false
    @State private var bursts: [Burst] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        palette: ThemePalette,
        disabled: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.palette = palette
        self.disabled = disabled
        self.action = action
        self.label = label()
    }

    var body: some View {
        let lit = hovering && !disabled

        Button(action: fire) { label.contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .scaleEffect(pressScale * (lit && !reduceMotion ? 1.025 : 1))
            .shadow(color: palette.accentGlow.opacity(lit ? 0.55 : 0), radius: lit ? 9 : 0)
            .overlay {
                ZStack { ForEach(bursts) { BurstFX(palette: palette, seed: $0.seed) } }
                    .allowsHitTesting(false)
            }
            .opacity(disabled ? 0.45 : 1)
            .disabled(disabled)
            .onHover { inside in
                withAnimation(.easeOut(duration: 0.18)) { hovering = inside }
            }
    }

    private func fire() {
        guard !disabled else { return }
        if !reduceMotion {
            let squash: CGFloat = palette.theme == .radiant ? 0.91 : 0.95
            withAnimation(.easeOut(duration: 0.065)) { pressScale = squash }
            let burst = Burst()
            bursts.append(burst)
            Task {
                try? await Task.sleep(for: .milliseconds(70))
                withAnimation(.spring(response: 0.34, dampingFraction: 0.50)) { pressScale = 1 }
                try? await Task.sleep(for: .seconds(1.1))
                bursts.removeAll { $0.id == burst.id }
            }
        }
        action()
    }
}

private struct Burst: Identifiable {
    let id = UUID()
    let seed = Double.random(in: 0 ..< (.pi * 2))
}

private struct BurstFX: View {
    let palette: ThemePalette
    let seed: Double

    @State private var p: CGFloat = 0
    @State private var p2: CGFloat = 0

    private static let sparkCount = 9

    var body: some View {
        GeometryReader { geo in
            let d = max(geo.size.width, geo.size.height)
            ZStack {
                if palette.theme == .radiant { radiant(d) } else { serene(d) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            let isRadiant = palette.theme == .radiant
            withAnimation(.easeOut(duration: isRadiant ? 0.62 : 1.0)) { p = 1 }
            withAnimation(.easeOut(duration: 1.05).delay(0.16)) { p2 = 1 }
        }
    }

    @ViewBuilder private func radiant(_ d: CGFloat) -> some View {
        let neon = [palette.auraPrimary, palette.auraSecondary, palette.auraTertiary]
        Circle()
            .stroke(
                AngularGradient(colors: neon + [neon[0]], center: .center),
                lineWidth: 2.4 * (1 - p) + 0.4
            )
            .frame(width: d * (0.35 + p * 1.15), height: d * (0.35 + p * 1.15))
            .opacity(Double(1 - p))
            .shadow(color: palette.accentGlow, radius: 6)

        ForEach(0 ..< Self.sparkCount, id: \.self) { i in
            Capsule()
                .fill(neon[i % neon.count])
                .frame(width: 2, height: 2 + 7 * (1 - p))
                .shadow(color: neon[i % neon.count], radius: 3)
                .offset(y: -(d * 0.22 + d * 0.5 * p))
                .rotationEffect(.radians(seed + Double(i) / Double(Self.sparkCount) * .pi * 2))
                .opacity(Double(1 - p))
        }

        LinearGradient(
            colors: [.clear, .white.opacity(0.4), .clear],
            startPoint: UnitPoint(x: -1 + 2 * p, y: 0),
            endPoint: UnitPoint(x: 2 * p, y: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .opacity(Double(1 - p))
        .blendMode(.plusLighter)
    }

    @ViewBuilder private func serene(_ d: CGFloat) -> some View {
        ForEach(Array([p, p2].enumerated()), id: \.offset) { idx, t in
            Circle()
                .stroke(palette.accentPrimary.opacity(idx == 0 ? 0.55 : 0.35), lineWidth: 1.2 * (1 - t) + 0.3)
                .frame(width: d * (0.3 + t * 1.25), height: d * (0.3 + t * 1.25))
                .opacity(Double(1 - t))
        }
        Circle()
            .fill(RadialGradient(
                colors: [palette.accentGlow.opacity(0.35), .clear],
                center: .center, startRadius: 0, endRadius: d * 0.5
            ))
            .frame(width: d, height: d)
            .opacity(Double(1 - p))
    }
}

// MARK: - Orbital Telemetry Ring

struct OrbitalTelemetryRing: View {
    private let fraction: Double
    private let pressure: MemoryPressureLevel
    private let palette: ThemePalette
    private let size: CGFloat

    init(fraction: Double, pressure: MemoryPressureLevel, palette: ThemePalette, size: CGFloat = 68) {
        self.fraction = fraction
        self.pressure = pressure
        self.palette = palette
        self.size = size
    }

    private var f: Double { min(max(fraction.isFinite ? fraction : 0, 0), 1) }
    private var percent: Int { Int((f * 100).rounded()) }
    private var line: CGFloat { size * 0.085 }
    private var radius: CGFloat { (size - line) / 2 }

    var body: some View {
        ZStack {
            switch palette.theme {
            case .radiant: radiantRing
            case .serene: sereneRing
            case .pixel: pixelRing
            case .sakura: sakuraRing
            case .sketch: sketchRing
            case .terminal: terminalRing
            case .wukong: wukongRing
            case .yuzu: yuzuRing
            case .tarot: tarotRing
            }
            readout
        }
        .frame(width: size, height: size)
        .animation(.smooth(duration: 0.6), value: f)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Memory usage")
        .accessibilityValue("\(percent) percent")
    }

    @ViewBuilder private var radiantRing: some View {
        let color = palette.pressureColor(pressure)
        ForEach(0 ..< 24, id: \.self) { i in
            let major = i % 6 == 0
            Capsule()
                .fill(Double(i) / 24 < f ? color.opacity(0.85) : palette.textTertiary.opacity(major ? 0.55 : 0.25))
                .frame(width: major ? 1.2 : 0.8, height: size * (major ? 0.07 : 0.045))
                .offset(y: -(radius - line - size * 0.045))
                .rotationEffect(.degrees(Double(i) * 15))
        }
        Circle().stroke(palette.ringTrack, lineWidth: line)
        Circle()
            .trim(from: 0, to: f)
            .stroke(palette.ringGradient(for: pressure), style: StrokeStyle(lineWidth: line, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .shadow(color: color.opacity(0.65), radius: 5)
        Circle()
            .fill(.white)
            .frame(width: line * 1.05, height: line * 1.05)
            .shadow(color: color, radius: 4)
            .shadow(color: palette.accentGlow, radius: 8)
            .offset(y: -radius)
            .rotationEffect(.degrees(360 * f))
            .opacity(f > 0.005 ? 1 : 0)
    }

    @ViewBuilder private var sereneRing: some View {
        let color = palette.pressureColor(pressure)
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: size * 0.6))
        Circle().stroke(palette.ringTrack, lineWidth: line * 0.7)
        Circle()
            .stroke(palette.textTertiary.opacity(0.28), lineWidth: 0.5)
            .padding(line * 1.6)
        Circle()
            .trim(from: 0, to: f)
            .stroke(color, style: StrokeStyle(lineWidth: line * 0.7, lineCap: .round))
            .rotationEffect(.degrees(-90))
    }

    @ViewBuilder private var pixelRing: some View {
        let color = palette.pressureColor(pressure)
        let blocks = 16
        let lit = Int((f * Double(blocks)).rounded())
        ForEach(0 ..< blocks, id: \.self) { i in
            Rectangle()
                .fill(i < lit ? color : palette.ringTrack)
                .overlay(Rectangle().stroke(Color(hex: 0x060A14, opacity: 0.75), lineWidth: 0.8))
                .frame(width: size * 0.085, height: size * 0.11)
                .offset(y: -(radius - 1))
                .rotationEffect(.degrees(Double(i) * (360.0 / Double(blocks))))
        }
    }

    @ViewBuilder private var sakuraRing: some View {
        let color = palette.pressureColor(pressure)
        let ink = Color(hex: 0x331E29)
        Circle()
            .fill(Color.white.opacity(0.85))
            .padding(line * 0.4)
        Circle().stroke(ink, lineWidth: line + 2.2)
        Circle().stroke(palette.ringTrack, lineWidth: line - 0.6)
        Circle()
            .trim(from: 0, to: f)
            .stroke(color, style: StrokeStyle(lineWidth: line - 0.6, lineCap: .round))
            .rotationEffect(.degrees(-90))
        Circle()
            .fill(Color(hex: 0xFFE38A))
            .overlay(Circle().stroke(ink, lineWidth: 1.0))
            .frame(width: line * 1.15, height: line * 1.15)
            .offset(y: -radius)
            .rotationEffect(.degrees(360 * f))
            .opacity(f > 0.005 ? 1 : 0)
    }

    @ViewBuilder private var sketchRing: some View {
        let color = palette.pressureColor(pressure)
        Circle()
            .stroke(Color(hex: 0x7A573B, opacity: 0.25), style: StrokeStyle(lineWidth: 0.9, dash: [3, 2.5]))
            .padding(line * 1.45)
        Circle().stroke(palette.ringTrack, lineWidth: line * 0.95)
        Circle()
            .trim(from: 0, to: f)
            .stroke(color, style: StrokeStyle(lineWidth: line * 0.95, lineCap: .round))
            .rotationEffect(.degrees(-90))
        Circle()
            .stroke(Color(hex: 0x5C3D26, opacity: 0.38), lineWidth: 0.8)
            .padding(line * 0.5)
    }

    @ViewBuilder private var terminalRing: some View {
        let color = palette.pressureColor(pressure)
        let segs = 24
        let lit = Int((f * Double(segs)).rounded())
        Circle()
            .stroke(color.opacity(0.22), lineWidth: 0.6)
            .padding(line * 1.55)
        ForEach(0 ..< segs, id: \.self) { i in
            Rectangle()
                .fill(i < lit ? color : palette.ringTrack)
                .shadow(color: i < lit ? color.opacity(0.65) : .clear, radius: 2.5)
                .frame(width: 2.2, height: size * 0.105)
                .offset(y: -(radius - 1))
                .rotationEffect(.degrees(Double(i) * 15))
        }
    }

    @ViewBuilder private var wukongRing: some View {
        // Dark ink-wash golden halo & molten crimson-gold ring (玄墨金环炽轮)
        let gold = Color(hex: 0xF5C249)
        let flame = Color(hex: 0xE6221C)
        Circle()
            .stroke(gold.opacity(0.28), lineWidth: 0.85)
            .padding(line * 1.55)
        ForEach(0 ..< 8, id: \.self) { i in
            DiamondPipShape()
                .fill(Double(i) / 8 < f ? gold : gold.opacity(0.24))
                .frame(width: 3.8, height: 3.8)
                .offset(y: -(radius - line - 2.5))
                .rotationEffect(.degrees(Double(i) * 45))
        }
        Circle().stroke(palette.ringTrack, lineWidth: line * 0.90)
        Circle()
            .trim(from: 0, to: f)
            .stroke(
                AngularGradient(colors: [flame, gold, Color(hex: 0xFFF29E)], center: .center, startAngle: .degrees(0), endAngle: .degrees(360)),
                style: StrokeStyle(lineWidth: line * 0.90, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))
            .shadow(color: flame.opacity(0.55), radius: 4)
        Circle()
            .fill(Color(hex: 0xFFF4B8))
            .overlay(Circle().stroke(flame, lineWidth: 1.1))
            .frame(width: line * 1.12, height: line * 1.12)
            .shadow(color: gold.opacity(0.85), radius: 4)
            .offset(y: -radius)
            .rotationEffect(.degrees(360 * f))
            .opacity(f > 0.005 ? 1 : 0)
    }

    @ViewBuilder private var yuzuRing: some View {
        // Plump glossy yuzu-mint jelly ring with tiny yuzu tip
        let tip = palette.pressureColor(pressure)
        Circle()
            .fill(Color(hex: 0xFFFDF7))
            .padding(line * 0.5)
        Circle().stroke(palette.ringTrack, lineWidth: line * 1.15)
        Circle()
            .trim(from: 0, to: f)
            .stroke(
                LinearGradient(colors: [Color(hex: 0xFFB84D), tip], startPoint: .topLeading, endPoint: .bottomTrailing),
                style: StrokeStyle(lineWidth: line * 1.15, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))
        ZStack {
            Circle()
                .fill(Color(hex: 0xFF9F2E))
                .overlay(Circle().stroke(.white, lineWidth: 1.0))
                .frame(width: line * 1.35, height: line * 1.35)
            Ellipse()
                .fill(Color(hex: 0x45B880))
                .frame(width: 4.5, height: 2.5)
                .rotationEffect(.degrees(-25))
                .offset(x: 2.5, y: -line * 0.72)
        }
        .offset(y: -radius)
        .rotationEffect(.degrees(360 * f))
        .opacity(f > 0.005 ? 1 : 0)
    }

    @ViewBuilder private var tarotRing: some View {
        // Dual antique-gold astrolabe zodiac dial with 12 star pips
        let gold = Color(hex: 0xE8C374)
        let violet = Color(hex: 0x8B7CF6)
        Circle()
            .stroke(gold.opacity(0.28), lineWidth: 0.75)
            .padding(line * 1.55)
        ForEach(0 ..< 12, id: \.self) { i in
            let major = i % 3 == 0
            Circle()
                .fill(Double(i) / 12 < f ? gold : gold.opacity(major ? 0.45 : 0.22))
                .frame(width: major ? 2.6 : 1.6, height: major ? 2.6 : 1.6)
                .offset(y: -(radius - line - 2.5))
                .rotationEffect(.degrees(Double(i) * 30))
        }
        Circle().stroke(palette.ringTrack, lineWidth: line * 0.8)
        Circle()
            .trim(from: 0, to: f)
            .stroke(
                AngularGradient(colors: [violet, gold, Color(hex: 0xFFF0C2)], center: .center, startAngle: .degrees(0), endAngle: .degrees(360)),
                style: StrokeStyle(lineWidth: line * 0.8, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))
            .shadow(color: gold.opacity(0.45), radius: 4)
        DiamondPipShape()
            .fill(Color(hex: 0xFFF3CE))
            .frame(width: line * 1.35, height: line * 1.35)
            .shadow(color: gold.opacity(0.85), radius: 3)
            .offset(y: -radius)
            .rotationEffect(.degrees(360 * f))
            .opacity(f > 0.005 ? 1 : 0)
    }

    private var readout: some View {
        let isMono = palette.fontDesign == .monospaced
        return VStack(spacing: -1) {
            HStack(alignment: .firstTextBaseline, spacing: 0.5) {
                Text("\(percent)")
                    .font(.system(size: size * (isMono ? 0.22 : 0.24), weight: .bold, design: palette.fontDesign))
                    .contentTransition(.numericText(value: Double(percent)))
                Text("%")
                    .font(.system(size: size * 0.12, weight: .medium, design: palette.fontDesign))
                    .foregroundStyle(palette.textSecondary)
            }
            Text(palette.theme == .terminal ? "MEM" : "RAM")
                .font(.system(size: size * 0.105, weight: .semibold, design: palette.fontDesign))
                .foregroundStyle(palette.textTertiary)
        }
        .monospacedDigit()
        .foregroundStyle(palette.textPrimary)
    }
}

// MARK: - Theme Ripple Overlay

private struct DiamondPipShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.midY))
            p.closeSubpath()
        }
    }
}

struct ThemeRippleOverlay: View {
    private let theme: AppTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(theme: AppTheme) { self.theme = theme }

    var body: some View {
        let tint = theme == .radiant ? theme.palette.accentPrimary : theme.palette.auraTertiary
        let animate = !reduceMotion
        GeometryReader { geo in
            let r = hypot(geo.size.width, geo.size.height)
            let midX = geo.size.width / 2
            Color.clear.keyframeAnimator(initialValue: 1.0, trigger: theme) { _, t in
                ZStack {
                    Rectangle().fill(tint.opacity(0.14 * (1 - t)))
                    if animate {
                        Circle()
                            .fill(RadialGradient(
                                stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: tint.opacity(0.3 * (1 - t)), location: 0.84),
                                    .init(color: .clear, location: 1)
                                ],
                                center: .center, startRadius: 0, endRadius: r
                            ))
                            .frame(width: r * 2, height: r * 2)
                            .scaleEffect(0.05 + t * 0.95)
                            .position(x: midX, y: 0)
                    }
                }
            } keyframes: { _ in
                MoveKeyframe(0)
                CubicKeyframe(1, duration: animate ? 0.85 : 0.35)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Hover Row

struct HoverRowModifier: ViewModifier {
    let palette: ThemePalette
    let isHighlighted: Bool
    @State private var hovering = false

    func body(content: Content) -> some View {
        let active = hovering || isHighlighted
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        content
            .padding(.horizontal, 7)
            .padding(.vertical, 4.5)
            .background {
                shape.fill(active ? palette.cardHoverFill : .clear)
                    .overlay { shape.strokeBorder(palette.accentPrimary.opacity(active ? 0.22 : 0), lineWidth: 0.6) }
            }
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(palette.accentGradient)
                    .frame(width: 2.5)
                    .padding(.vertical, 5)
                    .shadow(color: palette.accentGlow, radius: active ? 4 : 0)
                    .opacity(active ? 1 : 0)
            }
            .contentShape(shape)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.16), value: active)
    }
}

extension View {
    func hoverGlowRow(_ palette: ThemePalette, isHighlighted: Bool = false) -> some View {
        modifier(HoverRowModifier(palette: palette, isHighlighted: isHighlighted))
    }
}
