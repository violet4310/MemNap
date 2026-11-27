import AppKit
import Darwin
import Foundation
import MemNapCore
import SwiftUI

@main
enum MemNapEntry {
    @MainActor
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if CLIHandler.shouldHandle(args: args) {
            let code = CLIHandler.run(args: args)
            Darwin.exit(code)
        }
        MemNapApp.main()
    }
}

final class MemNapAppDelegate: NSObject, NSApplicationDelegate {
    private var sigIntSource: DispatchSourceSignal?
    private var sigTermSource: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installSignalHandlers()
        MainActor.assumeIsolated {
            let controller = AppController.shared
            PetWindowController.shared.syncVisibility(with: controller)
            // CRITICAL: Register global mouse monitor strictly AFTER NSApp finishes launching
            // (registering NSEvent.addGlobalMonitorForEvents before NSApplicationMain breaks mouse delivery on macOS!)
            DispatchQueue.main.async {
                controller.startClickToThawIfReady()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated {
            PetWindowController.shared.hide()
            AppController.shared.cleanupBeforeExit()
        }
    }

    private func installSignalHandlers() {
        signal(SIGINT, SIG_IGN)
        signal(SIGTERM, SIG_IGN)

        let intSrc = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        intSrc.setEventHandler {
            MainActor.assumeIsolated {
                AppController.shared.cleanupBeforeExit()
                NSApp.terminate(nil)
            }
        }
        intSrc.resume()
        self.sigIntSource = intSrc

        let termSrc = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termSrc.setEventHandler {
            MainActor.assumeIsolated {
                AppController.shared.cleanupBeforeExit()
                NSApp.terminate(nil)
            }
        }
        termSrc.resume()
        self.sigTermSource = termSrc
    }
}

struct MemNapApp: App {
    @NSApplicationDelegateAdaptor(MemNapAppDelegate.self) private var appDelegate
    @ObservedObject private var controller = AppController.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(controller: controller)
        } label: {
            MenuBarLabelView(controller: controller)
        }
        .menuBarExtraStyle(.window)

        Window("MemNap 偏好设置", id: "settings") {
            SettingsView(controller: controller)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 500, height: 610)
    }
}

enum CLIHandler {
    private static let subcommands: Set<String> = [
        "--cli", "status", "thaw-all", "freeze", "thaw", "cleanup", "--help", "-h", "help"
    ]

    static func shouldHandle(args: [String]) -> Bool {
        guard let first = args.first else { return false }
        return subcommands.contains(first)
    }

    static func run(args: [String]) -> Int32 {
        var rest = args
        if rest.first == "--cli" {
            rest.removeFirst()
        }
        guard let cmd = rest.first, cmd != "--help", cmd != "-h", cmd != "help" else {
            printUsage()
            return 0
        }

        let store = ConfigStore()
        let metrics = SystemMetricsCollector()
        let inspector = ProcessInspector()
        let freezeController = FreezeController(store: store)

        switch cmd {
        case "status":
            let asJSON = rest.contains("--json")
            let sys = metrics.collect()
            let apps = inspector.inspectRunningApps()
            let frozen = store.loadFrozenState().records
            if asJSON {
                struct CLIStatusJSON: Codable {
                    struct AppRow: Codable {
                        let name: String
                        let bundleId: String
                        let pid: Int32
                        let footprintMB: Double
                        let cpuPercent: Double
                        let isFrozen: Bool
                        let isFrontmost: Bool
                        let policy: String
                    }
                    let system: SystemSnapshot
                    let frozenCount: Int
                    let topApps: [AppRow]
                }
                let cfg = store.loadConfig()
                let rows = apps.prefix(15).map { app in
                    CLIStatusJSON.AppRow(
                        name: app.name,
                        bundleId: app.bundleId,
                        pid: app.rootPid,
                        footprintMB: (app.totalFootprintMB * 10).rounded() / 10,
                        cpuPercent: (app.totalCpuPercent * 10).rounded() / 10,
                        isFrozen: app.isFrozen,
                        isFrontmost: app.isFrontmost,
                        policy: cfg.policy(for: app.bundleId).rawValue
                    )
                }
                let payload = CLIStatusJSON(system: sys, frozenCount: frozen.count, topApps: rows)
                let enc = JSONEncoder()
                enc.outputFormatting = [.prettyPrinted, .sortedKeys]
                if let data = try? enc.encode(payload), let text = String(data: data, encoding: .utf8) {
                    print(text)
                }
            } else {
                let cfg = store.loadConfig()
                let swapThr = cfg.effectiveSwapThresholdGB(totalRAMGB: sys.totalRAMGB)
                let bloatGB = cfg.effectiveMemoryBloatMB(totalRAMGB: sys.totalRAMGB) / 1024.0
                let usedPct = sys.totalRAMGB > 0 ? (sys.usedRAMGB / sys.totalRAMGB * 100.0) : 0
                print(String(format: "MemNap Status | Pressure: %@ | RAM: %.2f / %.0f GB (%.0f%%, Compressed: %.2f GB) | Swap: %.2f / %.2f GB",
                             sys.pressure.displayName, sys.usedRAMGB, sys.totalRAMGB, usedPct, sys.compressedRAMGB, sys.swapUsedGB, sys.swapTotalGB))
                print(String(format: "Adaptive Thresholds (%.0f GB Mac): Swap Accel ≥ %.1f GB (%.0f%%) | App Bloat ≥ %.1f GB (%.0f%%) | Theme: %@",
                             sys.totalRAMGB, swapThr, cfg.pressureSwapRatio * 100, bloatGB, cfg.memoryBloatRamRatio * 100, cfg.theme.displayName))
                let battDesc = sys.battery.present
                    ? "\(sys.battery.percent)% (\(sys.battery.onACPower ? "AC" : "Battery"))"
                    : "Desktop/AC"
                print("SleepDisabled: \(sys.sleepDisabled ? "YES (合盖不休眠已开启)" : "NO (正常休眠)") | Battery: \(battDesc) | Frozen apps: \(frozen.count)")
                print("\nTop Running Apps:")
                for app in apps.prefix(12) {
                    let tier = cfg.policy(for: app.bundleId).displayName
                    let tag = app.isFrozen ? " [FROZEN]" : (app.isFrontmost ? " [ACTIVE]" : "")
                    let pad = max(1, 22 - app.name.count)
                    let paddedName = app.name + String(repeating: " ", count: pad)
                    let ramShare = sys.totalRAMGB > 0 ? (app.totalFootprintMB / (sys.totalRAMGB * 1024.0) * 100.0) : 0
                    print(String(format: "  %@ %7.1f MB (%4.1f%%)  %5.1f%% CPU  (%2d procs)  [%@]%@",
                                 paddedName,
                                 app.totalFootprintMB,
                                 ramShare,
                                 app.totalCpuPercent,
                                 app.members.count,
                                 tier,
                                 tag))
                }
            }
            return 0

        case "thaw-all", "cleanup":
            let thawedPids = freezeController.recoverOrphanedFrozenFromDisk()
            print("已解冻进程数: \(thawedPids)")
            if metrics.readSleepDisabled() {
                print("提示: 系统当前 SleepDisabled=1（合盖不休眠仍开启）。如需恢复，请在 MemNap 菜单栏点击「恢复正常休眠」或执行: sudo pmset -a disablesleep 0")
            }
            return 0

        case "freeze":
            guard rest.count >= 2 else {
                fputs("用法: memnap freeze <应用名或BundleID>\n", stderr)
                return 2
            }
            let query = rest.dropFirst().joined(separator: " ").lowercased()
            let apps = inspector.inspectRunningApps()
            guard let target = apps.first(where: {
                $0.bundleId.lowercased() == query
                    || $0.name.lowercased() == query
                    || $0.bundleId.lowercased().contains(query)
                    || $0.name.lowercased().contains(query)
            }) else {
                fputs("未找到运行中的应用: \(query)\n", stderr)
                return 1
            }
            if target.isProtectedSystemApp {
                fputs("拒绝冻结受保护的系统核心应用: \(target.name)\n", stderr)
                return 1
            }
            if target.isFrontmost {
                fputs("拒绝冻结当前前台应用: \(target.name)\n", stderr)
                return 1
            }
            freezeController.loadRecordsFromDisk()
            if freezeController.freeze(app: target) {
                print("已冻结: \(target.name) (\(target.members.count) 个进程, 约 \(Int(target.totalFootprintMB)) MB)")
                return 0
            } else {
                fputs("冻结失败: \(target.name)\n", stderr)
                return 1
            }

        case "thaw":
            guard rest.count >= 2 else {
                fputs("用法: memnap thaw <应用名或BundleID>\n", stderr)
                return 2
            }
            let query = rest.dropFirst().joined(separator: " ")
            let thawed = freezeController.thawMatchingFromDisk(query: query)
            if thawed.isEmpty {
                print("未在已冻结列表中找到匹配应用: \(query)")
                return 1
            }
            print("已唤醒: \(thawed.joined(separator: ", "))")
            return 0

        default:
            fputs("未知命令: \(cmd)\n", stderr)
            printUsage()
            return 2
        }
    }

    private static func printUsage() {
        print("""
        MemNap - Native macOS three-tier memory manager & safe clamshell controller

        用法:
          memnap --cli status [--json]       查看系统内存、Swap、休眠状态与 Top 应用
          memnap --cli freeze <name|bundle>  手动冻结指定后台应用（整棵进程树）
          memnap --cli thaw <name|bundle>    唤醒指定已冻结应用
          memnap --cli thaw-all              一键解冻全部残留冻结进程（紧急恢复）
          memnap --cli cleanup               同 thaw-all，并检查 SleepDisabled 残留
        """)
    }
}
