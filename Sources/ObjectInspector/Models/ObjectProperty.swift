// ObjectInspector/Models/ObjectProperty.swift
import Foundation

/// Represents a single reflected property of a Swift object.
public struct ObjectProperty: Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let typeName: String
    public let value: String
    public let children: [ObjectProperty]

    public var hasChildren: Bool { !children.isEmpty }

    public init(id: UUID = UUID(), name: String, typeName: String, value: String, children: [ObjectProperty] = []) {
        self.id = id
        self.name = name
        self.typeName = typeName
        self.value = value
        self.children = children
    }
}
