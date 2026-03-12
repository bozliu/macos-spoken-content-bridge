import Foundation
import Network

public struct HTTPRequest: Sendable {
    public let method: String
    public let path: String
    public let headers: [String: String]
    public let body: Data

    public func header(_ name: String) -> String? {
        headers[name.lowercased()]
    }
}

public struct HTTPResponse: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(statusCode: Int, headers: [String: String] = [:], body: Data = Data()) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }

    public static func json<T: Encodable>(statusCode: Int = 200, _ value: T) -> HTTPResponse {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let body = (try? encoder.encode(value)) ?? Data("{}".utf8)
        return HTTPResponse(
            statusCode: statusCode,
            headers: ["Content-Type": "application/json; charset=utf-8"],
            body: body
        )
    }

    public static func error(statusCode: Int, type: String, message: String) -> HTTPResponse {
        .json(statusCode: statusCode, ErrorEnvelope(error: ServiceError(type: type, message: message)))
    }

    public static func text(statusCode: Int, _ value: String) -> HTTPResponse {
        HTTPResponse(
            statusCode: statusCode,
            headers: ["Content-Type": "text/plain; charset=utf-8"],
            body: Data(value.utf8)
        )
    }

    fileprivate func serialized() -> Data {
        var mergedHeaders = headers
        mergedHeaders["Content-Length"] = "\(body.count)"
        mergedHeaders["Connection"] = "close"

        var text = "HTTP/1.1 \(statusCode) \(Self.reasonPhrase(for: statusCode))\r\n"
        for (key, value) in mergedHeaders.sorted(by: { $0.key < $1.key }) {
            text += "\(key): \(value)\r\n"
        }
        text += "\r\n"

        var data = Data(text.utf8)
        data.append(body)
        return data
    }

    private static func reasonPhrase(for statusCode: Int) -> String {
        switch statusCode {
        case 200: return "OK"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 405: return "Method Not Allowed"
        case 409: return "Conflict"
        case 422: return "Unprocessable Entity"
        case 500: return "Internal Server Error"
        case 503: return "Service Unavailable"
        default: return "HTTP"
        }
    }
}

public final class HTTPServer: @unchecked Sendable {
    public typealias Handler = @Sendable (HTTPRequest, @escaping @Sendable (HTTPResponse) -> Void) -> Void

    private let listener: NWListener
    private let queue: DispatchQueue
    private let handler: Handler
    private let readySemaphore = DispatchSemaphore(value: 0)
    private var didSignalReady = false
    public private(set) var actualPort: UInt16?

    public init(port: UInt16, queueLabel: String, handler: @escaping Handler) throws {
        self.queue = DispatchQueue(label: queueLabel, qos: .userInitiated)
        self.handler = handler
        let nwPort: NWEndpoint.Port = port == 0 ? .any : NWEndpoint.Port(rawValue: port)!
        self.listener = try NWListener(using: .tcp, on: nwPort)
    }

    public func start() {
        listener.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.actualPort = self.listener.port?.rawValue
                if !self.didSignalReady {
                    self.didSignalReady = true
                    self.readySemaphore.signal()
                }
            case .failed:
                if !self.didSignalReady {
                    self.didSignalReady = true
                    self.readySemaphore.signal()
                }
            default:
                break
            }
        }

        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(connection: connection)
        }

        listener.start(queue: queue)
    }

    public func waitUntilReady(timeout: TimeInterval) -> UInt16? {
        let result = readySemaphore.wait(timeout: .now() + timeout)
        guard result == .success else {
            return nil
        }
        return actualPort
    }

    public func stop() {
        listener.cancel()
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        receive(on: connection, accumulated: Data())
    }

    private func receive(on connection: NWConnection, accumulated: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] content, _, isComplete, error in
            guard let self else {
                connection.cancel()
                return
            }

            var nextData = accumulated
            if let content {
                nextData.append(content)
            }

            if let request = self.parseRequest(from: nextData) {
                self.handler(request) { response in
                    connection.send(content: response.serialized(), completion: .contentProcessed { _ in
                        connection.cancel()
                    })
                }
                return
            }

            if let error {
                connection.cancel()
                NSLog("spoken-content-bridge HTTP receive error: %@", String(describing: error))
                return
            }

            if isComplete {
                let response = HTTPResponse.error(statusCode: 400, type: "bad_request", message: "Malformed HTTP request")
                connection.send(content: response.serialized(), completion: .contentProcessed { _ in
                    connection.cancel()
                })
                return
            }

            if nextData.count > 1_048_576 {
                let response = HTTPResponse.error(statusCode: 422, type: "payload_too_large", message: "Request body is too large")
                connection.send(content: response.serialized(), completion: .contentProcessed { _ in
                    connection.cancel()
                })
                return
            }

            self.receive(on: connection, accumulated: nextData)
        }
    }

    private func parseRequest(from data: Data) -> HTTPRequest? {
        let separator = Data("\r\n\r\n".utf8)
        guard let headerRange = data.range(of: separator) else {
            return nil
        }

        guard let headerText = String(data: data[..<headerRange.lowerBound], encoding: .utf8) else {
            return nil
        }

        let lines = headerText.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else {
            return nil
        }

        let requestParts = requestLine.split(separator: " ")
        guard requestParts.count >= 2 else {
            return nil
        }

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else {
                continue
            }
            let key = line[..<colon].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespacesAndNewlines)
            headers[key] = value
        }

        let contentLength = Int(headers["content-length"] ?? "") ?? 0
        let bodyStart = headerRange.upperBound
        let bodyEnd = bodyStart + contentLength
        guard data.count >= bodyEnd else {
            return nil
        }

        let rawPath = String(requestParts[1])
        let path = rawPath.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? rawPath
        let body = Data(data[bodyStart..<bodyEnd])
        return HTTPRequest(method: String(requestParts[0]).uppercased(), path: path, headers: headers, body: body)
    }
}
