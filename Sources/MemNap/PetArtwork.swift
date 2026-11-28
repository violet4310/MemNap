import MemNapCore
import SwiftUI

/// 9 Radically Distinct 2D Art Styles for MemNap's 0.00%-Idle-CPU Desktop Pet:
/// 1) `.cyberBot`     — Sci-Fi Floating Mecha Drone with Neon LED Visor (pairs with `.radiant`)
/// 2) `.inkCat`       — Chinese Ink-Wash Cat in a Celadon Porcelain Teacup (pairs with `.serene`)
/// 3) `.pixelBuddy`   — Crisp Integer-Grid 8-Bit Arcade Pixel Slime-Bot (pairs with `.pixel`)
/// 4) `.mangaKitsune` — Japanese Cel-Shaded Anime Kitsune Miko (pairs with `.sakura`)
/// 5) `.sketchShiba`  — Warm Storybook Shiba Inu with Plaid Scarf & Coffee Mug (pairs with `.sketch`)
/// 6) `.retroCRT`     — 1984 Mini Retro CRT Computer with Green Phosphor ASCII Face (pairs with `.terminal`)
/// 7) `.monkeyKing`   — Dark Ink-Wash 3-Form Sun Wukong: Shadow Mist (sleep) / Golden Halo (active) / Battle Close-Up (stressed) (pairs with `.wukong`)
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

            // Static theme-matched sleep badge (top-right, 0% CPU; suppressed on Wukong's awakened battle form)
            if sleeping && !isDragging && !(persona == .monkeyKing && stressed) {
                sleepZzzBadge
                    .offset(x: 35, y: -36)
            }

            // Classic sweatdrop when RAM pressure is elevated (skipped on Sun Wukong, who transforms into Form 3 battle close-up instead!)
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
        case .monkeyKing: return stressed ? Color(hex: 0xFFB830) : Color(hex: 0xE6221C)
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

    // MARK: - 7. Dark Ink-Wash 3-Form Sun Wukong — 暗黑水墨三段变身齐天大圣 (.monkeyKing)

    private enum WukongForm {
        case shadowMist    // 休眠：玄墨隐雾 · 黑影蛰伏
        case exorcistRing  // 日常：红眼金环 · 暗夜大圣
        case battleCloseup // 紧张：横棍破魔 · 紧箍金雷特写
    }

    private var wukongForm: WukongForm {
        if stressed { return .battleCloseup }
        if sleeping && !isDragging { return .shadowMist }
        return .exorcistRing
    }

    private var guochaoMonkeyKing: some View {
        let activeForm = wukongForm
        return Canvas { ctx, size in
            switch activeForm {
            case .shadowMist:
                drawWukongShadowMist(in: &ctx, size: size)
            case .exorcistRing:
                drawWukongExorcistRing(in: &ctx, size: size)
            case .battleCloseup:
                drawWukongBattleCloseup(in: &ctx, size: size)
            }
        }
        .frame(width: 92, height: 96)
        .compositingGroup()
        .shadow(
            color: (activeForm == .battleCloseup ? Color(hex: 0xFFB830) : Color(hex: 0xE6221C))
                .opacity(activeForm == .shadowMist ? (dark ? 0.24 : 0.14) : (dark ? 0.38 : 0.22)),
            radius: activeForm == .battleCloseup ? (dark ? 8 : 4) : (dark ? 6 : 3),
            y: 2
        )
    }

    // Form 1 (Sleeping): 玄墨隐雾 · 黑影蛰伏
    private func drawWukongShadowMist(in ctx: inout GraphicsContext, size: CGSize) {
        let sx = size.width / 92.0, sy = size.height / 96.0
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }

        let pitch = Color(hex: 0x09080B)
        let inkMid = Color(hex: 0x18161C)
        let ash = Color(hex: 0x9C98A4)
        let scarlet = Color(hex: 0xD9201B)
        let scarletDeep = Color(hex: 0x6B0A0A)
        let goldDim = Color(hex: 0xE0A838)

        // Heavy rolling silver-grey sumi-e ink clouds shrouding the dormant shadow
        for (mx, my, mr, a) in [(46.0, 74.0, 32.0, 0.24), (24.0, 68.0, 20.0, 0.16), (68.0, 62.0, 22.0, 0.18), (46.0, 46.0, 26.0, 0.10)] {
            let r = CGRect(x: (mx - mr) * sx, y: (my - mr * 0.65) * sy, width: mr * 2 * sx, height: mr * 1.3 * sy)
            ctx.fill(Path(ellipseIn: r), with: .radialGradient(
                Gradient(colors: [Color.white.opacity(a), ash.opacity(a * 0.45), .clear]),
                center: pt(mx, my), startRadius: 1, endRadius: mr * sx
            ))
        }

        // Faint dormant golden halo outline behind fog
        ctx.stroke(Path(ellipseIn: CGRect(x: 18 * sx, y: 15 * sy, width: 56 * sx, height: 56 * sy)),
                   with: .color(goldDim.opacity(0.28)), style: StrokeStyle(lineWidth: 0.9, dash: [6, 3]))

        // Resting dark-iron Jingu Bang planted calmly behind back
        ctx.drawLayer { layer in
            layer.translateBy(x: 47 * sx, y: 54 * sy)
            layer.rotate(by: .degrees(56))
            let staff = Path(roundedRect: CGRect(x: -40 * sx, y: -2.6 * sy, width: 80 * sx, height: 5.2 * sy), cornerRadius: 1.8)
            layer.fill(staff, with: .color(Color(hex: 0x1A171C)))
            for ex in [-40.5, 29.5] {
                layer.fill(Path(roundedRect: CGRect(x: ex * sx, y: -3.1 * sy, width: 11 * sx, height: 6.2 * sy), cornerRadius: 1.4),
                           with: .color(goldDim.opacity(0.75)))
            }
        }

        // Calmly drifting scarlet ink-scarf ribbon curling gently through the smoke
        var ribbon = Path()
        ribbon.move(to: pt(48, 43))
        ribbon.addCurve(to: pt(82, 27), control1: pt(62, 41), control2: pt(72, 35))
        ribbon.addQuadCurve(to: pt(75, 36), control: pt(80, 32))
        ribbon.addCurve(to: pt(48, 47), control1: pt(66, 42), control2: pt(58, 46))
        ribbon.closeSubpath()
        ctx.fill(ribbon, with: .linearGradient(Gradient(colors: [scarletDeep, scarlet]), startPoint: pt(48, 45), endPoint: pt(82, 27)))

        // Hunched, shrouded pitch-black shadow silhouette
        var shadowBody = Path()
        shadowBody.move(to: pt(28, 79))
        shadowBody.addCurve(to: pt(31, 46), control1: pt(27, 65), control2: pt(28, 53))
        shadowBody.addQuadCurve(to: pt(45, 41), control: pt(37, 41))
        shadowBody.addQuadCurve(to: pt(60, 47), control: pt(54, 41))
        shadowBody.addCurve(to: pt(62, 79), control1: pt(62, 57), control2: pt(62, 69))
        shadowBody.addQuadCurve(to: pt(45, 85), control: pt(54, 86))
        shadowBody.addQuadCurve(to: pt(28, 79), control: pt(36, 86))
        shadowBody.closeSubpath()
        ctx.fill(shadowBody, with: .linearGradient(Gradient(colors: [inkMid, pitch]), startPoint: pt(45, 41), endPoint: pt(45, 85)))

        // Faint crimson dormant shoulder/chest seal
        var rune = Path()
        rune.move(to: pt(45, 49)); rune.addLine(to: pt(45, 62))
        rune.move(to: pt(40, 51)); rune.addQuadCurve(to: pt(45, 54), control: pt(42.5, 53.5))
        rune.addQuadCurve(to: pt(50, 51), control: pt(47.5, 53.5))
        ctx.stroke(rune, with: .color(scarlet.opacity(0.62)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

        // Wrapped deep-crimson collar
        var collar = Path()
        collar.move(to: pt(32, 42)); collar.addQuadCurve(to: pt(58, 42), control: pt(45, 48))
        collar.addLine(to: pt(57, 46)); collar.addQuadCurve(to: pt(33, 46), control: pt(45, 52)); collar.closeSubpath()
        ctx.fill(collar, with: .linearGradient(Gradient(colors: [scarlet, scarletDeep]), startPoint: pt(50, 42), endPoint: pt(36, 50)))

        // Bowed meditative ink-smoke head dissolving into dark mist wisps at top
        var head = Path()
        head.move(to: pt(34, 40))
        head.addLine(to: pt(29, 32)); head.addLine(to: pt(33, 28))
        head.addCurve(to: pt(44, 18), control1: pt(33, 22), control2: pt(38, 18))
        head.addLine(to: pt(49, 21)); head.addLine(to: pt(56, 17)); head.addLine(to: pt(55, 24))
        head.addLine(to: pt(60, 28)); head.addLine(to: pt(55, 36))
        head.addQuadCurve(to: pt(44, 44), control: pt(51, 43))
        head.addQuadCurve(to: pt(34, 40), control: pt(38, 43))
        head.closeSubpath()
        ctx.fill(head, with: .linearGradient(Gradient(colors: [Color(hex: 0x35323B), inkMid, pitch]), startPoint: pt(46, 17), endPoint: pt(44, 44)))

        // Forehead faint crimson emblem + serene half-closed golden ember slits
        ctx.stroke(Path(ellipseIn: CGRect(x: 42.9 * sx, y: 24.5 * sy, width: 2.2 * sx, height: 2.2 * sy)),
                   with: .color(scarlet.opacity(0.75)), lineWidth: 0.9)
        var lSlit = Path(); lSlit.move(to: pt(38.0, 33.4)); lSlit.addQuadCurve(to: pt(42.4, 34.4), control: pt(40.2, 35.0))
        var rSlit = Path(); rSlit.move(to: pt(50.0, 33.4)); rSlit.addQuadCurve(to: pt(45.6, 34.4), control: pt(47.8, 35.0))
        ctx.stroke(lSlit, with: .color(goldDim.opacity(0.90)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        ctx.stroke(rSlit, with: .color(goldDim.opacity(0.90)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        // Foreground drifting wisp of mist across bottom
        var fgMist = Path()
        fgMist.move(to: pt(12, 82)); fgMist.addCurve(to: pt(80, 74), control1: pt(34, 86), control2: pt(58, 82))
        ctx.stroke(fgMist, with: .linearGradient(
            Gradient(colors: [.clear, Color.white.opacity(0.32), .clear]),
            startPoint: pt(12, 82), endPoint: pt(80, 74)
        ), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
    }

    // Form 2 (Normal): 红眼金环 · 暗夜大圣
    private func drawWukongExorcistRing(in ctx: inout GraphicsContext, size: CGSize) {
        let sx = size.width / 92.0, sy = size.height / 96.0
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }

        let pitch = Color(hex: 0x0A090C)
        let inkMid = Color(hex: 0x1B191E)
        let inkHighlight = Color(hex: 0x3D3942)
        let ashLight = Color(hex: 0x928D99)
        let scarletBright = Color(hex: 0xFA2E24)
        let scarletMid = Color(hex: 0xBF1512)
        let scarletDark = Color(hex: 0x5E0809)
        let goldBright = Color(hex: 0xFFF29E)
        let goldMid = Color(hex: 0xF5B82E)
        let goldDeep = Color(hex: 0xB86E10)

        // 1) Iconic thin pure-gold halo behind shoulders
        let mainHalo = CGRect(x: 15 * sx, y: 11 * sy, width: 60 * sx, height: 60 * sy)
        ctx.stroke(Path(ellipseIn: mainHalo), with: .color(goldBright.opacity(0.75)), lineWidth: 1.25)
        ctx.stroke(Path(ellipseIn: mainHalo.insetBy(dx: -1.5, dy: -1.5)), with: .color(goldMid.opacity(0.22)), lineWidth: 3.0)

        // 2) Soft organic silver-grey ink mist behind boots
        for (mx, my, mr, a) in [(34.0, 80.0, 22.0, 0.16), (56.0, 76.0, 24.0, 0.18), (68.0, 66.0, 18.0, 0.12)] {
            let r = CGRect(x: (mx - mr) * sx, y: (my - mr * 0.65) * sy, width: mr * 2 * sx, height: mr * 1.3 * sy)
            ctx.fill(Path(ellipseIn: r), with: .radialGradient(
                Gradient(colors: [Color.white.opacity(a), ashLight.opacity(a * 0.45), .clear]),
                center: pt(mx, my), startRadius: 1, endRadius: mr * sx
            ))
        }

        // 3) Massive Obsidian & Molten-Gold Engraved Jingu Bang slung across back
        ctx.drawLayer { layer in
            layer.translateBy(x: 45 * sx, y: 50 * sy)
            layer.rotate(by: .degrees(54))
            let staffPath = Path(roundedRect: CGRect(x: -44 * sx, y: -3.2 * sy, width: 88 * sx, height: 6.4 * sy), cornerRadius: 2.0 * sx)
            layer.fill(staffPath, with: .linearGradient(
                Gradient(colors: [Color(hex: 0x262124), pitch, Color(hex: 0x1A1315)]),
                startPoint: CGPoint(x: 0, y: -3.5 * sy), endPoint: CGPoint(x: 0, y: 3.5 * sy)
            ))
            var magma = Path()
            magma.move(to: CGPoint(x: -34 * sx, y: 0))
            magma.addCurve(to: CGPoint(x: -10 * sx, y: 0), control1: CGPoint(x: -26 * sx, y: -2.4 * sy), control2: CGPoint(x: -18 * sx, y: 2.4 * sy))
            magma.move(to: CGPoint(x: 8 * sx, y: 0))
            magma.addCurve(to: CGPoint(x: 34 * sx, y: 0), control1: CGPoint(x: 16 * sx, y: -2.4 * sy), control2: CGPoint(x: 26 * sx, y: 2.4 * sy))
            layer.stroke(magma, with: .color(Color(hex: 0xF57D1F)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            for ex in [-44.5, 31.5] {
                let cap = Path(roundedRect: CGRect(x: ex * sx, y: -3.8 * sy, width: 13 * sx, height: 7.6 * sy), cornerRadius: 1.5)
                layer.fill(cap, with: .linearGradient(Gradient(colors: [goldBright, goldMid, goldDeep]),
                                                      startPoint: CGPoint(x: 0, y: -4 * sy), endPoint: CGPoint(x: 0, y: 4 * sy)))
                layer.stroke(cap, with: .color(pitch), lineWidth: 0.9)
            }
            layer.stroke(staffPath, with: .color(pitch), lineWidth: 1.0)
        }

        // 4) Sweeping calligraphy S-wave Blood-Crimson Scarf whipping UP-RIGHT
        var scarfTail = Path()
        scarfTail.move(to: pt(48, 37))
        scarfTail.addCurve(to: pt(88, 10), control1: pt(62, 34), control2: pt(76, 26))
        scarfTail.addQuadCurve(to: pt(82, 23), control: pt(87, 17))
        scarfTail.addCurve(to: pt(65, 37), control1: pt(76, 28), control2: pt(72, 33))
        scarfTail.addLine(to: pt(76, 35))
        scarfTail.addCurve(to: pt(48, 43), control1: pt(66, 42), control2: pt(57, 44))
        scarfTail.closeSubpath()
        ctx.fill(scarfTail, with: .linearGradient(
            Gradient(colors: [scarletDark, scarletMid, scarletBright]),
            startPoint: pt(48, 40), endPoint: pt(88, 10)
        ))
        var whip = Path()
        whip.move(to: pt(35, 40))
        whip.addCurve(to: pt(11, 47), control1: pt(25, 38), control2: pt(18, 42))
        whip.addQuadCurve(to: pt(21, 46), control: pt(15, 48))
        ctx.stroke(whip, with: .color(scarletBright), style: StrokeStyle(lineWidth: 1.9, lineCap: .round))

        // 5) Lean V-tapered Mythic Monkey-God Body
        var body = Path()
        body.move(to: pt(31, 42))
        body.addQuadCurve(to: pt(45, 38), control: pt(38, 38))
        body.addQuadCurve(to: pt(59, 42), control: pt(52, 38))
        body.addCurve(to: pt(52, 62), control1: pt(58, 50), control2: pt(54, 56))
        body.addCurve(to: pt(55, 83), control1: pt(55, 70), control2: pt(56, 77))
        body.addQuadCurve(to: pt(47, 89), control: pt(52, 88))
        body.addLine(to: pt(45, 75)); body.addLine(to: pt(42, 89))
        body.addQuadCurve(to: pt(35, 83), control: pt(37, 88))
        body.addCurve(to: pt(38, 62), control1: pt(35, 76), control2: pt(36, 69))
        body.addCurve(to: pt(31, 42), control1: pt(36, 55), control2: pt(32, 49))
        body.closeSubpath()
        ctx.fill(body, with: .linearGradient(Gradient(colors: [inkHighlight, inkMid, pitch]), startPoint: pt(38, 39), endPoint: pt(52, 88)))

        // Sculptural charcoal-silver chest planes
        var pecL = Path(); pecL.move(to: pt(36, 45)); pecL.addQuadCurve(to: pt(44, 47), control: pt(40, 44)); pecL.addQuadCurve(to: pt(37, 52), control: pt(42, 52)); pecL.closeSubpath()
        ctx.fill(pecL, with: .color(ashLight.opacity(0.18)))
        var pecR = Path(); pecR.move(to: pt(54, 45)); pecR.addQuadCurve(to: pt(46, 47), control: pt(50, 44)); pecR.addQuadCurve(to: pt(53, 52), control: pt(48, 52)); pecR.closeSubpath()
        ctx.fill(pecR, with: .color(ashLight.opacity(0.14)))

        // Blood-crimson ink-dipped arms & claw hand
        var leftArm = Path()
        leftArm.move(to: pt(34, 43)); leftArm.addCurve(to: pt(24, 67), control1: pt(28, 50), control2: pt(25, 58))
        leftArm.addLine(to: pt(28, 70)); leftArm.addCurve(to: pt(36, 50), control1: pt(30, 61), control2: pt(33, 55)); leftArm.closeSubpath()
        ctx.fill(leftArm, with: .linearGradient(Gradient(colors: [inkMid, pitch, scarletMid, scarletBright]), startPoint: pt(33, 44), endPoint: pt(25, 70)))

        var rightArm = Path()
        rightArm.move(to: pt(56, 43)); rightArm.addCurve(to: pt(65, 73), control1: pt(62, 51), control2: pt(65, 62))
        rightArm.addLine(to: pt(59, 76)); rightArm.addCurve(to: pt(53, 51), control1: pt(59, 65), control2: pt(56, 57)); rightArm.closeSubpath()
        ctx.fill(rightArm, with: .linearGradient(Gradient(colors: [inkMid, pitch, scarletMid, scarletBright]), startPoint: pt(55, 44), endPoint: pt(64, 75)))

        var hand = Path()
        hand.move(to: pt(60, 73)); hand.addLine(to: pt(66, 73)); hand.addLine(to: pt(66, 80))
        hand.addLine(to: pt(63, 78)); hand.addLine(to: pt(61, 81)); hand.addLine(to: pt(58, 76)); hand.closeSubpath()
        ctx.fill(hand, with: .color(scarletBright))

        // Glowing chest flame-seal & shoulder cloud-swirl rune
        var runes = Path()
        runes.move(to: pt(45, 45)); runes.addLine(to: pt(45, 60))
        runes.move(to: pt(39, 47)); runes.addQuadCurve(to: pt(45, 51), control: pt(42, 50)); runes.addQuadCurve(to: pt(51, 47), control: pt(48, 50))
        runes.move(to: pt(56, 46)); runes.addCurve(to: pt(59, 51), control1: pt(61, 45), control2: pt(62, 50)); runes.addQuadCurve(to: pt(56, 49), control: pt(56, 51))
        ctx.stroke(runes, with: .color(scarletBright), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
        ctx.fill(Path(ellipseIn: CGRect(x: 43.4 * sx, y: 49.6 * sy, width: 3.2 * sx, height: 3.2 * sy)),
                 with: .radialGradient(Gradient(colors: [goldBright, scarletBright]), center: pt(45, 51.2), startRadius: 0.2, endRadius: 2.0))

        // Wrapped scarlet collar
        var collar = Path()
        collar.move(to: pt(32, 39)); collar.addQuadCurve(to: pt(58, 37), control: pt(45, 44))
        collar.addLine(to: pt(60, 42)); collar.addQuadCurve(to: pt(31, 44), control: pt(45, 49)); collar.closeSubpath()
        ctx.fill(collar, with: .linearGradient(Gradient(colors: [scarletBright, scarletMid, scarletDark]), startPoint: pt(52, 37), endPoint: pt(32, 46)))
        ctx.stroke(collar, with: .color(pitch), lineWidth: 1.0)

        // Wild swept-back ash-charcoal mane & shadowed face
        var headMane = Path()
        headMane.move(to: pt(33, 37)); headMane.addLine(to: pt(28, 33)); headMane.addLine(to: pt(30, 30))
        headMane.addLine(to: pt(26, 25)); headMane.addLine(to: pt(31, 24))
        headMane.addCurve(to: pt(40, 11), control1: pt(29, 17), control2: pt(34, 12))
        headMane.addLine(to: pt(44, 15)); headMane.addLine(to: pt(51, 9)); headMane.addLine(to: pt(52, 15))
        headMane.addLine(to: pt(63, 12)); headMane.addLine(to: pt(57, 19)); headMane.addLine(to: pt(65, 19))
        headMane.addLine(to: pt(57, 25)); headMane.addLine(to: pt(61, 27)); headMane.addLine(to: pt(55, 31))
        headMane.addLine(to: pt(57, 35))
        headMane.addCurve(to: pt(44, 41), control1: pt(52, 39), control2: pt(48, 41))
        headMane.addCurve(to: pt(33, 37), control1: pt(39, 41), control2: pt(35, 39))
        headMane.closeSubpath()
        ctx.fill(headMane, with: .linearGradient(Gradient(colors: [ashLight.opacity(0.90), inkHighlight, inkMid, pitch]), startPoint: pt(47, 10), endPoint: pt(44, 40)))

        var facePlane = Path()
        facePlane.move(to: pt(35, 24)); facePlane.addLine(to: pt(53, 24)); facePlane.addLine(to: pt(51, 34))
        facePlane.addQuadCurve(to: pt(44, 39.2), control: pt(48.5, 38.2)); facePlane.addQuadCurve(to: pt(37, 34), control: pt(39.5, 38.2)); facePlane.closeSubpath()
        ctx.fill(facePlane, with: .linearGradient(Gradient(colors: [Color(hex: 0x2B252A), pitch]), startPoint: pt(44, 24), endPoint: pt(44, 40)))

        // Crimson forehead emblem + cheek war-marks
        ctx.stroke(Path(ellipseIn: CGRect(x: 42.6 * sx, y: 19.6 * sy, width: 2.8 * sx, height: 2.8 * sy)), with: .color(scarletBright), lineWidth: 1.0)
        var faceRunes = Path()
        faceRunes.move(to: pt(44, 22.6)); faceRunes.addLine(to: pt(44, 26.8))
        faceRunes.move(to: pt(35.8, 28.8)); faceRunes.addQuadCurve(to: pt(41.2, 34.8), control: pt(37.6, 32.8))
        faceRunes.move(to: pt(52.2, 28.8)); faceRunes.addQuadCurve(to: pt(46.8, 34.8), control: pt(50.4, 32.8))
        ctx.stroke(faceRunes, with: .color(scarletBright.opacity(0.92)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))

        // Burning Fiery-Gold Eyes (暗夜金睛)
        drawWukongBurningEyes(in: &ctx, sx: sx, sy: sy, leftX: 40.3, rightX: 48.0, y: 29.4, intense: false)

        // Tilted Thin Golden Circlet Halo
        ctx.drawLayer { layer in
            layer.translateBy(x: 45 * sx, y: 18 * sy)
            layer.rotate(by: .degrees(14))
            layer.stroke(Path(ellipseIn: CGRect(x: -17 * sx, y: -4.2 * sy, width: 34 * sx, height: 8.4 * sy)),
                         with: .color(goldBright.opacity(0.92)), lineWidth: 1.35)
        }
    }

    // Form 3 (Stressed / High RAM): 横棍破魔 · 紧箍金雷近景特写
    private func drawWukongBattleCloseup(in ctx: inout GraphicsContext, size: CGSize) {
        let sx = size.width / 92.0, sy = size.height / 96.0
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }

        let pitch = Color(hex: 0x060508)
        let inkDeep = Color(hex: 0x121016)
        let inkMid = Color(hex: 0x221E28)
        let inkAsh = Color(hex: 0x4E4957)
        let scarletDeep = Color(hex: 0x5A0608)
        let scarletMid = Color(hex: 0xB81110)
        let scarletBright = Color(hex: 0xF5261A)
        let flameOrange = Color(hex: 0xFF7A12)
        let bronzeDark = Color(hex: 0x6E420A)
        let goldMid = Color(hex: 0xEFA926)
        let goldBright = Color(hex: 0xFFF29C)
        let lightningCore = Color(hex: 0xFFFFF0)

        // 1) Atmospheric Storm Smoke & Fiery Magma Rim Backlight
        for (mx, my, mr, col) in [
            (28.0, 28.0, 25.0, Color(hex: 0x625D6B, opacity: 0.20)),
            (66.0, 32.0, 28.0, flameOrange.opacity(0.24)),
            (46.0, 68.0, 28.0, scarletBright.opacity(0.22)),
            (44.0, 82.0, 24.0, Color(hex: 0x26222C, opacity: 0.28)),
        ] {
            let r = CGRect(x: (mx - mr) * sx, y: (my - mr * 0.72) * sy, width: mr * 2 * sx, height: mr * 1.44 * sy)
            ctx.fill(Path(ellipseIn: r), with: .radialGradient(
                Gradient(colors: [col, .clear]), center: pt(mx, my), startRadius: 1, endRadius: mr * sx
            ))
        }

        // 2) Raging Liquid-Flame Scarlet Cloak billowing organically across the dark sky
        var leftWhip = Path()
        leftWhip.move(to: pt(26, 46))
        leftWhip.addCurve(to: pt(4, 41), control1: pt(17, 43), control2: pt(10, 44))
        leftWhip.addQuadCurve(to: pt(12, 47), control: pt(7, 45))
        leftWhip.addCurve(to: pt(24, 52), control1: pt(16, 49), control2: pt(20, 50))
        leftWhip.closeSubpath()
        ctx.fill(leftWhip, with: .linearGradient(Gradient(colors: [scarletMid, scarletDeep]), startPoint: pt(26, 46), endPoint: pt(4, 41)))

        var capeMain = Path()
        capeMain.move(to: pt(48, 43))
        capeMain.addCurve(to: pt(90, 14), control1: pt(64, 34), control2: pt(76, 26))
        capeMain.addQuadCurve(to: pt(83, 25), control: pt(89, 20))
        capeMain.addCurve(to: pt(68, 37), control1: pt(77, 29), control2: pt(73, 33))
        capeMain.addQuadCurve(to: pt(89, 32), control: pt(80, 36))
        capeMain.addCurve(to: pt(74, 45), control1: pt(85, 39), control2: pt(80, 42))
        capeMain.addCurve(to: pt(52, 57), control1: pt(66, 49), control2: pt(59, 54))
        capeMain.closeSubpath()
        ctx.fill(capeMain, with: .linearGradient(
            Gradient(colors: [scarletDeep, scarletMid, scarletBright, flameOrange]),
            startPoint: pt(48, 52), endPoint: pt(89, 15)
        ))
        var capeFire = Path()
        capeFire.move(to: pt(52, 46))
        capeFire.addCurve(to: pt(81, 23), control1: pt(64, 41), control2: pt(72, 33))
        capeFire.addQuadCurve(to: pt(71, 36), control: pt(78, 31))
        capeFire.addCurve(to: pt(55, 51), control1: pt(64, 42), control2: pt(59, 47))
        capeFire.closeSubpath()
        ctx.fill(capeFire, with: .linearGradient(
            Gradient(colors: [goldBright, flameOrange, scarletBright.opacity(0.45), .clear]),
            startPoint: pt(54, 47), endPoint: pt(81, 23)
        ))
        var capeFold = Path()
        capeFold.move(to: pt(54, 49)); capeFold.addCurve(to: pt(82, 34), control1: pt(65, 45), control2: pt(74, 40))
        ctx.stroke(capeFold, with: .color(scarletDeep.opacity(0.8)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))

        // 3) Two Ultra-Sleek Sweeping Crown Plumes (双翎)
        for (start, ctrl1, ctrl2, tip, thick) in [
            (pt(39, 16), pt(51, 5), pt(67, 2), pt(84, 5), CGFloat(1.9)),
            (pt(46, 17), pt(59, 9), pt(74, 7), pt(89, 13), CGFloat(1.5)),
        ] {
            var plume = Path()
            plume.move(to: CGPoint(x: start.x, y: start.y - thick * 0.5))
            plume.addCurve(to: tip, control1: CGPoint(x: ctrl1.x, y: ctrl1.y - thick * 0.45), control2: CGPoint(x: ctrl2.x, y: ctrl2.y - thick * 0.25))
            plume.addCurve(to: CGPoint(x: start.x, y: start.y + thick * 0.65), control1: CGPoint(x: ctrl2.x, y: ctrl2.y + thick * 0.2), control2: CGPoint(x: ctrl1.x, y: ctrl1.y + thick * 0.55))
            plume.closeSubpath()
            ctx.fill(plume, with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1D0A0C), scarletMid, scarletBright, goldMid]),
                startPoint: start, endPoint: tip
            ))
        }

        // 4) Looming Hunched Predatory Upper Body & Shoulders dissolving cleanly behind diagonal staff
        var torso = Path()
        torso.move(to: pt(16, 72))
        torso.addCurve(to: pt(19, 49), control1: pt(15, 62), control2: pt(16, 54))
        torso.addCurve(to: pt(34, 41), control1: pt(22, 44), control2: pt(28, 41))
        torso.addLine(to: pt(52, 41))
        torso.addCurve(to: pt(68, 49), control1: pt(59, 41), control2: pt(65, 44))
        torso.addCurve(to: pt(70, 69), control1: pt(71, 56), control2: pt(71, 63))
        torso.addCurve(to: pt(44, 83), control1: pt(64, 76), control2: pt(54, 81))
        torso.addCurve(to: pt(16, 72), control1: pt(32, 84), control2: pt(22, 79))
        torso.closeSubpath()
        ctx.fill(torso, with: .linearGradient(
            Gradient(colors: [inkMid, inkDeep, pitch, pitch.opacity(0.0)]),
            startPoint: pt(42, 42), endPoint: pt(44, 85)
        ))

        // Thick draped dark-crimson battle scarf wrapping fiercely around collar & shoulder
        var battleScarf = Path()
        battleScarf.move(to: pt(19, 53))
        battleScarf.addCurve(to: pt(42, 46), control1: pt(24, 46), control2: pt(33, 45))
        battleScarf.addCurve(to: pt(66, 51), control1: pt(51, 45), control2: pt(60, 46))
        battleScarf.addCurve(to: pt(57, 63), control1: pt(65, 57), control2: pt(61, 61))
        battleScarf.addQuadCurve(to: pt(41, 59), control: pt(49, 63))
        battleScarf.addCurve(to: pt(22, 61), control1: pt(33, 62), control2: pt(26, 63))
        battleScarf.closeSubpath()
        ctx.fill(battleScarf, with: .linearGradient(
            Gradient(colors: [scarletBright.opacity(0.88), scarletMid, scarletDeep, Color(hex: 0x260507)]),
            startPoint: pt(62, 48), endPoint: pt(22, 61)
        ))
        var scarfFolds = Path()
        scarfFolds.move(to: pt(25, 52)); scarfFolds.addQuadCurve(to: pt(55, 54), control: pt(40, 58))
        scarfFolds.move(to: pt(31, 48)); scarfFolds.addQuadCurve(to: pt(58, 49), control: pt(45, 53))
        ctx.stroke(scarfFolds, with: .color(pitch.opacity(0.75)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

        // Glowing molten magma cracks burning across left shoulder & chest
        let shoulderGlow = CGRect(x: 17 * sx, y: 46 * sy, width: 17 * sx, height: 18 * sy)
        ctx.fill(Path(ellipseIn: shoulderGlow), with: .radialGradient(
            Gradient(colors: [flameOrange.opacity(0.55), scarletBright.opacity(0.28), .clear]),
            center: pt(24, 55), startRadius: 1, endRadius: 10 * sx
        ))
        var magmaVein = Path()
        magmaVein.move(to: pt(22, 51)); magmaVein.addQuadCurve(to: pt(29, 55), control: pt(26, 52))
        magmaVein.addQuadCurve(to: pt(25, 62), control: pt(28, 59))
        magmaVein.move(to: pt(38, 53)); magmaVein.addQuadCurve(to: pt(43, 59), control: pt(41, 56))
        ctx.stroke(magmaVein, with: .color(flameOrange.opacity(0.85)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
        ctx.stroke(magmaVein, with: .color(goldBright), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))

        // 5) Close-Up Predatory Head — Wild Charcoal Mane + Sculpted Horned Circlet + Lethal Eyes
        for earPts in [
            [pt(25, 34), pt(18.5, 31.5), pt(21.5, 38), pt(26, 39.5)],
            [pt(59, 34), pt(65.5, 31.5), pt(62.5, 38), pt(58, 39.5)],
        ] {
            var ear = Path()
            ear.move(to: earPts[0]); ear.addLine(to: earPts[1]); ear.addLine(to: earPts[2]); ear.addLine(to: earPts[3]); ear.closeSubpath()
            ctx.fill(ear, with: .linearGradient(Gradient(colors: [inkAsh, inkDeep, pitch]), startPoint: earPts[1], endPoint: earPts[3]))
        }

        var head = Path()
        head.move(to: pt(28, 44))
        head.addLine(to: pt(25, 36))
        head.addLine(to: pt(22, 30)); head.addLine(to: pt(26, 28))
        head.addCurve(to: pt(30, 15), control1: pt(24, 22), control2: pt(27, 18))
        head.addLine(to: pt(34, 18))
        head.addLine(to: pt(39, 9.5))
        head.addLine(to: pt(43, 14))
        head.addLine(to: pt(48, 10.5))
        head.addLine(to: pt(50, 16))
        head.addLine(to: pt(56, 15))
        head.addCurve(to: pt(58, 29), control1: pt(58, 20), control2: pt(59, 25))
        head.addLine(to: pt(60, 32)); head.addLine(to: pt(56, 44))
        head.addCurve(to: pt(42, 52), control1: pt(51, 49.5), control2: pt(46.5, 52))
        head.addCurve(to: pt(28, 44), control1: pt(37.5, 52), control2: pt(33, 49.5))
        head.closeSubpath()
        ctx.fill(head, with: .linearGradient(
            Gradient(colors: [inkAsh.opacity(0.92), inkMid, inkDeep, pitch]),
            startPoint: pt(42, 10), endPoint: pt(42, 52)
        ))

        var faceMask = Path()
        faceMask.move(to: pt(29, 34))
        faceMask.addQuadCurve(to: pt(42, 36.5), control: pt(35, 34.5))
        faceMask.addQuadCurve(to: pt(55, 34), control: pt(49, 34.5))
        faceMask.addLine(to: pt(53, 45))
        faceMask.addQuadCurve(to: pt(42, 51), control: pt(48, 50))
        faceMask.addQuadCurve(to: pt(31, 45), control: pt(36, 50))
        faceMask.closeSubpath()
        ctx.fill(faceMask, with: .linearGradient(
            Gradient(colors: [Color(hex: 0x26222B), inkDeep, pitch]),
            startPoint: pt(42, 34), endPoint: pt(42, 51)
        ))

        var rimReflect = Path()
        rimReflect.move(to: pt(31, 45)); rimReflect.addQuadCurve(to: pt(42, 51.5), control: pt(36, 50.5))
        rimReflect.addQuadCurve(to: pt(53, 45), control: pt(48, 50.5))
        ctx.stroke(rimReflect, with: .color(scarletBright.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

        // Sculpted antique dark-gold V-dipped horned filigree circlet (暗金紧箍)
        var browBand = Path()
        browBand.move(to: pt(26.5, 30.0))
        browBand.addQuadCurve(to: pt(42.0, 34.6), control: pt(34.5, 33.4))
        browBand.addQuadCurve(to: pt(57.5, 30.0), control: pt(49.5, 33.4))
        browBand.addLine(to: pt(56.8, 31.8))
        browBand.addQuadCurve(to: pt(42.0, 36.6), control: pt(49.2, 35.4))
        browBand.addQuadCurve(to: pt(27.2, 31.8), control: pt(34.8, 35.4))
        browBand.closeSubpath()
        ctx.fill(browBand, with: .linearGradient(
            Gradient(colors: [bronzeDark, goldMid, goldBright, goldMid, bronzeDark]),
            startPoint: pt(26.5, 31), endPoint: pt(57.5, 31)
        ))
        ctx.stroke(browBand, with: .color(pitch), lineWidth: 0.75)

        var stem = Path()
        stem.move(to: pt(40.7, 34.8)); stem.addLine(to: pt(43.3, 34.8))
        stem.addLine(to: pt(43.0, 30.6)); stem.addLine(to: pt(41.0, 30.6)); stem.closeSubpath()
        ctx.fill(stem, with: .linearGradient(Gradient(colors: [bronzeDark, goldBright, bronzeDark]), startPoint: pt(40.7, 32), endPoint: pt(43.3, 32)))

        for dir in [CGFloat(-1), CGFloat(1)] {
            var horn = Path()
            horn.move(to: pt(42.0 + dir * 0.6, 31.5))
            horn.addCurve(to: pt(42.0 + dir * 3.8, 20.2),
                          control1: pt(42.0 + dir * 6.8, 30.8),
                          control2: pt(42.0 + dir * 7.8, 24.4))
            horn.addCurve(to: pt(42.0 + dir * 0.6, 29.0),
                          control1: pt(42.0 + dir * 5.2, 24.0),
                          control2: pt(42.0 + dir * 4.4, 28.4))
            horn.closeSubpath()
            ctx.fill(horn, with: .linearGradient(
                Gradient(colors: [bronzeDark, goldMid, goldBright]),
                startPoint: pt(42.0 + dir * 1.0, 31.0),
                endPoint: pt(42.0 + dir * 4.5, 20.5)
            ))
            ctx.stroke(horn, with: .color(pitch), lineWidth: 0.7)
        }

        // Lethal predatory fiery golden-orange eyes beneath furrowed dark brows
        drawWukongBurningEyes(in: &ctx, sx: sx, sy: sy, leftX: 35.6, rightX: 48.4, y: 39.2, intense: true)
        var brows = Path()
        brows.move(to: pt(31.2, 36.2)); brows.addQuadCurve(to: pt(39.4, 39.0), control: pt(35.8, 37.0))
        brows.move(to: pt(52.8, 36.2)); brows.addQuadCurve(to: pt(44.6, 39.0), control: pt(48.2, 37.0))
        ctx.stroke(brows, with: .color(pitch), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        // 6) Massive Foreground Blazing Magma-Rune Jingu Bang slashing across lower frame
        ctx.drawLayer { layer in
            layer.translateBy(x: 46.5 * sx, y: 67.5 * sy)
            layer.rotate(by: .degrees(-17))

            let auraRect = CGRect(x: -47 * sx, y: -8.5 * sy, width: 94 * sx, height: 17 * sy)
            layer.fill(Path(roundedRect: auraRect, cornerRadius: 8), with: .linearGradient(
                Gradient(colors: [scarletBright.opacity(0.08), scarletBright.opacity(0.45), flameOrange.opacity(0.42), scarletBright.opacity(0.14)]),
                startPoint: CGPoint(x: -47 * sx, y: 0), endPoint: CGPoint(x: 47 * sx, y: 0)
            ))

            let staffRect = CGRect(x: -46.5 * sx, y: -4.4 * sy, width: 93 * sx, height: 8.8 * sy)
            let staffPath = Path(roundedRect: staffRect, cornerRadius: 2.2)
            layer.fill(staffPath, with: .linearGradient(
                Gradient(colors: [Color(hex: 0x3D0406), scarletMid, scarletBright, flameOrange, scarletMid, Color(hex: 0x3D0406)]),
                startPoint: CGPoint(x: 0, y: -4.4 * sy), endPoint: CGPoint(x: 0, y: 4.4 * sy)
            ))

            var runes = Path()
            for rx in [-30.0, -14.0, 2.0, 18.0] {
                runes.move(to: CGPoint(x: rx * sx, y: 1.8 * sy))
                runes.addCurve(to: CGPoint(x: (rx + 10.5) * sx, y: -1.6 * sy),
                               control1: CGPoint(x: (rx + 2.5) * sx, y: -2.8 * sy),
                               control2: CGPoint(x: (rx + 8.0) * sx, y: 2.8 * sy))
                runes.addQuadCurve(to: CGPoint(x: (rx + 7.5) * sx, y: -2.5 * sy),
                                   control: CGPoint(x: (rx + 11.2) * sx, y: -3.0 * sy))
            }
            layer.stroke(runes, with: .color(flameOrange.opacity(0.75)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            layer.stroke(runes, with: .color(goldBright), style: StrokeStyle(lineWidth: 1.05, lineCap: .round))

            for ex in [-47.0, 32.5] {
                let cap = Path(roundedRect: CGRect(x: ex * sx, y: -5.0 * sy, width: 14.5 * sx, height: 10.0 * sy), cornerRadius: 1.8)
                layer.fill(cap, with: .linearGradient(
                    Gradient(colors: [goldBright, goldMid, bronzeDark, Color(hex: 0x452505)]),
                    startPoint: CGPoint(x: 0, y: -5.0 * sy), endPoint: CGPoint(x: 0, y: 5.0 * sy)
                ))
                let bandX = (ex < 0 ? ex + 10.5 : ex + 3.8) * sx
                layer.stroke(Path { p in p.move(to: CGPoint(x: bandX, y: -4.8 * sy)); p.addLine(to: CGPoint(x: bandX, y: 4.8 * sy)) },
                             with: .color(pitch.opacity(0.75)), lineWidth: 1.2)
                layer.stroke(cap, with: .color(pitch), lineWidth: 0.95)
            }
            layer.stroke(staffPath, with: .color(pitch), lineWidth: 1.0)
        }

        // Fierce crimson-lit gripping claw hand wrapping over the foreground staff
        var gripHand = Path()
        gripHand.move(to: pt(61, 56))
        gripHand.addQuadCurve(to: pt(69, 59), control: pt(66, 56))
        gripHand.addLine(to: pt(68, 67))
        gripHand.addLine(to: pt(65, 65.5)); gripHand.addLine(to: pt(63.5, 68.5))
        gripHand.addLine(to: pt(61, 66.5)); gripHand.addLine(to: pt(58.5, 68))
        gripHand.addQuadCurve(to: pt(61, 56), control: pt(58, 61))
        gripHand.closeSubpath()
        ctx.fill(gripHand, with: .linearGradient(Gradient(colors: [scarletBright, scarletDeep, pitch]), startPoint: pt(60, 67), endPoint: pt(66, 57)))
        ctx.stroke(gripHand, with: .color(pitch), lineWidth: 0.85)

        // 7) Hair-thin branching golden lightning fractures crackling across face & staff
        func drawCrackLightning(_ mainPts: [(CGFloat, CGFloat)], branches: [[(CGFloat, CGFloat)]] = [], coreWidth: CGFloat = 0.85) {
            var main = Path()
            if let first = mainPts.first {
                main.move(to: pt(first.0, first.1))
                for p in mainPts.dropFirst() { main.addLine(to: pt(p.0, p.1)) }
            }
            ctx.stroke(main, with: .color(goldMid.opacity(0.42)), style: StrokeStyle(lineWidth: coreWidth * 3.0, lineCap: .round, lineJoin: .round))
            ctx.stroke(main, with: .color(lightningCore), style: StrokeStyle(lineWidth: coreWidth, lineCap: .round, lineJoin: .round))

            for br in branches {
                var bp = Path()
                if let f = br.first {
                    bp.move(to: pt(f.0, f.1))
                    for p in br.dropFirst() { bp.addLine(to: pt(p.0, p.1)) }
                }
                ctx.stroke(bp, with: .color(goldBright.opacity(0.88)), style: StrokeStyle(lineWidth: coreWidth * 0.65, lineCap: .round, lineJoin: .round))
            }
        }

        drawCrackLightning(
            [(13, 38), (22, 43), (27, 51), (22, 60), (25, 73), (18, 85)],
            branches: [[(22, 43), (15, 48)], [(27, 51), (34, 53)], [(22, 60), (14, 65)]],
            coreWidth: 0.85
        )
        drawCrackLightning(
            [(78, 44), (70, 52), (75, 61), (71, 72), (80, 81)],
            branches: [[(70, 52), (63, 49)], [(75, 61), (83, 59)], [(71, 72), (65, 78)]],
            coreWidth: 0.85
        )
        drawCrackLightning(
            [(50, 59), (56, 52), (62, 46)],
            branches: [[(56, 52), (59, 55)]],
            coreWidth: 0.65
        )

        // Subtle drifting silver-ash smoke ribbon anchoring the lower edge organically on any desktop wallpaper
        var lowerMist = Path()
        lowerMist.move(to: pt(16, 86))
        lowerMist.addCurve(to: pt(76, 75), control1: pt(36, 89), control2: pt(58, 84))
        ctx.stroke(lowerMist, with: .linearGradient(
            Gradient(colors: [.clear, Color.white.opacity(0.24), Color(hex: 0xFF7A12, opacity: 0.16), .clear]),
            startPoint: pt(16, 86), endPoint: pt(76, 75)
        ), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))

        // 8) Razor-sharp diamond-tapered flying ember sparks
        let sparks: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (13, 21, 7.5, 1.3, -38), (21, 14, 5.2, 1.0, -42),
            (83, 46, 6.0, 1.1, -34), (11, 66, 5.8, 1.1, -36),
            (63, 84, 5.0, 1.0, -32), (80, 72, 4.5, 0.9, -40),
        ]
        for (ex, ey, len, thick, deg) in sparks {
            ctx.drawLayer { layer in
                layer.translateBy(x: ex * sx, y: ey * sy)
                layer.rotate(by: .degrees(deg))
                var diamond = Path()
                diamond.move(to: CGPoint(x: -len * 0.5, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: -thick * 0.5))
                diamond.addLine(to: CGPoint(x: len * 0.5, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: thick * 0.5))
                diamond.closeSubpath()
                layer.fill(diamond, with: .linearGradient(
                    Gradient(colors: [flameOrange, goldBright, lightningCore]),
                    startPoint: CGPoint(x: -len * 0.5, y: 0), endPoint: CGPoint(x: len * 0.5, y: 0)
                ))
            }
        }
    }

    private func drawWukongBurningEyes(in ctx: inout GraphicsContext, sx: CGFloat, sy: CGFloat, leftX: CGFloat, rightX: CGFloat, y: CGFloat, intense: Bool) {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
        let goldBright = Color(hex: 0xFFF29E)
        let scarletBright = Color(hex: 0xFA2E24)

        for (cx, flip) in [(leftX, CGFloat(1)), (rightX, CGFloat(-1))] {
            let glowR: CGFloat = intense ? 5.2 : 4.2
            let glow = CGRect(x: (cx - glowR) * sx, y: (y - 3.4) * sy, width: glowR * 2 * sx, height: 6.8 * sy)
            ctx.fill(Path(ellipseIn: glow), with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFF6A00, opacity: intense ? 0.85 : 0.65), scarletBright.opacity(0.32), .clear]),
                center: pt(cx, y), startRadius: 0.4, endRadius: glowR * sx
            ))
            var eye = Path()
            eye.move(to: pt(cx - 2.6 * flip, y - 1.1))
            eye.addQuadCurve(to: pt(cx + 2.4 * flip, y + 0.8), control: pt(cx + 0.3 * flip, y - 1.6))
            eye.addQuadCurve(to: pt(cx - 2.6 * flip, y - 1.1), control: pt(cx - 0.3 * flip, y + 1.5))
            eye.closeSubpath()
            ctx.fill(eye, with: .linearGradient(
                Gradient(colors: [goldBright, Color(hex: 0xFF9100), scarletBright]),
                startPoint: pt(cx, y - 1), endPoint: pt(cx, y + 1.5)
            ))
            ctx.fill(Path(ellipseIn: CGRect(x: (cx - 0.8) * sx, y: (y - 0.7) * sy, width: 1.6 * sx, height: 1.4 * sy)),
                     with: .color(Color(hex: 0xFFFFEE)))
        }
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
