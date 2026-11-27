import Darwin
import Foundation

public final class ConfigStore: Sendable {
    public let baseDirectory: URL
    public let configURL: URL
    public let frozenStateURL: URL
    private let frozenLockURL: URL

    public init(baseDirectory: URL? = nil) {
        let dir = baseDirectory ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/memnap", isDirectory: true)
        self.baseDirectory = dir
        self.configURL = dir.appendingPathComponent("config.json")
        self.frozenStateURL = dir.appendingPathComponent("frozen-state.json")
        self.frozenLockURL = dir.appendingPathComponent(".frozen-state.lock")
    }

    /// Serializes cross-process read-modify-write operations on `frozen-state.json` (GUI vs CLI) via POSIX `flock`.
    public func withFrozenStateFileLock<T>(_ body: () -> T) -> T {
        try? ensureDirectory()
        let fd = open(frozenLockURL.path, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return body() }
        defer {
            _ = flock(fd, LOCK_UN)
            close(fd)
        }
        _ = flock(fd, LOCK_EX)
        return body()
    }

    public func loadConfig() -> MemNapConfig {
        let fm = FileManager.default
        guard fm.fileExists(atPath: configURL.path),
              let data = try? Data(contentsOf: configURL) else {
            return MemNapConfig()
        }
        do {
            return try JSONDecoder().decode(MemNapConfig.self, from: data)
        } catch {
            // Preserve user's hand-edited/corrupt config before falling back to defaults
            let backupURL = baseDirectory.appendingPathComponent("config.json.bak")
            try? fm.removeItem(at: backupURL)
            try? fm.copyItem(at: configURL, to: backupURL)
            return MemNapConfig()
        }
    }

    public func saveConfig(_ config: MemNapConfig) throws {
        try ensureDirectory()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try atomicWrite(data, to: configURL)
    }

    public func loadFrozenState() -> FrozenStateFile {
        let fm = FileManager.default
        guard fm.fileExists(atPath: frozenStateURL.path),
              let data = try? Data(contentsOf: frozenStateURL),
              let decoded = try? JSONDecoder().decode(FrozenStateFile.self, from: data) else {
            return FrozenStateFile(updatedAt: 0, records: [])
        }
        return decoded
    }

    public func saveFrozenState(_ records: [FrozenAppRecord], now: TimeInterval = Date().timeIntervalSince1970) {
        do {
            try ensureDirectory()
            let state = FrozenStateFile(updatedAt: now, records: records)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(state)
            try atomicWrite(data, to: frozenStateURL)
        } catch {
            // Non-fatal: keep in-memory state consistent even if disk write fails
        }
    }

    private func ensureDirectory() throws {
        let fm = FileManager.default
        if !fm.fileExists(atPath: baseDirectory.path) {
            try fm.createDirectory(at: baseDirectory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        }
    }

    private func atomicWrite(_ data: Data, to url: URL) throws {
        let fm = FileManager.default
        let tmp = url.deletingLastPathComponent().appendingPathComponent(".\(url.lastPathComponent).\(ProcessInfo.processInfo.processIdentifier).\(UUID().uuidString).tmp")
        try data.write(to: tmp, options: .atomic)
        try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: tmp.path)
        if fm.fileExists(atPath: url.path) {
            _ = try fm.replaceItemAt(url, withItemAt: tmp)
        } else {
            try fm.moveItem(at: tmp, to: url)
        }
    }
}
