import Foundation

public final class PolicyEngine: @unchecked Sendable {
    public struct AppTrackState: Sendable, Equatable {
        public var lastActiveAt: TimeInterval
        public var quietStreak: Int = 0
        public var lastDiskIOBytes: UInt64?
        public var runawayCpuSince: TimeInterval?
        public var lastBloatAlertAt: TimeInterval?
        public var autoQuitAttemptedAt: TimeInterval?
        public var autoQuitBlocked: Bool = false
        public var delayedUntil: TimeInterval = 0
    }

    public private(set) var tracked: [String: AppTrackState] = [:]

    public init() {}

    /// Call after system wakes from sleep so apps get a fresh idle grace period instead of instant re-freezing.
    public func resetIdleTimers(now: TimeInterval) {
        for key in tracked.keys {
            tracked[key]?.lastActiveAt = now
            tracked[key]?.quietStreak = 0
            tracked[key]?.runawayCpuSince = nil
            tracked[key]?.autoQuitBlocked = false
        }
    }

    public func markActivated(bundleId: String, now: TimeInterval) {
        let key = bundleId.lowercased()
        var st = tracked[key] ?? AppTrackState(lastActiveAt: now)
        st.lastActiveAt = now
        st.quietStreak = 0
        st.autoQuitAttemptedAt = nil
        st.autoQuitBlocked = false
        tracked[key] = st
    }

    public func delayApp(bundleId: String, by seconds: TimeInterval, now: TimeInterval) {
        let key = bundleId.lowercased()
        var st = tracked[key] ?? AppTrackState(lastActiveAt: now)
        st.delayedUntil = max(st.delayedUntil, now + seconds)
        st.quietStreak = 0
        tracked[key] = st
    }

    public func evaluate(
        apps: [AppSnapshot],
        system: SystemSnapshot,
        config: MemNapConfig,
        now: TimeInterval
    ) -> [PolicyAction] {
        guard config.enabled else { return [] }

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

            // Detect disk I/O delta (prevents freezing AI apps waiting on responses/writes)
            let curDisk = app.totalDiskIOBytes
            let diskDelta: UInt64 = if let prev = st.lastDiskIOBytes, curDisk >= prev { curDisk - prev } else { 0 }
            st.lastDiskIOBytes = curDisk

            // Detect failed/blocked autoQuit (e.g. unsaved document dialog held app open > 15s)
            if let attemptedAt = st.autoQuitAttemptedAt, !st.autoQuitBlocked, now - attemptedAt >= 15.0 {
                st.autoQuitBlocked = true
            }

            if app.isFrontmost {
                st.lastActiveAt = now
                st.quietStreak = 0
                st.runawayCpuSince = nil
                st.autoQuitAttemptedAt = nil
                st.autoQuitBlocked = false
                tracked[key] = st
                continue
            }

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
                        // Reset so we don't fire every 5s tick
                        st.runawayCpuSince = now
                    }
                } else {
                    st.runawayCpuSince = now
                }
            } else {
                st.runawayCpuSince = nil
            }

            // 2) Sentinel: memory bloat alert (proportional to host physical RAM)
            if (tier == .freeze || tier == .keepAlive), app.totalFootprintMB >= effectiveBloatMB {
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

            // Skip policy enforcement if app is already frozen, playing audio, or manually delayed
            if app.isFrozen || app.isPlayingAudio || now < st.delayedUntil {
                st.quietStreak = 0
                tracked[key] = st
                continue
            }

            let isQuiet = app.totalCpuPercent < config.busyCpuPercent
                && app.maxMemberCpuPercent < config.busyMemberCpuPercent
                && diskDelta < config.busyDiskIOBytesPerTick

            if isQuiet {
                st.quietStreak += 1
            } else {
                st.quietStreak = 0
            }

            let idleSeconds = now - st.lastActiveAt

            switch tier {
            case .keepAlive, .observe:
                break

            case .freeze:
                if idleSeconds >= effectiveFreezeAfter && st.quietStreak >= config.quietSamplesRequired {
                    let reason = underPressure
                        ? "高内存压力加速冻结（后台安静 \(Int(idleSeconds))s）"
                        : "后台闲置安静 \(Int(idleSeconds))s"
                    actions.append(.freeze(bundleId: app.bundleId, name: app.name, reason: reason))
                    st.quietStreak = 0
                }

            case .autoQuit:
                if !st.autoQuitBlocked && st.autoQuitAttemptedAt == nil
                    && idleSeconds >= config.autoQuitAfterSeconds
                    && st.quietStreak >= config.quietSamplesRequired {
                    actions.append(.autoQuit(bundleId: app.bundleId, name: app.name, idleSeconds: idleSeconds))
                    st.autoQuitAttemptedAt = now
                    st.quietStreak = 0
                }
            }

            tracked[key] = st
        }

        return actions
    }
}
