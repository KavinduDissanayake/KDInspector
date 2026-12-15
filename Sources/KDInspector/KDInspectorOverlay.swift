// KDInspector/KDInspectorOverlay.swift
import SwiftUI

// MARK: - View Extension

public extension View {
    /// Adds a draggable floating button (FLEX-style) that opens the full `KDInspectorView`
    /// dashboard on tap or when `KDInspector.present()` is called.
    func kdInspectorOverlay(isEnabled: Bool = true) -> some View {
        modifier(KDInspectorOverlayModifier(isEnabled: isEnabled))
    }
}

// MARK: - Overlay Modifier

public struct KDInspectorOverlayModifier: ViewModifier {
    private let isEnabled: Bool
    @State private var isLocallyPresented = false
    @ObservedObject private var controller = KDInspectorPresentationController.shared

    public init(isEnabled: Bool = true) {
        self.isEnabled = isEnabled
    }

    public func body(content: Content) -> some View {
        content
            .overlay {
                if isEnabled {
                    FloatingInspectorButton {
                        isLocallyPresented = true
                    }
                }
            }
            .onChange(of: controller.isPresented) { newValue in
                if isEnabled {
                    isLocallyPresented = newValue
                }
            }
            .sheet(
                isPresented: Binding(
                    get: { isEnabled && isLocallyPresented },
                    set: { newValue in
                        isLocallyPresented = newValue
                        if !newValue && controller.isPresented {
                            controller.isPresented = false
                        }
                    }
                )
            ) {
                KDInspectorView()
            }
    }
}

// MARK: - Floating Button

/// A draggable, edge-clamped circular button. Tapping it invokes `action` (opening the dashboard);
/// dragging repositions it and persists the new position for next launch.
public struct FloatingInspectorButton: View {
    private let action: () -> Void
    private let positionStore: FloatingButtonPositionStore
    private let buttonSize: CGFloat = 56

    @State private var position: CGPoint
    @GestureState private var dragTranslation: CGSize = .zero

    public init(
        positionStore: FloatingButtonPositionStore = FloatingButtonPositionStore(),
        action: @escaping () -> Void
    ) {
        self.positionStore = positionStore
        self.action = action
        _position = State(initialValue: positionStore.load() ?? CGPoint(x: 320, y: 600))
    }

    public var body: some View {
        GeometryReader { proxy in
            let base = FloatingButtonLayout.clampedPosition(position, buttonSize: buttonSize, in: proxy.size)
            Circle()
                .fill(Color.accentColor)
                .frame(width: buttonSize, height: buttonSize)
                .overlay(
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .foregroundColor(.white)
                )
                .shadow(radius: 6)
                .position(x: base.x + dragTranslation.width, y: base.y + dragTranslation.height)
                .gesture(
                    DragGesture()
                        .updating($dragTranslation) { value, state, _ in
                            state = value.translation
                        }
                        .onEnded { value in
                            let moved = CGPoint(x: position.x + value.translation.width, y: position.y + value.translation.height)
                            position = FloatingButtonLayout.clampedPosition(moved, buttonSize: buttonSize, in: proxy.size)
                            positionStore.save(position)
                        }
                )
                .onTapGesture(perform: action)
                .accessibilityLabel("Open KDInspector")
        }
        .allowsHitTesting(true)
    }
}
