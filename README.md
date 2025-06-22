# KDInspector

KDInspector is a modern SwiftUI-based debugging tool inspired by FLEX, rebuilt to work seamlessly across iOS and macOS. It helps developers inspect network requests, user defaults, the file system, view hierarchies, and runtime objects in real-time with a clean, responsive UI.

---

## 🎯 Project Goals

- ✅ Migrate essential FLEX tools into Swift modules
- ✅ Build a SwiftUI dashboard with tab-based navigation
- ✅ Support real-time inspection of network, objects, views, and more
- ✅ Work cross-platform: iOS and macOS with shared codebase
- ✅ Enable extensibility and modular testing

---

## 🧩 Core Features

| Feature                | Status        | Platform      |
|------------------------|---------------|----------------|
| Network Inspector       | ✅ In Progress | iOS, macOS     |
| Object Explorer         | ✅ In Progress | iOS, macOS     |
| View Hierarchy Viewer   | 🔜 Planned     | iOS only       |
| Filesystem Browser      | ✅ In Progress | macOS (initial)|
| UserDefaults Inspector  | ✅ In Progress | macOS, iOS     |
| SwiftUI Dashboard       | ✅ Started     | iOS, macOS     |

---

## 👨‍💻 Developer Assignments

### 📱 iOS

**Kavindu**
- SwiftUI dashboard layout
- NetworkLogger integration
- Dashboard navigation/tab system
- `docs/network.md`, shared UI views

**Ruemth**
- ObjectInspector module migration
- Testing, UIKit → SwiftUI refactoring
- `docs/object_inspector.md`, SwiftPM structuring

### 💻 macOS

**Ravindu**
- SwiftUI app shell for macOS
- Filesystem + ObjectInspector integration
- `docs/filesystem.md`, macOS-specific UX

**Visal**
- UserDefaultsInspector porting
- Visual styling, QA
- `docs/userdefaults.md`, test support

---

## 🗂 Folder Structure


KDInspector/
├── Sources/
│   ├── NetworkInspector/
│   ├── ObjectInspector/
│   ├── DefaultsInspector/
│   ├── FilesystemInspector/
│   └── SharedUI/
├── KDInspectorApp-iOS/
│   └── SwiftUI App Entry + Previews
├── KDInspectorApp-macOS/
│   └── macOS SwiftUI Shell
├── Tests/
│   └── [Unit and snapshot tests]
├── docs/
│   ├── network.md
│   ├── object_inspector.md
│   ├── filesystem.md
│   ├── userdefaults.md
│   └── macOS_ui.md
└── README.md

---

## 🚧 Development Plan

**Sprint 1**
- Modularize core logic (Network, Object, Filesystem)
- Set up SwiftUI app shells for iOS/macOS
- Initial integration of inspectors

**Sprint 2**
- Add dashboards and filters
- Inject real-time logging and storage
- Refine macOS UX, navigation



**Sprint 3**
- Polish view hierarchy tool
- Keyboard shortcuts, debug info tools
- CI/CD pipeline (GitHub Actions)

---

## 🛠 Requirements

- Swift 5.9+
- Xcode 15+
- macOS Sonoma or iOS 17+
- Swift Package Manager

---


## 🔄 Inspiration

Forked from: [FLEXTool/FLEX](https://github.com/FLEXTool/FLEX)

Rebuilt in SwiftUI for future-ready developer tools on Apple platforms.

---

## 📄 License

MIT License © 2025 Kavindu Dissanayake & Contributors
