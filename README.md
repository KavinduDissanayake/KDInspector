# KDInspector

![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange.svg)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20macOS-lightgrey.svg)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)
[![Release](https://img.shields.io/github/v/tag/KavinduDissanayake/KDInspector?label=release)](https://github.com/KavinduDissanayake/KDInspector/releases)

**KDInspector** is a modern, FLEX-inspired in-app debugging toolkit built with SwiftUI. It provides a runtime dashboard for inspecting network traffic, live console/OSLog output, Swift objects, `UserDefaults`, view hierarchies, and the app sandbox — across iOS and macOS, from a single Swift Package.

## What's New in v1.1.0

- 🖥 **New `ConsoleInspector` Module** — Live in-app log console with `OSLogStore` current-process sync, `ConsoleLogStore.shared.record(...)` ring-buffer capture, severity filters (`DEBUG`, `INFO`, `WARN`, `ERROR`), search, and one-tap transcript export.
- 🌐 **Upgraded `NetworkInspector`** — Added **"Copy as cURL"** (redacted by default, plus raw option), pretty-printed JSON request/response bodies, HTTP status filter chips (`2xx`, `3xx`, `4xx/5xx`), untruncated `httpBodyStream` forwarding with bounded log previews, `NetworkMonitor.inject(into:)` for debug `URLSessionConfiguration` instances, and forwarding-session leak cleanup.
- 🤖 **Enhanced `AIInvestigator` & Programmatic `KDInspector.present()`** — Unified iOS 26 / macOS 26 Apple Intelligence availability, enriched diagnostic payloads with console warnings/errors, redacted URL query tokens, and opt-in `UserDefaults` prefix allowlist (`kd_` by default), wired `KDInspector.present()` / `KDInspector.dismiss()`, and bundled `PrivacyInfo.xcprivacy`.

## Features

- 🌐 **NetworkInspector** — Intercepts `URLSession` traffic (including custom configurations & streamed bodies), pretty-prints JSON, filters by status code, and exports requests as cURL.
- 🖥 **ConsoleInspector** — Captures application logs and Unified Logging (`OSLogStore`) with level filters and transcript copy.
- 🔍 **ObjectInspector** — Reflects any Swift value with the `Mirror` API into an expandable property tree.
- ⚙️ **DefaultsInspector** — Live reader/editor for `UserDefaults` (any suite), with search, swipe-to-delete, and inline editing.
- 📁 **FilesystemInspector** — Recursively browses the app sandbox with a tree view, file sizes, and search.
- 🌳 **ViewHierarchyInspector** — Walks the live UIKit/AppKit view tree into a searchable, expandable tree showing class name, frame, and visibility.
- 🟢 **Floating overlay & programmatic trigger** — `.kdInspectorOverlay()` draggable button plus `KDInspector.present()` / `KDInspector.dismiss()`.

### FLEX feature parity

| FLEX capability | KDInspector |
|---|---|
| Floating toolbar overlay | ✅ `.kdInspectorOverlay()` & `KDInspector.present()` |
| Network request/response history & cURL | ✅ `NetworkInspector` |
| System / app log viewer | ✅ `ConsoleInspector` (`OSLogStore` + ring buffer) |
| NSUserDefaults live view/edit | ✅ `DefaultsInspector` |
| Filesystem sandbox browsing | ✅ `FilesystemInspector` |
| View hierarchy inspection | ✅ `ViewHierarchyInspector` |
| Object/ivar inspection | ✅ `ObjectInspector` (`Mirror`-based) |
| On-device AI crash/session diagnostics | ✅ `AIInvestigator` (`FoundationModels`) |

#### Requirements
* iOS 16+ / macOS 13+ (iOS 26+ / macOS 26+ for on-device Apple Intelligence tab)
* Xcode 15+
* Swift 5.9+

## Installation

### Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/KavinduDissanayake/KDInspector", from: "1.1.0")
]
```

Add `"KDInspector"` to your target's dependencies for the full dashboard, or depend on an individual module target (`"NetworkInspector"`, `"ConsoleInspector"`, `"ObjectInspector"`, `"DefaultsInspector"`, `"FilesystemInspector"`, `"ViewHierarchyInspector"`).

## Usage

### Floating overlay button (recommended)

```swift
import SwiftUI
import KDInspector
import NetworkInspector
import ConsoleInspector

@main
struct MyApp: App {
    init() {
        NetworkMonitor.shared.startMonitoring()
        ConsoleLogStore.shared.record(level: .info, category: "Lifecycle", message: "App launched")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .kdInspectorOverlay() // or open anytime via KDInspector.present()
        }
    }
}
```

### Custom `URLSessionConfiguration` (Debug Builds)

```swift
let config = URLSessionConfiguration.default
NetworkMonitor.inject(into: config)
let session = URLSession(configuration: config)
```

> **Note:** `InspectorURLProtocol` forwards intercepted requests using a default `URLSession`. Custom session delegates (such as SSL pinning or custom authentication challenges) on the original session are bypassed while intercepted — use `inject(into:)` in debug builds only.

## License

Kavindu Dissanayake
