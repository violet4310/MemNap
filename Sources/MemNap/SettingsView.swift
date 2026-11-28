import AppKit
import MemNapCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: AppController

    @State private var searchQuery = ""
    @State private var appFilter: AppFilter = .all

    private enum AppFilter: String, CaseIterable {
        case all = "全部"
        case custom = "已自定义"
        case running = "运行中"
    }

    private var palette: ThemePalette { controller.config.theme.palette }
    private var totalRAMGB: Double { max(4.0, controller.system.totalRAMGB) }

    var body: some View {
        VStack(spacing: 0) {
            // Top Segmented Tab Bar
            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases, id: \.self) { tab in
                    let selected = controller.selectedSettingsTab == tab
                    TactileFXButton(palette: palette) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            controller.selectedSettingsTab = tab
                        }
                        if tab == .apps {
                            controller.refreshInstalledApps()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab == .general ? "slider.horizontal.3" : "square.grid.2x2")
                                .font(.system(size: 11, weight: .semibold))
                            Text(tab.title)
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(selected ? .white : palette.textSecondary)
                        .background(
                            Group {
                                if selected {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.accentGradient)
                                } else {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.cardFill)
                                }
                            }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(palette.cardBorderGradient, lineWidth: 0.75)
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            if controller.selectedSettingsTab == .general {
                generalTabBody
            } else {
                allAppsTabBody
            }
        }
        .frame(width: 540, height: 640)
        .background { ThemedCanvasBackground(palette: palette) }
        .overlay { ThemeRippleOverlay(theme: controller.config.theme) }
        .fontDesign(palette.fontDesign)
        .preferredColorScheme(palette.colorScheme)
        .animation(.easeInOut(duration: 0.25), value: controller.config.theme)
        .onAppear {
            controller.refreshAccessibilityStatus()
            if controller.installedApps.isEmpty {
                controller.refreshInstalledApps()
            }
        }
    }

    // MARK: - Tab 1: General & Guards

    private var generalTabBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                accessibilitySection
                themeSection
                adaptiveRatioSection
                cadenceSection
                guardSection
                if controller.system.battery.present || controller.clamshellStatus.active {
                    clamshellGuardSection
                }
                generalSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Tab 2: Global Default Policy + All Installed Mac Apps

    private var allAppsTabBody: some View {
        let items = mergedAppRows()

        return VStack(alignment: .leading, spacing: 11) {
            // 1) Global Default Policy Card
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(
                    "全局默认策略（管所有未单独配置的应用）",
                    subtitle: "无需逐个设置，设置后电脑上所有未加入自定义名单的软件都会按此规则执行"
                )

                HStack(spacing: 6) {
                    ForEach([PolicyTier.observe, .freeze, .autoQuit], id: \.self) { tier in
                        let selected = controller.config.defaultPolicy == tier
                        TactileFXButton(palette: palette) {
                            controller.setDefaultPolicy(tier)
                        } label: {
                            VStack(spacing: 2) {
                                Text(tier.displayName)
                                    .font(.system(size: 11.5, weight: .bold))
                                Text(defaultTierHint(tier))
                                    .font(.system(size: 9))
                                    .opacity(0.88)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .foregroundStyle(selected ? .white : palette.textPrimary)
                            .background(
                                Group {
                                    if selected {
                                        RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.accentGradient)
                                    } else {
                                        RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.cardElevatedFill)
                                    }
                                }
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(palette.cardBorderGradient, lineWidth: 0.75)
                            )
                        }
                    }
                }

                Text(defaultPolicyExplanation(controller.config.defaultPolicy))
                    .font(.system(size: 10))
                    .foregroundStyle(palette.accentPrimary)
            }
            .glassCard(palette, cornerRadius: 14, padding: 12)

            // 2) All Installed & Running Apps Filter + Search Card
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textTertiary)
                        TextField("搜索本机全部应用（含未启动应用）…", text: $searchQuery)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textPrimary)
                        if !searchQuery.isEmpty {
                            Button {
                                searchQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textTertiary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(palette.cardElevatedFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.cardBorderGradient, lineWidth: 0.7))

                    pillButton("AI 预设") {
                        controller.applyAIPowerUserPreset()
                    }
                    pillButton("刷新") {
                        controller.refreshInstalledApps()
                    }
                }

                HStack(spacing: 6) {
                    ForEach(AppFilter.allCases, id: \.self) { f in
                        let sel = appFilter == f
                        Button {
                            appFilter = f
                        } label: {
                            Text(filterTitle(f))
                                .font(.system(size: 10, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .foregroundStyle(sel ? .white : palette.textSecondary)
                                .background(
                                    Group {
                                        if sel {
                                            Capsule().fill(palette.accentGradient)
                                        } else {
                                            Capsule().fill(palette.cardElevatedFill)
                                        }
                                    }
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    if !controller.config.appPolicies.isEmpty {
                        Button("清空自定义") {
                            controller.clearCustomPolicies()
                        }
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.alertFg)
                        .buttonStyle(.plain)
                    }
                }

                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(items) { row in
                            installedAppRow(row)
                        }
                    }
                    .padding(.trailing, 2)
                }
                .frame(maxHeight: .infinity)
            }
            .glassCard(palette, cornerRadius: 14, padding: 12)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private struct MergedAppRow: Identifiable {
        var id: String { bundleId.lowercased() }
        let bundleId: String
        let name: String
        let bundlePath: String
        let isRunning: Bool
        let runningPid: Int32
    }

    private func mergedAppRows() -> [MergedAppRow] {
        var map: [String: MergedAppRow] = [:]

        for inst in controller.installedApps {
            let key = inst.bundleId.lowercased()
            map[key] = MergedAppRow(
                bundleId: inst.bundleId,
                name: inst.name,
                bundlePath: inst.bundlePath,
                isRunning: false,
                runningPid: 0
            )
        }

        for run in controller.apps where !run.isProtectedSystemApp {
            let key = run.bundleId.lowercased()
            map[key] = MergedAppRow(
                bundleId: run.bundleId,
                name: run.name,
                bundlePath: run.bundlePath.isEmpty ? (map[key]?.bundlePath ?? "") : run.bundlePath,
                isRunning: true,
                runningPid: run.rootPid
            )
        }

        // Also include saved custom policies whose apps might live in non-standard folders
        for (key, _) in controller.config.appPolicies where map[key] == nil {
            let nice = key.split(separator: ".").last.map(String.init) ?? key
            map[key] = MergedAppRow(bundleId: key, name: nice, bundlePath: "", isRunning: false, runningPid: 0)
        }

        let needle = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = map.values.filter { row in
            switch appFilter {
            case .all: break
            case .custom:
                if !controller.config.hasCustomPolicy(for: row.bundleId) { return false }
            case .running:
                if !row.isRunning { return false }
            }
            if !needle.isEmpty {
                return row.name.lowercased().contains(needle) || row.bundleId.lowercased().contains(needle)
            }
            return true
        }

        return filtered.sorted { a, b in
            if a.isRunning != b.isRunning { return a.isRunning }
            let ac = controller.config.hasCustomPolicy(for: a.bundleId)
            let bc = controller.config.hasCustomPolicy(for: b.bundleId)
            if ac != bc { return ac }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    private func installedAppRow(_ row: MergedAppRow) -> some View {
        let effectiveTier = controller.config.policy(for: row.bundleId)
        let isCustom = controller.config.hasCustomPolicy(for: row.bundleId)
        let snap = AppSnapshot(
            bundleId: row.bundleId,
            name: row.name,
            rootPid: row.runningPid,
            rootStartTimeSec: 0,
            bundlePath: row.bundlePath,
            members: []
        )
        let icon = AppIconCache.shared.icon(for: snap)

        return HStack(spacing: 8) {
            Image(nsImage: icon)
                .resizable()
                .interpolation(.high)
                .frame(width: 22, height: 22)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 5) {
                    Text(row.name)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    if row.isRunning {
                        Circle().fill(palette.accentPrimary).frame(width: 5.5, height: 5.5)
                    }
                    Text(isCustom ? "自定义" : "跟随默认")
                        .font(.system(size: 8.5, weight: .semibold))
                        .padding(.horizontal, 4.5).padding(.vertical, 1)
                        .background(
                            (isCustom ? palette.accentPrimary : palette.textTertiary).opacity(0.15),
                            in: Capsule()
                        )
                        .foregroundStyle(isCustom ? palette.accentPrimary : palette.textTertiary)
                }
                Text(row.bundleId)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Picker("", selection: Binding(
                get: { effectiveTier },
                set: { controller.setPolicy($0, for: row.bundleId) }
            )) {
                ForEach(PolicyTier.allCases, id: \.self) { t in
                    Text(t.displayName).tag(t)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.mini)
            .frame(width: 74)
        }
        .hoverGlowRow(palette, isHighlighted: isCustom)
    }

    private func filterTitle(_ f: AppFilter) -> String {
        switch f {
        case .all: return "全部 (\(max(controller.installedApps.count, controller.apps.count)))"
        case .custom: return "已自定义 (\(controller.config.appPolicies.count))"
        case .running: return "运行中 (\(controller.apps.count))"
        }
    }

    private func defaultTierHint(_ tier: PolicyTier) -> String {
        switch tier {
        case .observe: return "仅监控不动手"
        case .freeze: return "闲置自动冻结"
        case .autoQuit: return "非白名单自动退"
        case .keepAlive: return "永不处理"
        }
    }

    private func defaultPolicyExplanation(_ tier: PolicyTier) -> String {
        switch tier {
        case .observe:
            return "当前为最保守模式：只有你单独设为「冻结/自动退」的应用才会被自动管理。"
        case .freeze:
            return "除设为「永活 / 观望」与系统核心软件外，所有其他后台安静应用都会自动冻结（切回瞬醒）。"
        case .autoQuit:
            return "白名单模式：你设为「永活 / 冻结 / 观望」的软件会留着，其余任意非白名单软件闲置后自动温和退出。"
        case .keepAlive:
            return "全部保持常驻，不自动冻结或退出。"
        }
    }

    // MARK: - General Tab Sections

    private var accessibilitySection: some View {
        let trusted = controller.accessibilityTrusted
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill((trusted ? palette.accentPrimary : palette.caution).opacity(0.16))
                        .frame(width: 28, height: 28)
                    Image(systemName: trusted ? "checkmark.shield.fill" : "hand.tap.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(trusted ? palette.accentPrimary : palette.caution)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("精准点击唤醒（辅助功能权限）")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text(trusted ? "已开启" : "推荐开启")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background((trusted ? palette.accentPrimary : palette.caution).opacity(0.18), in: Capsule())
                            .foregroundStyle(trusted ? palette.accentPrimary : palette.caution)
                    }
                    Text(trusted
                         ? "桌面窗口、Dock 拓展坞、顶部菜单栏托盘（微信/飞书/QQ）与聚焦搜索启动台均支持 100% 精准单点唤醒、零误触。"
                         : "未开启时：桌面窗口与 Cmd+Tab 精准唤醒，Dock 走基础兜底。点击「去开启」后在「辅助功能 / 设备控制和数据访问」中勾选 MemNap；若升级后开关已亮但仍未生效，请先点「-」删除旧条目再「+」重新添加。")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: 4)
                if !trusted {
                    TactileFXButton(palette: palette) {
                        controller.requestAccessibilityPermission()
                    } label: {
                        Text("去开启")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .foregroundStyle(.white)
                            .background(palette.accentGradient, in: Capsule())
                            .fixedSize()
                    }
                }
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
        .onAppear { controller.refreshAccessibilityStatus() }
    }

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(
                "9 套风格迥异的主题世界（前端 + 桌宠联动）",
                subtitle: "赛博 / 水墨 / 像素 / 漫格 / 手账 / 终端 / 齐天大圣 / 柚子温泉 / 塔罗星穹 — 全部 0% 待机 CPU"
            )

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)], spacing: 7) {
                ForEach(AppTheme.allCases, id: \.self) { t in
                    themeWorldCard(t)
                }
            }

            Divider().opacity(0.28)

            Toggle(isOn: Binding(
                get: { controller.config.showDesktopPet },
                set: { controller.setShowDesktopPet($0) }
            )) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("显示悬浮桌面小宠物（0.00% 待机 CPU）")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                    Text("切换上方主题会自动联动切换配套桌宠；也可以在下方自由混搭任意形象")
                        .font(.system(size: 9.5))
                        .foregroundStyle(palette.textSecondary)
                }
            }
            .tint(palette.accentPrimary)

            if controller.config.showDesktopPet {
                VStack(alignment: .leading, spacing: 6) {
                    Text("自由混搭桌宠形象（不改变当前前端主题）")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                        ForEach(PetPersona.allCases, id: \.self) { persona in
                            personaMixChip(persona)
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private func themeWorldCard(_ target: AppTheme) -> some View {
        let selected = controller.config.theme == target
        let targetPal = target.palette
        let r = targetPal.effectiveRadius(11)
        return TactileFXButton(palette: palette) {
            controller.setTheme(target, syncPairedPersona: true)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: targetPal.effectiveRadius(8), style: .continuous)
                            .fill(LinearGradient(colors: [targetPal.canvasTop, targetPal.canvasBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .overlay(
                                RoundedRectangle(cornerRadius: targetPal.effectiveRadius(8), style: .continuous)
                                    .strokeBorder(targetPal.cardBorderGradient, lineWidth: max(0.9, targetPal.cardBorderWidth * 0.8))
                            )
                            .frame(width: 42, height: 42)
                        PetPersonaMiniAvatar(persona: target.defaultPersona, theme: target)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 3) {
                            Image(systemName: target.iconName)
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(targetPal.accentPrimary)
                            Text(target.displayName)
                                .font(.system(size: 11, weight: .bold, design: targetPal.fontDesign))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                        }
                        Text(target.defaultPersona.displayName)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                        HStack(spacing: 3) {
                            ForEach(0..<targetPal.previewSwatches.count, id: \.self) { idx in
                                Circle()
                                    .fill(targetPal.previewSwatches[idx])
                                    .frame(width: 7.5, height: 7.5)
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.45))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 10.5))
                                .foregroundStyle(selected ? palette.accentPrimary : palette.textTertiary.opacity(0.75))
                        }
                    }
                }
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(selected ? palette.cardElevatedFill : palette.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .strokeBorder(
                        selected ? AnyShapeStyle(palette.accentGradient) : AnyShapeStyle(palette.cardBorderGradient),
                        lineWidth: selected ? 1.6 : max(0.8, palette.cardBorderWidth * 0.75)
                    )
            )
        }
    }

    private func personaMixChip(_ persona: PetPersona) -> some View {
        let selected = controller.config.petPersona == persona
        let r = palette.effectiveRadius(8)
        return TactileFXButton(palette: palette) {
            controller.setPetPersona(persona, syncTheme: false)
        } label: {
            HStack(spacing: 4) {
                Circle()
                    .fill(persona.pairedTheme.palette.accentPrimary)
                    .frame(width: 6, height: 6)
                Text(persona.displayName)
                    .font(.system(size: 9.5, weight: selected ? .bold : .medium))
                    .foregroundStyle(selected ? palette.textPrimary : palette.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(selected ? palette.cardElevatedFill : palette.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .strokeBorder(
                        selected ? AnyShapeStyle(palette.accentGradient) : AnyShapeStyle(palette.cardBorderGradient),
                        lineWidth: selected ? 1.2 : 0.7
                    )
            )
        }
    }

    private var adaptiveRatioSection: some View {
        let effSwapGB = controller.config.effectiveSwapThresholdGB(totalRAMGB: totalRAMGB)
        let effBloatGB = controller.config.effectiveMemoryBloatMB(totalRAMGB: totalRAMGB) / 1024.0

        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(
                "全型号 Mac 比例自适应",
                subtitle: "按物理内存比例自动换算，8G / 16G / 32G / 64G / 128G Mac 通用"
            )

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("当前设备：\(Int(totalRAMGB.rounded())) GB 统一内存")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(String(format: "实时换算：Swap 加速线 %.1f GB · 单应用膨胀线 %.1f GB", effSwapGB, effBloatGB))
                        .font(.system(size: 10, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.accentPrimary)
                }
                Spacer()
            }
            .padding(8)
            .background(palette.accentPrimary.opacity(palette.theme == .radiant ? 0.12 : 0.08), in: RoundedRectangle(cornerRadius: 8))

            Toggle(isOn: Binding(
                get: { controller.config.pressureAccelerate },
                set: {
                    controller.config.pressureAccelerate = $0
                    controller.saveConfig()
                }
            )) {
                Text("高内存压力或 Swap 超比例时加速冻结（等待减半，最低 1 分钟）")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }
            .tint(palette.accentPrimary)

            VStack(alignment: .leading, spacing: 4) {
                let swapCapped = controller.config.isSwapThresholdCapped(totalRAMGB: totalRAMGB)
                HStack {
                    Text("Swap 加速阈值比例")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textPrimary)
                    Spacer()
                    Text(String(
                        format: "内存的 %d%%（本机 %.1f GB%@）",
                        Int((controller.config.pressureSwapRatio * 100).rounded()),
                        effSwapGB,
                        swapCapped ? " · 已封顶" : ""
                    ))
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.accentPrimary)
                }
                Slider(
                    value: Binding(
                        get: { controller.config.pressureSwapRatio },
                        set: {
                            controller.config.pressureSwapRatio = ($0 * 20).rounded() / 20
                            controller.saveConfig()
                        }
                    ),
                    in: 0.10...1.20,
                    step: 0.05
                )
                .tint(palette.accentPrimary)
            }

            VStack(alignment: .leading, spacing: 4) {
                let bloatCapped = controller.config.isMemoryBloatCapped(totalRAMGB: totalRAMGB)
                HStack {
                    Text("单应用膨胀提醒比例")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textPrimary)
                    Spacer()
                    Text(String(
                        format: "内存的 %d%%（本机 %.1f GB%@）",
                        Int((controller.config.memoryBloatRamRatio * 100).rounded()),
                        effBloatGB,
                        bloatCapped ? " · 已封顶" : ""
                    ))
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.accentPrimary)
                }
                Slider(
                    value: Binding(
                        get: { controller.config.memoryBloatRamRatio },
                        set: {
                            controller.config.memoryBloatRamRatio = ($0 * 20).rounded() / 20
                            controller.saveConfig()
                        }
                    ),
                    in: 0.10...0.70,
                    step: 0.05
                )
                .tint(palette.accentPrimary)
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private var cadenceSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("冻结与自动退出节奏", subtitle: "只对后台且完全安静的应用生效")

            Stepper(
                value: Binding(
                    get: { Int(controller.config.freezeAfterSeconds / 60) },
                    set: {
                        controller.config.freezeAfterSeconds = Double(max(1, $0) * 60)
                        controller.saveConfig()
                    }
                ),
                in: 1...60
            ) {
                Text("「冻结」档位后台闲置 \(Int(controller.config.freezeAfterSeconds / 60)) 分钟后冻结")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }

            Stepper(
                value: Binding(
                    get: { Int(controller.config.autoQuitAfterSeconds / 60) },
                    set: {
                        controller.config.autoQuitAfterSeconds = Double(max(5, $0) * 60)
                        controller.saveConfig()
                    }
                ),
                in: 5...180,
                step: 5
            ) {
                Text("「自动退」档位后台闲置 \(Int(controller.config.autoQuitAfterSeconds / 60)) 分钟后温和退出")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private var guardSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("AI 防误冻与异常哨兵", subtitle: "保护流式输出、音频播放与本地构建不被中断")

            Stepper(
                value: Binding(
                    get: { controller.config.busyCpuPercent },
                    set: {
                        controller.config.busyCpuPercent = $0
                        controller.saveConfig()
                    }
                ),
                in: 1.0...25.0,
                step: 0.5
            ) {
                Text(String(format: "进程树 CPU < %.1f%% 才视作安静", controller.config.busyCpuPercent))
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }

            Stepper(
                value: Binding(
                    get: { controller.config.quietSamplesRequired },
                    set: {
                        controller.config.quietSamplesRequired = $0
                        controller.saveConfig()
                    }
                ),
                in: 1...6
            ) {
                Text("连续安静采样 \(controller.config.quietSamplesRequired) 次后才执行")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }

            Toggle(isOn: Binding(
                get: { controller.config.allowOptionalAutoRestartOnBloat },
                set: {
                    controller.config.allowOptionalAutoRestartOnBloat = $0
                    controller.saveConfig()
                }
            )) {
                Text("允许「冻结」档位膨胀超限时自动温和重启（默认关闭，仅弹窗提醒）")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }
            .tint(palette.accentPrimary)
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private var clamshellGuardSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("合盖运行安全护栏", subtitle: "防止合盖放包过热耗电")

            Stepper(
                value: Binding(
                    get: { controller.config.clamshellMinBatteryPercent },
                    set: {
                        controller.config.clamshellMinBatteryPercent = $0
                        controller.saveConfig()
                    }
                ),
                in: 10...50,
                step: 5
            ) {
                Text("电池低于 \(controller.config.clamshellMinBatteryPercent)% 时自动恢复休眠")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }

            Toggle(isOn: Binding(
                get: { controller.config.clamshellRequireACPower },
                set: {
                    controller.config.clamshellRequireACPower = $0
                    controller.saveConfig()
                }
            )) {
                Text("拔掉电源适配器后立即恢复正常休眠")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }
            .tint(palette.accentPrimary)
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("通用与文档", subtitle: "配置文件与使用说明书")

            Toggle(isOn: Binding(
                get: { controller.launchAtLogin },
                set: { controller.setLaunchAtLogin($0) }
            )) {
                Text("开机自动启动 (MemNap.app)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textPrimary)
            }
            .tint(palette.accentPrimary)

            HStack(spacing: 8) {
                pillButton("套用 AI 推荐预设") {
                    controller.applyAIPowerUserPreset()
                }
                pillButton("打开使用说明书") {
                    controller.openUserGuide()
                }
                pillButton("打开配置文件") {
                    controller.openConfigInFinder()
                }
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private func pillButton(_ title: String, action: @escaping () -> Void) -> some View {
        TactileFXButton(palette: palette, action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .foregroundStyle(palette.textPrimary)
                .background(palette.cardElevatedFill, in: Capsule())
                .overlay(Capsule().strokeBorder(palette.cardBorderGradient, lineWidth: 0.75))
        }
    }

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 1.5) {
            Text(title)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(palette.textPrimary)
            Text(subtitle)
                .font(.system(size: 10))
                .foregroundStyle(palette.textSecondary)
        }
    }
}
