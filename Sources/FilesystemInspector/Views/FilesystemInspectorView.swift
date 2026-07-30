// FilesystemInspector/Views/FilesystemInspectorView.swift
import SwiftUI
import SharedUI

/// Displays the filesystem tree starting from the app sandbox (documents dir on iOS, home on macOS).
public struct FilesystemInspectorView: View {
    @State private var nodes: [FileNode] = []
    @State private var searchText = ""
    private let reader = FilesystemReader()

    public init() {}

    private var filtered: [FileNode] {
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
                        icon: "folder",
                        title: "No Files Found",
                        message: "The directory appears empty or nothing matched your search."
                    )
                } else {
                    List(filtered, children: \.optionalChildren) { node in
                        FileNodeRow(node: node)
                    }
                    .listStyle(.sidebar)
                }
            }
            .navigationTitle("Filesystem Inspector")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Reload") { load() }
                }
            }
            .onAppear { load() }
        }
    }

    private func load() {
        Task.detached(priority: .userInitiated) {
            let result = FilesystemReader().read()
            await MainActor.run { nodes = result }
        }
    }

    private func flatFilter(_ nodes: [FileNode], query: String) -> [FileNode] {
        nodes.compactMap { node -> FileNode? in
            if node.name.localizedCaseInsensitiveContains(query) { return node }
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

// MARK: - Helpers

extension FileNode {
    /// Used by SwiftUI `List` to enable recursive children.
    var optionalChildren: [FileNode]? {
        isDirectory ? (children.isEmpty ? nil : children) : nil
    }
}

// MARK: - File Node Row
private struct FileNodeRow: View {
    let node: FileNode

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: node.isDirectory ? "folder.fill" : fileIcon(for: node.name))
                .foregroundColor(node.isDirectory ? .yellow : .secondary)
                .frame(width: 20)
            Text(node.name)
                .font(.body)
                .lineLimit(1)
            Spacer()
            if !node.isDirectory, let _ = node.size {
                Text(node.formattedSize)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func fileIcon(for name: String) -> String {
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "swift":       return "swift"
        case "png","jpg","jpeg","gif","webp": return "photo"
        case "mp4","mov":   return "film"
        case "mp3","m4a":   return "music.note"
        case "json":        return "curlybraces"
        case "pdf":         return "doc.richtext"
        case "txt","md":    return "doc.text"
        default:            return "doc"
        }
    }
}
