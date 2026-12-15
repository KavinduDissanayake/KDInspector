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

    private static let sensitiveHeaderNames: Set<String> = [
        "authorization",
        "proxy-authorization",
        "cookie",
        "set-cookie",
        "x-api-key",
        "api-key",
        "x-auth-token"
    ]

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

    /// Generates a shell-safe cURL command reproducing this request with sensitive headers redacted by default.
    public var redactedCurlCommand: String {
        curlCommand(redactSensitiveHeaders: true)
    }

    /// Generates a raw shell-safe cURL command reproducing this request (including auth/cookie headers).
    public var curlCommand: String {
        curlCommand(redactSensitiveHeaders: false)
    }

    /// Generates a shell-safe cURL command reproducing this request.
    /// - Parameter redactSensitiveHeaders: When `true`, replaces Authorization, Cookie, and API key header values with `<REDACTED>`.
    public func curlCommand(redactSensitiveHeaders: Bool) -> String {
        let methodToken = method.isEmpty ? "GET" : method.uppercased()
        var parts: [String] = ["curl -X \(shellEscape(methodToken))"]

        for key in requestHeaders.keys.sorted() {
            if let value = requestHeaders[key] {
                let effectiveValue = (redactSensitiveHeaders && Self.sensitiveHeaderNames.contains(key.lowercased()))
                    ? "<REDACTED>"
                    : value
                parts.append("-H \(shellEscape("\(key): \(effectiveValue)"))")
            }
        }

        if let body = requestBody, !body.isEmpty {
            parts.append("--data-raw \(shellEscape(body))")
        }

        parts.append(shellEscape(url))
        return parts.joined(separator: " \\\n  ")
    }

    /// Returns pretty-printed JSON if `requestBody` is valid JSON, or the original string otherwise.
    public var prettyPrintedRequestBody: String? {
        Self.prettyPrintIfJSON(requestBody)
    }

    /// Returns pretty-printed JSON if `responseBody` is valid JSON, or the original string otherwise.
    public var prettyPrintedResponseBody: String? {
        Self.prettyPrintIfJSON(responseBody)
    }

    private func shellEscape(_ raw: String) -> String {
        let escaped = raw.replacingOccurrences(of: "'", with: "'\\''")
        return "'\(escaped)'"
    }

    private static func prettyPrintIfJSON(_ raw: String?) -> String? {
        guard let raw else { return nil }
        guard let data = raw.data(using: .utf8),
              let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
              JSONSerialization.isValidJSONObject(jsonObject),
              let prettyData = try? JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys]),
              let prettyString = String(data: prettyData, encoding: .utf8) else {
            return raw
        }
        return prettyString
    }
}
