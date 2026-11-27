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

// MARK: - Canvas Background (Zero-CPU Editorial 2D Art Backdrop)

struct ThemedCanvasBackground: View {
    let palette: ThemePalette

    var body: some View {
        let radiant = palette.theme == .radiant
        ZStack {
            LinearGradient(
                colors: [palette.canvasTop, palette.canvasBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            // Crisp static 2D ambient light blooms — luxury visual depth with 0.0% idle CPU & minimal RAM
            RadialGradient(
                colors: [palette.auraPrimary.opacity(radiant ? 0.24 : 0.34), palette.auraPrimary.opacity(radiant ? 0.07 : 0.10), .clear],
                center: UnitPoint(x: 0.14, y: 0.08),
                startRadius: 0,
                endRadius: 340
            )
            RadialGradient(
                colors: [palette.auraSecondary.opacity(radiant ? 0.20 : 0.28), palette.auraSecondary.opacity(radiant ? 0.06 : 0.08), .clear],
                center: UnitPoint(x: 0.90, y: 0.34),
                startRadius: 0,
                endRadius: 310
            )
            RadialGradient(
                colors: [palette.auraTertiary.opacity(radiant ? 0.12 : 0.45), .clear],
                center: UnitPoint(x: 0.48, y: 0.96),
                startRadius: 0,
                endRadius: 290
            )
            if radiant { MicroDotGrid() } else { SilkSheen() }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                shape.fill(hovering ? palette.cardHoverFill : palette.cardFill)
                    .overlay {
                        shape.fill(LinearGradient(colors: [.white.opacity(palette.theme == .radiant ? 0.055 : 0.28), .clear],
                                                  startPoint: .top, endPoint: .center))
                    }
            }
            .overlay {
                shape.strokeBorder(
                    hovering
                        ? LinearGradient(colors: [palette.accentPrimary.opacity(0.45), palette.cardBorderBottom], startPoint: .top, endPoint: .bottom)
                        : palette.cardBorderGradient,
                    lineWidth: 0.75
                )
            }
            .shadow(color: palette.cardShadow.opacity(0.55), radius: 5, y: 2)
            .onHover { inside in
                withAnimation(.easeOut(duration: 0.14)) { hovering = inside }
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
