// DefaultsInspector/DefaultsReader.swift
import Foundation

/// Reads and mutates `UserDefaults` entries.
public struct DefaultsReader {
    private let defaults: UserDefaults

    public init(suite: UserDefaults = .standard) {
        self.defaults = suite
    }

    /// Returns all key/value pairs in the defaults suite.
    public func readAll() -> [DefaultsEntry] {
        defaults.dictionaryRepresentation()
            .map { DefaultsEntry(key: $0.key, value: $0.value) }
            .sorted { $0.key < $1.key }
    }

    /// Deletes a key from defaults.
    public func delete(key: String) {
        defaults.removeObject(forKey: key)
        defaults.synchronize()
    }

    /// Sets a string value for a key.
    public func set(key: String, value: String) {
        defaults.set(value, forKey: key)
        defaults.synchronize()
    }
}
