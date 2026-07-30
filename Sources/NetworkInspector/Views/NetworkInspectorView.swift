// NetworkInspector/Views/NetworkInspectorView.swift
import SwiftUI
import SharedUI

/// Main view for the Network Inspector — shows a searchable list of captured network logs.
public struct NetworkInspectorView: View {
    @ObservedObject private var monitor = NetworkMonitor.shared
    @State private var searchText = ""
    @State private var selectedLog: NetworkLog?

    public init() {}

    private var filtered: [NetworkLog] {
        guard !searchText.isEmpty else { return monitor.logs }
        return monitor.logs.filter {
            $0.url.localizedCaseInsensitiveContains(searchText) ||
            $0.method.localizedCaseInsensitiveContains(searchText) ||
            (($0.statusCode.map { "\($0)" }) ?? "").contains(searchText)
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText)
                    .padding(.vertical, 8)

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "network",
                        title: "No Requests Captured",
                        message: "Call NetworkMonitor.shared.startMonitoring() to begin capturing URLSession traffic."
                    )
                } else {
                    List(filtered) { log in
                        Button { selectedLog = log } label: {
                            NetworkLogRow(log: log)
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Network Inspector")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Clear") { monitor.clearLogs() }
                        .disabled(monitor.logs.isEmpty)
                }
            }
            .sheet(item: $selectedLog) { log in
                NetworkLogDetailView(log: log)
            }
        }
    }
}

// MARK: - Log Row
private struct NetworkLogRow: View {
    let log: NetworkLog

    var body: some View {
        HStack(spacing: 12) {
            Text(log.method)
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.blue)
                .cornerRadius(4)

            VStack(alignment: .leading, spacing: 2) {
                Text(log.url)
                    .font(.caption.monospaced())
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(log.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if let code = log.statusCode {
                    Text("\(code)")
                        .font(.caption.bold())
                        .foregroundColor(statusColor(code))
                }
                Text(log.formattedResponseTime)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func statusColor(_ code: Int) -> Color {
        switch code {
        case 200..<300: return .green
        case 300..<400: return .orange
        default:        return .red
        }
    }
}

// MARK: - Log Detail
private struct NetworkLogDetailView: View {
    let log: NetworkLog
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Request") {
                    InspectorRow(label: "Method", value: log.method)
                    InspectorRow(label: "URL",    value: log.url)
                    if let body = log.requestBody {
                        InspectorRow(label: "Body", value: body)
                    }
                }
                if !log.requestHeaders.isEmpty {
                    Section("Request Headers") {
                        ForEach(log.requestHeaders.sorted(by: { $0.key < $1.key }), id: \.key) { k, v in
                            InspectorRow(label: k, value: v)
                        }
                    }
                }
                Section("Response") {
                    InspectorRow(label: "Status", value: log.statusCode.map { "\($0)" } ?? "-")
                    InspectorRow(label: "Time",   value: log.formattedResponseTime)
                    if let body = log.responseBody {
                        InspectorRow(label: "Body", value: body)
                    }
                    if let err = log.error {
                        InspectorRow(label: "Error", value: err, valueColor: .red)
                    }
                }
                if !log.responseHeaders.isEmpty {
                    Section("Response Headers") {
                        ForEach(log.responseHeaders.sorted(by: { $0.key < $1.key }), id: \.key) { k, v in
                            InspectorRow(label: k, value: v)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Request Detail")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
