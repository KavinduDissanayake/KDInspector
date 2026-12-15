// ConsoleInspector/Views/ConsoleInspectorView.swift
import SwiftUI
import SharedUI

/// In-app console log viewer with severity filtering, search, OSLog import, and transcript copy.
public struct ConsoleInspectorView: View {
    @ObservedObject private var store: ConsoleLogStore
    @State private var searchText: String = ""
    @State private var selectedLevel: ConsoleLogLevel? = nil
    @State private var isSyncingOSLog: Bool = false

    @MainActor
    public init() {
        self.store = .shared
    }

    public init(store: ConsoleLogStore) {
        self.store = store
    }

    private var visibleEntries: [ConsoleLogEntry] {
        store.filteredEntries(level: selectedLevel, query: searchText)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText, placeholder: "Filter logs...")
                    .padding(.top, 8)

                levelFilterBar
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                if visibleEntries.isEmpty {
                    EmptyStateView(
                        icon: "terminal",
                        title: "No Logs Found",
                        message: "Record app logs via ConsoleLogStore.shared.record(...) or tap Sync OSLog to pull recent Unified Logs."
                    )
                } else {
                    List(visibleEntries) { entry in
                        ConsoleLogRow(entry: entry)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Console")
            .toolbar {
                ToolbarItemGroup(placement: .automatic) {
                    Button(isSyncingOSLog ? "Syncing..." : "Sync OSLog") {
                        isSyncingOSLog = true
                        Task {
                            await store.importRecentSystemLogsAsync()
                            isSyncingOSLog = false
                        }
                    }
                    .disabled(isSyncingOSLog)
                    Button("Copy") {
                        copyToClipboard(store.exportTranscript(level: selectedLevel, query: searchText))
                    }
                    .disabled(visibleEntries.isEmpty)

                    Button("Clear") {
                        store.clear()
                    }
                    .disabled(store.entries.isEmpty)
                }
            }
        }
    }

    private var levelFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", isSelected: selectedLevel == nil) {
                    selectedLevel = nil
                }
                ForEach(ConsoleLogLevel.allCases, id: \.self) { level in
                    filterChip(title: level.rawValue, isSelected: selectedLevel == level) {
                        selectedLevel = level
                    }
                }
            }
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.bold())
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.15))
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }

    private func copyToClipboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

private struct ConsoleLogRow: View {
    let entry: ConsoleLogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(entry.level.rawValue)
                    .font(.caption2.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(levelColor)
                    .cornerRadius(4)

                Text(entry.category)
                    .font(.caption.bold())
                    .foregroundColor(.secondary)

                Spacer()

                Text(entry.timestamp, style: .time)
                    .font(.caption2.monospaced())
                    .foregroundColor(.secondary)
            }

            Text(entry.message)
                .font(.caption.monospaced())
                .foregroundColor(.primary)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
    }

    private var levelColor: Color {
        switch entry.level {
        case .debug: return .gray
        case .info: return .blue
        case .warning: return .orange
        case .error: return .red
        }
    }
}
