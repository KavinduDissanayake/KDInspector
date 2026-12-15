// NetworkInspector/NetworkMonitor.swift
import Foundation

/// Observes and stores network request/response logs.
/// Install via `NetworkMonitor.shared.startMonitoring()` for `URLSession.shared`,
/// or `NetworkMonitor.inject(into: config)` for debug `URLSessionConfiguration` instances.
///
/// > Note: `InspectorURLProtocol` forwards intercepted requests through a default `URLSession`.
/// > Custom session delegates (such as SSL pinning or custom auth challenges) on the original
/// > session are bypassed when intercepted. Use only in debug builds.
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

    /// Injects `InspectorURLProtocol` into a debug `URLSessionConfiguration`.
    /// Note that forwarded requests use a default `URLSession` and do not invoke custom session delegates (e.g. SSL pinning).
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

    /// Maximum number of bytes converted into a logged UTF-8 preview string.
    /// Forwarded network payloads are never truncated.
    static let maxLoggedBodyBytes = 1_048_576

    private let stateLock = NSLock()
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

        let bodyPreview: String?
        if let bodyData = request.httpBody {
            bodyPreview = Self.loggedBodyPreview(from: bodyData)
        } else if let stream = request.httpBodyStream, let fullStreamData = Self.readAllData(from: stream) {
            // Forward the complete, untruncated upload payload; only cap the logged preview string.
            mutableRequest.httpBody = fullStreamData
            bodyPreview = Self.loggedBodyPreview(from: fullStreamData)
        } else {
            bodyPreview = nil
        }

        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        let task = session.dataTask(with: mutableRequest as URLRequest)

        stateLock.lock()
        startTime = Date()
        capturedRequestBody = bodyPreview
        forwardingSession = session
        dataTask = task
        stateLock.unlock()

        task.resume()
    }

    public override func stopLoading() {
        stateLock.lock()
        let task = dataTask
        let session = forwardingSession
        dataTask = nil
        forwardingSession = nil
        stateLock.unlock()

        task?.cancel()
        session?.invalidateAndCancel()
    }

    /// Reads the complete payload from an `InputStream` without truncation so uploads are never corrupted.
    static func readAllData(from stream: InputStream) -> Data? {
        stream.open()
        defer { stream.close() }

        var result = Data()
        let bufferSize = 16_384
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while stream.hasBytesAvailable {
            let readCount = stream.read(buffer, maxLength: bufferSize)
            if readCount > 0 {
                result.append(buffer, count: readCount)
            } else {
                break
            }
        }
        return result.isEmpty ? nil : result
    }

    /// Produces a bounded UTF-8 preview string for display/logging without affecting forwarded data.
    static func loggedBodyPreview(from data: Data, maxBytes: Int = maxLoggedBodyBytes) -> String? {
        guard !data.isEmpty else { return nil }
        if data.count <= maxBytes {
            return String(data: data, encoding: .utf8)
        }
        let slice = data.prefix(maxBytes)
        if let prefixText = String(data: slice, encoding: .utf8) {
            return "\(prefixText)\n... [truncated \(data.count - maxBytes) bytes]"
        }
        return "<binary payload: \(data.count) bytes>"
    }
}

extension InspectorURLProtocol: URLSessionDataDelegate {
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        stateLock.lock()
        responseData.append(data)
        stateLock.unlock()
        client?.urlProtocol(self, didLoad: data)
    }

    public func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        stateLock.lock()
        capturedResponse = response
        stateLock.unlock()
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        stateLock.lock()
        let elapsed = startTime.map { Date().timeIntervalSince($0) }
        let httpResponse = capturedResponse as? HTTPURLResponse
        let capturedBody = capturedRequestBody
        let responseSnapshot = responseData
        let activeSession = forwardingSession
        forwardingSession = nil
        dataTask = nil
        stateLock.unlock()

        defer {
            activeSession?.finishTasksAndInvalidate()
        }

        let requestHeaders = task.originalRequest?.allHTTPHeaderFields ?? request.allHTTPHeaderFields ?? [:]
        let responseHeaders = httpResponse?.allHeaderFields.reduce(into: [String: String]()) { dict, pair in
            dict["\(pair.key)"] = "\(pair.value)"
        } ?? [:]

        let requestBody = capturedBody ?? task.originalRequest?.httpBody.flatMap { Self.loggedBodyPreview(from: $0) }
        let responseBody = Self.loggedBodyPreview(from: responseSnapshot)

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
