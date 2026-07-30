// ObjectInspector/Views/ObjectInspectorView.swift
import SwiftUI
import SharedUI

/// Displays the reflected properties of any Swift object as an expandable tree.
public struct ObjectInspectorView: View {
    private let properties: [ObjectProperty]
    private let title: String
    @State private var searchText: String = ""

    /// Initialize with pre-reflected properties (use `ObjectReflector().reflect(myObject)` to produce them).
    public init(properties: [ObjectProperty], title: String = "Object Inspector") {
        self.properties = properties
        self.title = title
    }

    private var filtered: [ObjectProperty] {
        if searchText.isEmpty { return properties }
        let q = searchText
        return properties.filter { prop in
            prop.name.localizedCaseInsensitiveContains(q) ||
            prop.value.localizedCaseInsensitiveContains(q) ||
            prop.typeName.localizedCaseInsensitiveContains(q)
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText)
                    .padding(.vertical, 8)
                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "square.stack.3d.up",
                        title: "No Properties",
                        message: "This object has no inspectable properties."
                    )
                } else {
                    List(filtered) { prop in
                        PropertyRowView(property: prop, depth: 0)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(title)
        }
    }
}

// MARK: - Property Row
private struct PropertyRowView: View {
    let property: ObjectProperty
    let depth: Int
    @State private var expanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                if depth > 0 {
                    Color.clear.frame(width: CGFloat(depth) * 16)
                }
                if property.hasChildren {
                    Button {
                        expanded.toggle()
                    } label: {
                        Image(systemName: expanded ? "chevron.down" : "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                } else {
                    Color.clear.frame(width: 12)
                }
                InspectorRow(label: property.name, value: property.value)
                Spacer()
                Text(property.typeName)
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.6))
                    .lineLimit(1)
            }
            if expanded {
                ForEach(property.children) { child in
                    PropertyRowView(property: child, depth: depth + 1)
                }
            }
        }
    }
}
