import AppKit
import Darwin
import Foundation

public final class FreezeController: @unchecked Sendable {
    private let store: ConfigStore
    private let lock = NSLock()
    private var recordsByBundle: [String: FrozenAppRecord] = [:]

    public init(store: ConfigStore) {
        self.store = store
    }

    public func currentRecords() -> [FrozenAppRecord] {
        lock.lock()
        defer { lock.unlock() }
        return recordsByBundle.values.sorted { $0.footprintMB > $1.footprintMB }
    }

    public func isFrozen(bundleId: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return recordsByBundle[bundleId.lowercased()] != nil
    }

    /// Freeze an entire app process tree atomically: children first, root last. Rolls back on failure.
    @discardableResult
    public func freeze(app: AppSnapshot, now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        guard !app.isProtectedSystemApp, !app.isFrontmost else { return false }
        let key = app.bundleId.lowercased()
        let selfPid = ProcessInfo.processInfo.processIdentifier

        // Children first, root last so Electron main watchdog never observes frozen renderers
        let orderedMembers = app.members.filter { $0.pid != app.rootPid && $0.pid != selfPid && $0.pid > 100 }
            + app.members.filter { $0.pid == app.rootPid && $0.pid != selfPid && $0.pid > 100 }

        guard !orderedMembers.isEmpty else { return false }

        var stopped: [FrozenPidEntry] = []
        var rootStopped = false

        for m in orderedMembers {
            // Guard against recycled PIDs between snapshot and SIGSTOP
            guard let live = ProcessInspector.readProcessStartTimeAndStopped(m.pid),
                  live.startTimeSec == m.startTimeSec else {
                if m.pid == app.rootPid {
                    for entry in stopped { _ = kill(entry.pid, SIGCONT) }
                    return false
                }
                continue
            }
            let rc = kill(m.pid, SIGSTOP)
            if rc == 0 {
                stopped.append(FrozenPidEntry(pid: m.pid, startTimeSec: m.startTimeSec))
                if m.pid == app.rootPid { rootStopped = true }
            } else if errno == ESRCH {
                continue // child already exited cleanly
            } else if m.pid == app.rootPid {
                // Root could not be stopped -> rollback all stopped children immediately!
                for entry in stopped { _ = kill(entry.pid, SIGCONT) }
                return false
            }
        }

        guard rootStopped else {
            for entry in stopped { _ = kill(entry.pid, SIGCONT) }
            return false
        }

        let record = FrozenAppRecord(
            bundleId: app.bundleId,
            name: app.name,
            rootPid: app.rootPid,
            rootStartTimeSec: app.rootStartTimeSec,
            frozenAt: now,
            footprintMB: app.totalFootprintMB,
            members: stopped
        )

        mergeExternalDiskRecordsLocked()
        lock.lock()
        recordsByBundle[key] = record
        let snapshot = Array(recordsByBundle.values)
        lock.unlock()

        store.saveFrozenState(snapshot, now: now)
        return true
    }

    /// Thaw a single app immediately: root first, children right after.
    @discardableResult
    public func thaw(bundleId: String, now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        let key = bundleId.lowercased()
        mergeExternalDiskRecordsLocked()
        lock.lock()
        guard let record = recordsByBundle.removeValue(forKey: key) else {
            lock.unlock()
            return false
        }
        let snapshot = Array(recordsByBundle.values)
        lock.unlock()

        thawRecord(record)
        store.saveFrozenState(snapshot, now: now)
        return true
    }

    /// Thaw by root PID (used directly from NSWorkspace activation callback for <2ms latency).
    @discardableResult
    public func thaw(rootPid: Int32, now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        mergeExternalDiskRecordsLocked()
        lock.lock()
        guard let found = recordsByBundle.first(where: { $0.value.rootPid == rootPid }) else {
            lock.unlock()
            return false
        }
        let record = found.value
        recordsByBundle.removeValue(forKey: found.key)
        let snapshot = Array(recordsByBundle.values)
        lock.unlock()

        thawRecord(record)
        store.saveFrozenState(snapshot, now: now)
        return true
    }

    /// Fallback thaw directly from a live AppSnapshot (handles externally SIGSTOP'd apps without an in-memory record).
    @discardableResult
    public func thawStoppedMembers(of app: AppSnapshot) -> Bool {
        let ordered = app.members.filter { $0.pid == app.rootPid }
            + app.members.filter { $0.pid != app.rootPid }
        var thawedAny = false
        for m in ordered where m.isStopped {
            if let live = ProcessInspector.readProcessStartTimeAndStopped(m.pid),
               live.startTimeSec == m.startTimeSec, live.isStopped {
                if kill(m.pid, SIGCONT) == 0 {
                    thawedAny = true
                }
            }
        }
        return thawedAny
    }

    /// Emergency / shutdown / pre-sleep thaw ALL frozen apps synchronously.
    @discardableResult
    public func thawAll(now: TimeInterval = Date().timeIntervalSince1970) -> Int {
        mergeExternalDiskRecordsLocked()
        lock.lock()
        let all = Array(recordsByBundle.values)
        recordsByBundle.removeAll()
        lock.unlock()

        for rec in all { thawRecord(rec) }
        store.saveFrozenState([], now: now)
        return all.count
    }

    /// Load existing frozen records from disk into memory (used by CLI & GUI poll to stay in sync across processes).
    public func loadRecordsFromDisk() {
        mergeExternalDiskRecordsLocked()
    }

    private func mergeExternalDiskRecordsLocked() {
        let saved = store.loadFrozenState()
        guard !saved.records.isEmpty else { return }
        lock.lock()
        for rec in saved.records {
            let key = rec.bundleId.lowercased()
            if recordsByBundle[key] == nil,
               let live = ProcessInspector.readProcessStartTimeAndStopped(rec.rootPid),
               live.startTimeSec == rec.rootStartTimeSec,
               live.isStopped {
                recordsByBundle[key] = rec
            }
        }
        lock.unlock()
    }

    /// Thaw any frozen apps on disk matching `query` (by bundleId or name, case-insensitive). Returns count of apps thawed.
    @discardableResult
    public func thawMatchingFromDisk(query: String, now: TimeInterval = Date().timeIntervalSince1970) -> [String] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return [] }
        let saved = store.loadFrozenState()
        var remaining: [FrozenAppRecord] = []
        var thawedNames: [String] = []
        for rec in saved.records {
            if rec.bundleId.lowercased().contains(needle) || rec.name.lowercased().contains(needle) {
                thawRecord(rec)
                thawedNames.append(rec.name)
            } else {
                remaining.append(rec)
            }
        }
        if !thawedNames.isEmpty {
            store.saveFrozenState(remaining, now: now)
        }
        return thawedNames
    }

    /// Crash-recovery on startup (or `memnap thaw-all` CLI): verifies exact PID startTimeSec + SSTOP before SIGCONT.
    @discardableResult
    public func recoverOrphanedFrozenFromDisk() -> Int {
        let saved = store.loadFrozenState()
        guard !saved.records.isEmpty else { return 0 }
        var thawedPids = 0
        for rec in saved.records {
            for entry in rec.members {
                guard let live = ProcessInspector.readProcessStartTimeAndStopped(entry.pid) else { continue }
                if live.startTimeSec == entry.startTimeSec && live.isStopped {
                    if kill(entry.pid, SIGCONT) == 0 {
                        thawedPids += 1
                    }
                }
            }
        }
        store.saveFrozenState([])
        return thawedPids
    }

    /// Graceful Cmd+Q style quit, thawing first if currently frozen so the app can save cleanly.
    @discardableResult
    public func gracefulQuit(bundleId: String, rootPid: Int32) -> Bool {
        _ = thaw(bundleId: bundleId)
        guard let running = NSRunningApplication(processIdentifier: rootPid) else { return false }
        return running.terminate()
    }

    /// Graceful restart for bloated apps (only when user explicitly clicks Restart or enables optional setting).
    public func restartApp(bundleId: String, rootPid: Int32, bundleURL: URL?) {
        _ = thaw(bundleId: bundleId)
        guard let running = NSRunningApplication(processIdentifier: rootPid) else { return }
        let appURL = bundleURL ?? running.bundleURL
        running.terminate()
        guard let targetURL = appURL else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let deadline = Date().addingTimeInterval(6.0)
            while !running.isTerminated && Date() < deadline {
                usleep(150_000)
            }
            guard running.isTerminated else { return }
            let cfg = NSWorkspace.OpenConfiguration()
            cfg.activates = false
            NSWorkspace.shared.openApplication(at: targetURL, configuration: cfg) { _, _ in }
        }
    }

    private func thawRecord(_ record: FrozenAppRecord) {
        // Root first, then children
        let ordered = record.members.filter { $0.pid == record.rootPid }
            + record.members.filter { $0.pid != record.rootPid }
        for entry in ordered {
            if let live = ProcessInspector.readProcessStartTimeAndStopped(entry.pid) {
                if live.startTimeSec == entry.startTimeSec {
                    _ = kill(entry.pid, SIGCONT)
                }
            }
        }
    }
}
