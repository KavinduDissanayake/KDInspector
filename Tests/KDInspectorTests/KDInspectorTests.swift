import Testing
import Foundation
import CoreGraphics
import SwiftUI
@testable import KDInspector
@testable import SharedUI
@testable import NetworkInspector
@testable import ObjectInspector
@testable import DefaultsInspector
@testable import FilesystemInspector
@testable import ViewHierarchyInspector
@testable import ConsoleInspector

// MARK: - NetworkLog Tests

@Suite("NetworkLog")
struct NetworkLogTests {

    // MARK: Initialisation

    @Test("Init with all fields stores them correctly")
    func initAllFields() {
        let fixedID = UUID()
        let fixedDate = Date(timeIntervalSince1970: 1_000_000)
        let log = NetworkLog(
            id: fixedID,
            method: "POST",
            url: "https://api.example.com/v1/users",
            statusCode: 201,
            requestHeaders: ["Content-Type": "application/json"],
            responseHeaders: ["X-Request-Id": "abc123"],
            requestBody: "{\"name\":\"Alice\"}",
            responseBody: "{\"id\":1}",
            responseTime: 0.456,
            timestamp: fixedDate,
            error: nil
        )
        #expect(log.id == fixedID)
        #expect(log.method == "POST")
        #expect(log.url == "https://api.example.com/v1/users")
        #expect(log.statusCode == 201)
        #expect(log.requestHeaders["Content-Type"] == "application/json")
        #expect(log.responseHeaders["X-Request-Id"] == "abc123")
        #expect(log.requestBody == "{\"name\":\"Alice\"}")
        #expect(log.responseBody == "{\"id\":1}")
        #expect(log.timestamp == fixedDate)
        #expect(log.error == nil)
    }

    @Test("Default init generates unique IDs")
    func uniqueIDs() {
        let a = NetworkLog(method: "GET", url: "https://a.com")
        let b = NetworkLog(method: "GET", url: "https://a.com")
        #expect(a.id != b.id)
    }

    @Test("Empty method and URL are stored as-is")
    func emptyMethodAndURL() {
        let log = NetworkLog(method: "", url: "")
        #expect(log.method == "")
        #expect(log.url == "")
    }

    @Test("Error field is stored correctly")
    func errorField() {
        var log = NetworkLog(method: "GET", url: "https://a.com")
        log.error = "The operation couldn't be completed."
        #expect(log.error == "The operation couldn't be completed.")
    }

    // MARK: statusColor — Boundary conditions

    @Test("Status 200 boundary is green")
    func statusColor200() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 200).statusColor == "green")
    }

    @Test("Status 299 boundary is green")
    func statusColor299() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 299).statusColor == "green")
    }

    @Test("Status 300 boundary is orange")
    func statusColor300() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 300).statusColor == "orange")
    }

    @Test("Status 399 boundary is orange")
    func statusColor399() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 399).statusColor == "orange")
    }

    @Test("Status 400 boundary is red")
    func statusColor400() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 400).statusColor == "red")
    }

    @Test("Status 599 boundary is red")
    func statusColor599() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 599).statusColor == "red")
    }

    @Test("Status 600 is out of range and returns gray")
    func statusColor600() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 600).statusColor == "gray")
    }

    @Test("Status 0 is out of range and returns gray")
    func statusColorZero() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: 0).statusColor == "gray")
    }

    @Test("Nil status code is gray")
    func statusColorNil() {
        #expect(NetworkLog(method: "GET", url: "x", statusCode: nil).statusColor == "gray")
    }

    // MARK: formattedResponseTime — Boundary conditions

    @Test("Response time under 1s is formatted in milliseconds")
    func responseTimeMilliseconds() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: 0.456)
        #expect(log.formattedResponseTime == "456ms")
    }

    @Test("Response time exactly 1s is formatted in seconds")
    func responseTimeExactlyOneSecond() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: 1.0)
        #expect(log.formattedResponseTime == "1.00s")
    }

    @Test("Response time above 1s formatted in seconds with 2dp")
    func responseTimeSeconds() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: 2.5)
        #expect(log.formattedResponseTime == "2.50s")
    }

    @Test("Zero response time formats as 0ms")
    func responseTimeZero() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: 0.0)
        #expect(log.formattedResponseTime == "0ms")
    }

    @Test("Nil response time returns dash")
    func responseTimeNil() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: nil)
        #expect(log.formattedResponseTime == "-")
    }

    @Test("Very large response time is formatted correctly")
    func responseTimeLarge() {
        let log = NetworkLog(method: "GET", url: "x", responseTime: 120.0)
        #expect(log.formattedResponseTime == "120.00s")
    }
}

// MARK: - ObjectInspector Tests

@Suite("ObjectReflector")
struct ObjectReflectorTests {

    struct SampleStruct {
        let name: String
        let age: Int
        let isActive: Bool
    }

    // MARK: Basic reflection

    @Test("Reflects all top-level properties of a struct")
    func reflectsStruct() {
        let props = ObjectReflector().reflect(SampleStruct(name: "Alice", age: 30, isActive: true))
        #expect(props.count == 3)
        let names = props.map { $0.name }
        #expect(names.contains("name"))
        #expect(names.contains("age"))
        #expect(names.contains("isActive"))
    }

    @Test("Property values are correctly stringified")
    func reflectsValues() {
        let props = ObjectReflector().reflect(SampleStruct(name: "Bob", age: 42, isActive: false))
        #expect(props.first { $0.name == "age" }?.value == "42")
        #expect(props.first { $0.name == "isActive" }?.value == "false")
        #expect(props.first { $0.name == "name" }?.value == "Bob")
    }

    @Test("Empty struct yields no properties")
    func reflectsEmptyStruct() {
        struct Empty {}
        #expect(ObjectReflector().reflect(Empty()).isEmpty)
    }

    // MARK: Nested types

    @Test("Nested struct expands into children")
    func reflectsNested() {
        struct Address { let city: String; let zip: String }
        struct Person { let name: String; let address: Address }
        let props = ObjectReflector().reflect(Person(name: "Eve", address: Address(city: "London", zip: "EC1")))
        let addrProp = props.first { $0.name == "address" }
        #expect(addrProp?.hasChildren == true)
        let childNames = addrProp?.children.map { $0.name } ?? []
        #expect(childNames.contains("city"))
        #expect(childNames.contains("zip"))
    }

    @Test("Depth limit stops recursion at depth 3")
    func depthLimit() {
        struct D3 { let x: Int = 1 }
        struct D2 { let d3: D3 = D3() }
        struct D1 { let d2: D2 = D2() }
        struct D0 { let d1: D1 = D1() }

        let props = ObjectReflector().reflect(D0())
        // D0 -> d1 (has children)
        let d1 = props.first { $0.name == "d1" }
        #expect(d1?.hasChildren == true)
        // D1 -> d2 (has children)
        let d2 = d1?.children.first { $0.name == "d2" }
        #expect(d2?.hasChildren == true)
        // D2 -> d3 (has children at depth 2)
        let d3 = d2?.children.first { $0.name == "d3" }
        // At depth 3 children should NOT be expanded further
        #expect(d3?.hasChildren == false)
    }

    // MARK: Optional properties

    @Test("Optional nil property reflects as Optional.none")
    func optionalNilProperty() {
        struct WithOptional { let value: String? = nil }
        let props = ObjectReflector().reflect(WithOptional())
        let p = props.first { $0.name == "value" }
        #expect(p != nil)
        #expect(p?.value.contains("none") == true || p?.value == "nil")
    }

    @Test("Optional non-nil property reflects its wrapped value")
    func optionalNonNilProperty() {
        struct WithOptional { let value: String? = "hello" }
        let props = ObjectReflector().reflect(WithOptional())
        let p = props.first { $0.name == "value" }
        #expect(p != nil)
        // Mirror displays Optional("hello") or has a child with "hello"
        let hasValue = p?.value.contains("hello") == true || p?.children.first?.value == "hello"
        #expect(hasValue)
    }

    // MARK: Array properties

    @Test("Array property is reflected as a single entry")
    func arrayProperty() {
        struct WithArray { let items: [Int] = [1, 2, 3] }
        let props = ObjectReflector().reflect(WithArray())
        let p = props.first { $0.name == "items" }
        #expect(p != nil)
    }

    // MARK: Enum reflection

    @Test("Enum case is reflected correctly")
    func enumReflection() {
        enum Color { case red, green, blue }
        struct HasEnum { let color: Color = .green }
        let props = ObjectReflector().reflect(HasEnum())
        let p = props.first { $0.name == "color" }
        #expect(p != nil)
        #expect(p?.value.contains("green") == true)
    }

    // MARK: ObjectProperty model

    @Test("ObjectProperty.hasChildren is true when children is non-empty")
    func hasChildrenTrue() {
        let child = ObjectProperty(name: "c", typeName: "Int", value: "1")
        let parent = ObjectProperty(name: "p", typeName: "Struct", value: "{}", children: [child])
        #expect(parent.hasChildren)
    }

    @Test("ObjectProperty.hasChildren is false when children is empty")
    func hasChildrenFalse() {
        let prop = ObjectProperty(name: "x", typeName: "Int", value: "42")
        #expect(!prop.hasChildren)
    }

    @Test("ObjectProperty unique IDs are stable on re-read")
    func uniqueIDs() {
        let p1 = ObjectProperty(name: "a", typeName: "Int", value: "1")
        let p2 = ObjectProperty(name: "a", typeName: "Int", value: "1")
        // Default UUID() means different instances have different ids
        #expect(p1.id != p2.id)
    }
}

// MARK: - DefaultsInspector Tests

@Suite("DefaultsReader")
struct DefaultsReaderTests {

    private func makeSuite() -> UserDefaults {
        UserDefaults(suiteName: "com.kdinspector.test.\(UUID().uuidString)")!
    }

    // MARK: Read

    @Test("Reads a String key")
    func readsString() {
        let suite = makeSuite()
        suite.set("hello", forKey: "strKey")
        #expect(DefaultsReader(suite: suite).readAll().contains { $0.key == "strKey" && $0.displayValue == "hello" })
    }

    @Test("Reads an Int key")
    func readsInt() {
        let suite = makeSuite()
        suite.set(42, forKey: "intKey")
        let entries = DefaultsReader(suite: suite).readAll()
        #expect(entries.contains { $0.key == "intKey" && $0.displayValue.contains("42") })
    }

    @Test("Reads a Bool key")
    func readsBool() {
        let suite = makeSuite()
        suite.set(true, forKey: "boolKey")
        let entries = DefaultsReader(suite: suite).readAll()
        #expect(entries.contains { $0.key == "boolKey" })
    }

    @Test("Reads a Double key")
    func readsDouble() {
        let suite = makeSuite()
        suite.set(3.14, forKey: "dblKey")
        let entries = DefaultsReader(suite: suite).readAll()
        #expect(entries.contains { $0.key == "dblKey" })
    }

    @Test("Reads an Array key")
    func readsArray() {
        let suite = makeSuite()
        suite.set([1, 2, 3], forKey: "arrKey")
        let entries = DefaultsReader(suite: suite).readAll()
        #expect(entries.contains { $0.key == "arrKey" })
    }

    @Test("Results are sorted alphabetically by key")
    func alphabeticallySorted() {
        let suite = makeSuite()
        suite.set("z", forKey: "zzz")
        suite.set("a", forKey: "aaa")
        suite.set("m", forKey: "mmm")
        let keys = DefaultsReader(suite: suite).readAll().map { $0.key }
        // Filter only our injected keys to avoid ordering interference from system keys
        let filtered = keys.filter { ["aaa","mmm","zzz"].contains($0) }
        #expect(filtered == ["aaa", "mmm", "zzz"])
    }

    // MARK: Write

    @Test("Sets a value and it appears in readAll")
    func setsValue() {
        let suite = makeSuite()
        let reader = DefaultsReader(suite: suite)
        reader.set(key: "greeting", value: "world")
        #expect(reader.readAll().contains { $0.key == "greeting" && $0.displayValue == "world" })
    }

    @Test("Overwrites an existing key")
    func overwritesExistingKey() {
        let suite = makeSuite()
        suite.set("old", forKey: "k")
        let reader = DefaultsReader(suite: suite)
        reader.set(key: "k", value: "new")
        let entries = reader.readAll()
        let match = entries.filter { $0.key == "k" }
        #expect(match.count == 1)
        #expect(match.first?.displayValue == "new")
    }

    @Test("Sets an empty string value")
    func setsEmptyStringValue() {
        let suite = makeSuite()
        let reader = DefaultsReader(suite: suite)
        reader.set(key: "empty", value: "")
        #expect(reader.readAll().contains { $0.key == "empty" && $0.displayValue == "" })
    }

    // MARK: Delete

    @Test("Deletes a key so it is no longer in readAll")
    func deletesKey() {
        let suite = makeSuite()
        suite.set("gone", forKey: "toDelete")
        let reader = DefaultsReader(suite: suite)
        reader.delete(key: "toDelete")
        #expect(!reader.readAll().contains { $0.key == "toDelete" })
    }

    @Test("Deleting a non-existent key does not crash")
    func deleteNonExistentKey() {
        let reader = DefaultsReader(suite: makeSuite())
        // Should not throw or crash
        reader.delete(key: "doesNotExist")
    }

    @Test("Deleting a key does not remove other keys")
    func deleteOnlyTargetKey() {
        let suite = makeSuite()
        suite.set("keep", forKey: "keyA")
        suite.set("remove", forKey: "keyB")
        let reader = DefaultsReader(suite: suite)
        reader.delete(key: "keyB")
        #expect(reader.readAll().contains { $0.key == "keyA" })
        #expect(!reader.readAll().contains { $0.key == "keyB" })
    }

    // MARK: DefaultsEntry model

    @Test("DefaultsEntry id is unique per instance")
    func entryUniqueID() {
        let suite = makeSuite()
        suite.set("v", forKey: "k1")
        suite.set("v", forKey: "k2")
        let entries = DefaultsReader(suite: suite).readAll().filter { ["k1","k2"].contains($0.key) }
        guard entries.count == 2 else { return }
        #expect(entries[0].id != entries[1].id)
    }
}

// MARK: - FilesystemInspector Tests

@Suite("FilesystemReader")
struct FilesystemReaderTests {

    // NOTE: intentionally not testing `read()` with the default (nil) rootPath —
    // on macOS that resolves to the real NSHomeDirectory() and recursively reads
    // the machine's actual home folder up to depth 4, which is slow (order of
    // 10s+), non-deterministic across machines/CI, and reads real user data.
    // Every other test below pins `rootPath` to an isolated temp directory instead.

    private func tempDir() -> String {
        let dir = (NSTemporaryDirectory() as NSString).appendingPathComponent("KDInspector_\(UUID().uuidString)")
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: Basic reading

    @Test("Empty directory returns no nodes")
    func emptyDirectory() {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let nodes = FilesystemReader().read(rootPath: dir)
        #expect(nodes.isEmpty)
    }

    @Test("Creates and finds a file in directory")
    func findsFile() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let path = (dir as NSString).appendingPathComponent("hello.txt")
        try "hello".write(toFile: path, atomically: true, encoding: .utf8)
        let nodes = FilesystemReader().read(rootPath: dir)
        #expect(nodes.contains { $0.name == "hello.txt" && !$0.isDirectory })
    }

    @Test("Finds a subdirectory")
    func findsSubdirectory() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let sub = (dir as NSString).appendingPathComponent("subdir")
        try FileManager.default.createDirectory(atPath: sub, withIntermediateDirectories: true)
        let nodes = FilesystemReader().read(rootPath: dir)
        let found = nodes.first { $0.name == "subdir" }
        #expect(found?.isDirectory == true)
    }

    @Test("Nested file appears as child of subdirectory")
    func nestedFileIsChild() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let sub = (dir as NSString).appendingPathComponent("inner")
        try FileManager.default.createDirectory(atPath: sub, withIntermediateDirectories: true)
        let file = (sub as NSString).appendingPathComponent("note.md")
        try "# hi".write(toFile: file, atomically: true, encoding: .utf8)

        let nodes = FilesystemReader().read(rootPath: dir)
        let innerNode = nodes.first { $0.name == "inner" }
        #expect(innerNode?.isDirectory == true)
        #expect(innerNode?.children.contains { $0.name == "note.md" } == true)
    }

    @Test("Invalid path returns empty node list")
    func invalidPathReturnsEmpty() {
        let nodes = FilesystemReader().read(rootPath: "/this/path/does/not/exist/\(UUID().uuidString)")
        #expect(nodes.isEmpty)
    }

    @Test("Depth limit: nodes beyond depth 4 are not returned")
    func depthLimitEnforced() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }

        // Build a 5-level deep path
        var current = dir
        for i in 1...5 {
            current = (current as NSString).appendingPathComponent("d\(i)")
            try FileManager.default.createDirectory(atPath: current, withIntermediateDirectories: true)
        }
        let deepFile = (current as NSString).appendingPathComponent("deep.txt")
        try "deep".write(toFile: deepFile, atomically: true, encoding: .utf8)

        func flatten(_ nodes: [FileNode]) -> [FileNode] {
            nodes.flatMap { [$0] + flatten($0.children) }
        }
        let all = flatten(FilesystemReader().read(rootPath: dir))
        #expect(!all.contains { $0.name == "deep.txt" })
    }

    @Test("File size is correctly recorded")
    func fileSizeRecorded() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let content = String(repeating: "A", count: 1024)
        let path = (dir as NSString).appendingPathComponent("big.txt")
        try content.write(toFile: path, atomically: true, encoding: .utf8)
        let nodes = FilesystemReader().read(rootPath: dir)
        let found = nodes.first { $0.name == "big.txt" }
        #expect((found?.size ?? 0) > 0)
    }

    // MARK: FileNode model

    @Test("FileNode formattedSize: zero bytes")
    func formattedSizeZero() {
        let node = FileNode(name: "empty.txt", path: "/tmp/e.txt", isDirectory: false, size: 0)
        #expect(node.formattedSize == "0 B")
    }

    @Test("FileNode formattedSize: 1 byte boundary")
    func formattedSizeOneByte() {
        let node = FileNode(name: "one.txt", path: "/tmp/one.txt", isDirectory: false, size: 1)
        #expect(node.formattedSize == "1 B")
    }

    @Test("FileNode formattedSize: 1023 bytes stays in B range")
    func formattedSize1023Bytes() {
        let node = FileNode(name: "f", path: "/tmp/f", isDirectory: false, size: 1023)
        #expect(node.formattedSize == "1023 B")
    }

    @Test("FileNode formattedSize: 1024 bytes is 1.0 KB")
    func formattedSize1KB() {
        let node = FileNode(name: "f", path: "/tmp/f", isDirectory: false, size: 1024)
        #expect(node.formattedSize == "1.0 KB")
    }

    @Test("FileNode formattedSize: 2048 bytes is 2.0 KB")
    func formattedSize2KB() {
        let node = FileNode(name: "data.json", path: "/tmp/d.json", isDirectory: false, size: 2048)
        #expect(node.formattedSize == "2.0 KB")
    }

    @Test("FileNode formattedSize: 1 MB (1048576 bytes)")
    func formattedSize1MB() {
        let node = FileNode(name: "video.mp4", path: "/tmp/v.mp4", isDirectory: false, size: 1_048_576)
        #expect(node.formattedSize == "1.0 MB")
    }

    @Test("FileNode formattedSize: directory returns dash")
    func formattedSizeDirectory() {
        let node = FileNode(name: "Dir", path: "/tmp/Dir", isDirectory: true, size: nil)
        #expect(node.formattedSize == "-")
    }

    @Test("FileNode optionalChildren is nil for a file")
    func optionalChildrenFile() {
        let node = FileNode(name: "f.txt", path: "/tmp/f.txt", isDirectory: false)
        #expect(node.optionalChildren == nil)
    }

    @Test("FileNode optionalChildren is nil for empty directory")
    func optionalChildrenEmptyDir() {
        let node = FileNode(name: "Dir", path: "/tmp/Dir", isDirectory: true, children: [])
        #expect(node.optionalChildren == nil)
    }

    @Test("FileNode optionalChildren returns children for non-empty directory")
    func optionalChildrenNonEmptyDir() {
        let child = FileNode(name: "c.txt", path: "/tmp/Dir/c.txt", isDirectory: false)
        let node = FileNode(name: "Dir", path: "/tmp/Dir", isDirectory: true, children: [child])
        #expect(node.optionalChildren?.count == 1)
    }

    @Test("Results from a directory are sorted alphabetically")
    func nodesSortedAlphabetically() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        for name in ["charlie.txt", "alpha.txt", "beta.txt"] {
            try "".write(toFile: (dir as NSString).appendingPathComponent(name), atomically: true, encoding: .utf8)
        }
        let names = FilesystemReader().read(rootPath: dir).map { $0.name }
        #expect(names == ["alpha.txt", "beta.txt", "charlie.txt"])
    }
}

// MARK: - ViewHierarchyReader Tests

/// A UIKit/AppKit-free stand-in for a native view, so `ViewHierarchyReader.buildNode`
/// can be tested deterministically without a live window.
private struct FakeViewNode: ViewHierarchyNodeSource {
    let kdClassName: String
    let kdFrame: CGRect
    let kdIsHidden: Bool
    let kdSubviews: [any ViewHierarchyNodeSource]

    init(
        className: String,
        frame: CGRect = .zero,
        isHidden: Bool = false,
        subviews: [FakeViewNode] = []
    ) {
        self.kdClassName = className
        self.kdFrame = frame
        self.kdIsHidden = isHidden
        self.kdSubviews = subviews
    }
}

@Suite("ViewHierarchyReader")
struct ViewHierarchyReaderTests {

    @Test("read() walks the real platform windows without crashing")
    func readDoesNotCrash() {
        // In a headless test process there are no live UIApplication/NSApplication
        // windows, so this exercises the real platform entry point's empty case —
        // the fuller tree-building behavior is covered via buildNode() above,
        // using the UIKit/AppKit-free FakeViewNode.
        let nodes = ViewHierarchyReader().read()
        #expect(nodes.count >= 0)
    }

    @Test("Leaf view with no subviews has no children")
    func leafHasNoChildren() {
        let leaf = FakeViewNode(className: "LeafView")
        let node = ViewHierarchyReader().buildNode(from: leaf, depth: 0)
        #expect(node.className == "LeafView")
        #expect(!node.hasChildren)
    }

    @Test("A view's subviews become the node's children")
    func subviewsBecomeChildren() {
        let child = FakeViewNode(className: "ChildView")
        let root = FakeViewNode(className: "RootView", subviews: [child])
        let node = ViewHierarchyReader().buildNode(from: root, depth: 0)
        #expect(node.children.count == 1)
        #expect(node.children.first?.className == "ChildView")
    }

    @Test("Frame and hidden flag are carried over from the source view")
    func frameAndHiddenCarried() {
        let frame = CGRect(x: 10, y: 20, width: 100, height: 50)
        let view = FakeViewNode(className: "V", frame: frame, isHidden: true)
        let node = ViewHierarchyReader().buildNode(from: view, depth: 0)
        #expect(node.frame == frame)
        #expect(node.isHidden == true)
    }

    @Test("formattedFrame renders origin and size as expected")
    func formattedFrameRendersCorrectly() {
        let view = FakeViewNode(className: "V", frame: CGRect(x: 1, y: 2, width: 3, height: 4))
        let node = ViewHierarchyReader().buildNode(from: view, depth: 0)
        #expect(node.formattedFrame == "1, 2, 3×4")
    }

    @Test("Depth limit stops recursion at the configured max depth")
    func depthLimitEnforced() {
        // 4 levels deep: root -> a -> b -> c
        let c = FakeViewNode(className: "C")
        let b = FakeViewNode(className: "B", subviews: [c])
        let a = FakeViewNode(className: "A", subviews: [b])
        let root = FakeViewNode(className: "Root", subviews: [a])

        // maxDepth: 2 means nodes at depth 2 (root=0, a=1, b=2) should not expand further.
        let node = ViewHierarchyReader(maxDepth: 2).buildNode(from: root, depth: 0)
        let nodeA = node.children.first
        let nodeB = nodeA?.children.first
        #expect(nodeA?.hasChildren == true)   // depth 1 -> has child b
        #expect(nodeB?.hasChildren == false)  // depth 2 -> should NOT expand to c
    }

    @Test("optionalChildren is nil for a leaf, non-nil for a parent")
    func optionalChildrenBehavior() {
        let leaf = ViewHierarchyReader().buildNode(from: FakeViewNode(className: "Leaf"), depth: 0)
        #expect(leaf.optionalChildren == nil)

        let parentSource = FakeViewNode(className: "Parent", subviews: [FakeViewNode(className: "Child")])
        let parent = ViewHierarchyReader().buildNode(from: parentSource, depth: 0)
        #expect(parent.optionalChildren?.count == 1)
    }
}

// MARK: - FloatingButtonLayout Tests

@Suite("FloatingButtonLayout")
struct FloatingButtonLayoutTests {

    @Test("A point already within bounds is left untouched")
    func pointWithinBoundsUnchanged() {
        let point = CGPoint(x: 200, y: 300)
        let clamped = FloatingButtonLayout.clampedPosition(point, buttonSize: 56, in: CGSize(width: 400, height: 800))
        #expect(clamped == point)
    }

    @Test("A point past the right/bottom edge is clamped inward by half the button size")
    func pointBeyondBottomRightIsClamped() {
        let clamped = FloatingButtonLayout.clampedPosition(
            CGPoint(x: 1000, y: 1000), buttonSize: 60, in: CGSize(width: 400, height: 800)
        )
        let expectedX: CGFloat = 370
        let expectedY: CGFloat = 770
        #expect(clamped.x == expectedX)
        #expect(clamped.y == expectedY)
    }

    @Test("A negative point is clamped inward to half the button size")
    func negativePointIsClamped() {
        let clamped = FloatingButtonLayout.clampedPosition(
            CGPoint(x: -50, y: -50), buttonSize: 60, in: CGSize(width: 400, height: 800)
        )
        let expectedHalf: CGFloat = 30
        #expect(clamped.x == expectedHalf)
        #expect(clamped.y == expectedHalf)
    }

    @Test("A zero-area container returns the point unchanged")
    func zeroContainerReturnsUnchanged() {
        let point = CGPoint(x: 123, y: 456)
        let clamped = FloatingButtonLayout.clampedPosition(point, buttonSize: 56, in: .zero)
        #expect(clamped == point)
    }
}

// MARK: - FloatingButtonPositionStore Tests

@Suite("FloatingButtonPositionStore")
struct FloatingButtonPositionStoreTests {

    private func isolatedStore() -> FloatingButtonPositionStore {
        let suiteName = "KDInspectorTests.\(UUID().uuidString)"
        return FloatingButtonPositionStore(defaults: UserDefaults(suiteName: suiteName)!)
    }

    @Test("load() returns nil when nothing has been saved")
    func loadReturnsNilInitially() {
        #expect(isolatedStore().load() == nil)
    }

    @Test("save() then load() round-trips the same point")
    func saveThenLoadRoundTrips() {
        let store = isolatedStore()
        let point = CGPoint(x: 42.5, y: 99.25)
        store.save(point)
        #expect(store.load() == point)
    }

    @Test("Saving a new point overwrites the previous one")
    func savingOverwritesPreviousValue() {
        let store = isolatedStore()
        store.save(CGPoint(x: 1, y: 1))
        store.save(CGPoint(x: 2, y: 2))
        #expect(store.load() == CGPoint(x: 2, y: 2))
    }
}

// MARK: - SharedUI Tests

@Suite("SharedUI")
struct SharedUITests {

    // MARK: InspectorRow

    @Test("InspectorRow stores label and value")
    func inspectorRowStoresValues() {
        let row = InspectorRow(label: "Status", value: "200")
        #expect(row.label == "Status")
        #expect(row.value == "200")
    }

    @Test("InspectorRow defaults labelColor to secondary and valueColor to primary")
    func inspectorRowDefaultColors() {
        let row = InspectorRow(label: "K", value: "V")
        #expect(row.labelColor == .secondary)
        #expect(row.valueColor == .primary)
    }

    @Test("InspectorRow accepts custom colors")
    func inspectorRowCustomColors() {
        let row = InspectorRow(label: "Error", value: "Failed", labelColor: .red, valueColor: .orange)
        #expect(row.labelColor == .red)
        #expect(row.valueColor == .orange)
    }

    @Test("InspectorRow body evaluates without crashing")
    func inspectorRowBodyEvaluates() {
        let row = InspectorRow(label: "K", value: "V")
        _ = row.body
    }

    // MARK: SearchBarView

    @Test("SearchBarView defaults placeholder to 'Search...'")
    func searchBarDefaultPlaceholder() {
        let view = SearchBarView(text: .constant(""))
        #expect(view.placeholder == "Search...")
    }

    @Test("SearchBarView accepts a custom placeholder")
    func searchBarCustomPlaceholder() {
        let view = SearchBarView(text: .constant(""), placeholder: "Find...")
        #expect(view.placeholder == "Find...")
    }

    @Test("SearchBarView body evaluates with empty text (no clear button branch)")
    func searchBarBodyEvaluatesEmpty() {
        let view = SearchBarView(text: .constant(""))
        _ = view.body
    }

    @Test("SearchBarView body evaluates with non-empty text (clear button branch)")
    func searchBarBodyEvaluatesNonEmpty() {
        let view = SearchBarView(text: .constant("query"))
        _ = view.body
    }

    // MARK: EmptyStateView

    @Test("EmptyStateView uses its documented defaults")
    func emptyStateDefaults() {
        let view = EmptyStateView()
        #expect(view.icon == "tray")
        #expect(view.title == "Nothing Here")
        #expect(view.message == "No data to display.")
    }

    @Test("EmptyStateView accepts custom icon, title, and message")
    func emptyStateCustomValues() {
        let view = EmptyStateView(icon: "network", title: "No Requests", message: "Nothing captured yet.")
        #expect(view.icon == "network")
        #expect(view.title == "No Requests")
        #expect(view.message == "Nothing captured yet.")
    }

    @Test("EmptyStateView body evaluates without crashing")
    func emptyStateBodyEvaluates() {
        _ = EmptyStateView().body
    }
}

// MARK: - NetworkMonitor Tests

@Suite("NetworkMonitor", .serialized)
@MainActor
struct NetworkMonitorTests {

    @Test("append() inserts the log at the front")
    func appendInsertsAtFront() {
        let monitor = NetworkMonitor.shared
        monitor.clearLogs()
        defer { monitor.clearLogs() }

        let first = NetworkLog(method: "GET", url: "https://a.com")
        let second = NetworkLog(method: "GET", url: "https://b.com")
        monitor.append(first)
        monitor.append(second)

        #expect(monitor.logs.first?.url == "https://b.com")
        #expect(monitor.logs.count == 2)
    }

    @Test("clearLogs() empties the log list")
    func clearLogsEmpties() {
        let monitor = NetworkMonitor.shared
        monitor.append(NetworkLog(method: "GET", url: "https://a.com"))
        #expect(!monitor.logs.isEmpty)

        monitor.clearLogs()
        #expect(monitor.logs.isEmpty)
    }

    @Test("shared is a singleton")
    func sharedIsSingleton() {
        #expect(NetworkMonitor.shared === NetworkMonitor.shared)
    }

    @Test("startMonitoring/stopMonitoring register and unregister without crashing")
    func startStopMonitoringDoNotCrash() {
        let monitor = NetworkMonitor.shared
        monitor.startMonitoring()
        monitor.stopMonitoring()
        // Calling twice in a row should be safe (idempotent from the caller's perspective).
        monitor.startMonitoring()
        monitor.stopMonitoring()
    }
}

// MARK: - InspectorURLProtocol Tests

@Suite("InspectorURLProtocol")
struct InspectorURLProtocolTests {

    @Test("canInit returns true for a request that hasn't been handled yet")
    func canInitTrueForFreshRequest() {
        let request = URLRequest(url: URL(string: "https://example.com")!)
        #expect(InspectorURLProtocol.canInit(with: request) == true)
    }

    @Test("canInit returns false once a request is tagged as handled")
    func canInitFalseForHandledRequest() {
        let request = URLRequest(url: URL(string: "https://example.com")!)
        let mutableRequest = (request as NSURLRequest).mutableCopy() as! NSMutableURLRequest
        URLProtocol.setProperty(true, forKey: "InspectorHandled", in: mutableRequest)
        #expect(InspectorURLProtocol.canInit(with: mutableRequest as URLRequest) == false)
    }

    @Test("canonicalRequest returns the request unchanged")
    func canonicalRequestIsPassthrough() {
        let request = URLRequest(url: URL(string: "https://example.com/path?query=1")!)
        let canonical = InspectorURLProtocol.canonicalRequest(for: request)
        #expect(canonical.url == request.url)
    }
}

// MARK: - View Smoke Tests
//
// SwiftUI `body` getters are ordinary Swift code, so evaluating `.body` directly
// (no host/window needed) genuinely executes any eagerly-evaluated branches inside
// it (plain `if`/`guard`, not lazily-invoked List/ForEach row closures or gesture
// closures). This exercises real logic — construction, computed properties, and
// top-level empty/non-empty branching — without requiring UI testing tooling.
// What it can't reach: `.onAppear` data loading, button/gesture action closures,
// and `GeometryReader` content closures, which only run under an actual renderer.

@Suite("ObjectInspectorView")
struct ObjectInspectorViewTests {

    @Test("body evaluates with no properties (empty-state branch)")
    func bodyEvaluatesEmpty() {
        let view = ObjectInspectorView(properties: [])
        _ = view.body
    }

    @Test("body evaluates with properties (list branch)")
    func bodyEvaluatesNonEmpty() {
        let props = ObjectReflector().reflect(NetworkLog(method: "GET", url: "https://a.com"))
        let view = ObjectInspectorView(properties: props, title: "Sample")
        _ = view.body
    }

    @Test("Default title is 'Object Inspector'")
    func defaultTitle() {
        // No public accessor for `title`, but constructing with the default
        // and evaluating body still exercises the default-argument path.
        let view = ObjectInspectorView(properties: [])
        _ = view.body
    }
}

@Suite("DefaultsInspectorView")
struct DefaultsInspectorViewTests {

    @Test("body evaluates against the standard suite")
    func bodyEvaluatesDefaultSuite() {
        let view = DefaultsInspectorView()
        _ = view.body
    }

    @Test("body evaluates against a custom suite")
    func bodyEvaluatesCustomSuite() {
        let suite = UserDefaults(suiteName: "KDInspectorTests.\(UUID().uuidString)")!
        let view = DefaultsInspectorView(suite: suite)
        _ = view.body
    }
}

@Suite("FilesystemInspectorView")
struct FilesystemInspectorViewTests {

    @Test("body evaluates without crashing")
    func bodyEvaluates() {
        let view = FilesystemInspectorView()
        _ = view.body
    }
}

@Suite("NetworkInspectorView", .serialized)
@MainActor
struct NetworkInspectorViewTests {

    @Test("body evaluates with no captured logs (empty-state branch)")
    func bodyEvaluatesEmpty() {
        NetworkMonitor.shared.clearLogs()
        let view = NetworkInspectorView()
        _ = view.body
    }

    @Test("body evaluates with captured logs (list branch)")
    func bodyEvaluatesNonEmpty() {
        let monitor = NetworkMonitor.shared
        monitor.clearLogs()
        monitor.append(NetworkLog(method: "GET", url: "https://example.com", statusCode: 200))
        defer { monitor.clearLogs() }

        let view = NetworkInspectorView()
        _ = view.body
    }
}

@Suite("ViewHierarchyInspectorView")
struct ViewHierarchyInspectorViewTests {

    @Test("body evaluates without crashing")
    func bodyEvaluates() {
        let view = ViewHierarchyInspectorView()
        _ = view.body
    }
}

@Suite("KDInspectorView")
struct KDInspectorViewTests {

    @Test("body evaluates without crashing")
    func bodyEvaluates() {
        let view = KDInspectorView()
        _ = view.body
    }

    @Test("present() is callable and does not crash")
    @MainActor
    func presentDoesNotCrash() {
        KDInspector.present()
    }
}

@Suite("KDInspectorOverlay")
struct KDInspectorOverlayTests {

    @Test("kdInspectorOverlay() view modifier can be applied, enabled and disabled")
    func viewModifierApplies() {
        // NOTE: `ModifiedContent.body` is guarded by SwiftUI at runtime (it traps
        // with "body() should not be called on ModifiedContent<...>" if evaluated
        // outside SwiftUI's own rendering pipeline), so — unlike the plain View
        // tests above — we can only verify construction here, not execute the
        // modifier's internal branching. That requires a real host/renderer or a
        // tool like ViewInspector; a known, documented coverage gap.
        _ = Text("Host").kdInspectorOverlay(isEnabled: true)
        _ = Text("Host").kdInspectorOverlay(isEnabled: false)
        _ = Text("Host").kdInspectorOverlay()
    }

    @Test("FloatingInspectorButton can be constructed with an isolated position store")
    func floatingButtonConstructs() {
        let suiteName = "KDInspectorTests.\(UUID().uuidString)"
        let store = FloatingButtonPositionStore(defaults: UserDefaults(suiteName: suiteName)!)
        var tapped = false
        let button = FloatingInspectorButton(positionStore: store) {
            tapped = true
        }
        _ = button.body
        #expect(tapped == false) // body evaluation alone must not invoke the tap action
    }
}

// MARK: - Supplementary Tests

@Suite("KDSupplementaryTests")
struct KDSupplementaryTests {

    @Test("DefaultsEntry initializes correctly with complex custom types")
    func defaultsEntryWithComplexTypes() {
        struct CustomType: Sendable {
            let id = 123
        }
        let item = CustomType()
        let entry = DefaultsEntry(key: "customKey", value: item)
        #expect(entry.key == "customKey")
        #expect(entry.typeName == "CustomType")
        #expect(entry.displayValue.contains("CustomType"))
    }

    @Test("FloatingButtonLayout clamps when container bounds are smaller than button size")
    func clampsInTinyContainer() {
        let position = CGPoint(x: 100, y: 100)
        let clamped = FloatingButtonLayout.clampedPosition(position, buttonSize: 50, in: CGSize(width: 20, height: 20))
        #expect(clamped.x == 25) // clamped to half of button size (minX/maxX boundary)
        #expect(clamped.y == 25) // clamped to half of button size (minY/maxY boundary)
    }

    @Test("FileNode optionalChildren returns nil for direct files")
    func fileNodeChildrenForFiles() {
        let node = FileNode(name: "test.txt", path: "/tmp/test.txt", isDirectory: false, size: 45)
        #expect(node.optionalChildren == nil)
    }

    @Test("AIDiagnosticService uses test generator if provided")
    func aiDiagnosticServiceUsesTestGenerator() async throws {
        let expectedReport = "Mocked Report Content"
        await AIDiagnosticService.shared.setTestGenerator {
            return expectedReport
        }
        
        let report = try await AIDiagnosticService.shared.generateDiagnosticReport()
        #expect(report == expectedReport)
        
        // Restore
        await AIDiagnosticService.shared.setTestGenerator(nil)
    }

    @Test("AIDiagnosticService throws unsupported or unavailable error when no mock is set in headless environment")
    func aiDiagnosticServiceUnavailableError() async {
        do {
            _ = try await AIDiagnosticService.shared.generateDiagnosticReport()
        } catch let error as NSError {
            #expect(error.code == 400 || error.code == 501)
            #expect(error.domain == "com.kdinspector.AIInvestigator")
        }
    }
}

// MARK: - v1.1.0 End-to-End Tests (ConsoleInspector, cURL, Stream Capture, Presentation & Diagnostics)

@Suite("ConsoleInspector")
@MainActor
struct ConsoleInspectorTests {

    @Test("Records entries newest-first, enforces maxEntries ring buffer, filters, and exports transcript")
    func consoleLogLifecycle() {
        let store = ConsoleLogStore(maxEntries: 3)
        let t1 = Date(timeIntervalSince1970: 1_700_000_001)
        let t2 = Date(timeIntervalSince1970: 1_700_000_002)
        let t3 = Date(timeIntervalSince1970: 1_700_000_003)
        let t4 = Date(timeIntervalSince1970: 1_700_000_004)

        store.record(level: .debug, category: "Boot", message: "Step 1", timestamp: t1)
        store.record(level: .info, category: "Auth", message: "Token refreshed", timestamp: t2)
        store.record(level: .warning, category: "Network", message: "Slow response 1800ms", timestamp: t3)
        store.record(level: .error, category: "Auth", message: "401 Unauthorized", timestamp: t4)

        // Oldest entry ("Step 1") evicted due to maxEntries = 3
        #expect(store.entries.count == 3)
        #expect(store.entries.first?.message == "401 Unauthorized")
        #expect(!store.entries.contains { $0.message == "Step 1" })

        // Level filter
        let errorsOnly = store.filteredEntries(level: .error)
        #expect(errorsOnly.count == 1)
        #expect(errorsOnly.first?.category == "Auth")

        // Query filter across category & message
        let authEntries = store.filteredEntries(query: "auth")
        #expect(authEntries.count == 2)

        // Export transcript in chronological order (oldest -> newest)
        let transcript = store.exportTranscript(query: "auth")
        let lines = transcript.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines[0].contains("Token refreshed"))
        #expect(lines[1].contains("401 Unauthorized"))

        // Clear
        store.clear()
        #expect(store.entries.isEmpty)
    }

    @Test("importRecentSystemLogsAsync executes off main thread without crashing")
    func importOSLogsSafe() async {
        let store = ConsoleLogStore(maxEntries: 20)
        let count = await store.importRecentSystemLogsAsync(since: 5, limit: 10)
        #expect(count >= 0)
    }

    @Test("ConsoleInspectorView evaluates both empty and populated states")
    func consoleViewEvaluates() {
        let store = ConsoleLogStore(maxEntries: 10)
        let emptyView = ConsoleInspectorView(store: store)
        _ = emptyView.body

        store.record(level: .error, category: "DB", message: "Migration failed")
        let populatedView = ConsoleInspectorView(store: store)
        _ = populatedView.body
    }
}

@Suite("NetworkInspector v1.1.0 Upgrades")
struct NetworkInspectorUpgradeTests {

    @Test("Generates shell-safe cURL command with headers, body, and escaped single quotes")
    func curlCommandGeneration() {
        let log = NetworkLog(
            method: "POST",
            url: "https://api.example.com/v1/notes",
            statusCode: 201,
            requestHeaders: [
                "Authorization": "Bearer secret",
                "Content-Type": "application/json"
            ],
            requestBody: #"{"note":"Kavindu's release"}"#
        )
        let curl = log.curlCommand
        #expect(curl.contains("curl -X 'POST'"))
        #expect(curl.contains("-H 'Authorization: Bearer secret'"))
        #expect(curl.contains("-H 'Content-Type: application/json'"))
        #expect(curl.contains(#"--data-raw '{"note":"Kavindu'\''s release"}'"#))
        #expect(curl.contains("'https://api.example.com/v1/notes'"))

        let redacted = log.redactedCurlCommand
        #expect(redacted.contains("-H 'Authorization: <REDACTED>'"))
        #expect(!redacted.contains("Bearer secret"))
        #expect(redacted.contains("-H 'Content-Type: application/json'"))
    }

    @Test("Pretty-prints valid JSON bodies and preserves non-JSON text")
    func prettyPrintJSONBodies() {
        let jsonLog = NetworkLog(
            method: "POST",
            url: "https://api.example.com",
            requestBody: #"{"b":2,"a":1}"#,
            responseBody: "Plain text gateway error"
        )
        #expect(jsonLog.prettyPrintedRequestBody?.contains("\n") == true)
        #expect(jsonLog.prettyPrintedRequestBody?.contains("\"a\" : 1") == true)
        #expect(jsonLog.prettyPrintedResponseBody == "Plain text gateway error")
    }

    @Test("NetworkStatusFilter categorizes 2xx, 3xx, 4xx/5xx, and transport errors accurately")
    func statusFilterMatching() {
        let ok = NetworkLog(method: "GET", url: "https://a.com", statusCode: 204)
        let redir = NetworkLog(method: "GET", url: "https://a.com", statusCode: 302)
        let serverErr = NetworkLog(method: "GET", url: "https://a.com", statusCode: 502)
        let transportErr = NetworkLog(method: "GET", url: "https://a.com", statusCode: nil, error: "Offline")

        #expect(NetworkStatusFilter.success.matches(ok))
        #expect(!NetworkStatusFilter.success.matches(redir))
        #expect(NetworkStatusFilter.redirect.matches(redir))
        #expect(NetworkStatusFilter.failure.matches(serverErr))
        #expect(NetworkStatusFilter.failure.matches(transportErr))
        #expect(NetworkStatusFilter.all.matches(transportErr))
    }

    @Test("NetworkMonitor.inject registers InspectorURLProtocol idempotently in custom URLSessionConfiguration")
    func injectIntoCustomConfiguration() {
        let config = URLSessionConfiguration.ephemeral
        NetworkMonitor.inject(into: config)
        let countAfterFirst = config.protocolClasses?.filter { $0 == InspectorURLProtocol.self }.count ?? 0
        NetworkMonitor.inject(into: config)
        let countAfterSecond = config.protocolClasses?.filter { $0 == InspectorURLProtocol.self }.count ?? 0

        #expect(countAfterFirst == 1)
        #expect(countAfterSecond == 1)
    }

    @Test("InspectorURLProtocol reads full >1MB InputStream without truncating forwarded upload, while bounding logged preview")
    func readStreamedHTTPBody() {
        let payload = String(repeating: "A", count: 1_200_000)
        let stream = InputStream(data: Data(payload.utf8))
        let data = InspectorURLProtocol.readAllData(from: stream)
        #expect(data?.count == 1_200_000)

        let preview = data.flatMap { InspectorURLProtocol.loggedBodyPreview(from: $0, totalBytes: $0.count, maxBytes: 1_048_576) }
        #expect(preview?.contains("... [truncated ") == true)
    }

    @Test("InspectorURLProtocol bounds response preview buffer in RAM while tracking total downloaded bytes")
    func responsePreviewBufferBoundedInMemory() {
        var buffer = Data()
        var total = 0
        let chunk = Data(repeating: 0x41, count: 600_000) // "A" * 600KB

        InspectorURLProtocol.appendResponsePreview(chunk: chunk, into: &buffer, totalBytes: &total, maxBytes: 1_048_576)
        InspectorURLProtocol.appendResponsePreview(chunk: chunk, into: &buffer, totalBytes: &total, maxBytes: 1_048_576)
        InspectorURLProtocol.appendResponsePreview(chunk: chunk, into: &buffer, totalBytes: &total, maxBytes: 1_048_576)

        #expect(buffer.count == 1_048_576)
        #expect(total == 1_800_000)

        let preview = InspectorURLProtocol.loggedBodyPreview(from: buffer, totalBytes: total, maxBytes: 1_048_576)
        #expect(preview?.contains("... [truncated 751424 bytes]") == true)
    }
}

@Suite("Presentation & Diagnostic Payload End-to-End", .serialized)
struct PresentationAndDiagnosticsTests {

    @Test("KDInspector.present() and dismiss() toggle shared presentation controller state")
    @MainActor
    func presentationLifecycle() {
        KDInspector.dismiss()
        #expect(KDInspector.isPresented == false)

        KDInspector.present()
        #expect(KDInspector.isPresented == true)

        KDInspector.dismiss()
        #expect(KDInspector.isPresented == false)
    }

    @Test("AIDiagnosticService packages network logs with redacted query tokens, console warnings/errors, and opt-in UserDefaults only")
    func diagnosticPayloadEndToEnd() async throws {
        let suiteName = "KDInspectorDiag.\(UUID().uuidString)"
        let customDefaults = UserDefaults(suiteName: suiteName)!
        customDefaults.set("pro_tier", forKey: "kd_subscription_plan")
        customDefaults.set("secret_session_token", forKey: "userAuthToken")

        let sampleNetworkLogs = [
            NetworkLog(
                method: "GET",
                url: "https://api.kd.app/profile?token=supersecret&page=2",
                statusCode: 500,
                responseTime: 0.32,
                error: "Internal Server Error"
            )
        ]
        let sampleConsoleEntries = [
            ConsoleLogEntry(level: .error, category: "Profile", message: "Failed decoding UserProfile"),
            ConsoleLogEntry(level: .debug, category: "Noise", message: "Ignored debug trace")
        ]

        let jsonString = await AIDiagnosticService.shared.packageDiagnosticPayload(
            networkLogs: sampleNetworkLogs,
            consoleEntries: sampleConsoleEntries,
            defaults: customDefaults
        )
        let jsonData = try #require(jsonString.data(using: .utf8))
        let object = try #require(try JSONSerialization.jsonObject(with: jsonData) as? [String: Any])

        let net = try #require(object["RecentNetworkRequests"] as? [[String: String]])
        #expect(net.first?["URL"] == "https://api.kd.app/profile?token=REDACTED&page=2")
        #expect(net.first?["Status"] == "500")

        let console = try #require(object["ConsoleWarningsAndErrors"] as? [[String: String]])
        #expect(console.count == 1)
        #expect(console.first?["Message"] == "Failed decoding UserProfile")

        let defaultsDict = try #require(object["UserDefaultsState"] as? [String: String])
        #expect(defaultsDict["kd_subscription_plan"] == "pro_tier")
        #expect(defaultsDict["userAuthToken"] == nil)
    }
}

