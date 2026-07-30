// ViewHierarchyInspector/Models/ViewNode.swift
import Foundation
import CoreGraphics

/// Represents a single view (UIView/NSView) in the live view hierarchy tree.
public struct ViewNode: Identifiable, Sendable {
    public let id: UUID
    public let className: String
    public let frame: CGRect
    public let isHidden: Bool
    public var children: [ViewNode]

    public init(
        id: UUID = UUID(),
        className: String,
        frame: CGRect,
        isHidden: Bool,
        children: [ViewNode] = []
    ) {
        self.id = id
        self.className = className
        self.frame = frame
        self.isHidden = isHidden
        self.children = children
    }

    public var hasChildren: Bool { !children.isEmpty }

    public var formattedFrame: String {
        "\(Int(frame.origin.x)), \(Int(frame.origin.y)), \(Int(frame.width))×\(Int(frame.height))"
    }
}

extension ViewNode {
    /// Used by SwiftUI `List` to enable recursive children.
    var optionalChildren: [ViewNode]? {
        children.isEmpty ? nil : children
    }
}
