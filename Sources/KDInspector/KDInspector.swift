// KDInspector/KDInspector.swift
import SwiftUI
import SharedUI
import NetworkInspector
import ObjectInspector
import DefaultsInspector
import FilesystemInspector
import ViewHierarchyInspector

// MARK: - Public Entry Point

/// **KDInspector** — A FLEX-inspired SwiftUI debugging toolkit.
///
/// Usage:
/// ```swift
/// // Activate network monitoring at app start:
/// NetworkMonitor.shared.startMonitoring()
///
/// // Easiest integration — a FLEX-style floating button that opens the dashboard:
/// ContentView().kdInspectorOverlay()
///
/// // Or present the dashboard yourself from a shake gesture, debug button, etc.:
/// .sheet(isPresented: $showInspector) { KDInspectorView() }
/// ```
public enum KDInspector {

    /// Presents the inspector dashboard as a full-screen cover on the given `UIWindow` (iOS)
    /// or as a separate window (macOS). Call this from a shake gesture, debug button, etc.
    ///
    /// - Parameter on: The `UIWindow` to host the overlay (iOS only; macOS opens its own window).
    @MainActor
    public static func present() {
        // The recommended integration is `.kdInspectorOverlay()` (a FLEX-style floating button)
        // or embedding KDInspectorView in your own .sheet/.fullScreenCover.
        // This method exists as a convenience marker; see KDInspectorOverlay.swift and KDInspectorView.
    }
}

// MARK: - Dashboard View

/// The root SwiftUI dashboard for **KDInspector**.
/// Embed this in a `.sheet` or `.fullScreenCover` to overlay it on your app.
///
/// ```swift
/// .sheet(isPresented: $showInspector) {
///     KDInspectorView()
/// }
/// ```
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
                    Button("Done") { dismiss() }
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
                    AboutModuleRow(icon: "network",    color: .blue,   title: "NetworkInspector",     desc: "Logs & monitors URLSession traffic")
                    AboutModuleRow(icon: "square.stack.3d.up", color: .purple, title: "ObjectInspector", desc: "Reflects Swift objects via Mirror")
                    AboutModuleRow(icon: "gearshape",  color: .gray,   title: "DefaultsInspector",    desc: "Read & edit UserDefaults live")
                    AboutModuleRow(icon: "folder",     color: .yellow, title: "FilesystemInspector",  desc: "Browse the app sandbox")
                    AboutModuleRow(icon: "square.3.layers.3d", color: .green, title: "ViewHierarchyInspector", desc: "Walk the live UIView/NSView tree")
                    AboutModuleRow(icon: "sparkles",   color: .indigo, title: "AIInvestigator",       desc: "AI-powered diagnostics using Gemini")
                }

                Section("Requirements") {
                    InspectorRow(label: "Swift",    value: "5.9+")
                    InspectorRow(label: "iOS",      value: "16.0+")
                    InspectorRow(label: "macOS",    value: "13.0+")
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
