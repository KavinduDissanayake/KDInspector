// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KDInspector",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(name: "KDInspector",            targets: ["KDInspector"]),
        .library(name: "SharedUI",               targets: ["SharedUI"]),
        .library(name: "NetworkInspector",       targets: ["NetworkInspector"]),
        .library(name: "ConsoleInspector",       targets: ["ConsoleInspector"]),
        .library(name: "ObjectInspector",        targets: ["ObjectInspector"]),
        .library(name: "DefaultsInspector",      targets: ["DefaultsInspector"]),
        .library(name: "FilesystemInspector",    targets: ["FilesystemInspector"]),
        .library(name: "ViewHierarchyInspector", targets: ["ViewHierarchyInspector"]),
    ],
    dependencies: [],
    targets: [
        // Shared UI components
        .target(name: "SharedUI",                dependencies: []),
        // Inspector modules
        .target(name: "NetworkInspector",        dependencies: ["SharedUI"]),
        .target(name: "ConsoleInspector",        dependencies: ["SharedUI"]),
        .target(name: "ObjectInspector",         dependencies: ["SharedUI"]),
        .target(name: "DefaultsInspector",       dependencies: ["SharedUI"]),
        .target(name: "FilesystemInspector",     dependencies: ["SharedUI"]),
        .target(name: "ViewHierarchyInspector",  dependencies: ["SharedUI"]),
        // Main entry point dashboard
        .target(
            name: "KDInspector",
            dependencies: [
                "SharedUI",
                "NetworkInspector",
                "ConsoleInspector",
                "ObjectInspector",
                "DefaultsInspector",
                "FilesystemInspector",
                "ViewHierarchyInspector"
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        ),
        // Tests
        .testTarget(
            name: "KDInspectorTests",
            dependencies: [
                "KDInspector",
                "NetworkInspector",
                "ConsoleInspector",
                "ObjectInspector",
                "DefaultsInspector",
                "FilesystemInspector",
                "ViewHierarchyInspector",
            ]
        ),
    ]
)
