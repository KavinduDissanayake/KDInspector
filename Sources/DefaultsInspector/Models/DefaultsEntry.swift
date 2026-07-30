// DefaultsInspector/Models/DefaultsEntry.swift
import Foundation

/// Represents a single `UserDefaults` key/value pair.
public struct DefaultsEntry: Identifiable, Sendable {
    public let id: UUID
    public let key: String
    public let typeName: String
    public let displayValue: String

    public init(id: UUID = UUID(), key: String, value: Any) {
        self.id = id
        self.key = key
        self.typeName = String(describing: type(of: value))
        self.displayValue = "\(value)"
    }
}
