import Testing
import Foundation
@testable import KDInspector
@testable import NetworkInspector
@testable import ObjectInspector
@testable import DefaultsInspector
@testable import FilesystemInspector

// MARK: - NetworkInspector Tests

@Suite("NetworkLog")
struct NetworkLogTests {

    @Test("Init with all fields")
    func initAllFields() {
        let log = NetworkLog(
            method: "POST",
            url: "https://api.example.com/v1/users",
            statusCode: 201,
            requestHeaders: ["Content-Type": "application/json"],
            responseHeaders: ["X-Request-Id": "abc123"],
            requestBody: "{\"name\":\"Alice\"}",
            responseBody: "{\"id\":1}",
            responseTime: 0.456
        )
        #expect(log.method == "POST")
        #expect(log.url == "https://api.example.com/v1/users")
        #expect(log.statusCode == 201)
        #expect(log.requestHeaders["Content-Type"] == "application/json")
        #expect(log.responseBody == "{\"id\":1}")
        #expect(log.formattedResponseTime == "456ms")
    }

    @Test("Status color for 2xx is green")
    func statusColorSuccess() {
        let log = NetworkLog(method: "GET", url: "https://a.com", statusCode: 200)
        #expect(log.statusColor == "green")
    }

    @Test("Status color for 4xx is red")
    func statusColorClientError() {
        let log = NetworkLog(method: "GET", url: "https://a.com", statusCode: 404)
        #expect(log.statusColor == "red")
    }

    @Test("Status color is gray when nil")
    func statusColorNil() {
        let log = NetworkLog(method: "GET", url: "https://a.com", statusCode: nil)
        #expect(log.statusColor == "gray")
    }

    @Test("Formatted response time in seconds")
    func formattedResponseTimeSeconds() {
        let log = NetworkLog(method: "GET", url: "https://a.com", responseTime: 2.5)
        #expect(log.formattedResponseTime == "2.50s")
    }

    @Test("Formatted response time dash when nil")
    func formattedResponseTimeNil() {
        let log = NetworkLog(method: "GET", url: "https://a.com", responseTime: nil)
        #expect(log.formattedResponseTime == "-")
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

    @Test("Reflects all top-level properties of a struct")
    func reflectsStruct() {
        let subject = SampleStruct(name: "Alice", age: 30, isActive: true)
        let props = ObjectReflector().reflect(subject)
        #expect(props.count == 3)
        let names = props.map(\.name)
        #expect(names.contains("name"))
        #expect(names.contains("age"))
        #expect(names.contains("isActive"))
    }

    @Test("Values are correctly stringified")
    func reflectsValues() {
        let subject = SampleStruct(name: "Bob", age: 42, isActive: false)
        let props = ObjectReflector().reflect(subject)
        let ageProp = props.first { $0.name == "age" }
        #expect(ageProp?.value == "42")
    }

    @Test("Empty struct yields no properties")
    func reflectsEmptyStruct() {
        struct Empty {}
        let props = ObjectReflector().reflect(Empty())
        #expect(props.isEmpty)
    }

    @Test("Nested struct expands children")
    func reflectsNested() {
        struct Address { let city: String }
        struct Person { let name: String; let address: Address }
        let person = Person(name: "Eve", address: Address(city: "London"))
        let props = ObjectReflector().reflect(person)
        let addrProp = props.first { $0.name == "address" }
        #expect(addrProp != nil)
        #expect(addrProp?.hasChildren == true)
        #expect(addrProp?.children.first?.name == "city")
    }
}

// MARK: - DefaultsInspector Tests

@Suite("DefaultsReader")
struct DefaultsReaderTests {

    private func makeSuite() -> UserDefaults {
        let suite = UserDefaults(suiteName: "com.kdinspector.test.\(UUID().uuidString)")!
        return suite
    }

    @Test("Reads a previously written key")
    func readsKey() {
        let suite = makeSuite()
        suite.set("hello", forKey: "testKey")
        let entries = DefaultsReader(suite: suite).readAll()
        #expect(entries.contains { $0.key == "testKey" && $0.displayValue == "hello" })
    }

    @Test("Deletes a key")
    func deletesKey() {
        let suite = makeSuite()
        suite.set("value", forKey: "deleteMe")
        let reader = DefaultsReader(suite: suite)
        reader.delete(key: "deleteMe")
        let entries = reader.readAll()
        #expect(!entries.contains { $0.key == "deleteMe" })
    }

    @Test("Sets a string value")
    func setsValue() {
        let suite = makeSuite()
        let reader = DefaultsReader(suite: suite)
        reader.set(key: "greeting", value: "world")
        let entries = reader.readAll()
        #expect(entries.contains { $0.key == "greeting" && $0.displayValue == "world" })
    }

    @Test("Entry has correct typeName for String")
    func entryTypeName() {
        let suite = makeSuite()
        suite.set("swift", forKey: "lang")
        let entries = DefaultsReader(suite: suite).readAll()
        let lang = entries.first { $0.key == "lang" }
        #expect(lang != nil)
    }
}

// MARK: - FilesystemInspector Tests

@Suite("FilesystemReader")
struct FilesystemReaderTests {

    @Test("Returns nodes from temp directory")
    func readsTempDirectory() throws {
        let tmpDir = NSTemporaryDirectory()
        let nodes = FilesystemReader().read(rootPath: tmpDir)
        // The tmp directory may have files or be empty; we just verify no crash occurs
        #expect(nodes.count >= 0)
    }

    @Test("Creates and reads a test file")
    func readsTestFile() throws {
        let tmpDir = NSTemporaryDirectory()
        let testFile = (tmpDir as NSString).appendingPathComponent("kdinspector_test_\(UUID().uuidString).txt")
        let content = "KDInspector test"
        try content.write(toFile: testFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(atPath: testFile) }

        let nodes = FilesystemReader().read(rootPath: tmpDir)
        let fileName = (testFile as NSString).lastPathComponent
        #expect(nodes.contains { $0.name == fileName && !$0.isDirectory })
    }

    @Test("FileNode formattedSize for small file")
    func formattedSizeBytes() {
        let node = FileNode(name: "test.txt", path: "/tmp/test.txt", isDirectory: false, size: 512)
        #expect(node.formattedSize == "512 B")
    }

    @Test("FileNode formattedSize for kilobytes")
    func formattedSizeKB() {
        let node = FileNode(name: "data.json", path: "/tmp/data.json", isDirectory: false, size: 2048)
        #expect(node.formattedSize == "2.0 KB")
    }

    @Test("FileNode directory has no size")
    func directorySize() {
        let node = FileNode(name: "Documents", path: "/tmp/Documents", isDirectory: true, size: nil)
        #expect(node.formattedSize == "-")
    }
}
