// DefaultsInspector/Views/DefaultsInspectorView.swift
import SwiftUI
import SharedUI

/// Displays all UserDefaults entries with search, delete, and edit support.
public struct DefaultsInspectorView: View {
    private let reader: DefaultsReader
    @State private var entries: [DefaultsEntry] = []
    @State private var searchText: String = ""
    @State private var editingEntry: DefaultsEntry?
    @State private var editingValue: String = ""

    public init(suite: UserDefaults = .standard) {
        self.reader = DefaultsReader(suite: suite)
    }

    private var filtered: [DefaultsEntry] {
        if searchText.isEmpty { return entries }
        let q = searchText
        return entries.filter { e in
            e.key.localizedCaseInsensitiveContains(q) ||
            e.displayValue.localizedCaseInsensitiveContains(q)
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText)
                    .padding(.vertical, 8)
                listContent
            }
            .navigationTitle("Defaults Inspector")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Reload") { reload() }
                }
            }
            .onAppear { reload() }
            .sheet(item: $editingEntry) { _ in
                DefaultsEditSheet(
                    entry: editingEntry,
                    editingValue: $editingValue,
                    onSave: { key, value in
                        reader.set(key: key, value: value)
                        reload()
                        editingEntry = nil
                    },
                    onCancel: { editingEntry = nil }
                )
            }
        }
    }

    @ViewBuilder
    private var listContent: some View {
        if filtered.isEmpty {
            EmptyStateView(
                icon: "gearshape",
                title: "No Defaults Found",
                message: "UserDefaults is empty or nothing matched your search."
            )
        } else {
            List {
                ForEach(filtered) { entry in
                    Button {
                        editingEntry = entry
                        editingValue = entry.displayValue
                    } label: {
                        DefaultsEntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { indices in
                    for index in indices {
                        reader.delete(key: filtered[index].key)
                    }
                    reload()
                }
            }
            .listStyle(.plain)
        }
    }

    private func reload() {
        entries = reader.readAll()
    }
}

// MARK: - Entry Row
private struct DefaultsEntryRow: View {
    let entry: DefaultsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            InspectorRow(label: entry.key, value: entry.displayValue)
            Text(entry.typeName)
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.leading, 92)
        }
    }
}

// MARK: - Edit Sheet
private struct DefaultsEditSheet: View {
    let entry: DefaultsEntry?
    @Binding var editingValue: String
    let onSave: (String, String) -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Key") {
                    Text(entry?.key ?? "")
                        .font(.body.monospaced())
                }
                Section("Value") {
                    TextField("New value", text: $editingValue)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Edit Default")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let key = entry?.key {
                            onSave(key, editingValue)
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
