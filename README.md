# KDInspector

**KDInspector** is a modern developer debugging toolkit built using **SwiftUI**, inspired by the FLEXTool library. It allows runtime inspection of network traffic, user defaults, file systems, and more across **iOS** and **macOS**—using a shared Swift foundation.

---

## 🚀 Key Goals

- ✅ Rebuild FLEX-like tools using modern SwiftUI
- ✅ Modular architecture using SwiftPM
- ✅ Cross-platform support for iOS & macOS
- ✅ Real-time inspection: network, objects, defaults, views, and files
- ✅ Clean and extensible UI

---

## 🧩 Feature Overview

| Feature                | Status        | Platforms      |
|------------------------|---------------|----------------|
| Network Inspector       | ✅ In Progress | iOS, macOS     |
| Object Inspector        | ✅ In Progress | iOS, macOS     |
| View Hierarchy Viewer   | 🔜 Planned     | iOS            |
| Filesystem Browser      | ✅ In Progress | macOS          |
| UserDefaults Inspector  | ✅ In Progress | iOS, macOS     |
| SwiftUI Dashboard       | ✅ Started     | iOS, macOS     |

---

## 👨‍💻 Team Responsibility Breakdown

### iOS Developers

**Kavindu**
- Design SwiftUI dashboard
- Migrate & integrate `NetworkInspector`
- Build shared UI components
- `docs/network.md`

**Ruemth**
- Migrate `ObjectInspector`
- Convert UIKit modals to SwiftUI
- Unit tests, previews
- `docs/object_inspector.md`

---

### macOS Developers

**Ravindu**
- Setup macOS SwiftUI layout
- Integrate `FilesystemInspector`
- Handle macOS-specific menus & UX
- `docs/filesystem.md`

**Visal**
- Migrate `UserDefaultsInspector`
- Cross-platform compatibility
- UI polish and testing
- `docs/userdefaults.md`

---

## 🗂 Folder Structure

```
KDInspector/
├── Sources/
│   ├── NetworkInspector/       # Logs and monitors network requests
│   ├── ObjectInspector/        # Runtime object tree & property inspection
│   ├── DefaultsInspector/      # UserDefaults explorer
│   ├── FilesystemInspector/    # View & browse file system
│   └── SharedUI/               # SwiftUI components shared across platforms
│
├── KDInspectorApp-iOS/         # iOS SwiftUI app target
│   └── App entry point, previews, navigation
│
├── KDInspectorApp-macOS/       # macOS SwiftUI app target
│   └── macOS-specific UI and menus
│
├── Tests/
│   └── Unit tests and snapshot validation
│
├── docs/                       # Documentation folder
│   ├── network.md
│   ├── object_inspector.md
│   ├── filesystem.md
│   ├── userdefaults.md
│   └── macOS_ui.md
│
├── Package.swift               # Swift Package Manager manifest
└── README.md                   # Project overview
```

---

## 🛠 Requirements

- Swift 5.9+
- Xcode 15+
- iOS 17+, macOS 14+
- Swift Package Manager

---

## 📆 Project Timeline (Agile Sprints)

**Sprint 1**
- Module extraction (network, object, file, defaults)
- Setup SwiftUI shells
- Initial data integration

**Sprint 2**
- Build dashboard
- Add navigation and tab views
- Integrate modules to UI

**Sprint 3**
- Finalize features
- Polish UX
- Write documentation and tests

---

## 💡 Inspiration

This project is a reimagination of [FLEXTool/FLEX](https://github.com/FLEXTool/FLEX), modernized for the SwiftUI ecosystem and multi-platform usage.

---

## 📄 License

MIT License © 2025 KDInspector Contributors
