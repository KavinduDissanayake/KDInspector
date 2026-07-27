# KDInspector

![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange.svg)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20macOS-lightgrey.svg)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)
[![Release](https://img.shields.io/github/v/tag/KavinduDissanayake/KDInspector?label=release)](https://github.com/KavinduDissanayake/KDInspector/releases)

**KDInspector** is a modern, FLEX-inspired in-app debugging toolkit built with SwiftUI. It gives you a runtime dashboard for inspecting network traffic, Swift objects, `UserDefaults`, and the filesystem — across iOS and macOS, from a single Swift Package.

## Features

- 🌐 **NetworkInspector** — intercepts all `URLSession` traffic via a custom `URLProtocol` and shows a searchable log list with a full request/response detail view.
- 🔍 **ObjectInspector** — reflects any Swift value with the `Mirror` API into an expandable property tree (up to depth 3).
- ⚙️ **DefaultsInspector** — live reader/editor for `UserDefaults` (any suite), with search, swipe-to-delete, and inline value editing.
- 📁 **FilesystemInspector** — recursively browses the app sandbox (Documents on iOS, Home on macOS) with a sidebar-style tree, file sizes, and search.
- 🖥 **KDInspectorView** — a unified `TabView` dashboard wiring all modules together, ready to drop into a `.sheet`/`.fullScreenCover`.
- 🧩 Modular targets (`SharedUI`, `NetworkInspector`, `ObjectInspector`, `DefaultsInspector`, `FilesystemInspector`, `KDInspector`) — pull in only the modules you need.

#### Requirements
* iOS 17+ / macOS 14+
* Xcode 15+
* Swift 5.9+

## Installation

### Xcode

`File > Add Package Dependencies...` and enter:

```
https://github.com/KavinduDissanayake/KDInspector
```

### Package.swift

```swift
dependencies: [
    // Pin to a major version (recommended)
    .package(url: "https://github.com/KavinduDissanayake/KDInspector", from: "1.0.0")

    // Or pin to an exact release
    // .package(url: "https://github.com/KavinduDissanayake/KDInspector", exact: "1.0.0")
]
```

Add `"KDInspector"` to your target's dependencies for the full dashboard, or depend on an individual module target (e.g. `"NetworkInspector"`) if you only need one piece. See the [Releases](https://github.com/KavinduDissanayake/KDInspector/releases) page for the changelog of each tagged version.

## Usage

### Full dashboard

```swift
import SwiftUI
import KDInspector
import NetworkInspector

@main
struct MyApp: App {
    init() {
        // Start capturing URLSession traffic as early as possible.
        NetworkMonitor.shared.startMonitoring()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var showInspector = false

    var body: some View {
        MyRootView()
            // e.g. trigger from a shake gesture or a debug-only button
            .sheet(isPresented: $showInspector) {
                KDInspectorView()
            }
    }
}
```

### Individual modules

```swift
import ObjectInspector

let properties = ObjectReflector().reflect(myModel)
ObjectInspectorView(properties: properties, title: "My Model")
```

```swift
import DefaultsInspector

DefaultsInspectorView() // defaults to UserDefaults.standard
DefaultsInspectorView(suite: myAppGroupDefaults)
```

```swift
import FilesystemInspector

FilesystemInspectorView()
```

## Project Structure

```
KDInspector/
├── Sources/
│   ├── SharedUI/               # Reusable rows, search bar, empty state — shared across modules
│   ├── NetworkInspector/       # URLSession capture, log model, list + detail views
│   ├── ObjectInspector/        # Mirror-based reflection, property tree view
│   ├── DefaultsInspector/      # UserDefaults reader/editor
│   ├── FilesystemInspector/    # Sandbox filesystem browser
│   └── KDInspector/            # Dashboard (KDInspectorView) wiring all modules together
└── Tests/
    └── KDInspectorTests/       # Swift Testing suite covering all modules
```

## License

Kavindu Dissanayake
