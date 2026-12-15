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

    /// Maximum number of bytes retained in memory for logged request/response previews.
    /// Forwarded uploads and downloads are never truncated.
    static let maxLoggedBodyBytes = 1_048_576

    private let stateLock = NSLock()
    private var startTime: Date?
    private var forwardingSession: URLSession?
    private var forwardingDelegate: ForwardingSessionDelegate?
    private var dataTask: URLSessionDataTask?
    private var responsePreviewData = Data()
    private var totalResponseBytes: Int = 0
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
            bodyPreview = Self.loggedBodyPreview(from: bodyData, totalBytes: bodyData.count)
        } else if let stream = request.httpBodyStream, let fullStreamData = Self.readAllData(from: stream) {
            // Forward the complete, untruncated upload payload; only cap the logged preview string.
            mutableRequest.httpBody = fullStreamData
            bodyPreview = Self.loggedBodyPreview(from: fullStreamData, totalBytes: fullStreamData.count)
        } else {
            bodyPreview = nil
        }

        let delegate = ForwardingSessionDelegate(owner: self)
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        let task = session.dataTask(with: mutableRequest as URLRequest)

        stateLock.lock()
        startTime = Date()
        capturedRequestBody = bodyPreview
        forwardingDelegate = delegate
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
        forwardingDelegate = nil
        stateLock.unlock()

        task?.cancel()
        session?.invalidateAndCancel()
    }

    /// Appends response bytes to the bounded in-memory preview buffer without restricting streamed client downloads.
    static func appendResponsePreview(
        chunk: Data,
        into buffer: inout Data,
        totalBytes: inout Int,
        maxBytes: Int = maxLoggedBodyBytes
    ) {
        totalBytes += chunk.count
        let remaining = maxBytes - buffer.count
        if remaining > 0 {
            buffer.append(chunk.prefix(remaining))
        }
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
    static func loggedBodyPreview(
        from data: Data,
        totalBytes: Int? = nil,
        maxBytes: Int = maxLoggedBodyBytes
    ) -> String? {
        let actualTotal = totalBytes ?? data.count
        guard actualTotal > 0 else { return nil }
        if actualTotal <= maxBytes {
            return String(data: data, encoding: .utf8) ?? "<binary payload: \(actualTotal) bytes>"
        }
        let slice = data.prefix(maxBytes)
        if let prefixText = String(data: slice, encoding: .utf8) {
            return "\(prefixText)\n... [truncated \(actualTotal - slice.count) bytes]"
        }
        return "<binary payload: \(actualTotal) bytes>"
    }

    // MARK: - Delegate Forwarding Handlers

    fileprivate func handleReceiveData(_ data: Data) {
        stateLock.lock()
        Self.appendResponsePreview(
            chunk: data,
            into: &responsePreviewData,
            totalBytes: &totalResponseBytes
        )
        stateLock.unlock()
        client?.urlProtocol(self, didLoad: data)
    }

    fileprivate func handleReceiveResponse(
        _ response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        stateLock.lock()
        capturedResponse = response
        stateLock.unlock()
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completionHandler(.allow)
    }

    fileprivate func handleComplete(task: URLSessionTask, error: Error?) {
        stateLock.lock()
        let elapsed = startTime.map { Date().timeIntervalSince($0) }
        let httpResponse = capturedResponse as? HTTPURLResponse
        let capturedBody = capturedRequestBody
        let responseSnapshot = responsePreviewData
        let responseByteCount = totalResponseBytes
        let activeSession = forwardingSession
        forwardingSession = nil
        forwardingDelegate = nil
        dataTask = nil
        stateLock.unlock()

        defer {
            activeSession?.finishTasksAndInvalidate()
        }

        let requestHeaders = task.originalRequest?.allHTTPHeaderFields ?? request.allHTTPHeaderFields ?? [:]
        let responseHeaders = httpResponse?.allHeaderFields.reduce(into: [String: String]()) { dict, pair in
            dict["\(pair.key)"] = "\(pair.value)"
        } ?? [:]

        let requestBody = capturedBody ?? task.originalRequest?.httpBody.flatMap {
            Self.loggedBodyPreview(from: $0, totalBytes: $0.count)
        }
        let responseBody = Self.loggedBodyPreview(from: responseSnapshot, totalBytes: responseByteCount)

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

/// Separate `URLSessionDataDelegate` object so `URLProtocol` itself does not need to conform to `Sendable`.
private final class ForwardingSessionDelegate: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private weak var owner: InspectorURLProtocol?

    init(owner: InspectorURLProtocol) {
        self.owner = owner
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        owner?.handleReceiveData(data)
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let owner else {
            completionHandler(.cancel)
            return
        }
        owner.handleReceiveResponse(response, completionHandler: completionHandler)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        owner?.handleComplete(task: task, error: error)
    }
}
