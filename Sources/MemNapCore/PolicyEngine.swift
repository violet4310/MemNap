import Foundation

@MainActor
public final class PolicyEngine {
    public enum AppActivityStatus: Sendable, Equatable {
        case audio
        case writing
        case working
        case delayed(remainingMinutes: Int)
        case coolingDown(remainingSeconds: Int)
    }

    public struct PidWriteBaseline: Sendable, Equatable {
        public var startTimeSec: Int64
        public var bytes: UInt64
    }

    public struct AppTrackState: Sendable, Equatable {
        public var lastActiveAt: TimeInterval
        /// Updated whenever the app performs genuine background work (sustained/spike CPU, real disk write, or audio/mic),
        /// so a multi-step background Agent waiting between turns is NEVER frozen prematurely!
        public var lastBusyAt: TimeInterval
        public var quietStreak: Int = 0
        public var recentTotalCpu: [Double] = []
        public var recentMaxMemberCpu: [Double] = []
        /// Per-PID write baselines so an exiting helper never masks concurrent writes from surviving/new processes!
        public var lastWriteByPid: [Int32: PidWriteBaseline] = [:]
        public var hasWriteBaseline: Bool = false
        public var runawayCpuSince: TimeInterval?
        public var lastBloatAlertAt: TimeInterval?
        public var autoQuitAttemptedAt: TimeInterval?
        public var autoQuitBlocked: Bool = false
        public var delayedUntil: TimeInterval = 0
        public var status: AppActivityStatus? = nil

        public init(lastActiveAt: TimeInterval) {
            self.lastActiveAt = lastActiveAt
            self.lastBusyAt = lastActiveAt
        }
    }

    public private(set) var tracked: [String: AppTrackState] = [:]

    public init() {}

    public func activityStatus(for bundleId: String, now: TimeInterval = Date().timeIntervalSince1970) -> AppActivityStatus? {
        guard let st = tracked[bundleId.lowercased()] else { return nil }
        if case .delayed = st.status, now >= st.delayedUntil {
            return nil
        }
        return st.status
    }

    public func isDelayed(bundleId: String, now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        guard let st = tracked[bundleId.lowercased()] else { return false }
        return now < st.delayedUntil
    }

    /// Call after system wakes from sleep so apps get a fresh idle grace period instead of instant re-freezing.
    public func resetIdleTimers(now: TimeInterval) {
        for key in tracked.keys {
            tracked[key]?.lastActiveAt = now
            tracked[key]?.lastBusyAt = now
            tracked[key]?.quietStreak = 0
            tracked[key]?.recentTotalCpu = []
            tracked[key]?.recentMaxMemberCpu = []
            tracked[key]?.runawayCpuSince = nil
            tracked[key]?.autoQuitBlocked = false
            tracked[key]?.status = nil
        }
    }

    public func markActivated(bundleId: String, now: TimeInterval) {
        let key = bundleId.lowercased()
        var st = tracked[key] ?? AppTrackState(lastActiveAt: now)
        st.lastActiveAt = now
        st.lastBusyAt = now
        st.quietStreak = 0
        st.recentTotalCpu = []
        st.recentMaxMemberCpu = []
        st.autoQuitAttemptedAt = nil
        st.autoQuitBlocked = false
        st.status = nil
        tracked[key] = st
    }

    public func delayApp(bundleId: String, by seconds: TimeInterval, now: TimeInterval) {
        let key = bundleId.lowercased()
        var st = tracked[key] ?? AppTrackState(lastActiveAt: now)
        st.delayedUntil = max(st.delayedUntil, now + seconds)
        st.quietStreak = 0
        st.status = .delayed(remainingMinutes: max(1, Int(ceil((st.delayedUntil - now) / 60.0))))
        tracked[key] = st
    }

    public func evaluate(
        apps: [AppSnapshot],
        system: SystemSnapshot,
        config: MemNapConfig,
        now: TimeInterval
    ) -> [PolicyAction] {
        guard config.enabled else {
            for key in tracked.keys {
                tracked[key]?.status = nil
            }
            return []
        }

        let aliveKeys = Set(apps.map { $0.bundleId.lowercased() })
        tracked = tracked.filter { aliveKeys.contains($0.key) }

        let effectiveSwapThresholdGB = config.effectiveSwapThresholdGB(totalRAMGB: system.totalRAMGB)
        let effectiveBloatMB = config.effectiveMemoryBloatMB(totalRAMGB: system.totalRAMGB)

        let underPressure = config.pressureAccelerate && (
            system.pressure != .normal || system.swapUsedGB >= effectiveSwapThresholdGB
        )
        let effectiveFreezeAfter = underPressure
            ? max(60.0, config.freezeAfterSeconds * 0.5)
            : config.freezeAfterSeconds

        var actions: [PolicyAction] = []

        for app in apps {
            if app.isProtectedSystemApp { continue }
            let key = app.bundleId.lowercased()
            let tier = config.policy(for: app.bundleId)
            var st = tracked[key] ?? AppTrackState(lastActiveAt: now)

            // Per-PID real disk WRITE delta (`ri_diskio_byteswritten` only; Swap reads excluded; exiting helpers never mask surviving writes!)
            var diskWriteDelta: UInt64 = 0
            var nextWrites: [Int32: PidWriteBaseline] = [:]
            nextWrites.reserveCapacity(app.members.count)
            for m in app.members {
                nextWrites[m.pid] = PidWriteBaseline(startTimeSec: m.startTimeSec, bytes: m.diskIOBytes)
                if st.hasWriteBaseline {
                    if let prev = st.lastWriteByPid[m.pid], prev.startTimeSec == m.startTimeSec {
                        if m.diskIOBytes > prev.bytes {
                            diskWriteDelta &+= (m.diskIOBytes - prev.bytes)
                        }
                    } else {
                        // Newly spawned helper since last tick -> count its lifetime writes directly
                        diskWriteDelta &+= m.diskIOBytes
                    }
                }
            }
            st.lastWriteByPid = nextWrites
            st.hasWriteBaseline = true

            // Detect failed/blocked autoQuit (e.g. unsaved document dialog held app open > 15s)
            if let attemptedAt = st.autoQuitAttemptedAt, !st.autoQuitBlocked, now - attemptedAt >= 15.0 {
                st.autoQuitBlocked = true
            }

            if app.isFrontmost {
                st.lastActiveAt = now
                st.lastBusyAt = now
                st.quietStreak = 0
                st.recentTotalCpu = []
                st.recentMaxMemberCpu = []
                st.runawayCpuSince = nil
                st.autoQuitAttemptedAt = nil
                st.autoQuitBlocked = false
                st.status = nil
                tracked[key] = st
                continue
            }

            let isSnoozed = now < st.delayedUntil

            // 1) Sentinel: runaway background CPU (works on all non-frontmost apps regardless of tier)
            if !app.isFrozen, let hottest = app.members.max(by: { $0.cpuPercent < $1.cpuPercent }),
               hottest.cpuPercent >= config.runawayCpuPercent {
                if let since = st.runawayCpuSince {
                    if now - since >= config.runawayCpuSeconds {
                        actions.append(.alertRunawayCPU(
                            bundleId: app.bundleId,
                            name: app.name,
                            culpritPid: hottest.pid,
                            culpritName: hottest.name,
                            cpuPercent: hottest.cpuPercent
                        ))
                        st.runawayCpuSince = now
                    }
                } else {
                    st.runawayCpuSince = now
                }
            } else {
                st.runawayCpuSince = nil
            }

            // 2) Sentinel: memory bloat alert (skip while user explicitly snoozed automatic handling!)
            if !isSnoozed, (tier == .freeze || tier == .keepAlive), app.totalFootprintMB >= effectiveBloatMB {
                let canAlert = st.lastBloatAlertAt.map { now - $0 >= config.bloatAlertCooldownSeconds } ?? true
                if canAlert {
                    st.lastBloatAlertAt = now
                    actions.append(.alertMemoryBloat(
                        bundleId: app.bundleId,
                        name: app.name,
                        footprintMB: app.totalFootprintMB,
                        suggestRestart: true
                    ))
                }
            }

            // Already frozen: clear live activity status and skip enforcement
            if app.isFrozen {
                st.quietStreak = 0
                st.recentTotalCpu = []
                st.recentMaxMemberCpu = []
                st.status = nil
                tracked[key] = st
                continue
            }

            // Active audio output OR microphone input (CoreAudio zero-perm) -> busy & refresh grace timer
            if app.isPlayingAudio {
                st.lastBusyAt = now
                st.quietStreak = 0
                st.status = .audio
                tracked[key] = st
                continue
            }

            // Manual snooze (`暂缓 30 分钟`)
            if isSnoozed {
                st.quietStreak = 0
                st.status = .delayed(remainingMinutes: max(1, Int(ceil((st.delayedUntil - now) / 60.0))))
                tracked[key] = st
                continue
            }

            // 3-sample sliding median smooths isolated single-tick Electron heartbeat spikes (e.g. 3% -> 6% -> 3%),
            // while immediate 2.5x CPU spike (>=10% total / >=6.25% member) or real disk writes still block on Tick 1!
            st.recentTotalCpu.append(app.totalCpuPercent)
            if st.recentTotalCpu.count > 3 { st.recentTotalCpu.removeFirst() }
            st.recentMaxMemberCpu.append(app.maxMemberCpuPercent)
            if st.recentMaxMemberCpu.count > 3 { st.recentMaxMemberCpu.removeFirst() }

            let smoothedTotalCpu = Self.median3OrLatest(st.recentTotalCpu)
            let smoothedMemberCpu = Self.median3OrLatest(st.recentMaxMemberCpu)

            let sustainedCpuBusy = smoothedTotalCpu >= config.busyCpuPercent
                || smoothedMemberCpu >= config.busyMemberCpuPercent
            let instantSpikeBusy = app.totalCpuPercent >= config.busyCpuPercent * 2.5
                || app.maxMemberCpuPercent >= config.busyMemberCpuPercent * 2.5
            let writeBusy = diskWriteDelta >= config.busyDiskIOBytesPerTick

            let isQuiet = !sustainedCpuBusy && !instantSpikeBusy && !writeBusy

            if isQuiet {
                st.quietStreak += 1
            } else {
                // Genuine background work refreshes `lastBusyAt` so active multi-step Agents
                // waiting on an LLM reply between turns are NEVER frozen prematurely!
                st.lastBusyAt = now
                st.quietStreak = 0
                st.status = writeBusy ? .writing : .working
                tracked[key] = st
                continue
            }

            // Never pull the trigger on an elevated tick (e.g. [0.5%, 0.5%, 6.0%]): wait 1 extra poll to verify
            // whether the 6% blip drops back down (Electron heartbeat) or sustains into real work (6% -> 6.5%)!
            let currentTickElevated = app.totalCpuPercent >= config.busyCpuPercent
                || app.maxMemberCpuPercent >= config.busyMemberCpuPercent
            let idleSeconds = now - max(st.lastActiveAt, st.lastBusyAt)

            switch tier {
            case .keepAlive, .observe:
                st.status = nil

            case .freeze:
                if !currentTickElevated && idleSeconds >= effectiveFreezeAfter && st.quietStreak >= config.quietSamplesRequired {
                    let reason = underPressure
                        ? "高内存压力加速冻结（后台安静 \(Int(idleSeconds))s）"
                        : "后台闲置安静 \(Int(idleSeconds))s"
                    actions.append(.freeze(bundleId: app.bundleId, name: app.name, reason: reason))
                    st.quietStreak = 0
                    st.status = nil
                } else {
                    let rem = max(0, Int(ceil(effectiveFreezeAfter - idleSeconds)))
                    st.status = rem > 0 ? .coolingDown(remainingSeconds: rem) : nil
                }

            case .autoQuit:
                if !currentTickElevated && !st.autoQuitBlocked && st.autoQuitAttemptedAt == nil
                    && idleSeconds >= config.autoQuitAfterSeconds
                    && st.quietStreak >= config.quietSamplesRequired {
                    actions.append(.autoQuit(bundleId: app.bundleId, name: app.name, idleSeconds: idleSeconds))
                    st.autoQuitAttemptedAt = now
                    st.quietStreak = 0
                    st.status = nil
                } else {
                    st.status = nil
                }
            }

            tracked[key] = st
        }

        return actions
    }

    private static func median3OrLatest(_ samples: [Double]) -> Double {
        guard samples.count >= 3 else { return samples.last ?? 0 }
        let sorted = samples.sorted()
        return sorted[1]
    }
}
