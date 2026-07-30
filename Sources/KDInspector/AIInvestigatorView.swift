// KDInspector/Views/AIInvestigatorView.swift
import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

public struct AIInvestigatorView: View {
    @State private var reportText: String = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    private var isAppleIntelligenceAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 19.0, macOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }
    
    private var appleIntelligenceStatusDescription: String {
        #if canImport(FoundationModels)
        if #available(iOS 19.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return "Apple Intelligence is ready to investigate your session."
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return "This device is not eligible to run Apple Intelligence."
                case .appleIntelligenceNotEnabled:
                    return "Apple Intelligence is disabled. Please enable it in Settings."
                case .modelNotReady:
                    return "Apple Intelligence on-device model is preparing or downloading..."
                @unknown default:
                    return "Apple Intelligence is currently unavailable on this device."
                }
            }
        }
        #endif
        return "Apple Intelligence is not supported on this platform/OS version."
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            List {
                if !isAppleIntelligenceAvailable {
                    statusSection
                } else {
                    investigationTriggerSection
                    
                    if isLoading {
                        loadingSection
                    } else if let error = errorMessage {
                        errorSection(error)
                    } else if !reportText.isEmpty {
                        reportSection
                    }
                }
            }
            .navigationTitle("AI Investigator")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
    
    // MARK: - Sections
    
    private var statusSection: some View {
        Section("Apple Intelligence Status") {
            VStack(alignment: .leading, spacing: 12) {
                Label("Apple Intelligence Required", systemImage: "cpu")
                    .font(.headline)
                    .foregroundColor(.indigo)
                
                Text(appleIntelligenceStatusDescription)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("This debugger uses on-device LLMs to analyze logs and user defaults directly. No external servers or API keys are used.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
    
    private var investigationTriggerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text("Analyze Active Session")
                    .font(.headline)
                
                Text("Generates an actionable summary by analyzing your captured network payloads, system specifications, and UserDefaults values locally on this device.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button {
                    runInvestigation()
                } label: {
                    HStack {
                        Image(systemName: "sparkles")
                        Text("Investigate Debug Session")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.indigo)
                    .cornerRadius(10)
                }
                .disabled(isLoading)
            }
            .padding(.vertical, 4)
        }
    }
    
    private var loadingSection: some View {
        Section {
            HStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(.circular)
                Text("Apple Intelligence is investigating the logs...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 12)
        }
    }
    
    private func errorSection(_ error: String) -> some View {
        Section("Investigation Error") {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                Text(error)
                    .font(.caption.monospaced())
                    .foregroundColor(.red)
            }
            .padding(.vertical, 4)
        }
    }
    
    private var reportSection: some View {
        Section("AI Diagnostic Report") {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    #if os(iOS)
                    UIPasteboard.general.string = reportText
                    #elseif os(macOS)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(reportText, forType: .string)
                    #endif
                } label: {
                    Label("Copy Report", systemImage: "doc.on.doc")
                        .font(.caption.bold())
                        .foregroundColor(.indigo)
                }
                .alignmentGuide(.leading) { _ in 0 }
                
                Divider()
                
                // Native Markdown Rendering
                if let attrString = try? AttributedString(markdown: reportText) {
                    Text(attrString)
                        .font(.subheadline)
                } else {
                    Text(reportText)
                        .font(.subheadline.monospaced())
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Helpers
    
    private func runInvestigation() {
        isLoading = true
        errorMessage = nil
        reportText = ""
        
        Task {
            do {
                let report = try await AIDiagnosticService.shared.generateDiagnosticReport()
                await MainActor.run {
                    self.reportText = report
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
}

#Preview {
    AIInvestigatorView()
}
