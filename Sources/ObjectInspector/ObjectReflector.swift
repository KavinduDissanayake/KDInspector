// ObjectInspector/ObjectReflector.swift
import Foundation

/// Uses Swift's `Mirror` API to recursively flatten any value into an array of `ObjectProperty`.
public struct ObjectReflector {

    private static let maxDepth = 3

    public init() {}

    /// Reflects `subject` and returns a flat list of its properties.
    public func reflect(_ subject: Any) -> [ObjectProperty] {
        return reflectMirror(Mirror(reflecting: subject), label: nil, depth: 0)
    }

    private func reflectMirror(_ mirror: Mirror, label: String?, depth: Int) -> [ObjectProperty] {
        var result: [ObjectProperty] = []

        for child in mirror.children {
            let name = child.label ?? "_"
            let typeName = String(describing: type(of: child.value))
            let childMirror = Mirror(reflecting: child.value)
            let childDepth = depth + 1

            var children: [ObjectProperty] = []
            if childMirror.children.count > 0 && childDepth < Self.maxDepth {
                children = reflectMirror(childMirror, label: name, depth: childDepth)
            }

            let valueStr = children.isEmpty ? "\(child.value)" : "{\(typeName)}"
            let prop = ObjectProperty(
                name: name,
                typeName: typeName,
                value: valueStr,
                children: children
            )
            result.append(prop)
        }

        return result
    }
}
