// KDInspector/FloatingButtonPositionStore.swift
import Foundation
import CoreGraphics

/// Persists where the user last dragged the floating inspector button, so it stays put across launches.
public final class FloatingButtonPositionStore {
    private let key = "KDInspector.floatingButtonPosition"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> CGPoint? {
        guard let dict = defaults.dictionary(forKey: key),
              let x = dict["x"] as? Double,
              let y = dict["y"] as? Double else { return nil }
        return CGPoint(x: x, y: y)
    }

    public func save(_ point: CGPoint) {
        defaults.set(["x": Double(point.x), "y": Double(point.y)], forKey: key)
    }
}
