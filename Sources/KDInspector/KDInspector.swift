// KDInspector/KDInspector.swift
import SwiftUI
import SharedUI
import NetworkInspector
import ObjectInspector
import DefaultsInspector
import FilesystemInspector
import ViewHierarchyInspector
import ConsoleInspector

// MARK: - Shared Presentation State

/// Coordinates programmatic presentation (`KDInspector.present()`) with `.kdInspectorOverlay()`.
@MainActor
public final class KDInspectorPresentationController: ObservableObject {
    public static let shared = KDInspectorPresentationController()

    @Published public var isPresented: Bool = false

    private init() {}
}

// MARK: - Public Entry Point

/// **KDInspector** — A FLEX-inspired SwiftUI debugging toolkit.
public enum KDInspector {

    /// Programmatically opens the inspector dashboard when `.kdInspectorOverlay()` is attached,
    /// or toggles `KDInspectorPresentationController.shared.isPresented` for custom hosts.
    @MainActor
    public static func present() {
        KDInspectorPresentationController.shared.isPresented = true
    }

    /// Programmatically dismisses the inspector dashboard.
    @MainActor
    public static func dismiss() {
        KDInspectorPresentationController.shared.isPresented = false
    }

    /// Whether the inspector dashboard is currently marked as presented.
    @MainActor
    public static var isPresented: Bool {
        KDInspectorPresentationController.shared.isPresented
    }
}

// MARK: - Dashboard View

/// The root SwiftUI dashboard for **KDInspector**.
public struct KDInspectorView: View {
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        NavigationStack {
            TabView {
                NetworkInspectorView()
                    .tabItem {
                        Label("Network", systemImage: "network")
                    }

                ConsoleInspectorView()
                    .tabItem {
                        Label("Console", systemImage: "terminal")
                    }

                DefaultsInspectorView()
                    .tabItem {
                        Label("Defaults", systemImage: "gearshape")
                    }

                FilesystemInspectorView()
                    .tabItem {
                        Label("Files", systemImage: "folder")
                    }

                ViewHierarchyInspectorView()
                    .tabItem {
                        Label("Hierarchy", systemImage: "square.3.layers.3d")
                    }

                AIInvestigatorView()
                    .tabItem {
                        Label("Investigator", systemImage: "sparkles")
                    }

                aboutTab
                    .tabItem {
                        Label("About", systemImage: "info.circle")
                    }
            }
            .navigationTitle("KDInspector")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Done") {
                        KDInspector.dismiss()
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - About Tab
    private var aboutTab: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            Image(systemName: "magnifyingglass.circle.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.blue)
                            Text("KDInspector")
                                .font(.title2.bold())
                            Text("A FLEX-inspired SwiftUI debugging toolkit")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 16)
                }
                .listRowBackground(Color.clear)

                Section("Modules") {
                    AboutModuleRow(icon: "network",             color: .blue,   title: "NetworkInspector",       desc: "Captures URLSession traffic, JSON & cURL")
                    AboutModuleRow(icon: "terminal",            color: .teal,   title: "ConsoleInspector",       desc: "Live app & OSLog console with level filters")
                    AboutModuleRow(icon: "square.stack.3d.up",  color: .purple, title: "ObjectInspector",        desc: "Reflects Swift objects via Mirror")
                    AboutModuleRow(icon: "gearshape",           color: .gray,   title: "DefaultsInspector",      desc: "Read & edit UserDefaults live")
                    AboutModuleRow(icon: "folder",              color: .yellow, title: "FilesystemInspector",    desc: "Browse the app sandbox")
                    AboutModuleRow(icon: "square.3.layers.3d",  color: .green,  title: "ViewHierarchyInspector", desc: "Walk the live UIView/NSView tree")
                    AboutModuleRow(icon: "sparkles",            color: .indigo, title: "AIInvestigator",         desc: "On-device Apple Intelligence diagnostics")
                }

                Section("Requirements") {
                    InspectorRow(label: "Version", value: "1.1.0")
                    InspectorRow(label: "Swift",   value: "5.9+")
                    InspectorRow(label: "iOS",     value: "16.0+")
                    InspectorRow(label: "macOS",   value: "13.0+")
                }

                Section {
                    Link("View on GitHub", destination: URL(string: "https://github.com/KavinduDissanayake/KDInspector")!)
                }
            }
            .listStyle(.plain)
            .navigationTitle("About")
        }
    }
}

// MARK: - About Module Row
private struct AboutModuleRow: View {
    let icon: String
    let color: Color
    let title: String
    let desc: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(color)
                .cornerRadius(8)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold())
                Text(desc).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
