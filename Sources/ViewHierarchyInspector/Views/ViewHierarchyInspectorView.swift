// ViewHierarchyInspector/Views/ViewHierarchyInspectorView.swift
import SwiftUI
import SharedUI

/// Displays the live view hierarchy (all windows down to leaf views) as a searchable, expandable tree.
public struct ViewHierarchyInspectorView: View {
    @State private var nodes: [ViewNode] = []
    @State private var searchText = ""
    private let reader: ViewHierarchyReader

    public init(reader: ViewHierarchyReader = ViewHierarchyReader()) {
        self.reader = reader
    }

    private var filtered: [ViewNode] {
        guard !searchText.isEmpty else { return nodes }
        return flatFilter(nodes, query: searchText)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText)
                    .padding(.vertical, 8)
                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "square.3.layers.3d",
                        title: "No Views Found",
                        message: "Tap Reload once a window is on screen, or nothing matched your search."
                    )
                } else {
                    List(filtered, children: \.optionalChildren) { node in
                        ViewNodeRow(node: node)
                    }
                    .listStyle(.sidebar)
                }
            }
            .navigationTitle("View Hierarchy")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Reload") { load() }
                }
            }
            .onAppear { load() }
        }
    }

    private func load() {
        nodes = reader.read()
    }

    private func flatFilter(_ nodes: [ViewNode], query: String) -> [ViewNode] {
        nodes.compactMap { node -> ViewNode? in
            if node.className.localizedCaseInsensitiveContains(query) { return node }
            let matchedChildren = flatFilter(node.children, query: query)
            if !matchedChildren.isEmpty {
                var copy = node
                copy.children = matchedChildren
                return copy
            }
            return nil
        }
    }
}

// MARK: - View Node Row
private struct ViewNodeRow: View {
    let node: ViewNode

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: node.isHidden ? "eye.slash" : "square.dashed")
                .foregroundColor(node.isHidden ? .secondary : .blue)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(node.className)
                    .font(.body)
                    .foregroundColor(node.isHidden ? .secondary : .primary)
                    .lineLimit(1)
                Text(node.formattedFrame)
                    .font(.caption2.monospaced())
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
    }
}
