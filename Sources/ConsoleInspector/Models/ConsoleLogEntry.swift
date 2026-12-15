// ConsoleInspector/Models/ConsoleLogEntry.swift
import Foundation

/// Severity levels for captured application and unified system logs.
public enum ConsoleLogLevel: String, CaseIterable, Codable, Equatable, Sendable {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARN"
    case error = "ERROR"

    public var badgeColorName: String {
        switch self {
        case .debug: return "gray"
        case .info: return "blue"
        case .warning: return "orange"
        case .error: return "red"
        }
    }
}

/// A single log entry displayed in `ConsoleInspectorView`.
public struct ConsoleLogEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let level: ConsoleLogLevel
    public let subsystem: String
    public let category: String
    public let message: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        level: ConsoleLogLevel = .info,
        subsystem: String = Bundle.main.bundleIdentifier ?? "App",
        category: String = "General",
        message: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.subsystem = subsystem
        self.category = category
        self.message = message
    }

    /// Formatted plain-text line suitable for clipboard export.
    public var formattedLine: String {
        let iso = ISO8601DateFormatter().string(from: timestamp)
        return "[\(iso)] [\(level.rawValue)] [\(category)] \(message)"
    }
}
