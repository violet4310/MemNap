import AppKit
import MemNapCore
import SwiftUI

struct MenuBarLabelView: View {
    @ObservedObject var controller: AppController

    private var iconName: String {
        if controller.clamshellStatus.residualSleepDisabledDetected {
            return "exclamationmark.triangle.fill"
        }
        if controller.clamshellStatus.active {
            return "moon.zzz.fill"
        }
        if !controller.config.enabled {
            return "pause.circle"
        }
        if !controller.alerts.isEmpty {
            return "exclamationmark.circle.fill"
        }
        return "sparkles"
    }

    private var labelText: String {
        if !controller.config.enabled {
            return "暂停"
        }
        let swap = controller.system.swapUsedGB
        if swap >= 0.05 {
            return String(format: "%.1fG", swap)
        }
        let pct = controller.system.totalRAMGB > 0
            ? Int((controller.system.usedRAMGB / controller.system.totalRAMGB * 100.0).rounded())
            : 0
        return "\(pct)%"
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .symbolRenderingMode(.hierarchical)
            Text(labelText)
                .monospacedDigit()
        }
    }
}

struct MenuBarView: View {
    @ObservedObject var controller: AppController
    @Environment(\.openWindow) private var openWindow
    @State private var showAllApps = false

    private var palette: ThemePalette { controller.config.theme.palette }

    private var visibleApps: [AppSnapshot] {
        showAllApps ? controller.apps : Array(controller.apps.prefix(9))
    }

    private var ramUsedFraction: Double {
        guard controller.system.totalRAMGB > 0 else { return 0 }
        return min(1.0, max(0.0, controller.system.usedRAMGB / controller.system.totalRAMGB))
    }

    private var swapThresholdGB: Double {
        controller.config.effectiveSwapThresholdGB(totalRAMGB: controller.system.totalRAMGB)
    }

    private var swapProgressFraction: Double {
        guard swapThresholdGB > 0 else { return 0 }
        return min(1.0, max(0.0, controller.system.swapUsedGB / swapThresholdGB))
    }

    var body: some View {
        ZStack {
            ThemedCanvasBackground(palette: palette)

            VStack(alignment: .leading, spacing: 10) {
                topBar

                if controller.clamshellStatus.residualSleepDisabledDetected {
                    residualSleepBanner
                }

                telemetryHeroCard

                if let msg = controller.lastStatusMessage {
                    statusToast(msg)
                }

                if !controller.alerts.isEmpty {
                    alertsSection
                }

                clamshellCard

                if !controller.frozenRecords.isEmpty {
                    frozenSection
                }

                runningAppsCard

                footerBar
            }
            .padding(13)
        }
        .frame(width: 410)
        .preferredColorScheme(palette.colorScheme)
        .animation(.easeInOut(duration: 0.22), value: controller.config.theme)
    }

    // MARK: - Top Brand & Theme Switcher Bar

    private var topBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(palette.accentGradient)
                        .frame(width: 24, height: 24)
                        .shadow(color: palette.accentGlow, radius: palette.theme == .radiant ? 6 : 2)
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("MemNap")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.textPrimary)
                    Text("\(Int(controller.system.totalRAMGB.rounded())) GB 自适应护航")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(palette.textTertiary)
                }
            }

            Spacer()

            // One-click Dual-Theme Switcher (Radiant Tech vs Serene Zen)
            themeSwitcher

            // Pause / Resume pill
            Button {
                controller.toggleEnabled()
            } label: {
                Image(systemName: controller.config.enabled ? "pause.fill" : "play.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(controller.config.enabled ? palette.textPrimary : .white)
                    .frame(width: 26, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(controller.config.enabled ? palette.cardElevatedFill : palette.accentPrimary)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(palette.cardBorderGradient, lineWidth: 0.8)
                    )
            }
            .buttonStyle(.plain)
            .help(controller.config.enabled ? "暂停自动管理（将自动唤醒冻结应用）" : "恢复自动管理")
        }
    }

    private var themeSwitcher: some View {
        HStack(spacing: 2) {
            themeButton(.radiant, icon: "sparkles")
            themeButton(.serene, icon: "leaf")
        }
        .padding(2)
        .background(
            Capsule()
                .fill(palette.cardFill)
                .overlay(Capsule().strokeBorder(palette.cardBorderGradient, lineWidth: 0.8))
        )
    }

    private func themeButton(_ target: AppTheme, icon: String) -> some View {
        let selected = controller.config.theme == target
        return Button {
            controller.setTheme(target)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .semibold))
                Text(target.displayName)
                    .font(.system(size: 10, weight: .semibold))
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .foregroundStyle(selected ? .white : palette.textSecondary)
            .background(
                Group {
                    if selected {
                        Capsule()
                            .fill(palette.accentGradient)
                            .shadow(color: palette.accentGlow, radius: palette.theme == .radiant ? 5 : 1)
                    } else {
                        Capsule().fill(Color.clear)
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .help(target.subtitle)
    }

    // MARK: - Residual SleepDisabled Banner

    private var residualSleepBanner: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text("检测到合盖休眠处于禁用状态 (SleepDisabled=1)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Text("合盖放包可能持续发热耗电，建议立即恢复正常休眠。")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.92))
                Button("一键恢复正常休眠") {
                    controller.restoreResidualSleep()
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.22))
                .controlSize(.small)
                .disabled(controller.clamshellBusy)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.88, green: 0.22, blue: 0.30), Color(red: 0.74, green: 0.14, blue: 0.24)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
    }

    // MARK: - Telemetry Hero Card (Ring Gauge + Adaptive Swap Bar)

    private var telemetryHeroCard: some View {
        let pColor = palette.pressureColor(controller.system.pressure)
        let ramPct = Int((ramUsedFraction * 100.0).rounded())
        let swapPctOfRam = controller.system.totalRAMGB > 0
            ? Int((controller.system.swapUsedGB / controller.system.totalRAMGB * 100.0).rounded())
            : 0

        return HStack(spacing: 13) {
            // Circular RAM Arc Ring
            ZStack {
                Circle()
                    .stroke(palette.ringTrack, lineWidth: 7)
                Circle()
                    .trim(from: 0, to: ramUsedFraction)
                    .stroke(
                        palette.ringGradient(for: controller.system.pressure),
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(
                        color: palette.theme == .radiant ? pColor.opacity(0.45) : .clear,
                        radius: 5
                    )
                VStack(spacing: 0) {
                    Text("\(ramPct)%")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.textPrimary)
                    Text("RAM")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(palette.textTertiary)
                }
            }
            .frame(width: 64, height: 64)

            // Right Metrics Stack
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(pColor)
                            .frame(width: 6, height: 6)
                            .shadow(color: palette.theme == .radiant ? pColor : .clear, radius: 4)
                        Text("压力 · \(controller.system.pressure.displayName)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(pColor)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(pColor.opacity(palette.theme == .radiant ? 0.16 : 0.12), in: Capsule())

                    Spacer()

                    if controller.system.battery.present {
                        HStack(spacing: 3) {
                            Image(systemName: controller.system.battery.onACPower ? "bolt.fill" : "battery.75percent")
                                .font(.system(size: 9.5))
                            Text("\(controller.system.battery.percent)%")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .monospacedDigit()
                        }
                        .foregroundStyle(palette.textSecondary)
                    } else {
                        Text("台式电源")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.textTertiary)
                    }
                }

                HStack(spacing: 12) {
                    statBlock(
                        label: "已用内存",
                        value: String(format: "%.1f/%.0fG", controller.system.usedRAMGB, controller.system.totalRAMGB)
                    )
                    statBlock(
                        label: "已压缩",
                        value: String(format: "%.1fG", controller.system.compressedRAMGB)
                    )
                    statBlock(
                        label: "Swap (\(swapPctOfRam)%)",
                        value: String(format: "%.2fG", controller.system.swapUsedGB),
                        highlight: controller.system.swapUsedGB >= swapThresholdGB
                    )
                }

                // Adaptive Swap Progress Bar vs Ratio Threshold
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Swap 加速线 (\(Int((controller.config.pressureSwapRatio * 100).rounded()))% RAM)")
                            .font(.system(size: 9.5))
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                        Text(String(format: "%.1f / %.1f GB", controller.system.swapUsedGB, swapThresholdGB))
                            .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(controller.system.swapUsedGB >= swapThresholdGB ? pColor : palette.textSecondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.barTrack)
                            Capsule()
                                .fill(controller.system.swapUsedGB >= swapThresholdGB
                                      ? LinearGradient(colors: [pColor, pColor.opacity(0.75)], startPoint: .leading, endPoint: .trailing)
                                      : palette.accentGradient)
                                .frame(width: max(4, geo.size.width * swapProgressFraction))
                        }
                    }
                    .frame(height: 4.5)
                }
            }
        }
        .glassCard(palette, cornerRadius: 14, padding: 12)
    }

    private func statBlock(label: String, value: String, highlight: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9.5))
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(highlight ? palette.pressureColor(.warning) : palette.textPrimary)
        }
    }

    // MARK: - Status Toast

    private func statusToast(_ msg: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "sparkle")
                .font(.system(size: 10.5))
                .foregroundStyle(palette.accentPrimary)
            Text(msg)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textSecondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button {
                controller.lastStatusMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.cardElevatedFill)
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.cardBorderGradient, lineWidth: 0.7))
        )
    }

    // MARK: - Sentinel Alerts

    private var alertsSection: some View {
        Group {
            if controller.alerts.count > 2 {
                ScrollView {
                    alertRows
                }
                .frame(maxHeight: 130)
            } else {
                alertRows
            }
        }
    }

    private var alertRows: some View {
        VStack(spacing: 6) {
            ForEach(controller.alerts) { alert in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: alert.kind == .runawayCPU ? "flame.fill" : "exclamationmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.alertFg)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(alert.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text(alert.detail)
                            .font(.system(size: 10))
                            .foregroundStyle(palette.textSecondary)
                        HStack(spacing: 6) {
                            if alert.suggestRestart {
                                Button("温和重启") {
                                    controller.restartApp(bundleId: alert.bundleId)
                                }
                                .controlSize(.mini)
                                .buttonStyle(.borderedProminent)
                                .tint(palette.accentPrimary)
                            }
                            Button("忽略") {
                                controller.dismissAlert(alert.id)
                            }
                            .controlSize(.mini)
                        }
                        .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(9)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(palette.alertBg)
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(palette.alertBorder, lineWidth: 0.9))
                )
            }
        }
    }

    // MARK: - Clamshell & Keep-Awake Card (Laptop + Desktop Adaptive)

    private var clamshellCard: some View {
        let showClosedLid = controller.system.battery.present || controller.clamshellStatus.active
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(controller.openLidKeepAwake ? palette.accentPrimary : palette.textTertiary)
                    Text(showClosedLid ? "开盖防休眠" : "防空闲休眠")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                    Text("免密码")
                        .font(.system(size: 9.5))
                        .foregroundStyle(palette.textTertiary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { controller.openLidKeepAwake },
                    set: { controller.setOpenLidKeepAwake($0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(palette.accentPrimary)
            }

            if showClosedLid {
                Divider().opacity(0.35)

                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(controller.clamshellStatus.active ? palette.clamshellBg : palette.barTrack)
                            .frame(width: 26, height: 26)
                        Image(systemName: controller.clamshellStatus.active ? "moon.zzz.fill" : "laptopcomputer")
                            .font(.system(size: 11.5))
                            .foregroundStyle(controller.clamshellStatus.active ? palette.clamshellFg : palette.textSecondary)
                    }
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(controller.clamshellStatus.active ? "合盖运行护航中" : "安全合盖不休眠")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(controller.clamshellStatus.active ? palette.clamshellFg : palette.textPrimary)
                        Text(controller.clamshellStatus.active
                             ? clamshellSubtitle
                             : "到期 / 低电 ≤\(controller.config.clamshellMinBatteryPercent)% / 退出自动免密恢复")
                            .font(.system(size: 9.5))
                            .foregroundStyle(palette.textSecondary)
                    }
                    Spacer(minLength: 4)
                    if controller.clamshellStatus.active {
                        Button("关闭") {
                            controller.disableClosedLid()
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .foregroundStyle(.white)
                        .background(palette.accentGradient, in: Capsule())
                        .buttonStyle(.plain)
                    } else {
                        HStack(spacing: 4) {
                            ForEach([1, 2, 4], id: \.self) { h in
                                Button("\(h)h") {
                                    controller.enableClosedLid(hours: h)
                                }
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .foregroundStyle(palette.textPrimary)
                                .background(palette.cardElevatedFill, in: Capsule())
                                .overlay(Capsule().strokeBorder(palette.cardBorderGradient, lineWidth: 0.7))
                                .buttonStyle(.plain)
                                .disabled(controller.clamshellBusy)
                            }
                        }
                    }
                }
            }
        }
        .glassCard(palette, cornerRadius: 12, padding: 10)
    }

    private var clamshellSubtitle: String {
        if let exp = controller.clamshellStatus.expiresAt {
            let rem = max(0, Int(exp - Date().timeIntervalSince1970))
            let h = rem / 3600
            let m = (rem % 3600) / 60
            return "剩余 \(h)h\(String(format: "%02d", m))m · 低电 ≤\(controller.clamshellStatus.minBatteryPercent)% 自动恢复"
        }
        return "低电 ≤\(controller.clamshellStatus.minBatteryPercent)% 自动恢复"
    }

    // MARK: - Frozen "Napping" Strip

    private var frozenSection: some View {
        let totalMB = controller.frozenRecords.reduce(0) { $0 + $1.footprintMB }
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "snowflake")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.frozenFg)
                    Text("休眠冻结中 · \(controller.frozenRecords.count) 项 (\(formatMB(totalMB)))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.frozenFg)
                }
                Spacer()
                Button("全部唤醒") {
                    controller.thawAll()
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.frozenFg)
                .buttonStyle(.plain)
            }

            if controller.frozenRecords.count > 3 {
                ScrollView {
                    frozenRows
                }
                .frame(maxHeight: 96)
            } else {
                frozenRows
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(palette.frozenBg)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.frozenBorder, lineWidth: 0.85))
        )
    }

    private var frozenRows: some View {
        VStack(spacing: 6) {
            ForEach(controller.frozenRecords, id: \.bundleId) { rec in
                HStack(spacing: 7) {
                    Circle()
                        .fill(palette.frozenFg)
                        .frame(width: 5, height: 5)
                    Text(rec.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text(formatMB(rec.footprintMB))
                        .font(.system(size: 10, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                    Button("唤醒") {
                        controller.thawNow(bundleId: rec.bundleId)
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .foregroundStyle(palette.frozenFg)
                    .background(palette.cardElevatedFill.opacity(0.65), in: Capsule())
                    .overlay(Capsule().strokeBorder(palette.frozenBorder, lineWidth: 0.8))
                    .fixedSize()
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Running Apps List

    private var runningAppsCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("运行中应用 (\(controller.apps.count))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if controller.config.appPolicies.isEmpty {
                    Button {
                        controller.applyAIPowerUserPreset()
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "wand.and.stars")
                                .font(.system(size: 9.5))
                            Text("套用 AI 推荐配置")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .foregroundStyle(.white)
                        .background(palette.accentGradient, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                if controller.apps.count > 9 {
                    Button(showAllApps ? "收起" : "展开全部") {
                        showAllApps.toggle()
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(palette.accentPrimary)
                    .buttonStyle(.plain)
                }
            }

            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(visibleApps, id: \.rootPid) { app in
                        appRow(app)
                    }
                }
            }
            .frame(maxHeight: 238)
        }
        .glassCard(palette, cornerRadius: 12, padding: 10)
    }

    private func appRow(_ app: AppSnapshot) -> some View {
        let tier = controller.config.policy(for: app.bundleId)
        let ramRatio = controller.system.totalRAMGB > 0
            ? min(1.0, app.totalFootprintMB / (controller.system.totalRAMGB * 1024.0))
            : 0
        let ramPct = Int((ramRatio * 100.0).rounded())
        let icon = AppIconCache.shared.icon(for: app)

        return HStack(spacing: 8) {
            Image(nsImage: icon)
                .resizable()
                .interpolation(.high)
                .frame(width: 22, height: 22)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .opacity(app.isFrozen ? 0.55 : 1.0)

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(spacing: 4) {
                    Text(app.name)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    if app.isFrozen {
                        pillTag("已冻", color: palette.frozenFg)
                    } else if app.isFrontmost {
                        pillTag("前台", color: palette.pressureColor(.normal))
                    } else if app.isPlayingAudio {
                        pillTag("音频", color: palette.accentSecondary)
                    } else if app.isProtectedSystemApp {
                        pillTag("系统", color: palette.textTertiary)
                    } else if app.totalCpuPercent >= controller.config.busyCpuPercent {
                        pillTag("活跃", color: palette.pressureColor(.warning))
                    }
                }

                HStack(spacing: 6) {
                    Text("\(formatMB(app.totalFootprintMB)) (\(ramPct)%) · \(Int(app.totalCpuPercent.rounded()))% CPU")
                        .font(.system(size: 9.5, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }

                // Subtle proportional RAM share micro-bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.barTrack)
                        Capsule()
                            .fill(app.isFrozen ? palette.frozenFg.opacity(0.6) : palette.tierColor(tier).opacity(0.85))
                            .frame(width: max(2, geo.size.width * ramRatio))
                    }
                }
                .frame(height: 2.5)
            }

            Spacer(minLength: 4)

            if app.isProtectedSystemApp {
                Text("系统保护")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.textTertiary)
                    .frame(width: 64, alignment: .trailing)
            } else {
                Picker("", selection: Binding(
                    get: { tier },
                    set: { controller.setPolicy($0, for: app.bundleId) }
                )) {
                    ForEach(PolicyTier.allCases, id: \.self) { t in
                        Text(t.displayName).tag(t)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.mini)
                .frame(width: 68)

                if app.isFrozen {
                    Button {
                        controller.thawNow(bundleId: app.bundleId)
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(palette.frozenFg)
                            .frame(width: 22, height: 20)
                            .background(palette.frozenBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help("立即唤醒")
                } else if !app.isFrontmost {
                    Button {
                        controller.freezeNow(app: app)
                    } label: {
                        Image(systemName: "snowflake")
                            .font(.system(size: 10))
                            .foregroundStyle(palette.textSecondary)
                            .frame(width: 22, height: 20)
                            .background(palette.barTrack, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help("立即冻结（不关应用）")
                } else {
                    Color.clear.frame(width: 22, height: 20)
                }
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(app.isFrozen ? palette.frozenBg.opacity(0.65) : Color.clear)
        )
    }

    private func pillTag(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: .semibold))
            .padding(.horizontal, 4.5)
            .padding(.vertical, 1)
            .background(color.opacity(palette.theme == .radiant ? 0.20 : 0.14), in: Capsule())
            .foregroundStyle(color)
    }

    // MARK: - Footer Bar

    private var footerBar: some View {
        HStack(spacing: 8) {
            footerAction("设置", icon: "slider.horizontal.3") {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "settings")
            }
            footerAction("说明书", icon: "book.closed") {
                controller.openUserGuide()
            }
            footerAction("配置", icon: "doc.text") {
                controller.openConfigInFinder()
            }
            Spacer()
            footerAction("退出", icon: "power") {
                controller.cleanupBeforeExit()
                NSApp.terminate(nil)
            }
            .help("退出时将自动唤醒全部冻结应用并恢复正常休眠")
        }
    }

    private func footerAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4.5)
            .foregroundStyle(palette.textSecondary)
            .background(palette.cardFill, in: Capsule())
            .overlay(Capsule().strokeBorder(palette.cardBorderGradient, lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }

    private func formatMB(_ mb: Double) -> String {
        if mb >= 1024 {
            return String(format: "%.2fG", mb / 1024.0)
        }
        return String(format: "%.0fM", mb)
    }
}
