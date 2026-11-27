import AppKit
import MemNapCore
import SwiftUI

/// Dual visual theme palette:
/// - `.radiant`: High-tech obsidian aurora with luminous cyan/violet gradients & frosted glass
/// - `.serene`: Calm porcelain & morning-mist editorial palette with soft sage/mineral accents
struct ThemePalette {
    let theme: AppTheme
    let colorScheme: ColorScheme
    let canvasTop: Color
    let canvasBottom: Color
    let auraPrimary: Color
    let auraSecondary: Color
    let auraTertiary: Color

    let cardFill: Color
    let cardElevatedFill: Color
    let cardBorderTop: Color
    let cardBorderBottom: Color
    let cardShadow: Color

    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color

    let accentPrimary: Color
    let accentSecondary: Color
    let accentGlow: Color

    let ringTrack: Color
    let barTrack: Color

    let frozenBg: Color
    let frozenBorder: Color
    let frozenFg: Color

    let clamshellBg: Color
    let clamshellBorder: Color
    let clamshellFg: Color

    let alertBg: Color
    let alertBorder: Color
    let alertFg: Color

    var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accentPrimary, accentSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var cardBorderGradient: LinearGradient {
        LinearGradient(
            colors: [cardBorderTop, cardBorderBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func pressureColor(_ level: MemoryPressureLevel) -> Color {
        switch (theme, level) {
        case (.radiant, .normal): return Color(red: 0.16, green: 0.90, blue: 0.72)
        case (.radiant, .warning): return Color(red: 1.00, green: 0.72, blue: 0.24)
        case (.radiant, .critical): return Color(red: 1.00, green: 0.34, blue: 0.46)
        case (.serene, .normal): return Color(red: 0.28, green: 0.56, blue: 0.52)
        case (.serene, .warning): return Color(red: 0.78, green: 0.56, blue: 0.26)
        case (.serene, .critical): return Color(red: 0.77, green: 0.33, blue: 0.31)
        }
    }

    func ringGradient(for level: MemoryPressureLevel) -> AngularGradient {
        let colors: [Color]
        switch (theme, level) {
        case (.radiant, .normal):
            colors = [
                Color(red: 0.13, green: 0.84, blue: 0.94),
                Color(red: 0.55, green: 0.42, blue: 0.98),
                Color(red: 0.92, green: 0.32, blue: 0.72),
                Color(red: 0.13, green: 0.84, blue: 0.94),
            ]
        case (.radiant, .warning):
            colors = [
                Color(red: 1.00, green: 0.76, blue: 0.22),
                Color(red: 0.98, green: 0.44, blue: 0.34),
                Color(red: 1.00, green: 0.76, blue: 0.22),
            ]
        case (.radiant, .critical):
            colors = [
                Color(red: 1.00, green: 0.30, blue: 0.48),
                Color(red: 0.98, green: 0.48, blue: 0.22),
                Color(red: 1.00, green: 0.30, blue: 0.48),
            ]
        case (.serene, .normal):
            colors = [
                Color(red: 0.32, green: 0.59, blue: 0.58),
                Color(red: 0.44, green: 0.58, blue: 0.72),
                Color(red: 0.32, green: 0.59, blue: 0.58),
            ]
        case (.serene, .warning):
            colors = [
                Color(red: 0.80, green: 0.60, blue: 0.32),
                Color(red: 0.76, green: 0.48, blue: 0.30),
                Color(red: 0.80, green: 0.60, blue: 0.32),
            ]
        case (.serene, .critical):
            colors = [
                Color(red: 0.78, green: 0.35, blue: 0.33),
                Color(red: 0.74, green: 0.45, blue: 0.36),
                Color(red: 0.78, green: 0.35, blue: 0.33),
            ]
        }
        return AngularGradient(gradient: Gradient(colors: colors), center: .center)
    }

    func tierColor(_ tier: PolicyTier) -> Color {
        switch (theme, tier) {
        case (.radiant, .keepAlive): return Color(red: 0.22, green: 0.88, blue: 0.66)
        case (.radiant, .freeze): return Color(red: 0.22, green: 0.82, blue: 0.98)
        case (.radiant, .autoQuit): return Color(red: 0.98, green: 0.58, blue: 0.30)
        case (.radiant, .observe): return Color.white.opacity(0.55)
        case (.serene, .keepAlive): return Color(red: 0.26, green: 0.55, blue: 0.48)
        case (.serene, .freeze): return Color(red: 0.27, green: 0.49, blue: 0.65)
        case (.serene, .autoQuit): return Color(red: 0.74, green: 0.49, blue: 0.27)
        case (.serene, .observe): return Color(red: 0.46, green: 0.51, blue: 0.55)
        }
    }

    static let radiant = ThemePalette(
        theme: .radiant,
        colorScheme: .dark,
        canvasTop: Color(red: 0.055, green: 0.068, blue: 0.135),
        canvasBottom: Color(red: 0.085, green: 0.095, blue: 0.180),
        auraPrimary: Color(red: 0.13, green: 0.82, blue: 0.96).opacity(0.22),
        auraSecondary: Color(red: 0.62, green: 0.30, blue: 0.98).opacity(0.24),
        auraTertiary: Color(red: 0.95, green: 0.28, blue: 0.62).opacity(0.14),
        cardFill: Color.white.opacity(0.065),
        cardElevatedFill: Color.white.opacity(0.095),
        cardBorderTop: Color(red: 0.35, green: 0.85, blue: 1.00).opacity(0.28),
        cardBorderBottom: Color(red: 0.68, green: 0.40, blue: 1.00).opacity(0.16),
        cardShadow: Color.black.opacity(0.35),
        textPrimary: Color.white.opacity(0.95),
        textSecondary: Color(red: 0.72, green: 0.78, blue: 0.88),
        textTertiary: Color(red: 0.52, green: 0.58, blue: 0.70),
        accentPrimary: Color(red: 0.15, green: 0.83, blue: 0.96),
        accentSecondary: Color(red: 0.64, green: 0.36, blue: 0.99),
        accentGlow: Color(red: 0.22, green: 0.80, blue: 1.00).opacity(0.42),
        ringTrack: Color.white.opacity(0.10),
        barTrack: Color.white.opacity(0.10),
        frozenBg: Color(red: 0.12, green: 0.58, blue: 0.86).opacity(0.18),
        frozenBorder: Color(red: 0.25, green: 0.82, blue: 1.00).opacity(0.32),
        frozenFg: Color(red: 0.45, green: 0.89, blue: 1.00),
        clamshellBg: Color(red: 0.45, green: 0.32, blue: 0.96).opacity(0.22),
        clamshellBorder: Color(red: 0.64, green: 0.48, blue: 1.00).opacity(0.45),
        clamshellFg: Color(red: 0.78, green: 0.68, blue: 1.00),
        alertBg: Color(red: 1.00, green: 0.56, blue: 0.22).opacity(0.16),
        alertBorder: Color(red: 1.00, green: 0.64, blue: 0.28).opacity(0.42),
        alertFg: Color(red: 1.00, green: 0.78, blue: 0.44)
    )

    static let serene = ThemePalette(
        theme: .serene,
        colorScheme: .light,
        canvasTop: Color(red: 0.965, green: 0.973, blue: 0.970),
        canvasBottom: Color(red: 0.928, green: 0.946, blue: 0.944),
        auraPrimary: Color(red: 0.68, green: 0.84, blue: 0.82).opacity(0.28),
        auraSecondary: Color(red: 0.76, green: 0.82, blue: 0.90).opacity(0.24),
        auraTertiary: Color(red: 0.92, green: 0.87, blue: 0.81).opacity(0.22),
        cardFill: Color.white.opacity(0.84),
        cardElevatedFill: Color.white.opacity(0.95),
        cardBorderTop: Color(red: 0.76, green: 0.82, blue: 0.81).opacity(0.65),
        cardBorderBottom: Color(red: 0.84, green: 0.88, blue: 0.88).opacity(0.50),
        cardShadow: Color(red: 0.16, green: 0.24, blue: 0.26).opacity(0.06),
        textPrimary: Color(red: 0.12, green: 0.16, blue: 0.18),
        textSecondary: Color(red: 0.36, green: 0.43, blue: 0.46),
        textTertiary: Color(red: 0.52, green: 0.58, blue: 0.61),
        accentPrimary: Color(red: 0.24, green: 0.52, blue: 0.53),
        accentSecondary: Color(red: 0.37, green: 0.51, blue: 0.65),
        accentGlow: Color(red: 0.28, green: 0.54, blue: 0.56).opacity(0.14),
        ringTrack: Color(red: 0.18, green: 0.26, blue: 0.28).opacity(0.08),
        barTrack: Color(red: 0.18, green: 0.26, blue: 0.28).opacity(0.08),
        frozenBg: Color(red: 0.89, green: 0.94, blue: 0.97),
        frozenBorder: Color(red: 0.68, green: 0.80, blue: 0.88),
        frozenFg: Color(red: 0.20, green: 0.43, blue: 0.58),
        clamshellBg: Color(red: 0.90, green: 0.92, blue: 0.96),
        clamshellBorder: Color(red: 0.67, green: 0.73, blue: 0.85),
        clamshellFg: Color(red: 0.26, green: 0.36, blue: 0.54),
        alertBg: Color(red: 0.98, green: 0.94, blue: 0.88),
        alertBorder: Color(red: 0.87, green: 0.72, blue: 0.52),
        alertFg: Color(red: 0.66, green: 0.42, blue: 0.16)
    )
}

extension AppTheme {
    var palette: ThemePalette {
        switch self {
        case .radiant: return .radiant
        case .serene: return .serene
        }
    }
}

/// Ambient multi-layer backdrop shared by MenuBarView and SettingsView.
/// Uses smooth RadialGradients (instead of `.blur`) for silky aurora washes and zero hard edges.
struct ThemedCanvasBackground: View {
    let palette: ThemePalette

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [palette.canvasTop, palette.canvasBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [palette.auraPrimary, palette.auraPrimary.opacity(0.0)],
                center: UnitPoint(x: 0.14, y: 0.12),
                startRadius: 8,
                endRadius: 210
            )

            RadialGradient(
                colors: [palette.auraSecondary, palette.auraSecondary.opacity(0.0)],
                center: UnitPoint(x: 0.88, y: 0.34),
                startRadius: 10,
                endRadius: 230
            )

            RadialGradient(
                colors: [palette.auraTertiary, palette.auraTertiary.opacity(0.0)],
                center: UnitPoint(x: 0.72, y: 0.86),
                startRadius: 8,
                endRadius: 200
            )
        }
        .ignoresSafeArea()
    }
}

/// Frosted glass card container tailored to the active theme.
struct GlassCardModifier: ViewModifier {
    let palette: ThemePalette
    var cornerRadius: CGFloat = 12
    var padding: CGFloat = 10

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(palette.cardFill)
                    .shadow(color: palette.cardShadow, radius: palette.theme == .radiant ? 8 : 6, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(palette.cardBorderGradient, lineWidth: 0.9)
            )
    }
}

extension View {
    func glassCard(_ palette: ThemePalette, cornerRadius: CGFloat = 12, padding: CGFloat = 10) -> some View {
        modifier(GlassCardModifier(palette: palette, cornerRadius: cornerRadius, padding: padding))
    }
}

/// Lightweight MainActor cache for native macOS application icons.
@MainActor
final class AppIconCache {
    static let shared = AppIconCache()
    private var cache: [String: NSImage] = [:]

    func icon(for app: AppSnapshot) -> NSImage {
        let trimmed = app.bundleId.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let key = trimmed.isEmpty ? "pid:\(app.rootPid)" : trimmed
        if !trimmed.isEmpty, let existing = cache[key] {
            return existing
        }
        let img: NSImage
        if let running = NSRunningApplication(processIdentifier: app.rootPid), let icon = running.icon {
            img = icon
        } else if !app.bundlePath.isEmpty {
            img = NSWorkspace.shared.icon(forFile: app.bundlePath)
        } else {
            img = NSImage(systemSymbolName: "app.fill", accessibilityDescription: nil) ?? NSImage()
        }
        if !trimmed.isEmpty {
            cache[key] = img
        }
        return img
    }
}
