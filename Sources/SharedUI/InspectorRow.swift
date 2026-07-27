// SharedUI/InspectorRow.swift
import SwiftUI

/// A reusable label/value row used across all inspector modules.
public struct InspectorRow: View {
    public let label: String
    public let value: String
    public var labelColor: Color = .secondary
    public var valueColor: Color = .primary

    public init(label: String, value: String, labelColor: Color = .secondary, valueColor: Color = .primary) {
        self.label = label
        self.value = value
        self.labelColor = labelColor
        self.valueColor = valueColor
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundColor(labelColor)
                .frame(minWidth: 80, alignment: .trailing)
            Text(value)
                .font(.caption.monospaced())
                .foregroundColor(valueColor)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }
}
