import MemNapCore
import SwiftUI

/// 6 Radically Distinct 2D Art Styles for MemNap's 0.00%-Idle-CPU Desktop Pet:
/// 1) `.cyberBot`     — Sci-Fi Floating Mecha Drone with Neon LED Visor (pairs with `.radiant`)
/// 2) `.inkCat`       — Chinese Ink-Wash Cat in a Celadon Porcelain Teacup (pairs with `.serene`)
/// 3) `.pixelBuddy`   — Crisp Integer-Grid 8-Bit Arcade Pixel Slime-Bot (pairs with `.pixel`)
/// 4) `.mangaKitsune` — Japanese Cel-Shaded Anime Kitsune Miko (pairs with `.sakura`)
/// 5) `.sketchShiba`  — Warm Storybook Shiba Inu with Plaid Scarf & Coffee Mug (pairs with `.sketch`)
/// 6) `.retroCRT`     — 1984 Mini Retro CRT Computer with Green Phosphor ASCII Face (pairs with `.terminal`)
/// ZERO TimelineViews, ZERO background timers, ZERO shared character templates!
struct PetCharacterArt: View {
    let persona: PetPersona
    let theme: AppTheme
    let sleeping: Bool
    let stressed: Bool
    let isDragging: Bool
    let clamshellActive: Bool

    private var dark: Bool { theme.palette.isDark }

    var body: some View {
        ZStack {
            // Grounded soft shadow
            Ellipse()
                .fill(RadialGradient(
                    colors: [shadowColor.opacity(0.32), shadowColor.opacity(0)],
                    center: .center, startRadius: 0, endRadius: 28
                ))
                .frame(width: 58, height: 11)
                .offset(y: 38)

            // 6 completely independent silhouettes & art mediums
            Group {
                switch persona {
                case .cyberBot: cyberMechaDrone
                case .inkCat: chineseInkTeacupCat
                case .pixelBuddy: retroPixelBuddy
                case .mangaKitsune: japaneseMangaKitsune
                case .sketchShiba: storybookSketchShiba
                case .retroCRT: hackerRetroCRT
                }
            }

            // Static Clamshell night-guard crescent badge (top-left, 0% CPU)
            if clamshellActive {
                clamshellMoonBadge
                    .offset(x: -36, y: -36)
            }

            // Static theme-matched sleep badge (top-right, 0% CPU)
            if sleeping && !isDragging {
                sleepZzzBadge
                    .offset(x: 35, y: -36)
            }

            // Classic sweatdrop when RAM pressure is elevated
            if stressed && !sleeping {
                mangaSweatDrop
                    .offset(x: 27, y: -15)
            }
        }
        .frame(width: 92, height: 96)
    }

    private var shadowColor: Color {
        switch persona {
        case .cyberBot: return Color(hex: 0x38E1FF)
        case .inkCat: return Color(hex: 0x4E6E5D)
        case .pixelBuddy: return Color(hex: 0x5CE65C)
        case .mangaKitsune: return Color(hex: 0xE6496C)
        case .sketchShiba: return Color(hex: 0xB8622E)
        case .retroCRT: return Color(hex: 0x39FF88)
        }
    }

    // MARK: - 1. Cyber Neon Floating Mecha Drone (.cyberBot)

    private var cyberMechaDrone: some View {
        let hullInk = Color(hex: 0x0C1326)
        let cyan = Color(hex: 0x38E1FF)
        let violet = Color(hex: 0xA78BFA)
        let ledColor: Color = stressed ? Color(hex: 0xFF6FA3) : (sleeping ? violet : cyan)

        return ZStack {
            // Hover thruster energy ring underneath
            Ellipse()
                .stroke(LinearGradient(colors: [cyan, violet], startPoint: .leading, endPoint: .trailing), lineWidth: 2.0)
                .frame(width: 32, height: 8)
                .shadow(color: cyan.opacity(0.8), radius: 5)
                .offset(y: 31)

            // Twin angled cyber wing thrusters
            HStack(spacing: 48) {
                MechaFinShape(flipped: false)
                    .fill(LinearGradient(colors: [Color(hex: 0x1E2A4A), Color(hex: 0x3B4E80)], startPoint: .top, endPoint: .bottom))
                    .overlay(MechaFinShape(flipped: false).stroke(cyan.opacity(0.85), lineWidth: 1.3))
                    .frame(width: 16, height: 28)
                MechaFinShape(flipped: true)
                    .fill(LinearGradient(colors: [Color(hex: 0x1E2A4A), Color(hex: 0x3B4E80)], startPoint: .top, endPoint: .bottom))
                    .overlay(MechaFinShape(flipped: true).stroke(violet.opacity(0.85), lineWidth: 1.3))
                    .frame(width: 16, height: 28)
            }
            .offset(y: 4)

            // Twin top cat-ear radar sensors
            HStack(spacing: 22) {
                RadarEarShape(flipped: false)
                    .fill(LinearGradient(colors: [cyan, Color(hex: 0x26345C)], startPoint: .top, endPoint: .bottom))
                    .overlay(RadarEarShape(flipped: false).stroke(hullInk, lineWidth: 1.4))
                    .frame(width: 14, height: 15)
                RadarEarShape(flipped: true)
                    .fill(LinearGradient(colors: [violet, Color(hex: 0x26345C)], startPoint: .top, endPoint: .bottom))
                    .overlay(RadarEarShape(flipped: true).stroke(hullInk, lineWidth: 1.4))
                    .frame(width: 14, height: 15)
            }
            .offset(y: -27)

            // Faceted armored hexagonal drone body
            HexDroneBody()
                .fill(LinearGradient(colors: [Color(hex: 0xE6F2FF), Color(hex: 0x99B5DB), Color(hex: 0x516894)], startPoint: .top, endPoint: .bottom))
                .overlay(HexDroneBody().stroke(hullInk, lineWidth: 1.8))
                .frame(width: 58, height: 50)
                .offset(y: 0)

            // Metallic armor bevel highlight
            Capsule()
                .fill(.white.opacity(0.75))
                .frame(width: 24, height: 2.5)
                .offset(y: -19)

            // Recessed glossy black LED visor
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x090F21), Color(hex: 0x151E3B)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ledColor.opacity(0.85), lineWidth: 1.4))
                .frame(width: 44, height: 25)
                .offset(y: 2)

            // Crisp neon LED digital face inside visor
            ZStack {
                if isDragging {
                    HStack(spacing: 11) {
                        DragChevron(pointsRight: true).stroke(ledColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)).frame(width: 7, height: 8)
                        DragChevron(pointsRight: false).stroke(ledColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)).frame(width: 7, height: 8)
                    }
                } else if sleeping {
                    HStack(spacing: 10) {
                        Capsule().fill(ledColor).frame(width: 9, height: 2.4)
                        Capsule().fill(ledColor).frame(width: 9, height: 2.4)
                    }
                } else if stressed {
                    HStack(spacing: 12) {
                        Text("!").font(.system(size: 13, weight: .black, design: .monospaced)).foregroundStyle(ledColor)
                        Text("!").font(.system(size: 13, weight: .black, design: .monospaced)).foregroundStyle(ledColor)
                    }
                } else {
                    HStack(spacing: 10) {
                        UpperLashArc().stroke(ledColor, style: StrokeStyle(lineWidth: 2.3, lineCap: .round)).frame(width: 9, height: 5)
                        UpperLashArc().stroke(ledColor, style: StrokeStyle(lineWidth: 2.3, lineCap: .round)).frame(width: 9, height: 5)
                    }
                    .offset(y: -2)
                    Capsule().fill(ledColor.opacity(0.75)).frame(width: 6, height: 1.8).offset(y: 6)
                }
            }
            .shadow(color: ledColor.opacity(0.85), radius: 4)
            .offset(y: 2)
        }
        .shadow(color: cyan.opacity(dark ? 0.34 : 0.14), radius: dark ? 9 : 4, y: 2)
    }

    // MARK: - 2. Chinese Ink-Wash Cat in Celadon Teacup (.inkCat)

    private var chineseInkTeacupCat: some View {
        let ink = Color(hex: 0x2C2B27)
        let celadonTop = Color(hex: 0xC9DDD0)
        let celadonBot = Color(hex: 0x8EB09C)

        return ZStack {
            // Two delicate bamboo leaves sprouting behind cup rim (right side)
            ZStack {
                Ellipse()
                    .fill(LinearGradient(colors: [Color(hex: 0x8EB892), Color(hex: 0x4E7A58)], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.1))
                    .frame(width: 8, height: 20)
                    .rotationEffect(.degrees(28))
                    .offset(x: 24, y: -8)
                Ellipse()
                    .fill(LinearGradient(colors: [Color(hex: 0xA8CCA8), Color(hex: 0x5A8564)], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.1))
                    .frame(width: 6.5, height: 15)
                    .rotationEffect(.degrees(54))
                    .offset(x: 31, y: -1)
            }

            // Round sumi-e ink white cat poking out of the teacup
            ZStack {
                // Soft charcoal-tipped ink cat ears
                HStack(spacing: 17) {
                    CatEarShape(flipped: false)
                        .fill(LinearGradient(colors: [Color(hex: 0x424440), Color(hex: 0xFBF7F0)], startPoint: .top, endPoint: .bottom))
                        .overlay(CatEarShape(flipped: false).stroke(ink, lineWidth: 1.5))
                        .frame(width: 15, height: 16)
                    CatEarShape(flipped: true)
                        .fill(LinearGradient(colors: [Color(hex: 0x424440), Color(hex: 0xFBF7F0)], startPoint: .top, endPoint: .bottom))
                        .overlay(CatEarShape(flipped: true).stroke(ink, lineWidth: 1.5))
                        .frame(width: 15, height: 16)
                }
                .offset(y: -25)

                // Soft xuan-paper white kitty dome
                Ellipse()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFFDF8), Color(hex: 0xF0E8DA)], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.6))
                    .frame(width: 46, height: 42)
                    .offset(y: -8)

                // Ink-wash forehead tabby marks (3 brush ticks)
                HStack(spacing: 3) {
                    Capsule().fill(Color(hex: 0x4B4C48, opacity: 0.75)).frame(width: 2.0, height: 5.5)
                    Capsule().fill(Color(hex: 0x4B4C48, opacity: 0.85)).frame(width: 2.2, height: 7.5)
                    Capsule().fill(Color(hex: 0x4B4C48, opacity: 0.75)).frame(width: 2.0, height: 5.5)
                }
                .offset(y: -22)

                // Expressive ink cat face
                ZStack {
                    HStack(spacing: 12) {
                        if isDragging {
                            DragChevron(pointsRight: true).stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)).frame(width: 5.5, height: 7)
                            DragChevron(pointsRight: false).stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)).frame(width: 5.5, height: 7)
                        } else if sleeping {
                            GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 8, height: 3.5)
                            GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 8, height: 3.5)
                        } else {
                            Circle().fill(ink).frame(width: 5.5, height: 5.5).overlay(Circle().fill(.white).frame(width: 2.0, height: 2.0).offset(x: -1, y: -1))
                            Circle().fill(ink).frame(width: 5.5, height: 5.5).overlay(Circle().fill(.white).frame(width: 2.0, height: 2.0).offset(x: -1, y: -1))
                        }
                    }
                    .offset(y: -11)

                    // Subtle terracotta cheeks + whiskers
                    HStack(spacing: 24) {
                        Ellipse().fill(Color(hex: 0xE08A78, opacity: 0.42)).frame(width: 8, height: 4.2)
                        Ellipse().fill(Color(hex: 0xE08A78, opacity: 0.42)).frame(width: 8, height: 4.2)
                    }
                    .offset(y: -5.5)

                    // Cat `:3` mouth
                    CatMouthShape()
                        .stroke(ink, style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round))
                        .frame(width: 8.5, height: 3.2)
                        .offset(y: -4.5)
                }
            }

            // Celadon Porcelain Teacup (foreground)
            ZStack {
                TeacupBowlShape()
                    .fill(LinearGradient(colors: [celadonTop, celadonBot, Color(hex: 0x6E927E)], startPoint: .top, endPoint: .bottom))
                    .overlay(TeacupBowlShape().stroke(ink, lineWidth: 1.6))
                    .frame(width: 60, height: 31)

                // Ceramic rim gloss
                Capsule()
                    .fill(.white.opacity(0.62))
                    .frame(width: 44, height: 2.5)
                    .offset(y: -11.5)

                // Tiny little paws resting over the teacup rim!
                HStack(spacing: 20) {
                    Capsule().fill(Color(hex: 0xFFFBF2)).overlay(Capsule().stroke(ink, lineWidth: 1.3)).frame(width: 11, height: 7)
                    Capsule().fill(Color(hex: 0xFFFBF2)).overlay(Capsule().stroke(ink, lineWidth: 1.3)).frame(width: 11, height: 7)
                }
                .offset(y: -14)

                // Traditional vermilion Chinese seal stamp (`眠`) on the porcelain cup!
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(Color(hex: 0xC44133))
                    .frame(width: 13, height: 13)
                    .overlay(
                        Text("眠")
                            .font(.system(size: 8.5, weight: .bold, design: .serif))
                            .foregroundStyle(Color(hex: 0xFFF6EA))
                    )
                    .offset(y: 2.5)
            }
            .offset(y: 19)
        }
        .shadow(color: Color(hex: 0x4E6E5D).opacity(0.22), radius: 5, y: 2)
    }

    // MARK: - 3. Pure Integer-Grid 8-Bit Arcade Pixel Buddy (.pixelBuddy)

    private var retroPixelBuddy: some View {
        // 16×16 genuine integer-aligned pixel art (ZERO anti-aliased curves!)
        // Legend: . empty, K dark outline, G mint body, L highlight, D shadow, B blush, E eye, Y gold crown/spark, W white
        let grid: [String] = {
            if sleeping {
                return [
                    "......KKKK......",
                    ".....KYYYYK.....",
                    "......KKKK......",
                    "....KKKKKKKK....",
                    "...KLLGGGGGGK...",
                    "..KLLGGGGGGGGK..",
                    "..KLGGGGGGGGGK..",
                    ".KGGGGGGGGGGGGK.",
                    ".KGKKKGGGGKKKGK.",
                    ".KGBBGGGGGGGBGK.",
                    ".KGGGGKKKKGGGGK.",
                    ".KGGGGGGGGGGGGK.",
                    "..KDDDDDDDDDDK..",
                    "..KKDDDDDDDDKK..",
                    "...KKK....KKK...",
                    "................",
                ]
            } else if isDragging {
                return [
                    "......KKKK......",
                    ".....KYYYYK.....",
                    "......KKKK......",
                    "....KKKKKKKK....",
                    "...KLLGGGGGGK...",
                    "..KLLGGGGGGGGK..",
                    "..KLGGGGGGGGGK..",
                    ".KGKGGGGGGGGKGK.",
                    ".KGGKGGGGGGKGGK.",
                    ".KGKGBBGGGBBKGK.",
                    ".KGGGGGKKGGGGGK.",
                    ".KGGGGGGGGGGGGK.",
                    "..KDDDDDDDDDDK..",
                    "..KKDDDDDDDDKK..",
                    "..KK........KK..",
                    "................",
                ]
            } else if stressed {
                return [
                    "......KKKK......",
                    ".....KYYYYK.....",
                    "......KKKK......",
                    "....KKKKKKKK....",
                    "...KLLGGGGGGK...",
                    "..KLLGGGGGGGGK..",
                    "..KLGGGGGGGGGK..",
                    ".KGGKKGGGGKKGGK.",
                    ".KGGKWGGGGKWGGK.",
                    ".KGBBGGKKGGBBGK.",
                    ".KGGGGKBBKGGGGK.",
                    ".KGGGGGGGGGGGGK.",
                    "..KDDDDDDDDDDK..",
                    "..KKDDDDDDDDKK..",
                    "...KKK....KKK...",
                    "................",
                ]
            } else {
                return [
                    "......KKKK......",
                    ".....KYYYYK.....",
                    "......KKKK......",
                    "....KKKKKKKK....",
                    "...KLLGGGGGGK...",
                    "..KLLGGGGGGGGK..",
                    "..KLGGGGGGGGGK..",
                    ".KGGKKGGGGKKGGK.",
                    ".KGGKWGGGGKWGGK.",
                    ".KGBBGGGGGGGBGK.",
                    ".KGGGGKGGKGGGGK.",
                    ".KGGGGGKKGGGGGK.",
                    "..KDDDDDDDDDDK..",
                    "..KKDDDDDDDDKK..",
                    "...KKK....KKK...",
                    "................",
                ]
            }
        }()

        return Canvas { ctx, size in
            let px: CGFloat = 4.5
            let ox = (size.width - px * 16) / 2
            let oy = (size.height - px * 16) / 2 + 4
            for (r, row) in grid.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard let col = pixelColor(ch) else { continue }
                    let rect = CGRect(x: floor(ox + CGFloat(c) * px), y: floor(oy + CGFloat(r) * px), width: px + 0.2, height: px + 0.2)
                    ctx.fill(Path(rect), with: .color(col))
                }
            }
        }
        .frame(width: 82, height: 82)
        .shadow(color: Color(hex: 0x060A14, opacity: 0.45), radius: 0, x: 3, y: 3)
    }

    private func pixelColor(_ ch: Character) -> Color? {
        switch ch {
        case "K": return Color(hex: 0x0F172A)
        case "G": return Color(hex: 0x4ADE80)
        case "L": return Color(hex: 0xBBF7D0)
        case "D": return Color(hex: 0x16A34A)
        case "B": return Color(hex: 0xFF7AA2)
        case "Y": return Color(hex: 0xFFD93D)
        case "W": return .white
        default: return nil
        }
    }

    // MARK: - 4. Japanese Cel-Shaded Manga Kitsune Miko (.mangaKitsune)

    private var japaneseMangaKitsune: some View {
        let ink = Color(hex: 0x331E29)
        let hairTop = Color(hex: 0xFFFBF7)
        let hairBot = Color(hex: 0xF3DFDF)
        let hairShadow = Color(hex: 0xDFC4C7)

        return ZStack {
            // Back hair
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [hairTop, hairShadow], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(ink, lineWidth: 1.6))
                .frame(width: 58, height: 52)
                .offset(y: 5)

            // Tall crimson-tipped fox ears
            HStack(spacing: 14) {
                FoxEarShape(flipped: false)
                    .fill(LinearGradient(colors: [Color(hex: 0xE6495C), Color(hex: 0xFFF7F2)], startPoint: .top, endPoint: .center))
                    .overlay(FoxEarShape(flipped: false).fill(Color(hex: 0xFFB0B9)).scaleEffect(0.52).offset(x: 1, y: 3))
                    .overlay(FoxEarShape(flipped: false).stroke(ink, lineWidth: 1.5))
                    .frame(width: 21, height: 25)
                FoxEarShape(flipped: true)
                    .fill(LinearGradient(colors: [Color(hex: 0xE6495C), Color(hex: 0xFFF7F2)], startPoint: .top, endPoint: .center))
                    .overlay(FoxEarShape(flipped: true).fill(Color(hex: 0xFFB0B9)).scaleEffect(0.52).offset(x: -1, y: 3))
                    .overlay(FoxEarShape(flipped: true).stroke(ink, lineWidth: 1.5))
                    .frame(width: 21, height: 25)
            }
            .offset(y: -26)

            // Shrine maiden collar & crimson bow
            ZStack {
                Capsule(style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF7F2), Color(hex: 0xF5D9DA)], startPoint: .top, endPoint: .bottom))
                    .overlay(CollarVShape().stroke(Color(hex: 0xE6495C), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)).frame(width: 18, height: 7).offset(y: -1.5))
                    .overlay(Capsule().stroke(ink, lineWidth: 1.5))
                    .frame(width: 35, height: 16.5)
                HStack(spacing: -2) {
                    RibbonWing(flipped: false).fill(Color(hex: 0xE6495C)).overlay(RibbonWing(flipped: false).stroke(ink, lineWidth: 1.0)).frame(width: 9, height: 7)
                    Circle().fill(Color(hex: 0xE6495C)).overlay(Circle().stroke(ink, lineWidth: 1.0)).frame(width: 5, height: 5)
                    RibbonWing(flipped: true).fill(Color(hex: 0xE6495C)).overlay(RibbonWing(flipped: true).stroke(ink, lineWidth: 1.0)).frame(width: 9, height: 7)
                }
                .offset(y: -1.5)
            }
            .offset(y: 29)

            // Head
            ChibiHeadShape()
                .fill(LinearGradient(colors: [Color(hex: 0xFFF5EE), Color(hex: 0xFDE5D8)], startPoint: .top, endPoint: .bottom))
                .overlay(ChibiHeadShape().stroke(ink, lineWidth: 1.6))
                .frame(width: 50, height: 46)
                .offset(y: 3)

            // Side hair locks
            HStack(spacing: 36) {
                SideLockShape(flipped: false)
                    .fill(LinearGradient(colors: [hairTop, hairBot], startPoint: .top, endPoint: .bottom))
                    .overlay(SideLockShape(flipped: false).stroke(ink, lineWidth: 1.4))
                    .frame(width: 11, height: 31)
                SideLockShape(flipped: true)
                    .fill(LinearGradient(colors: [hairTop, hairBot], startPoint: .top, endPoint: .bottom))
                    .overlay(SideLockShape(flipped: true).stroke(ink, lineWidth: 1.4))
                    .frame(width: 11, height: 31)
            }
            .offset(y: 10)

            // Front bangs + highlight
            ZStack {
                AnimeBangsShape()
                    .fill(LinearGradient(colors: [hairTop, hairBot], startPoint: .top, endPoint: .bottom))
                    .overlay(AnimeBangsShape().stroke(ink, lineWidth: 1.5))
                    .frame(width: 54, height: 27)
                HairSheenArc()
                    .stroke(LinearGradient(colors: [.white.opacity(0), .white.opacity(0.95), .white.opacity(0)], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                    .frame(width: 34, height: 8)
                    .offset(y: -4.5)
            }
            .offset(y: -12.5)

            // 5-petal sakura hair clip
            ZStack {
                ForEach(0..<5, id: \.self) { idx in
                    Ellipse()
                        .fill(Color(hex: 0xFF9EB5))
                        .overlay(Ellipse().stroke(ink, lineWidth: 0.7))
                        .frame(width: 5.5, height: 7.5)
                        .offset(y: -3.5)
                        .rotationEffect(.degrees(Double(idx) * 72))
                }
                Circle().fill(Color(hex: 0xFFE07A)).frame(width: 3.5, height: 3.5)
            }
            .offset(x: -16, y: -15)

            // Jewel ruby-amber anime eyes + blush + smile
            ZStack {
                HStack(spacing: 11) {
                    kitsuneEye(left: true, ink: ink)
                    kitsuneEye(left: false, ink: ink)
                }
                .offset(y: -2)

                HStack(spacing: 24) {
                    mangaBlush(Color(hex: 0xFF8B99))
                    mangaBlush(Color(hex: 0xFF8B99))
                }
                .offset(y: 6.5)

                if isDragging || stressed {
                    Circle().fill(Color(hex: 0xF28496)).overlay(Circle().stroke(ink, lineWidth: 1.1)).frame(width: 4.5, height: 4.5).offset(y: 8)
                } else {
                    GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.35, lineCap: .round)).frame(width: 6.5, height: 2.6).offset(y: 8)
                }
            }
            .offset(y: 8.5)
        }
        .compositingGroup()
        .shadow(color: Color(hex: 0x331E29).opacity(0.24), radius: 0, x: 2.5, y: 2.5)
    }

    @ViewBuilder
    private func kitsuneEye(left: Bool, ink: Color) -> some View {
        if isDragging {
            DragChevron(pointsRight: left).stroke(ink, style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)).frame(width: 6.5, height: 8)
        } else if sleeping {
            GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.9, lineCap: .round)).frame(width: 9.5, height: 4)
        } else {
            ZStack {
                Ellipse().fill(LinearGradient(colors: [Color(hex: 0x99253F), Color(hex: 0xF57D6C)], startPoint: .top, endPoint: .bottom)).frame(width: 9.5, height: 11.5)
                Ellipse().fill(ink.opacity(0.65)).frame(width: 5.5, height: 5.5).offset(y: -0.5)
                Capsule().fill(Color(hex: 0xFFE3A6).opacity(0.85)).frame(width: 5.0, height: 2.2).offset(y: 3.4)
                Circle().fill(.white).frame(width: 3.4, height: 3.4).offset(x: -1.8, y: -2.6)
                Circle().fill(.white.opacity(0.9)).frame(width: 1.6, height: 1.6).offset(x: 2.0, y: 1.8)
                UpperLashArc().stroke(ink, style: StrokeStyle(lineWidth: 2.1, lineCap: .round)).frame(width: 11.5, height: 5.5).offset(y: -4.2)
            }
            .frame(width: 11, height: 12)
        }
    }

    private func mangaBlush(_ color: Color) -> some View {
        ZStack {
            Ellipse().fill(color.opacity(stressed ? 0.65 : 0.44)).frame(width: 9.5, height: 5.2)
            HStack(spacing: 1.8) {
                Capsule().fill(color.opacity(0.75)).frame(width: 0.9, height: 3.2).rotationEffect(.degrees(18))
                Capsule().fill(color.opacity(0.75)).frame(width: 0.9, height: 3.2).rotationEffect(.degrees(18))
            }
        }
    }

    // MARK: - 5. Warm Storybook Shiba Inu with Plaid Scarf & Coffee Mug (.sketchShiba)

    private var storybookSketchShiba: some View {
        let sepia = Color(hex: 0x472E1B)
        let furTop = Color(hex: 0xE89B4C)
        let furBot = Color(hex: 0xCC7A31)
        let cream = Color(hex: 0xFFF7E6)

        return ZStack {
            // Cozy round torso in cream fur
            Capsule(style: .continuous)
                .fill(LinearGradient(colors: [furTop, furBot], startPoint: .top, endPoint: .bottom))
                .overlay(Capsule().stroke(sepia, lineWidth: 1.6))
                .frame(width: 40, height: 22)
                .offset(y: 26)

            // Perky triangular Shiba ears
            HStack(spacing: 24) {
                CatEarShape(flipped: false)
                    .fill(LinearGradient(colors: [furTop, furBot], startPoint: .top, endPoint: .bottom))
                    .overlay(CatEarShape(flipped: false).fill(Color(hex: 0xFCE2C4)).scaleEffect(0.55).offset(x: 1, y: 2.5))
                    .overlay(CatEarShape(flipped: false).stroke(sepia, lineWidth: 1.6))
                    .frame(width: 18, height: 19)
                CatEarShape(flipped: true)
                    .fill(LinearGradient(colors: [furTop, furBot], startPoint: .top, endPoint: .bottom))
                    .overlay(CatEarShape(flipped: true).fill(Color(hex: 0xFCE2C4)).scaleEffect(0.55).offset(x: -1, y: 2.5))
                    .overlay(CatEarShape(flipped: true).stroke(sepia, lineWidth: 1.6))
                    .frame(width: 18, height: 19)
            }
            .offset(y: -23)

            // Plump chubby Shiba head (wider puffy cheeks!)
            ShibaHeadShape()
                .fill(LinearGradient(colors: [furTop, furBot], startPoint: .top, endPoint: .bottom))
                .overlay(
                    // Iconic cream U-shaped Shiba cheek & muzzle mask!
                    ShibaCreamMask()
                        .fill(cream)
                        .frame(width: 50, height: 30)
                        .offset(y: 9)
                )
                .overlay(ShibaHeadShape().stroke(sepia, lineWidth: 1.7))
                .frame(width: 56, height: 48)
                .offset(y: 0)

            // Iconic cream oval Shiba eyebrows ("豆豆眉"!)
            HStack(spacing: 14) {
                Ellipse().fill(cream).frame(width: 6.5, height: 4.5).rotationEffect(.degrees(-12))
                Ellipse().fill(cream).frame(width: 6.5, height: 4.5).rotationEffect(.degrees(12))
            }
            .offset(y: -11)

            // Warm storybook Shiba eyes + nose + smile
            ZStack {
                HStack(spacing: 15) {
                    if isDragging {
                        DragChevron(pointsRight: true).stroke(sepia, style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)).frame(width: 6, height: 7)
                        DragChevron(pointsRight: false).stroke(sepia, style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)).frame(width: 6, height: 7)
                    } else if sleeping {
                        GentleSmileArc().stroke(sepia, style: StrokeStyle(lineWidth: 1.9, lineCap: .round)).frame(width: 8.5, height: 3.5)
                        GentleSmileArc().stroke(sepia, style: StrokeStyle(lineWidth: 1.9, lineCap: .round)).frame(width: 8.5, height: 3.5)
                    } else {
                        Circle().fill(sepia).frame(width: 6.5, height: 6.5).overlay(Circle().fill(.white).frame(width: 2.2, height: 2.2).offset(x: -1.2, y: -1.2))
                        Circle().fill(sepia).frame(width: 6.5, height: 6.5).overlay(Circle().fill(.white).frame(width: 2.2, height: 2.2).offset(x: -1.2, y: -1.2))
                    }
                }
                .offset(y: -2.5)

                // Rosy storybook cheek blush
                HStack(spacing: 28) {
                    Ellipse().fill(Color(hex: 0xEA7B58, opacity: 0.45)).frame(width: 8.5, height: 4.8)
                    Ellipse().fill(Color(hex: 0xEA7B58, opacity: 0.45)).frame(width: 8.5, height: 4.8)
                }
                .offset(y: 4)

                // Cute dark brown triangle puppy nose
                RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                    .fill(sepia)
                    .frame(width: 6.5, height: 4.5)
                    .offset(y: 3.5)

                // Happy puppy `w` mouth
                CatMouthShape()
                    .stroke(sepia, style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: 10, height: 4)
                    .offset(y: 8.5)
            }
            .offset(y: 1)

            // Cozy knitted crimson scarf with hanging plaid tail!
            ZStack {
                // Hanging scarf tail on left
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(Color(hex: 0xC84630))
                    .overlay(Rectangle().fill(Color(hex: 0xF5D08A, opacity: 0.85)).frame(height: 2.2).offset(y: 3))
                    .overlay(RoundedRectangle(cornerRadius: 3.5, style: .continuous).stroke(sepia, lineWidth: 1.3))
                    .frame(width: 10, height: 15)
                    .rotationEffect(.degrees(10))
                    .offset(x: -12, y: 7)

                // Scarf neck wrap
                Capsule(style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xD95338), Color(hex: 0xB53B24)], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        HStack(spacing: 6) {
                            Rectangle().fill(Color(hex: 0xF5D08A, opacity: 0.7)).frame(width: 2)
                            Rectangle().fill(Color(hex: 0xF5D08A, opacity: 0.7)).frame(width: 2)
                            Rectangle().fill(Color(hex: 0xF5D08A, opacity: 0.7)).frame(width: 2)
                        }
                        .clipShape(Capsule())
                    )
                    .overlay(Capsule().stroke(sepia, lineWidth: 1.4))
                    .frame(width: 38, height: 10.5)
            }
            .offset(y: 22)

            // Mini ceramic coffee mug held on bottom-right!
            ZStack {
                Circle()
                    .stroke(sepia, lineWidth: 1.5)
                    .frame(width: 6, height: 6)
                    .offset(x: 6.5, y: 0)
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color(hex: 0x4E7A5B))
                    .overlay(RoundedRectangle(cornerRadius: 3, style: .continuous).stroke(sepia, lineWidth: 1.3))
                    .frame(width: 12, height: 12)
                Capsule().fill(.white.opacity(0.65)).frame(width: 8, height: 1.8).offset(y: -4)
            }
            .offset(x: 16, y: 29)
        }
        .shadow(color: Color(hex: 0x6E4E34).opacity(0.22), radius: 4, y: 2)
    }

    // MARK: - 6. 1984 Mini Retro CRT Computer with Green Phosphor ASCII Face (.retroCRT)

    private var hackerRetroCRT: some View {
        let ink = Color(hex: 0x09120C)
        let green = Color(hex: 0x39FF88)
        let amber = Color(hex: 0xFFB000)
        let screenColor: Color = stressed ? Color(hex: 0xFF6B7A) : (sleeping ? Color(hex: 0x22D3EE) : green)

        let asciiFace: String = {
            if isDragging { return ">_<" }
            if sleeping { return "-_-" }
            if stressed { return "O_O" }
            return "^_^"
        }()

        return ZStack {
            // Tiny stubby computer feet
            HStack(spacing: 24) {
                RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x26332C)).overlay(RoundedRectangle(cornerRadius: 2).stroke(ink, lineWidth: 1.3)).frame(width: 12, height: 7)
                RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x26332C)).overlay(RoundedRectangle(cornerRadius: 2).stroke(ink, lineWidth: 1.3)).frame(width: 12, height: 7)
            }
            .offset(y: 33)

            // Classic boxy retro CRT computer chassis (matte graphite-olive with crisp bezel)
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x3B4A41), Color(hex: 0x243029)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(green.opacity(0.6), lineWidth: 1.4))
                .frame(width: 58, height: 60)
                .offset(y: 1)

            // Top ventilation slots
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { _ in
                    Capsule().fill(ink.opacity(0.75)).frame(width: 5, height: 1.8)
                }
            }
            .offset(y: -23)

            // Recessed curved phosphor CRT screen
            ZStack {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x030B06), Color(hex: 0x071C0F)], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(ink, lineWidth: 1.6))
                    .frame(width: 46, height: 34)

                // Phosphor ASCII face
                VStack(spacing: 1) {
                    Text(asciiFace)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(screenColor)
                        .shadow(color: screenColor.opacity(0.85), radius: 4)
                    Text(sleeping ? "NAP" : (stressed ? "HI!" : "OK_"))
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(screenColor.opacity(0.72))
                }

                // Subtle CRT glass reflection slash
                Capsule()
                    .fill(.white.opacity(0.14))
                    .frame(width: 14, height: 2)
                    .rotationEffect(.degrees(-25))
                    .offset(x: -12, y: -11)
            }
            .offset(y: -3)

            // Bottom drive bay: floppy slot + glowing power LED
            HStack(spacing: 12) {
                Circle()
                    .fill(sleeping ? amber : green)
                    .shadow(color: (sleeping ? amber : green).opacity(0.9), radius: 3)
                    .frame(width: 5.5, height: 5.5)
                RoundedRectangle(cornerRadius: 1)
                    .fill(ink)
                    .overlay(Rectangle().fill(green.opacity(0.35)).frame(height: 0.8))
                    .frame(width: 24, height: 3.5)
            }
            .offset(y: 22)
        }
        .shadow(color: green.opacity(dark ? 0.30 : 0.14), radius: dark ? 8 : 3, y: 2)
    }

    // MARK: - Static Style-Matched Status Badges (0.00% Idle CPU!)

    private var sleepZzzBadge: some View {
        let isMono = theme == .pixel || theme == .terminal
        return HStack(spacing: 0.5) {
            Text("z").font(.system(size: 8.5, weight: .black, design: isMono ? .monospaced : .rounded)).offset(y: 2)
            Text("Z").font(.system(size: 11, weight: .black, design: isMono ? .monospaced : .rounded)).offset(y: -1)
            Text("z").font(.system(size: 9, weight: .black, design: isMono ? .monospaced : .rounded)).offset(y: -3)
        }
        .foregroundStyle(theme.palette.frozenFg)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: isMono ? 3 : 9, style: .continuous)
                .fill(dark ? Color(hex: 0x0B1322, opacity: 0.94) : Color(hex: 0xFFFDF8, opacity: 0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: isMono ? 3 : 9, style: .continuous)
                        .stroke(theme.palette.frozenBorder, lineWidth: isMono ? 1.4 : 1.0)
                )
        )
        .shadow(color: .black.opacity(0.20), radius: isMono ? 0 : 3, x: isMono ? 1.5 : 0, y: isMono ? 1.5 : 1)
    }

    private var clamshellMoonBadge: some View {
        let isMono = theme == .pixel || theme == .terminal
        return ZStack {
            RoundedRectangle(cornerRadius: isMono ? 3 : 10, style: .continuous)
                .fill(dark ? Color(hex: 0x15142C, opacity: 0.94) : Color(hex: 0xFFF9EE, opacity: 0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: isMono ? 3 : 10, style: .continuous)
                        .stroke(Color(hex: 0xE5A93B).opacity(0.9), lineWidth: 1.2)
                )
                .frame(width: 19, height: 19)
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(Color(hex: 0xE5A93B))
        }
        .shadow(color: Color(hex: 0xE5A93B).opacity(0.32), radius: isMono ? 0 : 3, x: isMono ? 1.5 : 0, y: isMono ? 1.5 : 1)
    }

    private var mangaSweatDrop: some View {
        MangaSweatShape()
            .fill(LinearGradient(colors: [.white, Color(hex: 0x74D1FF)], startPoint: .top, endPoint: .bottom))
            .overlay(MangaSweatShape().stroke(Color(hex: 0x233858), lineWidth: 1.0))
            .frame(width: 7, height: 10.5)
    }
}

/// Compact avatar badge used in SettingsView world & persona picker cards.
struct PetPersonaMiniAvatar: View {
    let persona: PetPersona
    let theme: AppTheme

    var body: some View {
        PetCharacterArt(
            persona: persona,
            theme: theme,
            sleeping: false,
            stressed: false,
            isDragging: false,
            clamshellActive: false
        )
        .scaleEffect(0.46)
        .frame(width: 42, height: 42)
        .clipped()
    }
}

// MARK: - Custom Crisp 2D Vector Shapes

private struct HexDroneBody: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let w = r.width, h = r.height
            p.move(to: CGPoint(x: r.minX + w * 0.22, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - w * 0.22, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + h * 0.34))
            p.addLine(to: CGPoint(x: r.maxX - w * 0.08, y: r.maxY - h * 0.14))
            p.addLine(to: CGPoint(x: r.maxX - w * 0.26, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + w * 0.26, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + w * 0.08, y: r.maxY - h * 0.14))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + h * 0.34))
            p.closeSubpath()
        }
    }
}

private struct MechaFinShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        Path { p in
            let outer = flipped ? r.maxX : r.minX
            let inner = flipped ? r.minX : r.maxX
            p.move(to: CGPoint(x: outer, y: r.minY))
            p.addLine(to: CGPoint(x: inner, y: r.minY + r.height * 0.28))
            p.addLine(to: CGPoint(x: inner, y: r.maxY - r.height * 0.12))
            p.addLine(to: CGPoint(x: outer, y: r.maxY))
            p.closeSubpath()
        }
    }
}

private struct RadarEarShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        Path { p in
            let outer = flipped ? r.maxX : r.minX
            let inner = flipped ? r.minX : r.maxX
            p.move(to: CGPoint(x: outer, y: r.minY))
            p.addLine(to: CGPoint(x: inner, y: r.maxY))
            p.addLine(to: CGPoint(x: outer, y: r.maxY))
            p.closeSubpath()
        }
    }
}

private struct TeacupBowlShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let w = r.width, h = r.height
            p.move(to: CGPoint(x: r.minX, y: r.minY + h * 0.1))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + h * 0.1), control: CGPoint(x: r.midX, y: r.minY - h * 0.04))
            p.addCurve(to: CGPoint(x: r.minX + w * 0.72, y: r.maxY),
                       control1: CGPoint(x: r.maxX, y: r.minY + h * 0.76),
                       control2: CGPoint(x: r.minX + w * 0.86, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + w * 0.28, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.minX, y: r.minY + h * 0.1),
                       control1: CGPoint(x: r.minX + w * 0.14, y: r.maxY),
                       control2: CGPoint(x: r.minX, y: r.minY + h * 0.76))
            p.closeSubpath()
        }
    }
}

private struct ShibaHeadShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let w = r.width, h = r.height
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + h * 0.62),
                       control1: CGPoint(x: r.minX + w * 0.84, y: r.minY),
                       control2: CGPoint(x: r.maxX, y: r.minY + h * 0.26))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                       control1: CGPoint(x: r.maxX, y: r.minY + h * 0.94),
                       control2: CGPoint(x: r.minX + w * 0.76, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.minX, y: r.minY + h * 0.62),
                       control1: CGPoint(x: r.minX + w * 0.24, y: r.maxY),
                       control2: CGPoint(x: r.minX, y: r.minY + h * 0.94))
            p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                       control1: CGPoint(x: r.minX, y: r.minY + h * 0.26),
                       control2: CGPoint(x: r.minX + w * 0.16, y: r.minY))
            p.closeSubpath()
        }
    }
}

private struct ShibaCreamMask: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let w = r.width, h = r.height
            p.move(to: CGPoint(x: r.midX, y: r.minY + h * 0.15))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + h * 0.42), control: CGPoint(x: r.minX + w * 0.78, y: r.minY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                       control1: CGPoint(x: r.maxX, y: r.maxY * 0.92),
                       control2: CGPoint(x: r.minX + w * 0.76, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.minX, y: r.minY + h * 0.42),
                       control1: CGPoint(x: r.minX + w * 0.24, y: r.maxY),
                       control2: CGPoint(x: r.minX, y: r.maxY * 0.92))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY + h * 0.15), control: CGPoint(x: r.minX + w * 0.22, y: r.minY))
            p.closeSubpath()
        }
    }
}

private struct ChibiHeadShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + h * 0.56),
                   control1: CGPoint(x: r.minX + w * 0.86, y: r.minY),
                   control2: CGPoint(x: r.maxX, y: r.minY + h * 0.22))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                   control1: CGPoint(x: r.maxX, y: r.minY + h * 0.88),
                   control2: CGPoint(x: r.minX + w * 0.74, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.minX, y: r.minY + h * 0.56),
                   control1: CGPoint(x: r.minX + w * 0.26, y: r.maxY),
                   control2: CGPoint(x: r.minX, y: r.minY + h * 0.88))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + h * 0.22),
                   control2: CGPoint(x: r.minX + w * 0.14, y: r.minY))
        return p
    }
}

private struct AnimeBangsShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.minX + w * 0.04, y: r.maxY * 0.78))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX + w * 0.02, y: r.minY + h * 0.18),
                   control2: CGPoint(x: r.minX + w * 0.24, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX - w * 0.04, y: r.maxY * 0.78),
                   control1: CGPoint(x: r.minX + w * 0.76, y: r.minY),
                   control2: CGPoint(x: r.maxX - w * 0.02, y: r.minY + h * 0.18))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.72, y: r.maxY * 0.94), control: CGPoint(x: r.minX + w * 0.84, y: r.maxY * 0.88))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.62, y: r.maxY * 0.62), control: CGPoint(x: r.minX + w * 0.68, y: r.maxY * 0.74))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY * 1.0), control: CGPoint(x: r.minX + w * 0.56, y: r.maxY * 0.92))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.38, y: r.maxY * 0.62), control: CGPoint(x: r.minX + w * 0.44, y: r.maxY * 0.92))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.26, y: r.maxY * 0.94), control: CGPoint(x: r.minX + w * 0.32, y: r.maxY * 0.74))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.04, y: r.maxY * 0.78), control: CGPoint(x: r.minX + w * 0.15, y: r.maxY * 0.88))
        p.closeSubpath()
        return p
    }
}

private struct SideLockShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let outer = flipped ? r.maxX : r.minX
        let inner = flipped ? r.minX : r.maxX
        let mid = r.midX
        p.move(to: CGPoint(x: inner, y: r.minY + r.height * 0.08))
        p.addQuadCurve(to: CGPoint(x: outer, y: r.minY + r.height * 0.24), control: CGPoint(x: mid, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: mid, y: r.maxY), control: CGPoint(x: outer, y: r.minY + r.height * 0.68))
        p.addQuadCurve(to: CGPoint(x: inner, y: r.minY + r.height * 0.08), control: CGPoint(x: inner, y: r.minY + r.height * 0.64))
        p.closeSubpath()
        return p
    }
}

private struct CollarVShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        }
    }
}

private struct CatEarShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tipX = flipped ? r.maxX * 0.78 : r.maxX * 0.22
        p.move(to: CGPoint(x: tipX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: flipped ? r.maxX : r.maxX * 0.86, y: r.minY + r.height * 0.32))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY), control: CGPoint(x: r.midX, y: r.maxY * 0.92))
        p.addQuadCurve(to: CGPoint(x: tipX, y: r.minY), control: CGPoint(x: flipped ? r.maxX * 0.14 : r.minX, y: r.minY + r.height * 0.32))
        p.closeSubpath()
        return p
    }
}

private struct FoxEarShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tipX = flipped ? r.maxX * 0.86 : r.maxX * 0.14
        p.move(to: CGPoint(x: tipX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.maxY),
                   control1: CGPoint(x: flipped ? r.maxX * 1.02 : r.maxX * 0.65, y: r.minY + r.height * 0.25),
                   control2: CGPoint(x: r.maxX, y: r.maxY * 0.72))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.addCurve(to: CGPoint(x: tipX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.maxY * 0.72),
                   control2: CGPoint(x: flipped ? r.maxX * 0.35 : -r.maxX * 0.02, y: r.minY + r.height * 0.25))
        p.closeSubpath()
        return p
    }
}

private struct RibbonWing: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        Path { p in
            let outer = flipped ? r.maxX : r.minX
            let inner = flipped ? r.minX : r.maxX
            p.move(to: CGPoint(x: inner, y: r.midY))
            p.addLine(to: CGPoint(x: outer, y: r.minY))
            p.addLine(to: CGPoint(x: outer, y: r.maxY))
            p.closeSubpath()
        }
    }
}

private struct HairSheenArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY))
        }
    }
}

private struct UpperLashArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY))
        }
    }
}

private struct GentleSmileArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + r.height * 2))
        }
    }
}

private struct CatMouthShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY + r.height * 0.45), control: CGPoint(x: r.minX + r.width * 0.25, y: r.maxY * 1.25))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.minX + r.width * 0.75, y: r.maxY * 1.25))
        }
    }
}

private struct DragChevron: Shape {
    var pointsRight: Bool
    func path(in r: CGRect) -> Path {
        Path { p in
            let tip = pointsRight ? r.maxX : r.minX
            let base = pointsRight ? r.minX : r.maxX
            p.move(to: CGPoint(x: base, y: r.minY))
            p.addLine(to: CGPoint(x: tip, y: r.midY))
            p.addLine(to: CGPoint(x: base, y: r.maxY))
        }
    }
}

private struct MangaSweatShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                       control1: CGPoint(x: r.maxX + r.width * 0.1, y: r.midY),
                       control2: CGPoint(x: r.maxX, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                       control1: CGPoint(x: r.minX, y: r.maxY),
                       control2: CGPoint(x: r.minX - r.width * 0.1, y: r.midY))
        }
    }
}
