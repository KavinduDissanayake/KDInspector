// KDInspector/FloatingButtonLayout.swift
import CoreGraphics

/// Pure layout math for the floating inspector button, kept separate from any View
/// so it can be unit tested without a live SwiftUI/UIKit host.
public enum FloatingButtonLayout {
    /// Clamps a candidate center point so a circular button of `buttonSize` stays fully
    /// within `containerSize`. Falls back to the untouched point if the container has no area yet
    /// (e.g. the first layout pass before `GeometryReader` reports a real size).
    public static func clampedPosition(_ point: CGPoint, buttonSize: CGFloat, in containerSize: CGSize) -> CGPoint {
        guard containerSize.width > 0, containerSize.height > 0 else { return point }
        let half = buttonSize / 2
        let minX = half
        let maxX = max(half, containerSize.width - half)
        let minY = half
        let maxY = max(half, containerSize.height - half)
        return CGPoint(
            x: min(max(point.x, minX), maxX),
            y: min(max(point.y, minY), maxY)
        )
    }
}
