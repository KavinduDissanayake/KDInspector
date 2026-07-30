// ViewHierarchyInspector/ViewHierarchyReader.swift
import Foundation
import CoreGraphics

#if os(iOS) || os(tvOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// A minimal, platform-agnostic view of a native view node, so the recursive
/// tree-building logic can be unit tested without a real UIKit/AppKit host.
public protocol ViewHierarchyNodeSource {
    var kdClassName: String { get }
    var kdFrame: CGRect { get }
    var kdIsHidden: Bool { get }
    var kdSubviews: [any ViewHierarchyNodeSource] { get }
}

/// Walks the live view hierarchy (UIKit on iOS/tvOS, AppKit on macOS) into a `ViewNode` tree.
public struct ViewHierarchyReader {
    private let maxDepth: Int

    public init(maxDepth: Int = 12) {
        self.maxDepth = maxDepth
    }

    public func read() -> [ViewNode] {
        #if os(iOS) || os(tvOS)
        return UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.windows }
            .flatMap { $0 }
            .map { buildNode(from: $0, depth: 0) }
        #elseif os(macOS)
        return NSApplication.shared.windows
            .compactMap { $0.contentView }
            .map { buildNode(from: $0, depth: 0) }
        #else
        return []
        #endif
    }

    /// Builds a `ViewNode` tree from any `ViewHierarchyNodeSource`. Internal so it can be
    /// exercised directly in unit tests with a fake node type, independent of a real UI host.
    func buildNode(from view: any ViewHierarchyNodeSource, depth: Int) -> ViewNode {
        guard depth < maxDepth else {
            return ViewNode(className: view.kdClassName, frame: view.kdFrame, isHidden: view.kdIsHidden, children: [])
        }
        let children = view.kdSubviews.map { buildNode(from: $0, depth: depth + 1) }
        return ViewNode(className: view.kdClassName, frame: view.kdFrame, isHidden: view.kdIsHidden, children: children)
    }
}

#if os(iOS) || os(tvOS)
extension UIView: ViewHierarchyNodeSource {
    public var kdClassName: String { String(describing: type(of: self)) }
    public var kdFrame: CGRect { frame }
    public var kdIsHidden: Bool { isHidden }
    public var kdSubviews: [any ViewHierarchyNodeSource] { subviews.map { $0 as any ViewHierarchyNodeSource } }
}
#elseif os(macOS)
extension NSView: ViewHierarchyNodeSource {
    public var kdClassName: String { String(describing: type(of: self)) }
    public var kdFrame: CGRect { frame }
    public var kdIsHidden: Bool { isHidden }
    public var kdSubviews: [any ViewHierarchyNodeSource] { subviews.map { $0 as any ViewHierarchyNodeSource } }
}
#endif
