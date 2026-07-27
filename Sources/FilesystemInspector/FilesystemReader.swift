// FilesystemInspector/FilesystemReader.swift
import Foundation

/// Reads the filesystem recursively using `FileManager`.
public struct FilesystemReader {

    public init() {}

    /// Returns `FileNode` trees starting from `rootPath`. Defaults to the app's documents directory.
    public func read(rootPath: String? = nil) -> [FileNode] {
        let root: String
        if let provided = rootPath {
            root = provided
        } else {
            #if os(macOS)
            root = NSHomeDirectory()
            #else
            root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
                .first?.path ?? NSHomeDirectory()
            #endif
        }
        return children(of: root, depth: 0)
    }

    private func children(of path: String, depth: Int) -> [FileNode] {
        guard depth < 4 else { return [] }
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(atPath: path) else { return [] }

        return items.sorted().compactMap { name -> FileNode? in
            let fullPath = (path as NSString).appendingPathComponent(name)
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: fullPath, isDirectory: &isDir) else { return nil }

            if isDir.boolValue {
                let kids = children(of: fullPath, depth: depth + 1)
                return FileNode(name: name, path: fullPath, isDirectory: true, children: kids)
            } else {
                let size = (try? fm.attributesOfItem(atPath: fullPath)[.size] as? Int64) ?? 0
                return FileNode(name: name, path: fullPath, isDirectory: false, size: size)
            }
        }
    }
}
