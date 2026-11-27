import MemNapCore
import SwiftUI

/// Zero-idle-CPU, crisp cel-shaded 2D anime/manga desktop pet artwork with 5 built-in personas.
/// Renders pure static vector layers with hand-inked outlines and layered highlights — zero `TimelineView`!
struct PetCharacterArt: View {
    let persona: PetPersona
    let theme: AppTheme
    let sleeping: Bool
    let stressed: Bool
    let isDragging: Bool
    let clamshellActive: Bool

    private var radiant: Bool { theme == .radiant }

    var body: some View {
        ZStack {
            // Soft grounded shadow cushion
            Ellipse()
                .fill(RadialGradient(
                    colors: [shadowColor.opacity(0.30), shadowColor.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: 28
                ))
                .frame(width: 58, height: 11)
                .offset(y: 38)

            // Main character body
            Group {
                if persona == .mochi {
                    classicMochiCharacter
                } else {
                    animeChibiCharacter(spec: ChibiSpec.forPersona(persona))
                }
            }

            // Static Clamshell night-guard crescent badge (top-left, 0% CPU)
            if clamshellActive {
                clamshellMoonBadge
                    .offset(x: -34, y: -35)
            }

            // Static comic zZz sleep badge when apps are napping (top-right, 0% CPU)
            if sleeping && !isDragging {
                comicZzzBadge
                    .offset(x: 33, y: -35)
            }

            // Classic manga sweatdrop when RAM pressure is elevated
            if stressed && !sleeping {
                mangaSweatDrop
                    .offset(x: 25, y: -15)
            }
        }
        .frame(width: 92, height: 96)
    }

    private var shadowColor: Color {
        switch persona {
        case .neko: return Color(hex: 0x6D5BFF)
        case .kitsune: return Color(hex: 0xD9586F)
        case .usagi: return Color(hex: 0x8F7BE8)
        case .mecha: return Color(hex: 0x22D3EE)
        case .mochi: return radiant ? Color(hex: 0x38E1FF) : Color(hex: 0x4A5B4E)
        }
    }

    // MARK: - Cel-Shaded 2D Anime Chibi Character

    private func animeChibiCharacter(spec: ChibiSpec) -> some View {
        let ink = spec.ink
        return ZStack {
            // 1) Back hair silhouette (gives rich anime volume behind neck & ears)
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairShadow], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(ink, lineWidth: 1.6))
                .frame(width: 58, height: 52)
                .offset(y: 5)

            // 2) Persona-specific Ears / Mecha Wing Headset (behind top bangs)
            personaEars(spec: spec)

            // 3) Mini Chibi Torso / Sailor Bow / Shrine Ribbon / Capelet
            chibiCollar(spec: spec)
                .offset(y: 29)

            // 4) Chibi Head (warm porcelain face + subtle cel chin shadow + crisp manga outline)
            ChibiHeadShape()
                .fill(LinearGradient(
                    colors: [Color(hex: 0xFFF5EE), Color(hex: 0xFDE5D8)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .overlay(ChibiHeadShape().stroke(ink, lineWidth: 1.6))
                .frame(width: 50, height: 46)
                .offset(y: 3)

            // 5) Side Hair Locks framing cheeks
            HStack(spacing: 36) {
                SideLockShape(flipped: false)
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(SideLockShape(flipped: false).stroke(ink, lineWidth: 1.4))
                    .frame(width: 11, height: 31)
                SideLockShape(flipped: true)
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(SideLockShape(flipped: true).stroke(ink, lineWidth: 1.4))
                    .frame(width: 11, height: 31)
            }
            .offset(y: 10)

            // 6) Layered Anime Front Bangs + Cel Highlight Crown
            ZStack {
                AnimeBangsShape()
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(AnimeBangsShape().stroke(ink, lineWidth: 1.5))
                    .frame(width: 54, height: 27)

                // Crisp cel-shaded hair sheen halo
                HairSheenArc()
                    .stroke(
                        LinearGradient(colors: [.white.opacity(0.0), spec.hairHighlight.opacity(0.92), .white.opacity(0.0)],
                                       startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                    )
                    .frame(width: 34, height: 8)
                    .offset(y: -4.5)
            }
            .offset(y: -12.5)

            // 7) Signature Hair Accessory (Star Clip / Sakura / Crescent / Visor Gem)
            personaHairpin(spec: spec)

            // 8) Expressive Anime Face (Eyes + Manga Blush Hatches + Mouth)
            animeFace(spec: spec)
                .offset(y: 8.5)
        }
        .shadow(color: spec.glow.opacity(radiant ? 0.36 : 0.14), radius: radiant ? 9 : 4, y: 2)
    }

    @ViewBuilder
    private func personaEars(spec: ChibiSpec) -> some View {
        let ink = spec.ink
        switch spec.persona {
        case .neko:
            HStack(spacing: 18) {
                CatEarShape(flipped: false)
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        CatEarShape(flipped: false)
                            .fill(Color(hex: 0xFF9AC2))
                            .scaleEffect(0.55)
                            .offset(x: 1, y: 2.5)
                    )
                    .overlay(CatEarShape(flipped: false).stroke(ink, lineWidth: 1.5))
                    .frame(width: 19, height: 20)
                CatEarShape(flipped: true)
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        CatEarShape(flipped: true)
                            .fill(Color(hex: 0xFF9AC2))
                            .scaleEffect(0.55)
                            .offset(x: -1, y: 2.5)
                    )
                    .overlay(CatEarShape(flipped: true).stroke(ink, lineWidth: 1.5))
                    .frame(width: 19, height: 20)
            }
            .offset(y: -24)

        case .kitsune:
            HStack(spacing: 14) {
                FoxEarShape(flipped: false)
                    .fill(LinearGradient(colors: [Color(hex: 0xE6495C), Color(hex: 0xFFF7F2)], startPoint: .top, endPoint: .center))
                    .overlay(
                        FoxEarShape(flipped: false)
                            .fill(Color(hex: 0xFFB0B9))
                            .scaleEffect(0.52)
                            .offset(x: 1, y: 3)
                    )
                    .overlay(FoxEarShape(flipped: false).stroke(ink, lineWidth: 1.5))
                    .frame(width: 21, height: 25)
                FoxEarShape(flipped: true)
                    .fill(LinearGradient(colors: [Color(hex: 0xE6495C), Color(hex: 0xFFF7F2)], startPoint: .top, endPoint: .center))
                    .overlay(
                        FoxEarShape(flipped: true)
                            .fill(Color(hex: 0xFFB0B9))
                            .scaleEffect(0.52)
                            .offset(x: -1, y: 3)
                    )
                    .overlay(FoxEarShape(flipped: true).stroke(ink, lineWidth: 1.5))
                    .frame(width: 21, height: 25)
            }
            .offset(y: -26)

        case .usagi:
            // Adorable lop-rabbit ears framing both sides
            HStack(spacing: 42) {
                Capsule(style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF7FA), Color(hex: 0xE3D6F8)], startPoint: .top, endPoint: .bottom))
                    .overlay(Capsule().fill(Color(hex: 0xFFC5DC).opacity(0.65)).padding(4).offset(y: 4))
                    .overlay(Capsule().stroke(ink, lineWidth: 1.5))
                    .frame(width: 15, height: 34)
                    .rotationEffect(.degrees(14), anchor: .top)
                Capsule(style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF7FA), Color(hex: 0xE3D6F8)], startPoint: .top, endPoint: .bottom))
                    .overlay(Capsule().fill(Color(hex: 0xFFC5DC).opacity(0.65)).padding(4).offset(y: 4))
                    .overlay(Capsule().stroke(ink, lineWidth: 1.5))
                    .frame(width: 15, height: 34)
                    .rotationEffect(.degrees(-14), anchor: .top)
            }
            .offset(y: 4)

        case .mecha:
            // Sleek neon cyber wing ear-pieces + crisp glowing halo antenna
            ZStack {
                HStack(spacing: 44) {
                    MechaWingShape(flipped: false)
                        .fill(LinearGradient(colors: [Color(hex: 0x38E1FF), Color(hex: 0x8B5CF6)], startPoint: .top, endPoint: .bottom))
                        .overlay(MechaWingShape(flipped: false).stroke(ink, lineWidth: 1.4))
                        .frame(width: 15, height: 24)
                    MechaWingShape(flipped: true)
                        .fill(LinearGradient(colors: [Color(hex: 0x38E1FF), Color(hex: 0x8B5CF6)], startPoint: .top, endPoint: .bottom))
                        .overlay(MechaWingShape(flipped: true).stroke(ink, lineWidth: 1.4))
                        .frame(width: 15, height: 24)
                }
                .offset(y: -6)

                // Floating minimalist cyber halo arc
                Capsule()
                    .stroke(LinearGradient(colors: [Color(hex: 0x38E1FF), Color(hex: 0xE040FB)], startPoint: .leading, endPoint: .trailing), lineWidth: 2.0)
                    .frame(width: 28, height: 7)
                    .offset(y: -31)
            }

        case .mochi:
            EmptyView()
        }
    }

    @ViewBuilder
    private func personaHairpin(spec: ChibiSpec) -> some View {
        let ink = spec.ink
        switch spec.persona {
        case .neko:
            FourPointStar()
                .fill(LinearGradient(colors: [Color(hex: 0xFFF2A6), Color(hex: 0xFFB84D)], startPoint: .top, endPoint: .bottom))
                .overlay(FourPointStar().stroke(ink, lineWidth: 1.0))
                .frame(width: 12, height: 12)
                .offset(x: 15, y: -13)

        case .kitsune:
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

        case .usagi:
            Image(systemName: "moon.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color(hex: 0xFFE38A))
                .shadow(color: ink.opacity(0.6), radius: 0.8)
                .rotationEffect(.degrees(-20))
                .offset(x: 16, y: -14)

        case .mecha:
            DiamondShape()
                .fill(LinearGradient(colors: [.white, Color(hex: 0x38E1FF)], startPoint: .top, endPoint: .bottom))
                .overlay(DiamondShape().stroke(ink, lineWidth: 1.0))
                .frame(width: 9, height: 11)
                .offset(y: -17)

        case .mochi:
            EmptyView()
        }
    }

    private func chibiCollar(spec: ChibiSpec) -> some View {
        let ink = spec.ink
        let lapelColor: Color = switch spec.persona {
        case .kitsune: Color(hex: 0xE6495C)
        case .mecha: Color(hex: 0x38E1FF).opacity(0.75)
        default: Color.white.opacity(0.92)
        }
        return ZStack {
            // Compact rounded chibi shoulders/capelet
            Capsule(style: .continuous)
                .fill(LinearGradient(colors: [spec.outfitTop, spec.outfitBottom], startPoint: .top, endPoint: .bottom))
                .overlay(
                    // Crisp sailor/shrine V-collar lapel trim
                    CollarVShape()
                        .stroke(lapelColor, style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 7)
                        .offset(y: -1.5)
                )
                .overlay(Capsule().stroke(ink, lineWidth: 1.5))
                .frame(width: 35, height: 16.5)

            // Crisp bow / ribbon tie
            HStack(spacing: -2) {
                RibbonWing(flipped: false).fill(spec.accent).overlay(RibbonWing(flipped: false).stroke(ink, lineWidth: 1.0)).frame(width: 9, height: 7)
                Circle().fill(spec.accent).overlay(Circle().stroke(ink, lineWidth: 1.0)).frame(width: 5, height: 5)
                RibbonWing(flipped: true).fill(spec.accent).overlay(RibbonWing(flipped: true).stroke(ink, lineWidth: 1.0)).frame(width: 9, height: 7)
            }
            .offset(y: -1.5)
        }
    }

    private func animeFace(spec: ChibiSpec) -> some View {
        let ink = spec.ink
        return ZStack {
            // Eyes
            HStack(spacing: 11) {
                animeEye(left: true, spec: spec)
                animeEye(left: false, spec: spec)
            }
            .offset(y: -2)

            // Rosy cel blush + cute manga diagonal blush ticks
            HStack(spacing: 24) {
                blushMark(color: spec.blush)
                blushMark(color: spec.blush)
            }
            .offset(y: 6.5)

            // Mouth
            if isDragging || stressed {
                Circle()
                    .fill(Color(hex: 0xF28496))
                    .overlay(Circle().stroke(ink, lineWidth: 1.1))
                    .frame(width: 4.5, height: 4.5)
                    .offset(y: 8)
            } else if spec.persona == .neko && !sleeping {
                CatMouthShape()
                    .stroke(ink, style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
                    .frame(width: 9, height: 3.5)
                    .offset(y: 8)
            } else {
                GentleSmileArc()
                    .stroke(ink, style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
                    .frame(width: 6.5, height: 2.6)
                    .offset(y: 8)
            }
        }
    }

    @ViewBuilder
    private func animeEye(left: Bool, spec: ChibiSpec) -> some View {
        let ink = spec.ink
        if isDragging {
            DragChevron(pointsRight: left)
                .stroke(ink, style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))
                .frame(width: 6.5, height: 8)
        } else if sleeping {
            // Peaceful anime sleeping curved eyelash
            GentleSmileArc()
                .stroke(ink, style: StrokeStyle(lineWidth: 1.9, lineCap: .round))
                .frame(width: 9.5, height: 4)
        } else {
            // Classic jewel-like anime chibi eye with upper lash + dual catchlights
            ZStack {
                Ellipse()
                    .fill(LinearGradient(colors: [spec.eyeTop, spec.eyeBottom], startPoint: .top, endPoint: .bottom))
                    .frame(width: 9.5, height: 11.5)
                // Dark upper pupil depth
                Ellipse()
                    .fill(ink.opacity(0.65))
                    .frame(width: 5.5, height: 5.5)
                    .offset(y: -0.5)
                // Lower luminous iris crescent
                Capsule()
                    .fill(spec.eyeGlow.opacity(0.85))
                    .frame(width: 5.0, height: 2.2)
                    .offset(y: 3.4)
                // Primary specular catchlight
                if spec.persona == .mecha {
                    DiamondShape().fill(.white).frame(width: 3.6, height: 4.2).offset(x: -1.6, y: -2.4)
                } else {
                    Circle().fill(.white).frame(width: 3.4, height: 3.4).offset(x: -1.8, y: -2.6)
                }
                // Secondary tiny pinpoint sparkle
                Circle().fill(.white.opacity(0.9)).frame(width: 1.6, height: 1.6).offset(x: 2.0, y: 1.8)
                // Crisp dark anime upper eyelash brow
                UpperLashArc()
                    .stroke(ink, style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
                    .frame(width: 11.5, height: 5.5)
                    .offset(y: -4.2)
            }
            .frame(width: 11, height: 12)
        }
    }

    private func blushMark(color: Color) -> some View {
        ZStack {
            Ellipse()
                .fill(color.opacity(stressed ? 0.65 : 0.44))
                .frame(width: 9.5, height: 5.2)
            HStack(spacing: 1.8) {
                Capsule().fill(color.opacity(0.75)).frame(width: 0.9, height: 3.2).rotationEffect(.degrees(18))
                Capsule().fill(color.opacity(0.75)).frame(width: 0.9, height: 3.2).rotationEffect(.degrees(18))
            }
        }
    }

    // MARK: - Classic Mochi Persona (Refined Cel-Outlined Edition)

    private var classicMochiCharacter: some View {
        let ink = radiant ? Color(hex: 0x1A1B38) : Color(hex: 0x3A3530)
        return ZStack {
            if radiant {
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x5CEBFF), Color(hex: 0x946BFF)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 2.0, height: 10).offset(y: -36)
                Circle()
                    .fill(RadialGradient(colors: [.white, Color(hex: 0x5CEBFF)], center: .center, startRadius: 0, endRadius: 4.5))
                    .overlay(Circle().stroke(ink.opacity(0.5), lineWidth: 0.8))
                    .frame(width: 8, height: 8).offset(y: -43)
                ClassicMochiShape()
                    .fill(RadialGradient(
                        colors: [Color(hex: 0xCCF9FF), Color(hex: 0x5CEBFF), Color(hex: 0x946BFF), Color(hex: 0x5C3DD1)],
                        center: UnitPoint(x: 0.36, y: 0.3), startRadius: 1, endRadius: 62
                    ))
                    .overlay(ClassicMochiShape().stroke(ink.opacity(0.75), lineWidth: 1.5))
                    .shadow(color: Color(hex: 0x946BFF).opacity(0.4), radius: 10, y: 2)
                    .frame(width: 62, height: 64)
            } else {
                ZStack {
                    Capsule().fill(Color(hex: 0x7A917E)).frame(width: 1.6, height: 7).offset(y: 3)
                    ForEach([-1.0, 1.0], id: \.self) { side in
                        Ellipse()
                            .fill(LinearGradient(colors: [Color(hex: 0xB8CCB0), Color(hex: 0x7A917E)], startPoint: .top, endPoint: .bottom))
                            .overlay(Ellipse().stroke(ink.opacity(0.65), lineWidth: 0.9))
                            .frame(width: 11, height: 6)
                            .rotationEffect(.degrees(-28 * side))
                            .offset(x: 5.5 * side, y: -1)
                    }
                }
                .offset(y: -36)
                ClassicMochiShape()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF9F0), Color(hex: 0xF2E5D4)], startPoint: .top, endPoint: .bottom))
                    .overlay(ClassicMochiShape().stroke(ink.opacity(0.75), lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
                    .frame(width: 62, height: 64)
            }

            // Crisp gloss highlight
            HairSheenArc()
                .stroke(Color.white.opacity(0.88), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                .frame(width: 24, height: 7)
                .offset(x: -7, y: -19)

            // Face
            let faceInk: Color = radiant ? .white : ink
            ZStack {
                HStack(spacing: 14) {
                    if isDragging {
                        DragChevron(pointsRight: true).stroke(faceInk, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)).frame(width: 5.5, height: 8)
                        DragChevron(pointsRight: false).stroke(faceInk, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)).frame(width: 5.5, height: 8)
                    } else if sleeping {
                        GentleSmileArc().stroke(faceInk, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 9, height: 3.5)
                        GentleSmileArc().stroke(faceInk, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 9, height: 3.5)
                    } else {
                        Capsule().fill(faceInk).frame(width: 6.5, height: 10).overlay(Circle().fill(radiant ? Color(hex: 0x5CEBFF) : .white).frame(width: 2.4, height: 2.4).offset(x: 1.2, y: -2))
                        Capsule().fill(faceInk).frame(width: 6.5, height: 10).overlay(Circle().fill(radiant ? Color(hex: 0x5CEBFF) : .white).frame(width: 2.4, height: 2.4).offset(x: 1.2, y: -2))
                    }
                }
                .offset(y: -1)

                HStack(spacing: 28) {
                    Ellipse().fill((radiant ? Color(hex: 0xFF6BDB) : Color(hex: 0xFFA894)).opacity(0.55)).frame(width: 10, height: 5.5)
                    Ellipse().fill((radiant ? Color(hex: 0xFF6BDB) : Color(hex: 0xFFA894)).opacity(0.55)).frame(width: 10, height: 5.5)
                }
                .offset(y: 7)

                GentleSmileArc().stroke(faceInk.opacity(0.9), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)).frame(width: 6.5, height: 2.5).offset(y: 8)
            }
            .offset(y: 3)
        }
    }

    // MARK: - Static Manga Status Props (ZERO Idle CPU!)

    private var comicZzzBadge: some View {
        HStack(spacing: 0.5) {
            Text("z").font(.system(size: 8.5, weight: .black, design: .rounded)).offset(y: 2)
            Text("Z").font(.system(size: 11, weight: .black, design: .rounded)).offset(y: -1)
            Text("z").font(.system(size: 9, weight: .black, design: .rounded)).offset(y: -3)
        }
        .foregroundStyle(radiant ? Color(hex: 0x7DE8FF) : Color(hex: 0x4A6678))
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(
            Capsule()
                .fill(radiant ? Color(hex: 0x10182E, opacity: 0.92) : Color(hex: 0xFFFBF5, opacity: 0.96))
                .overlay(Capsule().stroke(radiant ? Color(hex: 0x5CEBFF, opacity: 0.7) : Color(hex: 0x4A6678, opacity: 0.55), lineWidth: 1.0))
        )
        .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
    }

    private var clamshellMoonBadge: some View {
        ZStack {
            Circle()
                .fill(radiant ? Color(hex: 0x171433, opacity: 0.94) : Color(hex: 0xFFF9EE, opacity: 0.96))
                .overlay(Circle().stroke(Color(hex: 0xE5A93B).opacity(0.9), lineWidth: 1.1))
                .frame(width: 19, height: 19)
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(Color(hex: 0xE5A93B))
        }
        .shadow(color: Color(hex: 0xE5A93B).opacity(0.32), radius: 3, y: 1)
    }

    private var mangaSweatDrop: some View {
        MangaSweatShape()
            .fill(LinearGradient(colors: [.white, Color(hex: 0x74D1FF)], startPoint: .top, endPoint: .bottom))
            .overlay(MangaSweatShape().stroke(Color(hex: 0x233858), lineWidth: 1.0))
            .frame(width: 7, height: 10.5)
    }
}

/// Compact avatar badge used in SettingsView persona picker cards.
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

// MARK: - Persona Color Palettes

private struct ChibiSpec {
    let persona: PetPersona
    let ink: Color
    let hairTop: Color
    let hairBottom: Color
    let hairShadow: Color
    let hairHighlight: Color
    let eyeTop: Color
    let eyeBottom: Color
    let eyeGlow: Color
    let blush: Color
    let outfitTop: Color
    let outfitBottom: Color
    let accent: Color
    let glow: Color

    static func forPersona(_ p: PetPersona) -> ChibiSpec {
        switch p {
        case .neko:
            return ChibiSpec(
                persona: .neko,
                ink: Color(hex: 0x1F1A38),
                hairTop: Color(hex: 0x3D3A78),
                hairBottom: Color(hex: 0x6257B8),
                hairShadow: Color(hex: 0x26224D),
                hairHighlight: Color(hex: 0x8EF2FF),
                eyeTop: Color(hex: 0x252B6E),
                eyeBottom: Color(hex: 0x38D9FF),
                eyeGlow: Color(hex: 0xA8F7FF),
                blush: Color(hex: 0xFF8FB8),
                outfitTop: Color(hex: 0x232952),
                outfitBottom: Color(hex: 0x3C4787),
                accent: Color(hex: 0x38E1FF),
                glow: Color(hex: 0x5EEAFF)
            )
        case .kitsune:
            return ChibiSpec(
                persona: .kitsune,
                ink: Color(hex: 0x3A2128),
                hairTop: Color(hex: 0xFFFBF7),
                hairBottom: Color(hex: 0xF3DFDF),
                hairShadow: Color(hex: 0xDFC4C7),
                hairHighlight: Color(hex: 0xFFFFFF),
                eyeTop: Color(hex: 0x99253F),
                eyeBottom: Color(hex: 0xF57D6C),
                eyeGlow: Color(hex: 0xFFE3A6),
                blush: Color(hex: 0xFF8B99),
                outfitTop: Color(hex: 0xFFF7F2),
                outfitBottom: Color(hex: 0xF5D9DA),
                accent: Color(hex: 0xE6495C),
                glow: Color(hex: 0xFF8BA0)
            )
        case .usagi:
            return ChibiSpec(
                persona: .usagi,
                ink: Color(hex: 0x2B2245),
                hairTop: Color(hex: 0xE4D8FA),
                hairBottom: Color(hex: 0xAE9BE0),
                hairShadow: Color(hex: 0x8774BD),
                hairHighlight: Color(hex: 0xFFFFFF),
                eyeTop: Color(hex: 0x433B8C),
                eyeBottom: Color(hex: 0x95A4FF),
                eyeGlow: Color(hex: 0xE3E8FF),
                blush: Color(hex: 0xFFA3C4),
                outfitTop: Color(hex: 0x3B477D),
                outfitBottom: Color(hex: 0x5C6CA8),
                accent: Color(hex: 0xFFE082),
                glow: Color(hex: 0xB8A6FF)
            )
        case .mecha:
            return ChibiSpec(
                persona: .mecha,
                ink: Color(hex: 0x18253A),
                hairTop: Color(hex: 0xEAF4FF),
                hairBottom: Color(hex: 0x9BBCE0),
                hairShadow: Color(hex: 0x6A8AB3),
                hairHighlight: Color(hex: 0x99F6FF),
                eyeTop: Color(hex: 0x0E4C75),
                eyeBottom: Color(hex: 0x22E3FF),
                eyeGlow: Color(hex: 0xF0ABFC),
                blush: Color(hex: 0xFF7ED4),
                outfitTop: Color(hex: 0x1C2540),
                outfitBottom: Color(hex: 0x334770),
                accent: Color(hex: 0xE040FB),
                glow: Color(hex: 0x38E1FF)
            )
        case .mochi:
            return ChibiSpec(
                persona: .mochi,
                ink: Color(hex: 0x1F1A38),
                hairTop: .clear, hairBottom: .clear, hairShadow: .clear, hairHighlight: .clear,
                eyeTop: .clear, eyeBottom: .clear, eyeGlow: .clear, blush: .clear,
                outfitTop: .clear, outfitBottom: .clear, accent: .clear, glow: .clear
            )
        }
    }
}

// MARK: - Crisp 2D Vector Manga Shapes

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
        // 3 sculpted anime bang tufts
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.72, y: r.maxY * 0.94),
                       control: CGPoint(x: r.minX + w * 0.84, y: r.maxY * 0.88))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.62, y: r.maxY * 0.62),
                       control: CGPoint(x: r.minX + w * 0.68, y: r.maxY * 0.74))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY * 1.0),
                       control: CGPoint(x: r.minX + w * 0.56, y: r.maxY * 0.92))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.38, y: r.maxY * 0.62),
                       control: CGPoint(x: r.minX + w * 0.44, y: r.maxY * 0.92))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.26, y: r.maxY * 0.94),
                       control: CGPoint(x: r.minX + w * 0.32, y: r.maxY * 0.74))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.04, y: r.maxY * 0.78),
                       control: CGPoint(x: r.minX + w * 0.15, y: r.maxY * 0.88))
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

private struct MechaWingShape: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let outer = flipped ? r.maxX : r.minX
        let inner = flipped ? r.minX : r.maxX
        p.move(to: CGPoint(x: outer, y: r.minY))
        p.addLine(to: CGPoint(x: inner, y: r.minY + r.height * 0.26))
        p.addLine(to: CGPoint(x: inner, y: r.maxY))
        p.addLine(to: CGPoint(x: outer, y: r.minY + r.height * 0.68))
        p.closeSubpath()
        return p
    }
}

private struct RibbonWing: Shape {
    var flipped: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let outer = flipped ? r.maxX : r.minX
        let inner = flipped ? r.minX : r.maxX
        p.move(to: CGPoint(x: inner, y: r.midY))
        p.addLine(to: CGPoint(x: outer, y: r.minY))
        p.addLine(to: CGPoint(x: outer, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private struct FourPointStar: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let cx = r.midX, cy = r.midY
        let rx = r.width / 2, ry = r.height / 2
        p.move(to: CGPoint(x: cx, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: cy), control: CGPoint(x: cx + rx * 0.22, y: cy - ry * 0.22))
        p.addQuadCurve(to: CGPoint(x: cx, y: r.maxY), control: CGPoint(x: cx + rx * 0.22, y: cy + ry * 0.22))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: cy), control: CGPoint(x: cx - rx * 0.22, y: cy + ry * 0.22))
        p.addQuadCurve(to: CGPoint(x: cx, y: r.minY), control: CGPoint(x: cx - rx * 0.22, y: cy - ry * 0.22))
        p.closeSubpath()
        return p
    }
}

private struct DiamondShape: Shape {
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

private struct ClassicMochiShape: Shape {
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
