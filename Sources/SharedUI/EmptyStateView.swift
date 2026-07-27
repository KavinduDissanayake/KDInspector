// SharedUI/EmptyStateView.swift
import SwiftUI

/// Shown when an inspector module has no data to display.
public struct EmptyStateView: View {
    public let icon: String
    public let title: String
    public let message: String

    public init(icon: String = "tray", title: String = "Nothing Here", message: String = "No data to display.") {
        self.icon = icon
        self.title = title
        self.message = message
    }

    public var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.5))
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
