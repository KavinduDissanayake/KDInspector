// ConsoleInspector/ConsoleLogStore.swift
import Foundation
#if canImport(OSLog)
import OSLog
#endif

/// Live in-memory ring-buffer and unified `OSLogStore` reader for `ConsoleInspector`.
@MainActor
public final class ConsoleLogStore: ObservableObject {
    public static let shared = ConsoleLogStore()

    @Published public private(set) var entries: [ConsoleLogEntry] = []

    /// Maximum number of entries retained in memory.
    public var maxEntries: Int

    public init(maxEntries: Int = 500) {
        self.maxEntries = max(1, maxEntries)
    }

    /// Appends an application log entry to the front of the live buffer.
    public func record(
        level: ConsoleLogLevel = .info,
        subsystem: String = Bundle.main.bundleIdentifier ?? "App",
        category: String = "General",
        message: String,
        timestamp: Date = Date()
    ) {
        let entry = ConsoleLogEntry(
            timestamp: timestamp,
            level: level,
            subsystem: subsystem,
            category: category,
            message: message
        )
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
    }

    /// Clears all buffered log entries.
    public func clear() {
        entries.removeAll()
    }

    /// Filters entries by optional level and free-text query across message, category, and subsystem.
    public func filteredEntries(level: ConsoleLogLevel? = nil, query: String = "") -> [ConsoleLogEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter { entry in
            if let level, entry.level != level {
                return false
            }
            guard !trimmed.isEmpty else { return true }
            return entry.message.localizedCaseInsensitiveContains(trimmed)
                || entry.category.localizedCaseInsensitiveContains(trimmed)
                || entry.subsystem.localizedCaseInsensitiveContains(trimmed)
        }
    }

    /// Exports filtered entries in chronological order as a newline-separated transcript.
    public func exportTranscript(level: ConsoleLogLevel? = nil, query: String = "") -> String {
        filteredEntries(level: level, query: query)
            .reversed()
            .map(\.formattedLine)
            .joined(separator: "\n")
    }

    /// Asynchronously reads recent current-process entries from Apple's Unified Logging (`OSLogStore`)
    /// off the main thread so the UI never blocks, then merges them into `entries`.
    @discardableResult
    public func importRecentSystemLogsAsync(since secondsAgo: TimeInterval = 300, limit: Int = 200) async -> Int {
        let imported = await Task.detached(priority: .userInitiated) {
            Self.readSystemLogEntries(since: secondsAgo, limit: limit)
        }.value

        return mergeImportedEntries(imported)
    }

    /// Synchronous convenience wrapper kept for backward compatibility; prefer `importRecentSystemLogsAsync` from UI code.
    @discardableResult
    public func importRecentSystemLogs(since secondsAgo: TimeInterval = 300, limit: Int = 200) -> Int {
        let imported = Self.readSystemLogEntries(since: secondsAgo, limit: limit)
        return mergeImportedEntries(imported)
    }

    private func mergeImportedEntries(_ imported: [ConsoleLogEntry]) -> Int {
        guard !imported.isEmpty else { return 0 }
        let existingSignatures = Set(entries.map { "\($0.timestamp.timeIntervalSince1970)-\($0.message)" })
        let fresh = imported.filter {
            !existingSignatures.contains("\($0.timestamp.timeIntervalSince1970)-\($0.message)")
        }
        for item in fresh {
            entries.append(item)
        }
        entries.sort { $0.timestamp > $1.timestamp }
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        return fresh.count
    }

    nonisolated private static func readSystemLogEntries(since secondsAgo: TimeInterval, limit: Int) -> [ConsoleLogEntry] {
        #if canImport(OSLog)
        if #available(iOS 15.0, macOS 12.0, *) {
            guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else {
                return []
            }
            let position = store.position(date: Date().addingTimeInterval(-abs(secondsAgo)))
            guard let rawEntries = try? store.getEntries(at: position) else {
                return []
            }

            var imported: [ConsoleLogEntry] = []
            for item in rawEntries {
                guard let logItem = item as? OSLogEntryLog else { continue }
                let mappedLevel: ConsoleLogLevel = {
                    switch logItem.level {
                    case .debug: return .debug
                    case .info, .notice: return .info
                    case .error, .fault: return .error
                    default: return .info
                    }
                }()
                imported.append(
                    ConsoleLogEntry(
                        timestamp: logItem.date,
                        level: mappedLevel,
                        subsystem: logItem.subsystem.isEmpty ? "OSLog" : logItem.subsystem,
                        category: logItem.category.isEmpty ? "System" : logItem.category,
                        message: logItem.composedMessage
                    )
                )
                if imported.count >= limit { break }
            }
            return imported
        }
        #endif
        return []
    }
}
