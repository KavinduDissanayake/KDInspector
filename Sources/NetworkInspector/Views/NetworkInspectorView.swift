// NetworkInspector/Views/NetworkInspectorView.swift
import SwiftUI
import SharedUI

public enum NetworkStatusFilter: String, CaseIterable, Sendable {
    case all = "All"
    case success = "2xx"
    case redirect = "3xx"
    case failure = "4xx/5xx"

    public func matches(_ log: NetworkLog) -> Bool {
        switch self {
        case .all:
            return true
        case .success:
            guard let code = log.statusCode else { return false }
            return (200..<300).contains(code)
        case .redirect:
            guard let code = log.statusCode else { return false }
            return (300..<400).contains(code)
        case .failure:
            if log.error != nil { return true }
            guard let code = log.statusCode else { return false }
            return code >= 400
        }
    }
}

/// Main view for the Network Inspector — shows a searchable, filterable list of captured network logs.
public struct NetworkInspectorView: View {
    @ObservedObject private var monitor = NetworkMonitor.shared
    @State private var searchText = ""
    @State private var statusFilter: NetworkStatusFilter = .all
    @State private var selectedLog: NetworkLog?

    public init() {}

    private var filtered: [NetworkLog] {
        monitor.logs.filter { log in
            guard statusFilter.matches(log) else { return false }
            guard !searchText.isEmpty else { return true }
            return log.url.localizedCaseInsensitiveContains(searchText) ||
                log.method.localizedCaseInsensitiveContains(searchText) ||
                ((log.statusCode.map { "\($0)" }) ?? "").contains(searchText)
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBarView(text: $searchText)
                    .padding(.top, 8)

                filterBar
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "network",
                        title: "No Requests Captured",
                        message: "Call NetworkMonitor.shared.startMonitoring() or NetworkMonitor.inject(into:) to capture URLSession traffic."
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

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NetworkStatusFilter.allCases, id: \.self) { filter in
                    Button {
                        statusFilter = filter
                    } label: {
                        Text(filter.rawValue)
                            .font(.caption.bold())
                            .foregroundColor(statusFilter == filter ? .white : .primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(statusFilter == filter ? Color.accentColor : Color.secondary.opacity(0.15))
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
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

private enum CopiedCurlMode {
    case redacted
    case raw
}

// MARK: - Log Detail
private struct NetworkLogDetailView: View {
    let log: NetworkLog
    @Environment(\.dismiss) private var dismiss
    @State private var copiedMode: CopiedCurlMode? = nil

    var body: some View {
        NavigationStack {
            List {
                Section("Export") {
                    Button {
                        copyToClipboard(log.redactedCurlCommand)
                        copiedMode = .redacted
                    } label: {
                        Label(
                            copiedMode == .redacted ? "Copied Redacted cURL" : "Copy as cURL (Redacted)",
                            systemImage: copiedMode == .redacted ? "checkmark.circle.fill" : "terminal"
                        )
                    }

                    Button {
                        copyToClipboard(log.curlCommand)
                        copiedMode = .raw
                    } label: {
                        Label(
                            copiedMode == .raw ? "Copied Raw cURL" : "Copy as cURL (Raw Headers)",
                            systemImage: copiedMode == .raw ? "checkmark.circle.fill" : "doc.on.doc"
                        )
                        .foregroundColor(.secondary)
                    }
                }

                Section("Request") {
                    InspectorRow(label: "Method", value: log.method)
                    InspectorRow(label: "URL",    value: log.url)
                    if let body = log.prettyPrintedRequestBody {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Body").font(.caption).foregroundColor(.secondary)
                            Text(body).font(.caption.monospaced()).textSelection(.enabled)
                        }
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
                    if let body = log.prettyPrintedResponseBody {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Body").font(.caption).foregroundColor(.secondary)
                            Text(body).font(.caption.monospaced()).textSelection(.enabled)
                        }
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

    private func copyToClipboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}
