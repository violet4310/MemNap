import AppKit
import MemNapCore
import SwiftUI

// MARK: - 9 Distinct Visual Theme Palettes (Zero Idle CPU)

struct ThemePalette: Sendable {
    let theme: AppTheme
    let colorScheme: ColorScheme
    let fontDesign: Font.Design
    let cardCornerRadius: CGFloat
    let cardBorderWidth: CGFloat
    let hardShadowOffset: CGSize
    let dashedInnerBorder: Bool
    let previewSwatches: [Color]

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

    var isDark: Bool { colorScheme == .dark }

    var accentGradient: LinearGradient {
        LinearGradient(colors: [accentPrimary, accentSecondary], startPoint: .leading, endPoint: .trailing)
    }

    var cardBorderGradient: LinearGradient {
        LinearGradient(colors: [cardBorderTop, cardBorderBottom], startPoint: .top, endPoint: .bottom)
    }

    func effectiveRadius(_ requested: CGFloat) -> CGFloat {
        switch theme {
        case .pixel: return min(requested, 4)
        case .terminal: return min(requested, 3)
        case .wukong: return min(requested, 8)
        case .sakura: return min(requested, 11)
        case .sketch: return min(requested, 10)
        case .tarot: return min(requested, 10)
        case .yuzu: return max(requested, 16)
        default: return requested
        }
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
        let tail = level == .normal ? accentSecondary : tip.opacity(0.6)
        return AngularGradient(colors: [tail, tip], center: .center, startAngle: .degrees(0), endAngle: .degrees(360))
    }

    func tierColor(_ tier: PolicyTier) -> Color {
        switch tier {
        case .keepAlive:
            switch theme {
            case .radiant, .pixel: return Color(hex: 0x34D399)
            case .terminal: return Color(hex: 0x39FF88)
            case .sakura: return Color(hex: 0x2FA37C)
            case .sketch: return Color(hex: 0x557C55)
            case .serene: return accentPrimary
            case .wukong: return Color(hex: 0x5CE1A4)
            case .yuzu: return Color(hex: 0x38A873)
            case .tarot: return Color(hex: 0x6EE7B7)
            }
        case .freeze: return accentPrimary
        case .autoQuit: return caution
        case .observe: return textTertiary
        }
    }

    func tierColor(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.6: accentPrimary
        case ..<0.85: caution
        default: alertFg
        }
    }

    // 1) Cyber Neon — Deep obsidian glass + neon cyan/violet
    static let radiant = ThemePalette(
        theme: .radiant, colorScheme: .dark, fontDesign: .rounded,
        cardCornerRadius: 12, cardBorderWidth: 0.75, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0x07080F), Color(hex: 0x22D3EE), Color(hex: 0xA78BFA)],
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

    // 2) Ink & Porcelain — Chinese xuan paper, celadon hills, hairline zen serif
    static let serene = ThemePalette(
        theme: .serene, colorScheme: .light, fontDesign: .serif,
        cardCornerRadius: 14, cardBorderWidth: 0.85, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0xF7F4EE), Color(hex: 0x5A8068), Color(hex: 0xC44A3D)],
        canvasTop: Color(hex: 0xF7F4EE), canvasBottom: Color(hex: 0xEAE4D8),
        auraPrimary: Color(hex: 0x9BB7A1), auraSecondary: Color(hex: 0xA0B5C4), auraTertiary: Color(hex: 0xE8DEC7),
        cardFill: .white.opacity(0.70), cardElevatedFill: .white.opacity(0.86), cardHoverFill: .white.opacity(0.94),
        cardBorderTop: .white.opacity(0.95), cardBorderBottom: Color(hex: 0x6E685C, opacity: 0.18),
        cardShadow: Color(hex: 0x5A5040, opacity: 0.10),
        textPrimary: Color(hex: 0x262521), textSecondary: Color(hex: 0x5A574E), textTertiary: Color(hex: 0x8A867B),
        accentPrimary: Color(hex: 0x4E7A61), accentSecondary: Color(hex: 0x5E7E91), accentGlow: Color(hex: 0x5A8068, opacity: 0.32),
        caution: Color(hex: 0xB8822E),
        ringTrack: .black.opacity(0.065), barTrack: .black.opacity(0.06),
        frozenBg: Color(hex: 0x6D8C9E, opacity: 0.14), frozenBorder: Color(hex: 0x6D8C9E, opacity: 0.38), frozenFg: Color(hex: 0x3D5D70),
        clamshellBg: Color(hex: 0xC29448, opacity: 0.14), clamshellBorder: Color(hex: 0xC29448, opacity: 0.38), clamshellFg: Color(hex: 0x7E5A22),
        alertBg: Color(hex: 0xC44A3D, opacity: 0.11), alertBorder: Color(hex: 0xC44A3D, opacity: 0.36), alertFg: Color(hex: 0xB33B2E)
    )

    // 3) 8-Bit Retro Arcade — Crisp midnight pixel grid, sharp 3pt frames, lime/gold/coral HP blocks
    static let pixel = ThemePalette(
        theme: .pixel, colorScheme: .dark, fontDesign: .monospaced,
        cardCornerRadius: 3, cardBorderWidth: 1.8, hardShadowOffset: CGSize(width: 2.5, height: 2.5), dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0x12192E), Color(hex: 0x5CE65C), Color(hex: 0xFFD93D)],
        canvasTop: Color(hex: 0x11172B), canvasBottom: Color(hex: 0x18223C),
        auraPrimary: Color(hex: 0x4ADE80), auraSecondary: Color(hex: 0x38BDF8), auraTertiary: Color(hex: 0xFACC15),
        cardFill: Color(hex: 0x1B2642, opacity: 0.92), cardElevatedFill: Color(hex: 0x243356, opacity: 0.96), cardHoverFill: Color(hex: 0x2B3D66, opacity: 0.98),
        cardBorderTop: Color(hex: 0x7DF9A0, opacity: 0.65), cardBorderBottom: Color(hex: 0x38BDF8, opacity: 0.45),
        cardShadow: Color(hex: 0x060A14, opacity: 0.85),
        textPrimary: Color(hex: 0xF1F7FF), textSecondary: Color(hex: 0xA8C0E0), textTertiary: Color(hex: 0x6F88B0),
        accentPrimary: Color(hex: 0x5CE65C), accentSecondary: Color(hex: 0x38BDF8), accentGlow: Color(hex: 0x5CE65C, opacity: 0.45),
        caution: Color(hex: 0xFFD93D),
        ringTrack: Color(hex: 0x0B1020), barTrack: Color(hex: 0x0C1224),
        frozenBg: Color(hex: 0x38BDF8, opacity: 0.16), frozenBorder: Color(hex: 0x38BDF8, opacity: 0.65), frozenFg: Color(hex: 0x7DD3FC),
        clamshellBg: Color(hex: 0xFFD93D, opacity: 0.15), clamshellBorder: Color(hex: 0xFFD93D, opacity: 0.60), clamshellFg: Color(hex: 0xFDE047),
        alertBg: Color(hex: 0xFF5C77, opacity: 0.18), alertBorder: Color(hex: 0xFF5C77, opacity: 0.72), alertFg: Color(hex: 0xFF7A90)
    )

    // 4) Japanese Manga — Soft sakura screentone paper, bold 1.6pt dark ink outlines, hard comic-panel shadows!
    static let sakura = ThemePalette(
        theme: .sakura, colorScheme: .light, fontDesign: .rounded,
        cardCornerRadius: 10, cardBorderWidth: 1.6, hardShadowOffset: CGSize(width: 2.5, height: 2.5), dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0xFFF4F7), Color(hex: 0xE6496C), Color(hex: 0x2B1B26)],
        canvasTop: Color(hex: 0xFFF6F8), canvasBottom: Color(hex: 0xFBE5EE),
        auraPrimary: Color(hex: 0xFF9EB5), auraSecondary: Color(hex: 0xFFC599), auraTertiary: Color(hex: 0xFFD6E5),
        cardFill: Color(hex: 0xFFFFFF, opacity: 0.94), cardElevatedFill: Color(hex: 0xFFF9FB, opacity: 0.98), cardHoverFill: Color(hex: 0xFFF0F5),
        cardBorderTop: Color(hex: 0x331E29), cardBorderBottom: Color(hex: 0x331E29),
        cardShadow: Color(hex: 0x331E29, opacity: 0.28),
        textPrimary: Color(hex: 0x2B1923), textSecondary: Color(hex: 0x6B4758), textTertiary: Color(hex: 0x9C7587),
        accentPrimary: Color(hex: 0xE6496C), accentSecondary: Color(hex: 0xF57D6C), accentGlow: Color(hex: 0xE6496C, opacity: 0.35),
        caution: Color(hex: 0xD97706),
        ringTrack: Color(hex: 0xF5DCE6), barTrack: Color(hex: 0xF4DCE6),
        frozenBg: Color(hex: 0x5B8DEF, opacity: 0.13), frozenBorder: Color(hex: 0x331E29, opacity: 0.55), frozenFg: Color(hex: 0x2B5BB5),
        clamshellBg: Color(hex: 0xF59E0B, opacity: 0.14), clamshellBorder: Color(hex: 0x331E29, opacity: 0.55), clamshellFg: Color(hex: 0x9A5B06),
        alertBg: Color(hex: 0xE11D48, opacity: 0.12), alertBorder: Color(hex: 0x331E29, opacity: 0.65), alertFg: Color(hex: 0xBE123C)
    )

    // 5) Warm Sketchbook — Craft graph-paper cream, sepia ink + dashed notebook stitch, terracotta & olive!
    static let sketch = ThemePalette(
        theme: .sketch, colorScheme: .light, fontDesign: .rounded,
        cardCornerRadius: 10, cardBorderWidth: 1.25, hardShadowOffset: CGSize(width: 1.5, height: 2.0), dashedInnerBorder: true,
        previewSwatches: [Color(hex: 0xFBF3E2), Color(hex: 0xD96B38), Color(hex: 0x4E734E)],
        canvasTop: Color(hex: 0xFCF5E5), canvasBottom: Color(hex: 0xF1E4C9),
        auraPrimary: Color(hex: 0xF2B880), auraSecondary: Color(hex: 0xB8CFA8), auraTertiary: Color(hex: 0xF5D9A6),
        cardFill: Color(hex: 0xFFFDF8, opacity: 0.90), cardElevatedFill: Color(hex: 0xFFFBF0, opacity: 0.96), cardHoverFill: Color(hex: 0xFFF7E4),
        cardBorderTop: Color(hex: 0x7A573B, opacity: 0.52), cardBorderBottom: Color(hex: 0x7A573B, opacity: 0.36),
        cardShadow: Color(hex: 0x6E4E34, opacity: 0.16),
        textPrimary: Color(hex: 0x362619), textSecondary: Color(hex: 0x6E5540), textTertiary: Color(hex: 0x9A816A),
        accentPrimary: Color(hex: 0xD4622F), accentSecondary: Color(hex: 0xE69349), accentGlow: Color(hex: 0xD4622F, opacity: 0.30),
        caution: Color(hex: 0xB87314),
        ringTrack: Color(hex: 0xE8D8BE), barTrack: Color(hex: 0xE8DAC2),
        frozenBg: Color(hex: 0x4D7A8A, opacity: 0.13), frozenBorder: Color(hex: 0x4D7A8A, opacity: 0.40), frozenFg: Color(hex: 0x355C6B),
        clamshellBg: Color(hex: 0x557C55, opacity: 0.14), clamshellBorder: Color(hex: 0x557C55, opacity: 0.42), clamshellFg: Color(hex: 0x365936),
        alertBg: Color(hex: 0xC23D2B, opacity: 0.12), alertBorder: Color(hex: 0xC23D2B, opacity: 0.40), alertFg: Color(hex: 0xA83020)
    )

    // 6) Hacker Phosphor CRT — Pitch black, emerald green phosphor glow, razor-sharp 2pt wireframe, monospace!
    static let terminal = ThemePalette(
        theme: .terminal, colorScheme: .dark, fontDesign: .monospaced,
        cardCornerRadius: 2, cardBorderWidth: 1.0, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0x050C07), Color(hex: 0x39FF88), Color(hex: 0xFFB000)],
        canvasTop: Color(hex: 0x040906), canvasBottom: Color(hex: 0x08130C),
        auraPrimary: Color(hex: 0x22C55E), auraSecondary: Color(hex: 0x10B981), auraTertiary: Color(hex: 0x14532D),
        cardFill: Color(hex: 0x08160D, opacity: 0.92), cardElevatedFill: Color(hex: 0x0C2214, opacity: 0.96), cardHoverFill: Color(hex: 0x112E1B, opacity: 0.98),
        cardBorderTop: Color(hex: 0x39FF88, opacity: 0.48), cardBorderBottom: Color(hex: 0x39FF88, opacity: 0.24),
        cardShadow: Color(hex: 0x39FF88, opacity: 0.12),
        textPrimary: Color(hex: 0xD8FFE6), textSecondary: Color(hex: 0x7EDBA3), textTertiary: Color(hex: 0x458E62),
        accentPrimary: Color(hex: 0x39FF88), accentSecondary: Color(hex: 0x14D990), accentGlow: Color(hex: 0x39FF88, opacity: 0.48),
        caution: Color(hex: 0xFFB000),
        ringTrack: Color(hex: 0x12331E), barTrack: Color(hex: 0x102E1B),
        frozenBg: Color(hex: 0x22D3EE, opacity: 0.12), frozenBorder: Color(hex: 0x22D3EE, opacity: 0.45), frozenFg: Color(hex: 0x5EEAD4),
        clamshellBg: Color(hex: 0xFFB000, opacity: 0.12), clamshellBorder: Color(hex: 0xFFB000, opacity: 0.45), clamshellFg: Color(hex: 0xFFC94D),
        alertBg: Color(hex: 0xFF4757, opacity: 0.16), alertBorder: Color(hex: 0xFF4757, opacity: 0.55), alertFg: Color(hex: 0xFF6B7A)
    )

    // 7) Mythic Guochao Wukong — Obsidian lacquer, molten gold gilt & vermilion flame clouds, regal serif!
    static let wukong = ThemePalette(
        theme: .wukong, colorScheme: .dark, fontDesign: .serif,
        cardCornerRadius: 8, cardBorderWidth: 1.2, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0x160B07), Color(hex: 0xE63E22), Color(hex: 0xF5BE3F)],
        canvasTop: Color(hex: 0x120906), canvasBottom: Color(hex: 0x231109),
        auraPrimary: Color(hex: 0xFF5A1F), auraSecondary: Color(hex: 0xF5BE3F), auraTertiary: Color(hex: 0xB91C1C),
        cardFill: Color(hex: 0x1E110B, opacity: 0.90), cardElevatedFill: Color(hex: 0x2A170F, opacity: 0.95), cardHoverFill: Color(hex: 0x361E14, opacity: 0.98),
        cardBorderTop: Color(hex: 0xF7C954, opacity: 0.68), cardBorderBottom: Color(hex: 0xD14124, opacity: 0.38),
        cardShadow: Color(hex: 0x050201, opacity: 0.72),
        textPrimary: Color(hex: 0xFFF4E2), textSecondary: Color(hex: 0xDFBD92), textTertiary: Color(hex: 0xA8845E),
        accentPrimary: Color(hex: 0xF5B82E), accentSecondary: Color(hex: 0xE63E22), accentGlow: Color(hex: 0xFF5A1F, opacity: 0.52),
        caution: Color(hex: 0xFF9F1C),
        ringTrack: Color(hex: 0x3B2116), barTrack: Color(hex: 0x341D13),
        frozenBg: Color(hex: 0xF5B82E, opacity: 0.14), frozenBorder: Color(hex: 0xF5B82E, opacity: 0.52), frozenFg: Color(hex: 0xFDE08D),
        clamshellBg: Color(hex: 0xE63E22, opacity: 0.16), clamshellBorder: Color(hex: 0xE63E22, opacity: 0.52), clamshellFg: Color(hex: 0xFF8C73),
        alertBg: Color(hex: 0xFF3B30, opacity: 0.18), alertBorder: Color(hex: 0xFF5A4F, opacity: 0.62), alertFg: Color(hex: 0xFF7A70)
    )

    // 8) Yuzu Onsen Pop — Sunny cream-matcha claymorphic jelly pills, honey tangerine & mint bubbles!
    static let yuzu = ThemePalette(
        theme: .yuzu, colorScheme: .light, fontDesign: .rounded,
        cardCornerRadius: 18, cardBorderWidth: 1.35, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0xFFFBF0), Color(hex: 0xF58A1F), Color(hex: 0x45B880)],
        canvasTop: Color(hex: 0xFFFBF0), canvasBottom: Color(hex: 0xEBF7EC),
        auraPrimary: Color(hex: 0xFFB84D), auraSecondary: Color(hex: 0x6CD49C), auraTertiary: Color(hex: 0xFFE380),
        cardFill: Color(hex: 0xFFFFFF, opacity: 0.92), cardElevatedFill: Color(hex: 0xFFFDF6, opacity: 0.98), cardHoverFill: Color(hex: 0xFFF7E4, opacity: 1.0),
        cardBorderTop: Color(hex: 0xFFC56B, opacity: 0.62), cardBorderBottom: Color(hex: 0x84D4A7, opacity: 0.48),
        cardShadow: Color(hex: 0xD98B26, opacity: 0.14),
        textPrimary: Color(hex: 0x362A1E), textSecondary: Color(hex: 0x705E4A), textTertiary: Color(hex: 0xA6937E),
        accentPrimary: Color(hex: 0xF2861B), accentSecondary: Color(hex: 0x45B880), accentGlow: Color(hex: 0xFF9E2C, opacity: 0.34),
        caution: Color(hex: 0xE07A16),
        ringTrack: Color(hex: 0xF5E7CE), barTrack: Color(hex: 0xEFE4CF),
        frozenBg: Color(hex: 0x45B880, opacity: 0.13), frozenBorder: Color(hex: 0x45B880, opacity: 0.45), frozenFg: Color(hex: 0x22784E),
        clamshellBg: Color(hex: 0xF2861B, opacity: 0.13), clamshellBorder: Color(hex: 0xF2861B, opacity: 0.45), clamshellFg: Color(hex: 0xAD580A),
        alertBg: Color(hex: 0xE84855, opacity: 0.12), alertBorder: Color(hex: 0xE84855, opacity: 0.45), alertFg: Color(hex: 0xC92A38)
    )

    // 9) Astral Tarot Velvet — Midnight royal indigo, antique champagne gold Art Deco filigree & zodiac stars!
    static let tarot = ThemePalette(
        theme: .tarot, colorScheme: .dark, fontDesign: .serif,
        cardCornerRadius: 10, cardBorderWidth: 0.95, hardShadowOffset: .zero, dashedInnerBorder: false,
        previewSwatches: [Color(hex: 0x0C132E), Color(hex: 0xE8C374), Color(hex: 0x8B7CF6)],
        canvasTop: Color(hex: 0x090E24), canvasBottom: Color(hex: 0x141D42),
        auraPrimary: Color(hex: 0x6D5EF6), auraSecondary: Color(hex: 0xE8C374), auraTertiary: Color(hex: 0x38BDF8),
        cardFill: Color(hex: 0x111838, opacity: 0.88), cardElevatedFill: Color(hex: 0x18224C, opacity: 0.94), cardHoverFill: Color(hex: 0x202D62, opacity: 0.98),
        cardBorderTop: Color(hex: 0xEAC97E, opacity: 0.58), cardBorderBottom: Color(hex: 0x8B7CF6, opacity: 0.30),
        cardShadow: Color(hex: 0x030510, opacity: 0.65),
        textPrimary: Color(hex: 0xF7F1E1), textSecondary: Color(hex: 0xBCC4E6), textTertiary: Color(hex: 0x7D89BA),
        accentPrimary: Color(hex: 0xE8C374), accentSecondary: Color(hex: 0x8B7CF6), accentGlow: Color(hex: 0xE8C374, opacity: 0.44),
        caution: Color(hex: 0xF59E0B),
        ringTrack: Color(hex: 0x1F2B58), barTrack: Color(hex: 0x1C2750),
        frozenBg: Color(hex: 0x8B7CF6, opacity: 0.16), frozenBorder: Color(hex: 0xE8C374, opacity: 0.48), frozenFg: Color(hex: 0xD2CBFF),
        clamshellBg: Color(hex: 0xE8C374, opacity: 0.14), clamshellBorder: Color(hex: 0xE8C374, opacity: 0.50), clamshellFg: Color(hex: 0xF6DDA0),
        alertBg: Color(hex: 0xF43F5E, opacity: 0.16), alertBorder: Color(hex: 0xF43F5E, opacity: 0.50), alertFg: Color(hex: 0xFB7185)
    )
}

extension AppTheme {
    var palette: ThemePalette {
        switch self {
        case .radiant: .radiant
        case .serene: .serene
        case .pixel: .pixel
        case .sakura: .sakura
        case .sketch: .sketch
        case .terminal: .terminal
        case .wukong: .wukong
        case .yuzu: .yuzu
        case .tarot: .tarot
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

// MARK: - 6 Distinct Static 2D Editorial Art Backdrops (0.0% Idle CPU!)

struct ThemedCanvasBackground: View {
    let palette: ThemePalette

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [palette.canvasTop, palette.canvasBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            switch palette.theme {
            case .radiant:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.24), palette.auraPrimary.opacity(0.06), .clear],
                               center: UnitPoint(x: 0.14, y: 0.08), startRadius: 0, endRadius: 340)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.20), palette.auraSecondary.opacity(0.05), .clear],
                               center: UnitPoint(x: 0.90, y: 0.34), startRadius: 0, endRadius: 310)
                RadialGradient(colors: [palette.auraTertiary.opacity(0.12), .clear],
                               center: UnitPoint(x: 0.48, y: 0.96), startRadius: 0, endRadius: 290)
                MicroDotGrid(color: .white.opacity(0.045), step: 14)

            case .serene:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.28), .clear],
                               center: UnitPoint(x: 0.16, y: 0.10), startRadius: 0, endRadius: 320)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.24), .clear],
                               center: UnitPoint(x: 0.88, y: 0.32), startRadius: 0, endRadius: 300)
                InkMountainBackdrop()
                SilkSheen()

            case .pixel:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.14), .clear],
                               center: UnitPoint(x: 0.15, y: 0.12), startRadius: 0, endRadius: 280)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.16), .clear],
                               center: UnitPoint(x: 0.85, y: 0.82), startRadius: 0, endRadius: 300)
                PixelGridBackdrop()

            case .sakura:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.32), .clear],
                               center: UnitPoint(x: 0.92, y: 0.06), startRadius: 0, endRadius: 280)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.22), .clear],
                               center: UnitPoint(x: 0.08, y: 0.92), startRadius: 0, endRadius: 260)
                MangaScreentoneBackdrop()

            case .sketch:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.24), .clear],
                               center: UnitPoint(x: 0.85, y: 0.12), startRadius: 0, endRadius: 300)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.22), .clear],
                               center: UnitPoint(x: 0.12, y: 0.88), startRadius: 0, endRadius: 280)
                GraphPaperBackdrop()

            case .terminal:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.16), .clear],
                               center: UnitPoint(x: 0.5, y: 0.15), startRadius: 0, endRadius: 360)
                TerminalScanlineBackdrop()

            case .wukong:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.24), palette.auraTertiary.opacity(0.08), .clear],
                               center: UnitPoint(x: 0.85, y: 0.10), startRadius: 0, endRadius: 310)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.18), .clear],
                               center: UnitPoint(x: 0.14, y: 0.90), startRadius: 0, endRadius: 300)
                GuochaoCloudBackdrop()

            case .yuzu:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.24), .clear],
                               center: UnitPoint(x: 0.14, y: 0.08), startRadius: 0, endRadius: 300)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.22), .clear],
                               center: UnitPoint(x: 0.88, y: 0.90), startRadius: 0, endRadius: 300)
                OnsenBubbleBackdrop()

            case .tarot:
                RadialGradient(colors: [palette.auraPrimary.opacity(0.26), .clear],
                               center: UnitPoint(x: 0.22, y: 0.12), startRadius: 0, endRadius: 340)
                RadialGradient(colors: [palette.auraSecondary.opacity(0.16), .clear],
                               center: UnitPoint(x: 0.85, y: 0.82), startRadius: 0, endRadius: 300)
                ConstellationBackdrop()
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MicroDotGrid: View {
    let color: Color
    let step: CGFloat
    var body: some View {
        Canvas { ctx, size in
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
            ctx.fill(dots, with: .color(color))
        }
    }
}

private struct InkMountainBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            // Distant misty ink mountain ridge at bottom third
            var far = Path()
            far.move(to: CGPoint(x: 0, y: size.height))
            far.addLine(to: CGPoint(x: 0, y: size.height * 0.78))
            far.addQuadCurve(to: CGPoint(x: size.width * 0.42, y: size.height * 0.72),
                             control: CGPoint(x: size.width * 0.22, y: size.height * 0.66))
            far.addQuadCurve(to: CGPoint(x: size.width, y: size.height * 0.79),
                             control: CGPoint(x: size.width * 0.72, y: size.height * 0.82))
            far.addLine(to: CGPoint(x: size.width, y: size.height))
            far.closeSubpath()
            ctx.fill(far, with: .color(Color(hex: 0x6E8F7A, opacity: 0.08)))

            var near = Path()
            near.move(to: CGPoint(x: 0, y: size.height))
            near.addLine(to: CGPoint(x: 0, y: size.height * 0.88))
            near.addQuadCurve(to: CGPoint(x: size.width * 0.58, y: size.height * 0.84),
                              control: CGPoint(x: size.width * 0.30, y: size.height * 0.92))
            near.addQuadCurve(to: CGPoint(x: size.width, y: size.height * 0.82),
                              control: CGPoint(x: size.width * 0.82, y: size.height * 0.77))
            near.addLine(to: CGPoint(x: size.width, y: size.height))
            near.closeSubpath()
            ctx.fill(near, with: .color(Color(hex: 0x4E6878, opacity: 0.07)))
        }
    }
}

private struct PixelGridBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            let cell: CGFloat = 12
            var checkers = Path()
            var row = 0
            var y: CGFloat = 0
            while y < size.height {
                var col = row % 2
                var x = CGFloat(col) * cell
                while x < size.width {
                    checkers.addRect(CGRect(x: x, y: y, width: cell, height: cell))
                    x += cell * 2
                    col += 2
                }
                y += cell
                row += 1
            }
            ctx.fill(checkers, with: .color(.white.opacity(0.025)))
        }
    }
}

private struct MangaScreentoneBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            // Classic diagonal Japanese manga halftone screentone dots near top & bottom edges
            let step: CGFloat = 9
            var dots = Path()
            var row = 0
            var y: CGFloat = 4
            while y < size.height {
                let edgeWeight = max(0, 1 - min(y, size.height - y) / 140)
                if edgeWeight > 0.08 {
                    let r = 0.6 + edgeWeight * 1.15
                    let xOff: CGFloat = (row % 2 == 0) ? 0 : step / 2
                    var x = xOff
                    while x < size.width {
                        dots.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                        x += step
                    }
                }
                y += step
                row += 1
            }
            ctx.fill(dots, with: .color(Color(hex: 0xE6496C, opacity: 0.11)))
        }
    }
}

private struct GraphPaperBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 18
            var lines = Path()
            var x: CGFloat = step
            while x < size.width {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }
            var y: CGFloat = step
            while y < size.height {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }
            ctx.stroke(lines, with: .color(Color(hex: 0x8A6D4B, opacity: 0.08)), lineWidth: 0.6)
        }
    }
}

private struct TerminalScanlineBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            var lines = Path()
            var y: CGFloat = 1
            while y < size.height {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
                y += 3
            }
            ctx.stroke(lines, with: .color(Color(hex: 0x39FF88, opacity: 0.045)), lineWidth: 0.8)
        }
    }
}

private struct GuochaoCloudBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            // Traditional Chinese Ruyi scrolling auspicious cloud ribbons (鎏金祥云纹)
            func drawRuyiCloud(origin: CGPoint, scale s: CGFloat, flip: CGFloat) {
                var p = Path()
                // Tail ribbon flowing into twin Ruyi spirals
                p.move(to: CGPoint(x: origin.x, y: origin.y))
                p.addCurve(
                    to: CGPoint(x: origin.x + 48 * s * flip, y: origin.y - 10 * s),
                    control1: CGPoint(x: origin.x + 18 * s * flip, y: origin.y + 4 * s),
                    control2: CGPoint(x: origin.x + 30 * s * flip, y: origin.y - 14 * s)
                )
                p.addCurve(
                    to: CGPoint(x: origin.x + 76 * s * flip, y: origin.y - 4 * s),
                    control1: CGPoint(x: origin.x + 56 * s * flip, y: origin.y - 24 * s),
                    control2: CGPoint(x: origin.x + 74 * s * flip, y: origin.y - 20 * s)
                )
                p.addCurve(
                    to: CGPoint(x: origin.x + 58 * s * flip, y: origin.y + 6 * s),
                    control1: CGPoint(x: origin.x + 78 * s * flip, y: origin.y + 6 * s),
                    control2: CGPoint(x: origin.x + 64 * s * flip, y: origin.y + 10 * s)
                )
                p.addCurve(
                    to: CGPoint(x: origin.x + 98 * s * flip, y: origin.y + 8 * s),
                    control1: CGPoint(x: origin.x + 68 * s * flip, y: origin.y + 16 * s),
                    control2: CGPoint(x: origin.x + 94 * s * flip, y: origin.y + 20 * s)
                )
                ctx.stroke(p, with: .color(Color(hex: 0xF5BE3F, opacity: 0.22)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

                // Soft accompanying crimson-gold cloud mist
                let mist = CGRect(x: origin.x + (flip > 0 ? 32 : -92) * s, y: origin.y - 18 * s, width: 60 * s, height: 28 * s)
                ctx.fill(Path(ellipseIn: mist), with: .color(Color(hex: 0xE63E22, opacity: 0.06)))
            }
            drawRuyiCloud(origin: CGPoint(x: size.width - 10, y: 38), scale: 1.05, flip: -1)
            drawRuyiCloud(origin: CGPoint(x: 10, y: size.height - 34), scale: 1.15, flip: 1)

            // Scattered golden ember sparks
            let embers: [(CGFloat, CGFloat, CGFloat)] = [
                (0.18, 0.16, 1.8), (0.76, 0.24, 1.4), (0.88, 0.42, 2.0),
                (0.12, 0.62, 1.5), (0.64, 0.84, 1.9), (0.34, 0.90, 1.3)
            ]
            for (rx, ry, rad) in embers {
                let c = CGRect(x: size.width * rx - rad, y: size.height * ry - rad, width: rad * 2, height: rad * 2)
                ctx.fill(Path(ellipseIn: c), with: .color(Color(hex: 0xFFD166, opacity: 0.30)))
            }
        }
    }
}

private struct OnsenBubbleBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            // Gentle Japanese hot-spring water ripples & floating glossy yuzu bubbles
            let ripples: [(CGFloat, CGFloat, CGFloat, Color)] = [
                (0.86, 0.14, 42, Color(hex: 0xF2861B, opacity: 0.08)),
                (0.86, 0.14, 24, Color(hex: 0xF2861B, opacity: 0.11)),
                (0.14, 0.84, 52, Color(hex: 0x45B880, opacity: 0.09)),
                (0.14, 0.84, 30, Color(hex: 0x45B880, opacity: 0.12)),
            ]
            for (rx, ry, rad, col) in ripples {
                let rect = CGRect(x: size.width * rx - rad, y: size.height * ry - rad, width: rad * 2, height: rad * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(col), lineWidth: 1.4)
            }
            let bubbles: [(CGFloat, CGFloat, CGFloat, Color)] = [
                (0.10, 0.22, 8, Color(hex: 0xFFB84D, opacity: 0.16)),
                (0.16, 0.27, 4.5, Color(hex: 0x45B880, opacity: 0.16)),
                (0.88, 0.66, 9, Color(hex: 0x6CD49C, opacity: 0.16)),
                (0.82, 0.72, 5, Color(hex: 0xFFB84D, opacity: 0.18)),
                (0.52, 0.92, 6.5, Color(hex: 0xFFB84D, opacity: 0.14)),
            ]
            for (rx, ry, rad, col) in bubbles {
                let rect = CGRect(x: size.width * rx - rad, y: size.height * ry - rad, width: rad * 2, height: rad * 2)
                ctx.fill(Path(ellipseIn: rect), with: .color(col))
                let glint = CGRect(x: rect.minX + rad * 0.45, y: rect.minY + rad * 0.35, width: rad * 0.45, height: rad * 0.45)
                ctx.fill(Path(ellipseIn: glint), with: .color(.white.opacity(0.55)))
            }
        }
    }
}

private struct ConstellationBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            // Art Deco starfield & fine antique-gold constellation lines
            let pts: [CGPoint] = [
                CGPoint(x: size.width * 0.12, y: size.height * 0.12),
                CGPoint(x: size.width * 0.26, y: size.height * 0.08),
                CGPoint(x: size.width * 0.38, y: size.height * 0.18),
                CGPoint(x: size.width * 0.78, y: size.height * 0.14),
                CGPoint(x: size.width * 0.90, y: size.height * 0.25),
                CGPoint(x: size.width * 0.14, y: size.height * 0.80),
                CGPoint(x: size.width * 0.28, y: size.height * 0.88),
                CGPoint(x: size.width * 0.84, y: size.height * 0.82),
                CGPoint(x: size.width * 0.72, y: size.height * 0.91),
            ]
            var links = Path()
            let edges = [(0, 1), (1, 2), (3, 4), (5, 6), (7, 8)]
            for (a, b) in edges {
                links.move(to: pts[a])
                links.addLine(to: pts[b])
            }
            ctx.stroke(links, with: .color(Color(hex: 0xE8C374, opacity: 0.13)), lineWidth: 0.7)

            for (idx, pt) in pts.enumerated() {
                let r: CGFloat = (idx % 3 == 0) ? 3.2 : 1.7
                if idx % 3 == 0 {
                    // 4-point tarot diamond star
                    var star = Path()
                    star.move(to: CGPoint(x: pt.x, y: pt.y - r * 1.6))
                    star.addQuadCurve(to: CGPoint(x: pt.x + r * 1.6, y: pt.y), control: pt)
                    star.addQuadCurve(to: CGPoint(x: pt.x, y: pt.y + r * 1.6), control: pt)
                    star.addQuadCurve(to: CGPoint(x: pt.x - r * 1.6, y: pt.y), control: pt)
                    star.addQuadCurve(to: CGPoint(x: pt.x, y: pt.y - r * 1.6), control: pt)
                    star.closeSubpath()
                    ctx.fill(star, with: .color(Color(hex: 0xF2D48A, opacity: 0.34)))
                } else {
                    let dot = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: dot), with: .color(Color(hex: 0xE8C374, opacity: 0.30)))
                }
            }
            // Delicate celestial orbital arc
            let arcRect = CGRect(x: size.width * 0.55, y: -size.width * 0.35, width: size.width * 0.9, height: size.width * 0.9)
            ctx.stroke(Path(ellipseIn: arcRect), with: .color(Color(hex: 0xE8C374, opacity: 0.08)), lineWidth: 0.75)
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

// MARK: - Style-Adaptive Card Modifier

struct GlassCardModifier: ViewModifier {
    let palette: ThemePalette
    let cornerRadius: CGFloat
    let padding: CGFloat

    @State private var hovering = false

    func body(content: Content) -> some View {
        let r = palette.effectiveRadius(cornerRadius)
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        let hasHardShadow = palette.hardShadowOffset != .zero

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                shape.fill(hovering ? palette.cardHoverFill : palette.cardFill)
                    .shadow(
                        color: hasHardShadow ? palette.cardShadow : palette.cardShadow.opacity(0.55),
                        radius: hasHardShadow ? 0 : 5,
                        x: hasHardShadow ? palette.hardShadowOffset.width : 0,
                        y: hasHardShadow ? palette.hardShadowOffset.height : 2
                    )
                    .overlay {
                        if palette.theme == .radiant || palette.theme == .serene {
                            shape.fill(LinearGradient(colors: [.white.opacity(palette.isDark ? 0.055 : 0.28), .clear],
                                                      startPoint: .top, endPoint: .center))
                        }
                    }
                    .overlay {
                        if palette.dashedInnerBorder {
                            RoundedRectangle(cornerRadius: max(2, r - 2.5), style: .continuous)
                                .strokeBorder(
                                    Color(hex: 0x8B6849, opacity: 0.22),
                                    style: StrokeStyle(lineWidth: 0.75, dash: [4, 3])
                                )
                                .padding(2.5)
                        } else if palette.theme == .tarot {
                            // Art Deco double antique-gold hairline frame
                            RoundedRectangle(cornerRadius: max(2, r - 3), style: .continuous)
                                .strokeBorder(Color(hex: 0xE8C374, opacity: 0.18), lineWidth: 0.65)
                                .padding(3)
                        } else if palette.theme == .wukong {
                            // Subtle gilt inner rim for mythic black-gold lacquer cards
                            RoundedRectangle(cornerRadius: max(2, r - 2.5), style: .continuous)
                                .strokeBorder(Color(hex: 0xF5BE3F, opacity: 0.16), lineWidth: 0.65)
                                .padding(2.5)
                        }
                    }
            }
            .overlay {
                shape.strokeBorder(
                    hovering
                        ? LinearGradient(colors: [palette.accentPrimary.opacity(0.65), palette.cardBorderBottom], startPoint: .top, endPoint: .bottom)
                        : palette.cardBorderGradient,
                    lineWidth: palette.cardBorderWidth
                )
            }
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
