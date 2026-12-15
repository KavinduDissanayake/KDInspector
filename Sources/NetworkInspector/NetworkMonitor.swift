// NetworkInspector/NetworkMonitor.swift
import Foundation

/// Observes and stores network request/response logs.
/// Install via `NetworkMonitor.shared.startMonitoring()` for `URLSession.shared`,
/// or `NetworkMonitor.inject(into: config)` for custom `URLSessionConfiguration` instances.
@MainActor
public final class NetworkMonitor: ObservableObject {
    public static let shared = NetworkMonitor()

    @Published public var logs: [NetworkLog] = []
    public var maxLogs: Int = 500

    private init() {}

    public func startMonitoring() {
        URLProtocol.registerClass(InspectorURLProtocol.self)
    }

    public func stopMonitoring() {
        URLProtocol.unregisterClass(InspectorURLProtocol.self)
    }

    /// Injects `InspectorURLProtocol` into a custom `URLSessionConfiguration` (e.g. Alamofire or custom `URLSession`).
    nonisolated public static func inject(into configuration: URLSessionConfiguration) {
        var classes = configuration.protocolClasses ?? []
        if !classes.contains(where: { $0 == InspectorURLProtocol.self }) {
            classes.insert(InspectorURLProtocol.self, at: 0)
            configuration.protocolClasses = classes
        }
    }

    public func clearLogs() {
        logs.removeAll()
    }

    func append(_ log: NetworkLog) {
        logs.insert(log, at: 0)
        if logs.count > maxLogs {
            logs = Array(logs.prefix(maxLogs))
        }
    }
}

// MARK: - URLProtocol Interceptor

/// A `URLProtocol` subclass that intercepts `URLSession` traffic and records it into `NetworkMonitor.shared`.
public final class InspectorURLProtocol: URLProtocol {

    private var startTime: Date?
    private var forwardingSession: URLSession?
    private var dataTask: URLSessionDataTask?
    private var responseData = Data()
    private var capturedResponse: URLResponse?
    private var capturedRequestBody: String?

    public override class func canInit(with request: URLRequest) -> Bool {
        URLProtocol.property(forKey: "InspectorHandled", in: request) == nil
    }

    public override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    public override func startLoading() {
        guard let mutableRequest = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest else { return }
        URLProtocol.setProperty(true, forKey: "InspectorHandled", in: mutableRequest)

        if let bodyData = request.httpBody {
            capturedRequestBody = String(data: bodyData, encoding: .utf8)
        } else if let stream = request.httpBodyStream, let streamData = Self.readData(from: stream) {
            capturedRequestBody = String(data: streamData, encoding: .utf8)
            mutableRequest.httpBody = streamData
        }

        startTime = Date()
        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        forwardingSession = session
        dataTask = session.dataTask(with: mutableRequest as URLRequest)
        dataTask?.resume()
    }

    public override func stopLoading() {
        dataTask?.cancel()
        forwardingSession?.invalidateAndCancel()
        forwardingSession = nil
    }

    /// Reads all bytes from an `InputStream` without losing payload data.
    static func readData(from stream: InputStream, maxBytes: Int = 1_048_576) -> Data? {
        stream.open()
        defer { stream.close() }

        var result = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while stream.hasBytesAvailable && result.count < maxBytes {
            let readCount = stream.read(buffer, maxLength: min(bufferSize, maxBytes - result.count))
            if readCount > 0 {
                result.append(buffer, count: readCount)
            } else {
                break
            }
        }
        return result.isEmpty ? nil : result
    }
}

extension InspectorURLProtocol: URLSessionDataDelegate {
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        responseData.append(data)
        client?.urlProtocol(self, didLoad: data)
    }

    public func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        capturedResponse = response
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        defer {
            forwardingSession?.finishTasksAndInvalidate()
            forwardingSession = nil
        }

        let elapsed = startTime.map { Date().timeIntervalSince($0) }
        let httpResponse = capturedResponse as? HTTPURLResponse

        let requestHeaders = task.originalRequest?.allHTTPHeaderFields ?? request.allHTTPHeaderFields ?? [:]
        let responseHeaders = httpResponse?.allHeaderFields.reduce(into: [String: String]()) { dict, pair in
            dict["\(pair.key)"] = "\(pair.value)"
        } ?? [:]

        let requestBody = capturedRequestBody ?? task.originalRequest?.httpBody.flatMap { String(data: $0, encoding: .utf8) }
        let responseBody = responseData.isEmpty ? nil : String(data: responseData, encoding: .utf8)

        let log = NetworkLog(
            method: task.originalRequest?.httpMethod ?? request.httpMethod ?? "GET",
            url: task.originalRequest?.url?.absoluteString ?? request.url?.absoluteString ?? "-",
            statusCode: httpResponse?.statusCode,
            requestHeaders: requestHeaders,
            responseHeaders: responseHeaders,
            requestBody: requestBody,
            responseBody: responseBody,
            responseTime: elapsed,
            error: error?.localizedDescription
        )

        Task { @MainActor in
            NetworkMonitor.shared.append(log)
        }

        if let error {
            client?.urlProtocol(self, didFailWithError: error)
        } else {
            client?.urlProtocolDidFinishLoading(self)
        }
    }
}
