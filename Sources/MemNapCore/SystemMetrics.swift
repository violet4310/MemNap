import Darwin
import Foundation
import IOKit.ps

public final class SystemMetricsCollector: @unchecked Sendable {
    public init() {}

    public func collect() -> SystemSnapshot {
        let totalRAM = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0
        let (usedRAM, compressedRAM) = readVMStats()
        let (swapUsed, swapTotal) = readSwapUsage()
        let pressure = readMemoryPressure()
        let sleepDisabled = readSleepDisabled()
        let battery = readBattery()

        return SystemSnapshot(
            totalRAMGB: totalRAM,
            usedRAMGB: usedRAM,
            compressedRAMGB: compressedRAM,
            swapUsedGB: swapUsed,
            swapTotalGB: swapTotal,
            pressure: pressure,
            sleepDisabled: sleepDisabled,
            battery: battery
        )
    }

    public func readSleepDisabled() -> Bool {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        proc.arguments = ["-g"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            proc.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let text = String(data: data, encoding: .utf8) else { return false }
            for line in text.split(separator: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("SleepDisabled") {
                    return trimmed.split(whereSeparator: \.isWhitespace).last == "1"
                }
            }
        } catch {}
        return false
    }

    private func readVMStats() -> (usedGB: Double, compressedGB: Double) {
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let host = mach_host_self()
        let kr = withUnsafeMutablePointer(to: &vm) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return (0, 0) }
        var pageSize: vm_size_t = 16384
        host_page_size(host, &pageSize)
        let ps = Double(pageSize)
        // Activity Monitor approximation: internal (app) + wired + compressed
        let appPages = Double(vm.internal_page_count) - Double(vm.purgeable_count)
        let usedBytes = (max(0, appPages) + Double(vm.wire_count) + Double(vm.compressor_page_count)) * ps
        let compressedBytes = Double(vm.compressor_page_count) * ps
        return (usedBytes / 1_073_741_824.0, compressedBytes / 1_073_741_824.0)
    }

    private func readSwapUsage() -> (usedGB: Double, totalGB: Double) {
        var swap = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        let rc = sysctlbyname("vm.swapusage", &swap, &size, nil, 0)
        guard rc == 0 else { return (0, 0) }
        return (
            Double(swap.xsu_used) / 1_073_741_824.0,
            Double(swap.xsu_total) / 1_073_741_824.0
        )
    }

    private func readMemoryPressure() -> MemoryPressureLevel {
        var level: Int32 = 1
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 {
            switch level {
            case 4: return .critical
            case 2: return .warning
            default: return .normal
            }
        }
        return .normal
    }

    public func readBattery() -> BatterySnapshot {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return BatterySnapshot(present: false, percent: 100, onACPower: true)
        }
        for item in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, item)?.takeUnretainedValue() as? [String: Any],
                  (desc[kIOPSTypeKey as String] as? String) == (kIOPSInternalBatteryType as String) else {
                continue
            }
            let current = desc[kIOPSCurrentCapacityKey as String] as? Int ?? 100
            let maxCap = max(1, desc[kIOPSMaxCapacityKey as String] as? Int ?? 100)
            let pct = min(100, max(0, Int((Double(current) / Double(maxCap) * 100.0).rounded())))
            let state = desc[kIOPSPowerSourceStateKey as String] as? String ?? kIOPSACPowerValue as String
            let onAC = state == (kIOPSACPowerValue as String)
            return BatterySnapshot(present: true, percent: pct, onACPower: onAC)
        }
        return BatterySnapshot(present: false, percent: 100, onACPower: true)
    }
}
