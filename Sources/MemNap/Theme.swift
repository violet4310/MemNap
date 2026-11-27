import AppKit
import MemNapCore
import SwiftUI

// MARK: - Palette

struct ThemePalette: Sendable {
    let theme: AppTheme
    let colorScheme: ColorScheme
    let canvasTop, canvasBottom: Color
    let auraPrimary, auraSecondary, auraTertiary: Color
    let cardFill, cardElevatedFill, cardHoverFill: Color
    let cardBorderTop, cardBorderBottom: Color
    let cardShadow: Color
    let textPrimary, textSecondary, textTertiary: Color
    let accentPrimary, accentSecondary, accentGlow: Color
    let caution: Color
    let ringTrack, barTrack: Color
    let frozenBg, frozenBorder, frozenFg: Color
    let clamshellBg, clamshellBorder, clamshellFg: Color
    let alertBg, alertBorder, alertFg: Color

    var accentGradient: LinearGradient {
        LinearGradient(colors: [accentPrimary, accentSecondary], startPoint: .leading, endPoint: .trailing)
    }

    var cardBorderGradient: LinearGradient {
        LinearGradient(colors: [cardBorderTop, cardBorderBottom], startPoint: .top, endPoint: .bottom)
    }

    func pressureColor(_ level: MemoryPressureLevel) -> Color {
        switch level {
        case .normal: accentPrimary
        case .warning: caution
        case .critical: alertFg
        }
    }

    func ringGradient(for level: MemoryPressureLevel) -> AngularGradient {
        let tip = pressureColor(level)
        if theme == .radiant && level == .normal {
            return AngularGradient(
                colors: [auraPrimary, auraSecondary, auraTertiary, auraPrimary],
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
        }
        let tail = level == .normal ? accentSecondary : tip.opacity(0.55)
        return AngularGradient(colors: [tail, tip], center: .center, startAngle: .degrees(0), endAngle: .degrees(360))
    }

    func tierColor(_ tier: PolicyTier) -> Color {
        switch (theme, tier) {
        case (.radiant, .keepAlive): return Color(hex: 0x34D399)
        case (.radiant, .freeze): return accentPrimary
        case (.radiant, .autoQuit): return caution
        case (.radiant, .observe): return textTertiary
        case (.serene, .keepAlive): return accentPrimary
        case (.serene, .freeze): return accentSecondary
        case (.serene, .autoQuit): return caution
        case (.serene, .observe): return textTertiary
        }
    }

    func tierColor(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.6: accentPrimary
        case ..<0.85: caution
        default: alertFg
        }
    }

    static let radiant = ThemePalette(
        theme: .radiant, colorScheme: .dark,
        canvasTop: Color(hex: 0x07080F), canvasBottom: Color(hex: 0x0B0E1A),
        auraPrimary: Color(hex: 0x22D3EE), auraSecondary: Color(hex: 0x8B5CF6), auraTertiary: Color(hex: 0xE040FB),
        cardFill: .white.opacity(0.05), cardElevatedFill: .white.opacity(0.085), cardHoverFill: .white.opacity(0.105),
        cardBorderTop: Color(hex: 0x67E8F9, opacity: 0.28), cardBorderBottom: Color(hex: 0xA78BFA, opacity: 0.12),
        cardShadow: .black.opacity(0.5),
        textPrimary: .white.opacity(0.95), textSecondary: .white.opacity(0.68), textTertiary: .white.opacity(0.45),
        accentPrimary: Color(hex: 0x38E1FF), accentSecondary: Color(hex: 0xA78BFA), accentGlow: Color(hex: 0x38E1FF, opacity: 0.55),
        caution: Color(hex: 0xFFB547),
        ringTrack: .white.opacity(0.09), barTrack: .white.opacity(0.08),
        frozenBg: Color(hex: 0x38E1FF, opacity: 0.12), frozenBorder: Color(hex: 0x38E1FF, opacity: 0.36), frozenFg: Color(hex: 0x7DE8FF),
        clamshellBg: Color(hex: 0xA78BFA, opacity: 0.15), clamshellBorder: Color(hex: 0xA78BFA, opacity: 0.42), clamshellFg: Color(hex: 0xC4B5FD),
        alertBg: Color(hex: 0xFF4D8D, opacity: 0.14), alertBorder: Color(hex: 0xFF4D8D, opacity: 0.40), alertFg: Color(hex: 0xFF6FA3)
    )

    static let serene = ThemePalette(
        theme: .serene, colorScheme: .light,
        canvasTop: Color(hex: 0xF7F4EE), canvasBottom: Color(hex: 0xEEEAE1),
        auraPrimary: Color(hex: 0xA8BFA3), auraSecondary: Color(hex: 0xA9BCCB), auraTertiary: Color(hex: 0xF3E9D2),
        cardFill: .white.opacity(0.68), cardElevatedFill: .white.opacity(0.84), cardHoverFill: .white.opacity(0.92),
        cardBorderTop: .white.opacity(0.95), cardBorderBottom: Color(hex: 0x6E685C, opacity: 0.14),
        cardShadow: Color(hex: 0x5A5040, opacity: 0.10),
        textPrimary: Color(hex: 0x2B2A26), textSecondary: Color(hex: 0x5E5B53), textTertiary: Color(hex: 0x8E8A80),
        accentPrimary: Color(hex: 0x5A8068), accentSecondary: Color(hex: 0x6B889B), accentGlow: Color(hex: 0x6E8F7A, opacity: 0.35),
        caution: Color(hex: 0xB88A3E),
        ringTrack: .black.opacity(0.065), barTrack: .black.opacity(0.06),
        frozenBg: Color(hex: 0x7E97A8, opacity: 0.14), frozenBorder: Color(hex: 0x7E97A8, opacity: 0.36), frozenFg: Color(hex: 0x4A6678),
        clamshellBg: Color(hex: 0xC29A55, opacity: 0.14), clamshellBorder: Color(hex: 0xC29A55, opacity: 0.36), clamshellFg: Color(hex: 0x83622D),
        alertBg: Color(hex: 0xB5654F, opacity: 0.11), alertBorder: Color(hex: 0xB5654F, opacity: 0.34), alertFg: Color(hex: 0xA2523D)
    )
}

extension AppTheme {
    var palette: ThemePalette {
        switch self {
        case .radiant: .radiant
        case .serene: .serene
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

// MARK: - Canvas Background

struct ThemedCanvasBackground: View {
    let palette: ThemePalette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isWindowVisible = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.canvasTop, palette.canvasBottom], startPoint: .top, endPoint: .bottom)
            if reduceMotion || !isWindowVisible {
                aura(t: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { context in
                    aura(t: context.date.timeIntervalSinceReferenceDate)
                }
            }
            if palette.theme == .radiant { MicroDotGrid() } else { SilkSheen() }
            WindowVisibilityProbe { visible in
                if isWindowVisible != visible { isWindowVisible = visible }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func aura(t: Double) -> some View {
        let radiant = palette.theme == .radiant
        let s = radiant ? 0.22 : 0.12
        let base: (Double, Double, Double) = radiant ? (0.30, 0.24, 0.15) : (0.45, 0.38, 0.65)
        let breath = 0.85 + 0.15 * sin(t * s * 1.6)
        return GeometryReader { geo in
            let r = max(geo.size.width, geo.size.height)
            ZStack {
                wash(palette.auraPrimary, x: 0.18 + 0.08 * sin(t * s), y: 0.12 + 0.06 * cos(t * s * 0.8),
                     radius: r * 0.78, opacity: base.0 * breath)
                wash(palette.auraSecondary, x: 0.86 + 0.07 * cos(t * s * 0.9), y: 0.38 + 0.08 * sin(t * s * 0.7),
                     radius: r * 0.72, opacity: base.1 * (1.7 - breath))
                wash(palette.auraTertiary, x: 0.45 + 0.1 * sin(t * s * 0.6), y: 0.95 + 0.05 * cos(t * s),
                     radius: r * 0.68, opacity: base.2 * breath)
            }
        }
    }

    private func wash(_ color: Color, x: Double, y: Double, radius: CGFloat, opacity: Double) -> some View {
        RadialGradient(
            colors: [color.opacity(opacity), color.opacity(opacity * 0.35), .clear],
            center: UnitPoint(x: x, y: y), startRadius: 0, endRadius: radius
        )
    }
}

private struct WindowVisibilityProbe: NSViewRepresentable {
    var onChange: (Bool) -> Void

    final class ProbeView: NSView {
        var onChange: (Bool) -> Void = { _ in }
        nonisolated(unsafe) private var observers: [NSObjectProtocol] = []

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            clearObservers()
            guard let win = window else {
                onChange(false)
                return
            }
            report(win)
            let nc = NotificationCenter.default
            observers.append(nc.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: win, queue: .main) { [weak self, weak win] _ in
                MainActor.assumeIsolated {
                    guard let self, let win else { return }
                    self.report(win)
                }
            })
            observers.append(nc.addObserver(forName: NSWindow.willCloseNotification, object: win, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onChange(false) }
            })
        }

        private func report(_ win: NSWindow) {
            let visible = win.isVisible && win.occlusionState.contains(.visible)
            onChange(visible)
        }

        nonisolated private func clearObservers() {
            let nc = NotificationCenter.default
            observers.forEach { nc.removeObserver($0) }
            observers.removeAll()
        }

        deinit { clearObservers() }
    }

    func makeNSView(context: Context) -> ProbeView {
        let v = ProbeView()
        v.onChange = onChange
        return v
    }

    func updateNSView(_ nsView: ProbeView, context: Context) {
        nsView.onChange = onChange
    }
}

private struct MicroDotGrid: View {
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 14
            var dots = Path()
            var y = step / 2
            while y < size.height {
                var x = step / 2
                while x < size.width {
                    dots.addEllipse(in: CGRect(x: x - 0.6, y: y - 0.6, width: 1.2, height: 1.2))
                    x += step
                }
                y += step
            }
            ctx.fill(dots, with: .color(.white.opacity(0.04)))
        }
    }
}

private struct SilkSheen: View {
    var body: some View {
        LinearGradient(
            stops: [
                .init(color: .white.opacity(0.30), location: 0),
                .init(color: .clear, location: 0.38),
                .init(color: .white.opacity(0.14), location: 0.62),
                .init(color: .clear, location: 1)
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .blendMode(.softLight)
    }
}

// MARK: - Glass Card

struct GlassCardModifier: ViewModifier {
    let palette: ThemePalette
    let cornerRadius: CGFloat
    let padding: CGFloat

    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                shape.fill(hovering ? palette.cardHoverFill : palette.cardFill)
                    .overlay {
                        shape.fill(LinearGradient(colors: [.white.opacity(palette.theme == .radiant ? 0.05 : 0.25), .clear],
                                                  startPoint: .top, endPoint: .center))
                    }
            }
            .overlay { shape.strokeBorder(palette.cardBorderGradient, lineWidth: 0.75) }
            .shadow(color: palette.cardShadow.opacity(hovering ? 1 : 0.65), radius: hovering ? 12 : 6, y: hovering ? 5 : 2)
            .offset(y: hovering && !reduceMotion ? -1 : 0)
            .onHover { inside in
                withAnimation(.easeOut(duration: 0.2)) { hovering = inside }
            }
    }
}

extension View {
    func glassCard(_ palette: ThemePalette, cornerRadius: CGFloat = 12, padding: CGFloat = 10) -> some View {
        modifier(GlassCardModifier(palette: palette, cornerRadius: cornerRadius, padding: padding))
    }
}

// MARK: - App Icon Cache

@MainActor
final class AppIconCache {
    static let shared = AppIconCache()

    private let cache = NSCache<NSString, NSImage>()
    private lazy var fallback: NSImage =
        NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage(size: NSSize(width: 32, height: 32))

    private init() { cache.countLimit = 256 }

    func icon(for app: AppSnapshot) -> NSImage {
        let id = app.bundleId.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !id.isEmpty, let hit = cache.object(forKey: id as NSString) { return hit }

        let resolved: NSImage? =
            NSRunningApplication(processIdentifier: app.rootPid)?.icon
            ?? (id.isEmpty ? nil : NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.icon)
            ?? (!app.bundlePath.isEmpty && FileManager.default.fileExists(atPath: app.bundlePath)
                ? NSWorkspace.shared.icon(forFile: app.bundlePath)
                : nil)
            ?? (id.isEmpty ? nil : NSWorkspace.shared.urlForApplication(withBundleIdentifier: id).map { NSWorkspace.shared.icon(forFile: $0.path) })

        guard let image = resolved else { return fallback }
        if !id.isEmpty {
            cache.setObject(image, forKey: id as NSString)
        }
        return image
    }
}
