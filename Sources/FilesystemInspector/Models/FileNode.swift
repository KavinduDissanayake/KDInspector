// FilesystemInspector/Models/FileNode.swift
import Foundation

/// Represents a file or directory in the filesystem tree.
public struct FileNode: Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let path: String
    public let isDirectory: Bool
    public let size: Int64?     // bytes, nil for directories
    public var children: [FileNode]

    public init(
        id: UUID = UUID(),
        name: String,
        path: String,
        isDirectory: Bool,
        size: Int64? = nil,
        children: [FileNode] = []
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.isDirectory = isDirectory
        self.size = size
        self.children = children
    }

    public var formattedSize: String {
        guard let size else { return "-" }
        let kb = Double(size) / 1024
        if kb < 1 { return "\(size) B" }
        if kb < 1024 { return String(format: "%.1f KB", kb) }
        return String(format: "%.1f MB", kb / 1024)
    }
}
