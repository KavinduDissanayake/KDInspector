// NetworkInspector/NetworkMonitor.swift
import Foundation

/// Observes and stores network request/response logs.
/// Install via `NetworkMonitor.shared.startMonitoring()` which registers
/// `InspectorURLProtocol` with your URLSession configurations.
@MainActor
public final class NetworkMonitor: ObservableObject {
    public static let shared = NetworkMonitor()

    @Published public var logs: [NetworkLog] = []

    private init() {}

    public func startMonitoring() {
        URLProtocol.registerClass(InspectorURLProtocol.self)
    }

    public func stopMonitoring() {
        URLProtocol.unregisterClass(InspectorURLProtocol.self)
    }

    public func clearLogs() {
        logs.removeAll()
    }

    func append(_ log: NetworkLog) {
        logs.insert(log, at: 0)
    }
}

// MARK: - URLProtocol Interceptor

/// A `URLProtocol` subclass that intercepts all URLSession traffic and
/// records it into `NetworkMonitor.shared`.
public final class InspectorURLProtocol: URLProtocol {

    private var startTime: Date?
    private var dataTask: URLSessionDataTask?
    private var responseData = Data()
    private var capturedResponse: URLResponse?

    public override class func canInit(with request: URLRequest) -> Bool {
        // Avoid infinite recursion by tagging requests we handle
        return URLProtocol.property(forKey: "InspectorHandled", in: request) == nil
    }

    public override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    public override func startLoading() {
        guard let mutableRequest = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest else { return }
        URLProtocol.setProperty(true, forKey: "InspectorHandled", in: mutableRequest)

        startTime = Date()
        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        dataTask = session.dataTask(with: mutableRequest as URLRequest)
        dataTask?.resume()
    }

    public override func stopLoading() {
        dataTask?.cancel()
    }
}

extension InspectorURLProtocol: URLSessionDataDelegate {
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        responseData.append(data)
        client?.urlProtocol(self, didLoad: data)
    }

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        capturedResponse = response
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        let elapsed = startTime.map { Date().timeIntervalSince($0) }
        let httpResponse = capturedResponse as? HTTPURLResponse

        let requestHeaders = task.originalRequest?.allHTTPHeaderFields ?? [:]
        let responseHeaders = httpResponse?.allHeaderFields.reduce(into: [String: String]()) { dict, pair in
            dict["\(pair.key)"] = "\(pair.value)"
        } ?? [:]

        let requestBody = task.originalRequest?.httpBody.flatMap { String(data: $0, encoding: .utf8) }
        let responseBody = String(data: responseData, encoding: .utf8)

        let log = NetworkLog(
            method: task.originalRequest?.httpMethod ?? "GET",
            url: task.originalRequest?.url?.absoluteString ?? "-",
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
