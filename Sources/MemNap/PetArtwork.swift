import MemNapCore
import SwiftUI

/// 9 Radically Distinct 2D Art Styles for MemNap's 0.00%-Idle-CPU Desktop Pet:
/// 1) `.cyberBot`     — Sci-Fi Floating Mecha Drone with Neon LED Visor (pairs with `.radiant`)
/// 2) `.inkCat`       — Chinese Ink-Wash Cat in a Celadon Porcelain Teacup (pairs with `.serene`)
/// 3) `.pixelBuddy`   — Crisp Integer-Grid 8-Bit Arcade Pixel Slime-Bot (pairs with `.pixel`)
/// 4) `.mangaKitsune` — Japanese Cel-Shaded Anime Kitsune Miko (pairs with `.sakura`)
/// 5) `.sketchShiba`  — Warm Storybook Shiba Inu with Plaid Scarf & Coffee Mug (pairs with `.sketch`)
/// 6) `.retroCRT`     — 1984 Mini Retro CRT Computer with Green Phosphor ASCII Face (pairs with `.terminal`)
/// 7) `.monkeyKing`   — Mythic Guochao Sun Wukong on Somersault Cloud with Twin Plumes & Jingu Bang (pairs with `.wukong`)
/// 8) `.capybara`     — Zen Onsen Capybara in Steaming Hinoki Tub with Yuzu Orange on Head (pairs with `.yuzu`)
/// 9) `.astralOwl`    — Midnight Art Deco Astrologer Owl on Golden Crescent Moon (pairs with `.tarot`)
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

            // 9 completely independent silhouettes & art mediums
            Group {
                switch persona {
                case .cyberBot: cyberMechaDrone
                case .inkCat: chineseInkTeacupCat
                case .pixelBuddy: retroPixelBuddy
                case .mangaKitsune: japaneseMangaKitsune
                case .sketchShiba: storybookSketchShiba
                case .retroCRT: hackerRetroCRT
                case .monkeyKing: guochaoMonkeyKing
                case .capybara: onsenCapybara
                case .astralOwl: tarotAstralOwl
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

            // Classic sweatdrop when RAM pressure is elevated (skipped on Sun Wukong, who gets blazing golden battle flames instead!)
            if stressed && !sleeping && persona != .monkeyKing {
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
        case .monkeyKing: return Color(hex: 0xF5B82E)
        case .capybara: return Color(hex: 0xD98B26)
        case .astralOwl: return Color(hex: 0xE8C374)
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

    // MARK: - 7. Gallant Mythic Guoman Sun Wukong — 意气风发齐天大圣 (.monkeyKing)

    private var guochaoMonkeyKing: some View {
        // High-contrast dark-mythic guoman warrior illustration (Qumolu / Wukong aesthetic):
        // Tall heroic anime proportions, chiseled jawline, razor-sharp fiery golden eyes, wild wind-swept hair,
        // sweeping pheasant plumes, tattered billowing crimson war cloak, black-gold scale armor,
        // and gleaming Ruyi Jingu Bang casually slung across his broad shoulder!
        Canvas { ctx, size in
            let w = size.width   // 92
            let h = size.height  // 96
            let sx = w / 92.0
            let sy = h / 96.0
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }

            let ink = Color(hex: 0x120806)
            let goldBright = Color(hex: 0xFFF0A6)
            let goldMid = Color(hex: 0xF2B129)
            let goldDark = Color(hex: 0x9E5E10)
            let crimsonBright = Color(hex: 0xF53B24)
            let crimsonMid = Color(hex: 0xB81812)
            let crimsonDark = Color(hex: 0x5C0908)
            let armorDark = Color(hex: 0x1F1512)
            let armorMid = Color(hex: 0x3B2820)
            let hairDark = Color(hex: 0x26140D)
            let hairMid = Color(hex: 0x592D16)
            let hairHighlight = Color(hex: 0xB86A2E)
            let skinLight = Color(hex: 0xFAE0C6)
            let skinShadow = Color(hex: 0xD69D76)

            // 1) Back mythic golden-crimson battle halo & drifting golden embers
            let haloRect = CGRect(x: 20 * sx, y: 12 * sy, width: 52 * sx, height: 52 * sy)
            ctx.fill(
                Path(ellipseIn: haloRect),
                with: .radialGradient(
                    Gradient(colors: [
                        (stressed ? crimsonBright : goldMid).opacity(dark ? 0.24 : 0.16),
                        crimsonBright.opacity(0.06),
                        .clear
                    ]),
                    center: pt(46, 36),
                    startRadius: 2,
                    endRadius: 34 * sx
                )
            )
            var haloArc = Path()
            haloArc.addArc(center: pt(46, 35), radius: 24 * sx, startAngle: .degrees(-150), endAngle: .degrees(30), clockwise: false)
            ctx.stroke(haloArc, with: .color(goldBright.opacity(stressed ? 0.72 : 0.44)), lineWidth: 1.1)

            // 2) Billowing wind-swept tattered Crimson War Cloak (猎猎飞扬的猩红战袍)
            var backCape = Path()
            backCape.move(to: pt(39, 39))
            backCape.addCurve(to: pt(9, 54), control1: pt(26, 40), control2: pt(15, 45))
            backCape.addQuadCurve(to: pt(16, 61), control: pt(10, 58))
            backCape.addQuadCurve(to: pt(5, 73), control: pt(9, 66))
            backCape.addQuadCurve(to: pt(23, 76), control: pt(13, 77))
            backCape.addQuadCurve(to: pt(16, 83), control: pt(20, 81))
            backCape.addCurve(to: pt(46, 78), control1: pt(27, 84), control2: pt(39, 82))
            backCape.addCurve(to: pt(65, 73), control1: pt(54, 78), control2: pt(61, 77))
            backCape.addCurve(to: pt(56, 41), control1: pt(64, 59), control2: pt(62, 46))
            backCape.closeSubpath()
            ctx.fill(
                backCape,
                with: .linearGradient(
                    Gradient(colors: [crimsonBright, crimsonMid, crimsonDark]),
                    startPoint: pt(48, 39),
                    endPoint: pt(10, 82)
                )
            )
            // Dramatic cape shadow folds
            var capeFold = Path()
            capeFold.move(to: pt(38, 43))
            capeFold.addQuadCurve(to: pt(12, 71), control: pt(24, 55))
            capeFold.addQuadCurve(to: pt(28, 72), control: pt(20, 72))
            capeFold.addQuadCurve(to: pt(41, 47), control: pt(34, 57))
            capeFold.closeSubpath()
            ctx.fill(capeFold, with: .color(crimsonDark.opacity(0.65)))
            ctx.stroke(backCape, with: .color(ink), lineWidth: 1.35)
            // Golden flame rim along top wind-edge of cloak
            var capeRim = Path()
            capeRim.move(to: pt(38, 40))
            capeRim.addCurve(to: pt(10, 54), control1: pt(26, 41), control2: pt(16, 46))
            ctx.stroke(capeRim, with: .color(goldBright.opacity(0.62)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

            // 3) Massive Ruyi Jingu Bang (如意金箍棒) slung diagonally across his shoulder (behind neck/head, gripped by right hand)
            ctx.drawLayer { layer in
                layer.translateBy(x: 47 * sx, y: 40 * sy)
                layer.rotate(by: .degrees(-27))
                let staffRect = CGRect(x: -44 * sx, y: -2.6 * sy, width: 88 * sx, height: 5.2 * sy)
                let staffPath = Path(roundedRect: staffRect, cornerRadius: 2.4 * sx)
                layer.fill(
                    staffPath,
                    with: .linearGradient(
                        Gradient(colors: [Color(hex: 0xFF5A36), crimsonMid, crimsonDark]),
                        startPoint: CGPoint(x: 0, y: -3 * sy),
                        endPoint: CGPoint(x: 0, y: 3 * sy)
                    )
                )
                layer.stroke(staffPath, with: .color(ink), lineWidth: 1.15)
                // Ornate gilded ends (两头镶金)
                for endX in [-45.0, 29.0] {
                    let capRect = CGRect(x: endX * sx, y: -3.4 * sy, width: 16 * sx, height: 6.8 * sy)
                    let capPath = Path(roundedRect: capRect, cornerRadius: 1.8 * sx)
                    layer.fill(
                        capPath,
                        with: .linearGradient(
                            Gradient(colors: [goldBright, goldMid, goldDark]),
                            startPoint: CGPoint(x: 0, y: -3.5 * sy),
                            endPoint: CGPoint(x: 0, y: 3.5 * sy)
                        )
                    )
                    layer.stroke(capPath, with: .color(ink), lineWidth: 1.05)
                }
                // Engraved gold runic collars along shaft
                for rx in [-27.0, 25.0] {
                    let band = CGRect(x: rx * sx, y: -2.7 * sy, width: 2.2 * sx, height: 5.4 * sy)
                    layer.fill(Path(band), with: .color(goldBright))
                }
                // Subtle glowing aura streak along top edge of staff
                var gleam = Path()
                gleam.move(to: CGPoint(x: -40 * sx, y: -1.4 * sy))
                gleam.addLine(to: CGPoint(x: 40 * sx, y: -1.4 * sy))
                layer.stroke(gleam, with: .color(goldBright.opacity(0.45)), lineWidth: 0.7)
            }

            // 4) Iconic Razor-Long Wind-Swept Twin Pheasant Plumes (凤翅紫金冠 · 猎猎双雉鸡翎)
            func drawPlume(start: CGPoint, c1: CGPoint, c2: CGPoint, tip: CGPoint) {
                var p = Path()
                p.move(to: start)
                p.addCurve(to: tip, control1: c1, control2: c2)
                ctx.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
                ctx.stroke(
                    p,
                    with: .linearGradient(
                        Gradient(colors: [goldBright, crimsonBright, goldMid, goldBright]),
                        startPoint: start,
                        endPoint: tip
                    ),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                )
                ctx.stroke(p, with: .color(ink.opacity(0.75)), style: StrokeStyle(lineWidth: 1.7, lineCap: .butt, dash: [1.8, 3.6]))
            }
            // Swept fiercely back and high in the wind (never obscuring badges!)
            drawPlume(start: pt(41, 17), c1: pt(33, 5), c2: pt(17, 3), tip: pt(6, 15))
            drawPlume(start: pt(48, 17), c1: pt(58, 4), c2: pt(74, 4), tip: pt(85, 16))

            // 5) Dynamic Agile Armored Legs & Cloud Boots (挺拔凌空站姿 · 藕丝步云履)
            var leftLeg = Path()
            leftLeg.move(to: pt(40, 62))
            leftLeg.addLine(to: pt(34, 78))
            leftLeg.addLine(to: pt(41, 80))
            leftLeg.addLine(to: pt(46, 65))
            leftLeg.closeSubpath()
            ctx.fill(leftLeg, with: .linearGradient(Gradient(colors: [armorMid, armorDark]), startPoint: pt(40, 62), endPoint: pt(34, 80)))
            ctx.stroke(leftLeg, with: .color(ink), lineWidth: 1.2)

            var rightLeg = Path()
            rightLeg.move(to: pt(49, 62))
            rightLeg.addLine(to: pt(57, 79))
            rightLeg.addLine(to: pt(50, 81))
            rightLeg.addLine(to: pt(46, 65))
            rightLeg.closeSubpath()
            ctx.fill(rightLeg, with: .linearGradient(Gradient(colors: [armorMid, armorDark]), startPoint: pt(49, 62), endPoint: pt(56, 80)))
            ctx.stroke(rightLeg, with: .color(ink), lineWidth: 1.2)

            // Gilded shin greaves & cloud-boot trims
            for (x1, y1, x2, y2) in [(36.0, 74.0, 41.5, 75.5), (50.5, 75.5, 56.5, 74.0)] {
                var greave = Path()
                greave.move(to: pt(x1, y1))
                greave.addLine(to: pt(x2, y2))
                ctx.stroke(greave, with: .color(goldMid), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }

            // 6) Broad Armored Warrior Torso — Black-Gold Scale Armor (锁子黄金甲) & Fluttering Crimson Sash
            var torso = Path()
            torso.move(to: pt(36, 40))
            torso.addLine(to: pt(56, 40))
            torso.addLine(to: pt(52, 61))
            torso.addLine(to: pt(40, 61))
            torso.closeSubpath()
            ctx.fill(
                torso,
                with: .linearGradient(
                    Gradient(colors: [armorMid, armorDark]),
                    startPoint: pt(46, 40),
                    endPoint: pt(46, 62)
                )
            )
            ctx.stroke(torso, with: .color(ink), lineWidth: 1.3)

            // Sculpted Golden Breastplate V-Cuirass (黄金护心镜 + 胸甲)
            var cuirass = Path()
            cuirass.move(to: pt(38, 41))
            cuirass.addLine(to: pt(54, 41))
            cuirass.addLine(to: pt(51, 53))
            cuirass.addLine(to: pt(46, 56))
            cuirass.addLine(to: pt(41, 53))
            cuirass.closeSubpath()
            ctx.fill(
                cuirass,
                with: .linearGradient(
                    Gradient(colors: [goldBright, goldMid, goldDark]),
                    startPoint: pt(44, 40),
                    endPoint: pt(48, 56)
                )
            )
            ctx.stroke(cuirass, with: .color(ink), lineWidth: 1.1)
            // Central crimson battle gem / chest mirror
            let mirror = CGRect(x: 43.2 * sx, y: 45.2 * sy, width: 5.6 * sx, height: 5.6 * sy)
            ctx.fill(Path(ellipseIn: mirror), with: .radialGradient(Gradient(colors: [Color(hex: 0xFF7B54), crimsonMid]), center: pt(45.5, 47.5), startRadius: 0.5, endRadius: 3.2))
            ctx.stroke(Path(ellipseIn: mirror), with: .color(goldBright), lineWidth: 0.9)

            // Armored crimson waist sash + fluttering war skirt tasset
            var sash = Path()
            sash.move(to: pt(39, 58))
            sash.addLine(to: pt(53, 58))
            sash.addLine(to: pt(54, 63))
            sash.addLine(to: pt(38, 63))
            sash.closeSubpath()
            ctx.fill(sash, with: .linearGradient(Gradient(colors: [crimsonBright, crimsonMid]), startPoint: pt(39, 58), endPoint: pt(54, 63)))
            ctx.stroke(sash, with: .color(ink), lineWidth: 1.0)
            // Gold belt clasp + hanging gold-trimmed battle tasset
            var tasset = Path()
            tasset.move(to: pt(42, 62))
            tasset.addLine(to: pt(50, 62))
            tasset.addLine(to: pt(48, 72))
            tasset.addLine(to: pt(46, 74))
            tasset.addLine(to: pt(43, 72))
            tasset.closeSubpath()
            ctx.fill(tasset, with: .linearGradient(Gradient(colors: [crimsonMid, crimsonDark]), startPoint: pt(46, 62), endPoint: pt(46, 74)))
            ctx.stroke(tasset, with: .color(goldMid), lineWidth: 1.0)
            // Belt buckle
            let buckle = CGRect(x: 43.5 * sx, y: 58.3 * sy, width: 5 * sx, height: 4.4 * sy)
            ctx.fill(Path(roundedRect: buckle, cornerRadius: 1), with: .color(goldBright))
            ctx.stroke(Path(roundedRect: buckle, cornerRadius: 1), with: .color(ink), lineWidth: 0.8)

            // Sharp Beast-Head Golden Shoulder Pauldrons (兽面黄金肩吞)
            var leftPauldron = Path()
            leftPauldron.move(to: pt(38, 39))
            leftPauldron.addQuadCurve(to: pt(28, 45), control: pt(31, 39))
            leftPauldron.addLine(to: pt(33, 50))
            leftPauldron.addLine(to: pt(40, 46))
            leftPauldron.closeSubpath()
            ctx.fill(leftPauldron, with: .linearGradient(Gradient(colors: [goldBright, goldMid, goldDark]), startPoint: pt(32, 39), endPoint: pt(35, 50)))
            ctx.stroke(leftPauldron, with: .color(ink), lineWidth: 1.15)

            var rightPauldron = Path()
            rightPauldron.move(to: pt(54, 39))
            rightPauldron.addQuadCurve(to: pt(64, 45), control: pt(61, 39))
            rightPauldron.addLine(to: pt(59, 50))
            rightPauldron.addLine(to: pt(52, 46))
            rightPauldron.closeSubpath()
            ctx.fill(rightPauldron, with: .linearGradient(Gradient(colors: [goldBright, goldMid, goldDark]), startPoint: pt(59, 39), endPoint: pt(56, 50)))
            ctx.stroke(rightPauldron, with: .color(ink), lineWidth: 1.15)

            // Heroic Arms: Left arm akimbo on waist, Right arm raised casually gripping Jingu Bang on shoulder!
            var leftArm = Path()
            leftArm.move(to: pt(35, 47))
            leftArm.addLine(to: pt(29, 55))
            leftArm.addLine(to: pt(38, 60))
            ctx.stroke(leftArm, with: .color(ink), style: StrokeStyle(lineWidth: 6.2, lineCap: .round, lineJoin: .round))
            ctx.stroke(leftArm, with: .color(armorMid), style: StrokeStyle(lineWidth: 3.8, lineCap: .round, lineJoin: .round))
            // Gold bracer on left wrist
            var leftBracer = Path()
            leftBracer.move(to: pt(33, 57.5))
            leftBracer.addLine(to: pt(38, 60))
            ctx.stroke(leftBracer, with: .color(goldMid), style: StrokeStyle(lineWidth: 4.0, lineCap: .round))

            var rightArm = Path()
            rightArm.move(to: pt(57, 46))
            rightArm.addLine(to: pt(65, 42))
            rightArm.addLine(to: pt(62, 33))
            ctx.stroke(rightArm, with: .color(ink), style: StrokeStyle(lineWidth: 6.2, lineCap: .round, lineJoin: .round))
            ctx.stroke(rightArm, with: .color(armorMid), style: StrokeStyle(lineWidth: 3.8, lineCap: .round, lineJoin: .round))
            // Armored gauntlet gripping the staff
            let handRect = CGRect(x: 59 * sx, y: 29.5 * sy, width: 6.2 * sx, height: 5.8 * sy)
            ctx.fill(Path(ellipseIn: handRect), with: .linearGradient(Gradient(colors: [goldBright, goldDark]), startPoint: pt(60, 30), endPoint: pt(64, 35)))
            ctx.stroke(Path(ellipseIn: handRect), with: .color(ink), lineWidth: 1.0)

            // Fluttering Crimson Neck Scarf (领口赤绸)
            var scarf = Path()
            scarf.move(to: pt(37, 38))
            scarf.addQuadCurve(to: pt(55, 38), control: pt(46, 43))
            scarf.addLine(to: pt(53, 42))
            scarf.addQuadCurve(to: pt(39, 42), control: pt(46, 46))
            scarf.closeSubpath()
            ctx.fill(scarf, with: .linearGradient(Gradient(colors: [crimsonBright, crimsonMid]), startPoint: pt(46, 38), endPoint: pt(46, 45)))
            ctx.stroke(scarf, with: .color(ink), lineWidth: 1.1)

            // 7) Handsome Chiseled Guoman Hero Head (俊朗少年英雄面庞 · 绝非萌系圆头!)
            // Wild wind-swept hair volume behind face
            var backHair = Path()
            backHair.move(to: pt(36, 20))
            backHair.addLine(to: pt(26, 26))
            backHair.addLine(to: pt(31, 29))
            backHair.addLine(to: pt(24, 36))
            backHair.addLine(to: pt(34, 37))
            backHair.addLine(to: pt(57, 37))
            backHair.addLine(to: pt(64, 31))
            backHair.addLine(to: pt(58, 28))
            backHair.addLine(to: pt(62, 22))
            backHair.addLine(to: pt(53, 20))
            backHair.closeSubpath()
            ctx.fill(
                backHair,
                with: .linearGradient(
                    Gradient(colors: [hairHighlight, hairMid, hairDark]),
                    startPoint: pt(46, 18),
                    endPoint: pt(32, 38)
                )
            )
            ctx.stroke(backHair, with: .color(ink), lineWidth: 1.25)

            // Neck
            let neck = CGRect(x: 42.5 * sx, y: 36 * sy, width: 7 * sx, height: 6 * sy)
            ctx.fill(Path(neck), with: .color(skinShadow))

            // Sleek chiseled 3/4 heroic jawline (刀削斧凿的修长脸型)
            var face = Path()
            face.move(to: pt(36.5, 22))
            face.addLine(to: pt(55.5, 22))
            face.addLine(to: pt(55.2, 31.5))
            face.addQuadCurve(to: pt(46.5, 39.2), control: pt(53.5, 36.8))
            face.addQuadCurve(to: pt(36.8, 31.5), control: pt(38.5, 36.8))
            face.closeSubpath()
            ctx.fill(
                face,
                with: .linearGradient(
                    Gradient(colors: [skinLight, Color(hex: 0xF2C9A4), skinShadow]),
                    startPoint: pt(50, 23),
                    endPoint: pt(37, 38)
                )
            )
            // Subtle sculptural cheek shadow along left jaw
            var jawShadow = Path()
            jawShadow.move(to: pt(36.8, 24))
            jawShadow.addLine(to: pt(40.5, 24))
            jawShadow.addLine(to: pt(40.2, 33))
            jawShadow.addQuadCurve(to: pt(46.5, 38.8), control: pt(41.5, 36.5))
            jawShadow.addQuadCurve(to: pt(36.8, 31.5), control: pt(38.5, 36.8))
            jawShadow.closeSubpath()
            ctx.fill(jawShadow, with: .color(skinShadow.opacity(0.42)))
            ctx.stroke(face, with: .color(ink), lineWidth: 1.2)

            // Wild spiky wind-swept front bangs (framing his brow cleanly so blazing golden eyes pop!)
            var bangs = Path()
            bangs.move(to: pt(34.5, 22))
            bangs.addCurve(to: pt(46, 15.5), control1: pt(37, 16.5), control2: pt(42, 15))
            bangs.addCurve(to: pt(57.5, 22), control1: pt(51, 15), control2: pt(55.5, 17))
            bangs.addLine(to: pt(55.6, 26.8))
            bangs.addLine(to: pt(52.5, 23.2))
            bangs.addLine(to: pt(49.5, 25.6))
            bangs.addLine(to: pt(46.5, 22.4))
            bangs.addLine(to: pt(42.5, 25.8))
            bangs.addLine(to: pt(39.8, 23.0))
            bangs.addLine(to: pt(36.2, 26.8))
            bangs.closeSubpath()
            ctx.fill(
                bangs,
                with: .linearGradient(
                    Gradient(colors: [hairHighlight, hairMid, hairDark]),
                    startPoint: pt(46, 15),
                    endPoint: pt(46, 26.5)
                )
            )
            ctx.stroke(bangs, with: .color(ink), lineWidth: 1.15)

            // Iconic subtle vermilion hero eye-corner war paint (朱砂剑目眼尾勾红)
            var leftPaint = Path()
            leftPaint.move(to: pt(37.5, 28.5))
            leftPaint.addLine(to: pt(41.2, 29.5))
            leftPaint.addLine(to: pt(38.0, 30.8))
            leftPaint.closeSubpath()
            ctx.fill(leftPaint, with: .color(crimsonBright.opacity(0.85)))
            var rightPaint = Path()
            rightPaint.move(to: pt(54.8, 28.5))
            rightPaint.addLine(to: pt(51.0, 29.5))
            rightPaint.addLine(to: pt(54.2, 30.8))
            rightPaint.closeSubpath()
            ctx.fill(rightPaint, with: .color(crimsonBright.opacity(0.85)))

            // 8) Fierce Handsome Expressions (狭长火眼金睛 · 意气风发!)
            if isDragging {
                var lEye = Path()
                lEye.move(to: pt(39, 27.5)); lEye.addLine(to: pt(43, 29.5)); lEye.addLine(to: pt(39, 31.5))
                var rEye = Path()
                rEye.move(to: pt(53, 27.5)); rEye.addLine(to: pt(49, 29.5)); rEye.addLine(to: pt(53, 31.5))
                ctx.stroke(lEye, with: .color(ink), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                ctx.stroke(rEye, with: .color(ink), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
            } else if sleeping {
                // Cool, composed closed-eye meditation (闭目养神仍自带霸气!)
                var lLid = Path()
                lLid.move(to: pt(38.5, 29.2))
                lLid.addQuadCurve(to: pt(43.8, 30.0), control: pt(41.2, 31.4))
                var rLid = Path()
                rLid.move(to: pt(48.6, 30.0))
                rLid.addQuadCurve(to: pt(53.8, 29.2), control: pt(51.2, 31.4))
                ctx.stroke(lLid, with: .color(ink), style: StrokeStyle(lineWidth: 1.65, lineCap: .round))
                ctx.stroke(rLid, with: .color(ink), style: StrokeStyle(lineWidth: 1.65, lineCap: .round))
                // Calm sharp warrior brows
                var lb = Path(); lb.move(to: pt(38.2, 26.8)); lb.addLine(to: pt(44.2, 27.8))
                var rb = Path(); rb.move(to: pt(54.0, 26.8)); rb.addLine(to: pt(48.2, 27.8))
                ctx.stroke(lb, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                ctx.stroke(rb, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            } else {
                // Narrow, razor-sharp blazing golden Phoenix Eyes (凌厉剑目 · 火眼金睛!)
                func drawHeroEye(cx: CGFloat, cy: CGFloat, flip: CGFloat) {
                    var eyeShape = Path()
                    eyeShape.move(to: pt(cx - 3.3 * flip, cy - 0.8))
                    eyeShape.addQuadCurve(to: pt(cx + 3.0 * flip, cy + 0.6), control: pt(cx + 0.2 * flip, cy - 2.3))
                    eyeShape.addQuadCurve(to: pt(cx - 3.3 * flip, cy - 0.8), control: pt(cx - 0.4 * flip, cy + 2.2))
                    eyeShape.closeSubpath()
                    ctx.fill(eyeShape, with: .color(Color(hex: 0xFFFDF2)))
                    // Blazing molten gold iris (extra luminous so fiery golden eyes shine at 1x desktop scale!)
                    let irisRect = CGRect(x: (cx - 1.9) * sx, y: (cy - 1.65) * sy, width: 3.8 * sx, height: 3.5 * sy)
                    ctx.fill(
                        Path(ellipseIn: irisRect),
                        with: .radialGradient(
                            Gradient(colors: [Color(hex: 0xFFFBD0), goldBright, stressed ? crimsonBright : Color(hex: 0xFF9500)]),
                            center: pt(cx, cy),
                            startRadius: 0.2,
                            endRadius: 2.2 * sx
                        )
                    )
                    // Sharp dark pupil + white spark
                    let pupil = CGRect(x: (cx - 0.6) * sx, y: (cy - 0.6) * sy, width: 1.2 * sx, height: 1.2 * sy)
                    ctx.fill(Path(ellipseIn: pupil), with: .color(ink))
                    let spark = CGRect(x: (cx - 1.05) * sx, y: (cy - 1.1) * sy, width: 0.95 * sx, height: 0.95 * sy)
                    ctx.fill(Path(ellipseIn: spark), with: .color(.white))
                    // Sharp upper eyeliner stroke
                    var lash = Path()
                    lash.move(to: pt(cx - 3.6 * flip, cy - 1.0))
                    lash.addQuadCurve(to: pt(cx + 3.1 * flip, cy + 0.5), control: pt(cx + 0.3 * flip, cy - 2.3))
                    ctx.stroke(lash, with: .color(ink), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
                }
                drawHeroEye(cx: 41.3, cy: 29.8, flip: 1)
                drawHeroEye(cx: 51.1, cy: 29.8, flip: -1)

                // Fierce confident sword eyebrows (剑眉斜挑!)
                var lb = Path()
                lb.move(to: pt(37.6, 26.1))
                lb.addLine(to: pt(44.2, 27.6))
                var rb = Path()
                rb.move(to: pt(54.8, 26.1))
                rb.addLine(to: pt(48.2, 27.6))
                ctx.stroke(lb, with: .color(ink), style: StrokeStyle(lineWidth: 1.55, lineCap: .round))
                ctx.stroke(rb, with: .color(ink), style: StrokeStyle(lineWidth: 1.55, lineCap: .round))

                // Blazing golden eye-flame aura trails when stressed (zero cute sweatdrops on the Monkey King!)
                if stressed {
                    var flameL = Path()
                    flameL.move(to: pt(37.4, 29.2)); flameL.addQuadCurve(to: pt(30.5, 24.5), control: pt(34.5, 28.6))
                    var flameR = Path()
                    flameR.move(to: pt(55.0, 29.2)); flameR.addQuadCurve(to: pt(61.8, 24.5), control: pt(57.8, 28.6))
                    ctx.stroke(flameL, with: .color(goldBright), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                    ctx.stroke(flameR, with: .color(goldBright), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                }
            }

            // Crisp nose bridge hint + Confident Gallant Half-Smirk (傲气微扬嘴角)
            var nose = Path()
            nose.move(to: pt(46.2, 31.2))
            nose.addLine(to: pt(46.6, 33.1))
            ctx.stroke(nose, with: .color(skinShadow.opacity(0.95)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

            var smirk = Path()
            if stressed {
                smirk.move(to: pt(43.5, 35.6))
                smirk.addQuadCurve(to: pt(49.5, 35.4), control: pt(46.5, 34.4))
            } else {
                smirk.move(to: pt(43.2, 35.5))
                smirk.addQuadCurve(to: pt(50.2, 34.2), control: pt(47.2, 36.2))
            }
            ctx.stroke(smirk, with: .color(ink), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))

            // 9) Sleek Golden Headband (紧箍儿) + Angular Phoenix-Wing Battle Crown (凤翅紫金冠)
            var headband = Path()
            headband.move(to: pt(35.8, 22.8))
            headband.addQuadCurve(to: pt(56.4, 22.8), control: pt(46.1, 19.6))
            ctx.stroke(headband, with: .color(ink), style: StrokeStyle(lineWidth: 4.0, lineCap: .round))
            ctx.stroke(
                headband,
                with: .linearGradient(Gradient(colors: [goldDark, goldBright, goldMid, goldBright, goldDark]), startPoint: pt(36, 22), endPoint: pt(56, 22)),
                style: StrokeStyle(lineWidth: 2.3, lineCap: .round)
            )
            // Twin golden spiral scroll locks at center brow
            for cx in [44.5, 47.7] {
                let spiral = CGRect(x: (cx - 1.5) * sx, y: 19.8 * sy, width: 3.0 * sx, height: 3.0 * sy)
                ctx.fill(Path(ellipseIn: spiral), with: .color(goldBright))
                ctx.stroke(Path(ellipseIn: spiral), with: .color(ink), lineWidth: 0.7)
            }

            // Razor-sharp Phoenix-Wing Crown rising cleanly above the headband
            var crown = Path()
            crown.move(to: pt(38.5, 20.6))
            crown.addLine(to: pt(34.5, 13.8))
            crown.addLine(to: pt(41.8, 17.5))
            crown.addLine(to: pt(46.1, 10.2))
            crown.addLine(to: pt(50.4, 17.5))
            crown.addLine(to: pt(57.7, 13.8))
            crown.addLine(to: pt(53.7, 20.6))
            crown.closeSubpath()
            ctx.fill(
                crown,
                with: .linearGradient(
                    Gradient(colors: [goldBright, goldMid, Color(hex: 0x7A2848)]),
                    startPoint: pt(46, 10),
                    endPoint: pt(46, 21)
                )
            )
            ctx.stroke(crown, with: .color(ink), lineWidth: 1.15)
            // Crown ruby centerpiece
            var gem = Path()
            gem.move(to: pt(46.1, 14.5))
            gem.addLine(to: pt(48.0, 17.2))
            gem.addLine(to: pt(46.1, 19.6))
            gem.addLine(to: pt(44.2, 17.2))
            gem.closeSubpath()
            ctx.fill(gem, with: .color(crimsonBright))
            ctx.stroke(gem, with: .color(goldBright), lineWidth: 0.65)

            // 10) Dynamic Swirling Golden-Mist Somersault Wind & Cloud Aura at Feet (凌空罡气筋斗流云)
            var cloudRibbon1 = Path()
            cloudRibbon1.move(to: pt(15, 81))
            cloudRibbon1.addCurve(to: pt(76, 80), control1: pt(32, 88), control2: pt(60, 88))
            cloudRibbon1.addQuadCurve(to: pt(71, 75), control: pt(80, 77))
            ctx.stroke(
                cloudRibbon1,
                with: .linearGradient(Gradient(colors: [.clear, goldBright, goldMid, .clear]), startPoint: pt(15, 82), endPoint: pt(78, 78)),
                style: StrokeStyle(lineWidth: 3.4, lineCap: .round)
            )
            var cloudRibbon2 = Path()
            cloudRibbon2.move(to: pt(24, 85))
            cloudRibbon2.addCurve(to: pt(68, 84), control1: pt(38, 90), control2: pt(56, 89))
            ctx.stroke(
                cloudRibbon2,
                with: .linearGradient(Gradient(colors: [.clear, Color(hex: 0xFFF7D6), goldBright, .clear]), startPoint: pt(24, 85), endPoint: pt(68, 84)),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
            )

            // Floating fiery gold sparks around the hero
            let sparks: [(CGFloat, CGFloat, CGFloat)] = [
                (17, 36, 1.5), (75, 29, 1.7), (73, 55, 1.4), (21, 66, 1.3), (66, 70, 1.6)
            ]
            for (ex, ey, er) in sparks {
                let r = CGRect(x: (ex - er) * sx, y: (ey - er) * sy, width: er * 2 * sx, height: er * 2 * sy)
                ctx.fill(Path(ellipseIn: r), with: .color(goldBright.opacity(0.9)))
            }
        }
        .frame(width: 92, height: 96)
        .compositingGroup()
        .shadow(color: Color(hex: 0xFF6B1A).opacity(dark ? 0.38 : 0.22), radius: dark ? 7 : 3, y: 2)
    }

    // MARK: - 8. Zen Onsen Capybara — 佛系卡皮巴拉 (.capybara)

    private var onsenCapybara: some View {
        let ink = Color(hex: 0x472C19)
        let furTop = Color(hex: 0xCC9760)
        let furMid = Color(hex: 0xB37C47)
        let furDeep = Color(hex: 0x8C5B30)
        let woodLight = Color(hex: 0xE6AD6B)
        let woodMid = Color(hex: 0xC48442)
        let woodDark = Color(hex: 0x9E632B)
        let waterTop = Color(hex: 0xBDF2DF)
        let waterMid = Color(hex: 0x74D4B4)

        return ZStack {
            // 1) Gentle rising hot-spring steam wisps (温泉热气 — clearly visible on both light & dark backgrounds!)
            HStack(spacing: 48) {
                OnsenSteamWave()
                    .stroke(Color(hex: 0x8BD9BE).opacity(dark ? 0.55 : 0.65), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .frame(width: 8, height: 18)
                OnsenSteamWave()
                    .stroke(Color(hex: 0x8BD9BE).opacity(dark ? 0.48 : 0.58), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(width: 8, height: 15)
                    .offset(y: 4)
            }
            .offset(y: -14)

            // 2) Back rim of the Hinoki wooden onsen tub
            Ellipse()
                .fill(LinearGradient(colors: [waterTop, waterMid], startPoint: .top, endPoint: .bottom))
                .overlay(Ellipse().stroke(woodDark, lineWidth: 2.5))
                .overlay(Ellipse().stroke(ink, lineWidth: 1.35))
                .frame(width: 68, height: 22)
                .offset(y: 12)

            // 3) Plump Zen Capybara Body & Iconic Flat-Topped Head soaking in the warm water!
            ZStack {
                // Chubby round body submerged in water
                Ellipse()
                    .fill(LinearGradient(colors: [furTop, furMid], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.45))
                    .frame(width: 48, height: 34)
                    .offset(y: 9)

                // Tiny rounded ears tucked on top corners
                HStack(spacing: 30) {
                    Ellipse()
                        .fill(furDeep)
                        .overlay(Ellipse().stroke(ink, lineWidth: 1.3))
                        .frame(width: 9, height: 7.5)
                        .rotationEffect(.degrees(-24))
                    Ellipse()
                        .fill(furDeep)
                        .overlay(Ellipse().stroke(ink, lineWidth: 1.3))
                        .frame(width: 9, height: 7.5)
                        .rotationEffect(.degrees(24))
                }
                .offset(y: -17)

                // Iconic blocky-round Capybara head silhouette
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(LinearGradient(colors: [furTop, furMid, furDeep], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(ink, lineWidth: 1.5))
                    .frame(width: 44, height: 34)
                    .offset(y: -4)

                // Soft darker cocoa snout zone
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(furDeep.opacity(0.45))
                    .frame(width: 24, height: 14)
                    .offset(y: 4.5)

                // Warm peachy cheeks (温泉泡红的脸蛋!)
                HStack(spacing: 24) {
                    Ellipse().fill(Color(hex: 0xFF8B73).opacity(0.60)).frame(width: 9, height: 5.5)
                    Ellipse().fill(Color(hex: 0xFF8B73).opacity(0.60)).frame(width: 9, height: 5.5)
                }
                .offset(y: 2)

                // Peak Zen Capybara Eyes!
                if isDragging {
                    HStack(spacing: 14) {
                        DragChevron(pointsRight: true).stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 5.5, height: 5.5)
                        DragChevron(pointsRight: false).stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 5.5, height: 5.5)
                    }
                    .offset(y: -5)
                } else if stressed {
                    HStack(spacing: 13) {
                        Circle().fill(ink).overlay(Circle().fill(.white).frame(width: 2.2, height: 2.2).offset(x: -1, y: -1)).frame(width: 6, height: 6)
                        Circle().fill(ink).overlay(Circle().fill(.white).frame(width: 2.2, height: 2.2).offset(x: -1, y: -1)).frame(width: 6, height: 6)
                    }
                    .offset(y: -5)
                } else if sleeping {
                    HStack(spacing: 13) {
                        GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 8, height: 2.5)
                        GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 8, height: 2.5)
                    }
                    .offset(y: -4.5)
                    // Adorable tiny translucent sleep bubble!
                    Circle()
                        .fill(RadialGradient(colors: [.white.opacity(0.88), Color(hex: 0x99E6FF).opacity(0.55)], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0.5, endRadius: 5))
                        .overlay(Circle().stroke(Color(hex: 0x5BA8C4), lineWidth: 0.8))
                        .frame(width: 8.5, height: 8.5)
                        .offset(x: 10, y: 5)
                } else {
                    // Iconic chill half-closed Capybara horizontal lids (—  —)
                    HStack(spacing: 13) {
                        ZStack {
                            Circle().fill(ink).frame(width: 4.5, height: 3.4).offset(y: 1)
                            Capsule().fill(ink).frame(width: 8.5, height: 2.0)
                        }
                        ZStack {
                            Circle().fill(ink).frame(width: 4.5, height: 3.4).offset(y: 1)
                            Capsule().fill(ink).frame(width: 8.5, height: 2.0)
                        }
                    }
                    .offset(y: -5)
                }

                // Adorable Capybara nostrils + tiny "Y" mouth
                HStack(spacing: 5) {
                    Circle().fill(ink).frame(width: 2.6, height: 2.0)
                    Circle().fill(ink).frame(width: 2.6, height: 2.0)
                }
                .offset(y: 1.5)
                CatMouthShape()
                    .stroke(ink, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                    .frame(width: 9, height: 3.5)
                    .offset(y: 6.5)

                // Signature Bright Juicy Yuzu Orange + Fresh Green Leaf balanced on head! (头顶大柚子)
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0xFFE266), Color(hex: 0xFF9F2E), Color(hex: 0xE66D0F)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 1, endRadius: 10))
                        .overlay(Circle().stroke(ink, lineWidth: 1.3))
                        .frame(width: 17, height: 15.5)
                    // Specular glossy dot
                    Ellipse()
                        .fill(.white.opacity(0.75))
                        .frame(width: 4.2, height: 2.3)
                        .rotationEffect(.degrees(-25))
                        .offset(x: -3.2, y: -3.5)
                    // Crisp matcha leaf
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(hex: 0x6ED49B), Color(hex: 0x359B65)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(Ellipse().stroke(ink, lineWidth: 1.0))
                        .frame(width: 8.5, height: 4.6)
                        .rotationEffect(.degrees(-26))
                        .offset(x: 4.5, y: -8.5)
                }
                .offset(x: stressed ? 3 : 0, y: -26)
                .rotationEffect(.degrees(stressed ? 14 : 0))
            }
            .offset(y: -4)

            // 4) Front water ripple wave + Hinoki Wooden Tub Front Wall (桧木温泉桶)
            ZStack {
                // Front wooden barrel silhouette
                OnsenTubFrontShape()
                    .fill(LinearGradient(colors: [woodLight, woodMid, woodDark], startPoint: .leading, endPoint: .trailing))
                    .overlay(OnsenTubFrontShape().stroke(ink, lineWidth: 1.5))
                    .frame(width: 68, height: 26)
                // Wood plank vertical grooves
                HStack(spacing: 12) {
                    Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9, height: 21)
                    Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9, height: 23)
                    Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9, height: 23)
                    Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9, height: 21)
                }
                .offset(y: 1)
                // Twin bamboo/copper barrel hoops
                VStack(spacing: 9) {
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0xF5D59B), Color(hex: 0xC49449)], startPoint: .leading, endPoint: .trailing))
                        .overlay(Capsule().stroke(ink, lineWidth: 0.9))
                        .frame(width: 65, height: 3.4)
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0xF5D59B), Color(hex: 0xC49449)], startPoint: .leading, endPoint: .trailing))
                        .overlay(Capsule().stroke(ink, lineWidth: 0.9))
                        .frame(width: 60, height: 3.4)
                }
                .offset(y: 1.5)
                // Tiny floating mint water highlight along the front rim
                Capsule()
                    .fill(waterTop.opacity(0.92))
                    .frame(width: 52, height: 4)
                    .offset(y: -11)
                // Cute stubby Capybara paws resting on the wooden tub rim!
                HStack(spacing: 22) {
                    Capsule().fill(furMid).overlay(Capsule().stroke(ink, lineWidth: 1.2)).frame(width: 11, height: 6.5)
                    Capsule().fill(furMid).overlay(Capsule().stroke(ink, lineWidth: 1.2)).frame(width: 11, height: 6.5)
                }
                .offset(y: -11)
            }
            .offset(y: 23)
        }
        .compositingGroup()
        .shadow(color: Color(hex: 0xD98B26).opacity(dark ? 0.28 : 0.18), radius: 5, y: 2)
    }

    // MARK: - 9. Midnight Art Deco Astrologer Owl — 星穹占星枭 (.astralOwl)

    private var tarotAstralOwl: some View {
        let ink = Color(hex: 0x090D22)
        let navyLight = Color(hex: 0x2F418A)
        let navyMid = Color(hex: 0x1A265C)
        let navyDark = Color(hex: 0x10173B)
        let goldBright = Color(hex: 0xFFF0B8)
        let goldMid = Color(hex: 0xE6BC63)
        let goldDeep = Color(hex: 0xB8852A)
        let cream = Color(hex: 0xF5EFE0)
        let violet = Color(hex: 0x8B7CF6)

        return ZStack {
            // 1) Delicate Antique-Gold Astrolabe Halo Ring & Flanking Stars
            Circle()
                .stroke(goldMid.opacity(0.42), lineWidth: 1.0)
                .frame(width: 68, height: 68)
                .offset(y: -2)
            HStack(spacing: 62) {
                OwlFourStarShape().fill(goldBright).frame(width: 8, height: 8).offset(y: -8)
                OwlFourStarShape().fill(goldMid).frame(width: 6.5, height: 6.5).offset(y: 6)
            }

            // 2) Luminous Golden Crescent Moon Perch (鎏金新月)
            TarotCrescentShape()
                .fill(LinearGradient(colors: [goldBright, goldMid, goldDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(TarotCrescentShape().stroke(ink, lineWidth: 1.4))
                .frame(width: 72, height: 34)
                .offset(y: 20)

            // 3) Plump Regal Owl Body + Folded Side Wings + Starry Belly
            ZStack {
                // Folded side wings
                HStack(spacing: 34) {
                    Ellipse()
                        .fill(LinearGradient(colors: [navyLight, navyDark], startPoint: .top, endPoint: .bottom))
                        .overlay(Ellipse().stroke(ink, lineWidth: 1.4))
                        .overlay(Ellipse().stroke(goldMid.opacity(0.55), lineWidth: 0.7).padding(1.5))
                        .frame(width: 14, height: 28)
                        .rotationEffect(.degrees(isDragging ? 26 : 12))
                    Ellipse()
                        .fill(LinearGradient(colors: [navyLight, navyDark], startPoint: .top, endPoint: .bottom))
                        .overlay(Ellipse().stroke(ink, lineWidth: 1.4))
                        .overlay(Ellipse().stroke(goldMid.opacity(0.55), lineWidth: 0.7).padding(1.5))
                        .frame(width: 14, height: 28)
                        .rotationEffect(.degrees(isDragging ? -26 : -12))
                }
                .offset(y: 8)

                // Round midnight-indigo owl body
                Ellipse()
                    .fill(RadialGradient(colors: [navyLight, navyMid, navyDark], center: UnitPoint(x: 0.45, y: 0.3), startRadius: 3, endRadius: 30))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.5))
                    .frame(width: 44, height: 48)
                    .offset(y: 2)

                // Cream celestial speckled belly
                Ellipse()
                    .fill(LinearGradient(colors: [cream, Color(hex: 0xDDD3BE)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 28, height: 24)
                    .offset(y: 12)
                // Delicate scalloped feather dots + gold star on chest
                HStack(spacing: 5) {
                    Circle().fill(navyLight.opacity(0.45)).frame(width: 3, height: 2.2)
                    OwlFourStarShape().fill(goldMid).frame(width: 6, height: 6)
                    Circle().fill(navyLight.opacity(0.45)).frame(width: 3, height: 2.2)
                }
                .offset(y: 10)
                HStack(spacing: 7) {
                    Circle().fill(navyLight.opacity(0.38)).frame(width: 3, height: 2.2)
                    Circle().fill(navyLight.opacity(0.38)).frame(width: 3, height: 2.2)
                    Circle().fill(navyLight.opacity(0.38)).frame(width: 3, height: 2.2)
                }
                .offset(y: 17)

                // Horned-owl feathered ear tufts peeking beneath the hat
                HStack(spacing: 28) {
                    CatEarShape(flipped: false)
                        .fill(navyLight)
                        .overlay(CatEarShape(flipped: false).stroke(ink, lineWidth: 1.25))
                        .frame(width: 11, height: 11)
                        .rotationEffect(.degrees(-16))
                    CatEarShape(flipped: true)
                        .fill(navyLight)
                        .overlay(CatEarShape(flipped: true).stroke(ink, lineWidth: 1.25))
                        .frame(width: 11, height: 11)
                        .rotationEffect(.degrees(16))
                }
                .offset(y: -16)

                // Heart-shaped cream facial disc framing the huge owl eyes
                HStack(spacing: -3) {
                    Circle().fill(cream).frame(width: 19, height: 19)
                    Circle().fill(cream).frame(width: 19, height: 19)
                }
                .offset(y: -5)

                // Expressive Big Luminous Amber-Gold Starry Owl Eyes!
                if isDragging {
                    HStack(spacing: 8) {
                        DragChevron(pointsRight: true).stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 6, height: 6)
                        DragChevron(pointsRight: false).stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 6, height: 6)
                    }
                    .offset(y: -5)
                } else if sleeping {
                    HStack(spacing: 7) {
                        GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 9, height: 3.5)
                        GentleSmileArc().stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round)).frame(width: 9, height: 3.5)
                    }
                    .offset(y: -4.5)
                } else {
                    HStack(spacing: 4) {
                        owlStarEye(goldBright: goldBright, amber: stressed ? Color(hex: 0xFF7043) : Color(hex: 0xE6A12E), ink: ink)
                        owlStarEye(goldBright: goldBright, amber: stressed ? Color(hex: 0xFF7043) : Color(hex: 0xE6A12E), ink: ink)
                    }
                    .offset(y: -5)
                }

                // Tiny golden triangular owl beak
                OwlBeakShape()
                    .fill(LinearGradient(colors: [goldBright, goldDeep], startPoint: .top, endPoint: .bottom))
                    .overlay(OwlBeakShape().stroke(ink, lineWidth: 1.0))
                    .frame(width: 6.5, height: 6)
                    .offset(y: 0.5)

                // Tiny golden talons gripping the crescent moon
                HStack(spacing: 12) {
                    Capsule().fill(goldMid).overlay(Capsule().stroke(ink, lineWidth: 0.9)).frame(width: 8, height: 4)
                    Capsule().fill(goldMid).overlay(Capsule().stroke(ink, lineWidth: 0.9)).frame(width: 8, height: 4)
                }
                .offset(y: 25)
            }
            .offset(y: 1)

            // 4) Rakish Starry Astrologer Pointed Wizard Hat (占星尖顶帽)
            ZStack {
                // Curved pointed witch/astrologer crown
                WizardHatCrownShape()
                    .fill(LinearGradient(colors: [violet.opacity(0.85), navyMid, navyDark], startPoint: .topTrailing, endPoint: .bottomLeading))
                    .overlay(WizardHatCrownShape().stroke(ink, lineWidth: 1.4))
                    .frame(width: 34, height: 24)
                    .offset(x: 2, y: -9)
                // Gold hatband
                Capsule()
                    .fill(LinearGradient(colors: [goldBright, goldMid, goldDeep], startPoint: .leading, endPoint: .trailing))
                    .overlay(Capsule().stroke(ink, lineWidth: 0.9))
                    .frame(width: 29, height: 4)
                    .offset(y: 1)
                // Wide curving hat brim
                Ellipse()
                    .fill(LinearGradient(colors: [navyLight, navyDark], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().stroke(ink, lineWidth: 1.35))
                    .overlay(Ellipse().stroke(goldMid.opacity(0.65), lineWidth: 0.7).padding(1.2))
                    .frame(width: 44, height: 9.5)
                    .offset(y: 4)
                // Tiny star charm on hat & dangling tip star
                OwlFourStarShape().fill(goldBright).frame(width: 5.5, height: 5.5).offset(x: -5, y: -7)
                OwlFourStarShape().fill(goldBright).frame(width: 6.5, height: 6.5).offset(x: 17, y: -15)
            }
            .rotationEffect(.degrees(-7))
            .offset(x: 1, y: -23)
        }
        .compositingGroup()
        .shadow(color: goldMid.opacity(dark ? 0.34 : 0.20), radius: dark ? 7 : 3, y: 2)
    }

    private func owlStarEye(goldBright: Color, amber: Color, ink: Color) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [goldBright, amber], center: .center, startRadius: 1, endRadius: 6.5))
                .frame(width: 12.5, height: 12.5)
            Circle().fill(ink).frame(width: 6.2, height: 6.2)
            Circle().fill(.white).frame(width: 3.0, height: 3.0).offset(x: -1.8, y: -2.0)
            Circle().fill(.white.opacity(0.85)).frame(width: 1.3, height: 1.3).offset(x: 1.8, y: 1.8)
            Circle().stroke(ink, lineWidth: 1.25).frame(width: 12.5, height: 12.5)
        }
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

// MARK: - Custom Shapes for Capybara & Astral Owl

private struct OnsenSteamWave: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.maxY))
            p.addCurve(
                to: CGPoint(x: r.midX, y: r.minY),
                control1: CGPoint(x: r.minX - r.width * 0.3, y: r.maxY * 0.68),
                control2: CGPoint(x: r.maxX + r.width * 0.3, y: r.maxY * 0.32)
            )
        }
    }
}

private struct OnsenTubFrontShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.12))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.12), control: CGPoint(x: r.midX, y: r.minY + r.height * 0.36))
            p.addLine(to: CGPoint(x: r.maxX - r.width * 0.08, y: r.maxY - r.height * 0.14))
            p.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.08, y: r.maxY - r.height * 0.14), control: CGPoint(x: r.midX, y: r.maxY + r.height * 0.12))
            p.closeSubpath()
        }
    }
}

private struct TarotCrescentShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX + r.width * 0.04, y: r.minY + r.height * 0.14))
            p.addCurve(
                to: CGPoint(x: r.maxX - r.width * 0.04, y: r.minY + r.height * 0.14),
                control1: CGPoint(x: r.minX + r.width * 0.24, y: r.maxY * 1.12),
                control2: CGPoint(x: r.maxX - r.width * 0.24, y: r.maxY * 1.12)
            )
            p.addCurve(
                to: CGPoint(x: r.minX + r.width * 0.04, y: r.minY + r.height * 0.14),
                control1: CGPoint(x: r.maxX - r.width * 0.26, y: r.maxY * 0.68),
                control2: CGPoint(x: r.minX + r.width * 0.26, y: r.maxY * 0.68)
            )
            p.closeSubpath()
        }
    }
}

private struct WizardHatCrownShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX + r.width * 0.08, y: r.maxY))
            p.addCurve(
                to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.16),
                control1: CGPoint(x: r.minX + r.width * 0.24, y: r.minY + r.height * 0.05),
                control2: CGPoint(x: r.maxX * 0.72, y: r.minY - r.height * 0.06)
            )
            p.addQuadCurve(
                to: CGPoint(x: r.maxX - r.width * 0.14, y: r.maxY),
                control: CGPoint(x: r.maxX * 0.72, y: r.midY * 0.88)
            )
            p.closeSubpath()
        }
    }
}

private struct OwlBeakShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.22))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.22), control: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.closeSubpath()
        }
    }
}

private struct OwlFourStarShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let c = CGPoint(x: r.midX, y: r.midY)
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY), control: c)
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: c)
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY), control: c)
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: c)
            p.closeSubpath()
        }
    }
}
