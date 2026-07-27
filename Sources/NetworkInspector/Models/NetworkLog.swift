// NetworkInspector/Models/NetworkLog.swift
import Foundation

/// A single captured network request/response log entry.
public struct NetworkLog: Identifiable, Sendable {
    public let id: UUID
    public let method: String
    public let url: String
    public let statusCode: Int?
    public let requestHeaders: [String: String]
    public let responseHeaders: [String: String]
    public let requestBody: String?
    public let responseBody: String?
    public let responseTime: TimeInterval?  // seconds
    public let timestamp: Date
    public var error: String?

    public init(
        id: UUID = UUID(),
        method: String,
        url: String,
        statusCode: Int? = nil,
        requestHeaders: [String: String] = [:],
        responseHeaders: [String: String] = [:],
        requestBody: String? = nil,
        responseBody: String? = nil,
        responseTime: TimeInterval? = nil,
        timestamp: Date = Date(),
        error: String? = nil
    ) {
        self.id = id
        self.method = method
        self.url = url
        self.statusCode = statusCode
        self.requestHeaders = requestHeaders
        self.responseHeaders = responseHeaders
        self.requestBody = requestBody
        self.responseBody = responseBody
        self.responseTime = responseTime
        self.timestamp = timestamp
        self.error = error
    }

    public var statusColor: String {
        guard let code = statusCode else { return "gray" }
        switch code {
        case 200..<300: return "green"
        case 300..<400: return "orange"
        case 400..<600: return "red"
        default: return "gray"
        }
    }

    public var formattedResponseTime: String {
        guard let t = responseTime else { return "-" }
        return t < 1 ? "\(Int(t * 1000))ms" : String(format: "%.2fs", t)
    }
}
