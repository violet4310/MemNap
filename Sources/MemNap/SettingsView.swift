import MemNapCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: AppController

    private var palette: ThemePalette { controller.config.theme.palette }
    private var totalRAMGB: Double { max(4.0, controller.system.totalRAMGB) }

    var body: some View {
        ZStack {
            ThemedCanvasBackground(palette: palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // 1) Visual Theme Picker
                    themeSection

                    // 2) Adaptive Scaling Live Preview (All Mac Models)
                    adaptiveRatioSection

                    // 3) Freeze & Auto-Quit Cadence
                    cadenceSection

                    // 4) AI Busy Guard & Sentinel
                    guardSection

                    // 5) Clamshell Safety Guard
                    if controller.system.battery.present || controller.clamshellStatus.active {
                        clamshellGuardSection
                    }

                    // 6) General & Actions
                    generalSection
                }
                .padding(16)
            }
        }
        .frame(width: 500, height: 610)
        .preferredColorScheme(palette.colorScheme)
        .animation(.easeInOut(duration: 0.22), value: controller.config.theme)
    }

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("界面风格", subtitle: "支持绚烂科技与淡雅宁静一键切换")

            HStack(spacing: 10) {
                themePreviewCard(
                    theme: .radiant,
                    title: "绚烂 · 极光科技",
                    desc: "深邃暗夜玻璃 + 青紫极光流彩",
                    previewColors: [
                        Color(red: 0.06, green: 0.08, blue: 0.16),
                        Color(red: 0.15, green: 0.83, blue: 0.96),
                        Color(red: 0.64, green: 0.36, blue: 0.99),
                    ]
                )
                themePreviewCard(
                    theme: .serene,
                    title: "淡雅 · 宁静瓷韵",
                    desc: "晨雾浅瓷质感 + 柔和青岚护眼",
                    previewColors: [
                        Color(red: 0.95, green: 0.97, blue: 0.96),
                        Color(red: 0.28, green: 0.56, blue: 0.54),
                        Color(red: 0.44, green: 0.58, blue: 0.72),
                    ]
                )
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private func themePreviewCard(theme: AppTheme, title: String, desc: String, previewColors: [Color]) -> some View {
        let selected = controller.config.theme == theme
        return Button {
            controller.setTheme(theme)
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5) {
                    ForEach(0..<previewColors.count, id: \.self) { idx in
                        Circle()
                            .fill(previewColors[idx])
                            .frame(width: 11, height: 11)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.6))
                    }
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 13))
                        .foregroundStyle(selected ? palette.accentPrimary : palette.textTertiary)
                }
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(desc)
                    .font(.system(size: 10))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? palette.cardElevatedFill : palette.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        selected ? AnyShapeStyle(palette.accentGradient) : AnyShapeStyle(palette.cardBorderGradient),
                        lineWidth: selected ? 1.5 : 0.8
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var adaptiveRatioSection: some View {
        let effSwapGB = controller.config.effectiveSwapThresholdGB(totalRAMGB: totalRAMGB)
        let effBloatGB = controller.config.effectiveMemoryBloatMB(totalRAMGB: totalRAMGB) / 1024.0

        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(
                "全型号 Mac 比例自适应",
                subtitle: "按物理内存比例自动换算，8G / 16G / 32G / 64G Mac 通用"
            )

            // Live machine banner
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
                Button("套用 AI 推荐预设") {
                    controller.applyAIPowerUserPreset()
                }
                .controlSize(.small)
                Button("打开使用说明书") {
                    controller.openUserGuide()
                }
                .controlSize(.small)
                Button("打开配置文件") {
                    controller.openConfigInFinder()
                }
                .controlSize(.small)
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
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
