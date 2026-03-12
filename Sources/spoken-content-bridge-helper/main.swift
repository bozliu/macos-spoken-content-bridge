import Foundation
import SpokenContentBridgeCore

final class HelperApp: @unchecked Sendable {
    private let service = LocalSpeechService()
    private let token = UUID().uuidString.replacingOccurrences(of: "-", with: "")
    private var server: HTTPServer?
    private var signalSources: [DispatchSourceSignal] = []

    func run() throws {
        try AppPaths.ensureDirectories()
        AppPaths.removeStateFile()
        installSignalHandlers()

        let server = try HTTPServer(port: 0, queueLabel: "dev.spokencontent.bridge.helper.http") { [weak self] request, completion in
            self?.handle(request: request, completion: completion)
        }
        self.server = server
        server.start()

        guard let actualPort = server.waitUntilReady(timeout: 3) else {
            throw SpokenContentBridgeError(type: "api", message: "The helper HTTP listener did not become ready.")
        }

        let state = HelperState(
            port: Int(actualPort),
            token: token,
            pid: ProcessInfo.processInfo.processIdentifier,
            startedAt: DateStamp.nowISO8601(),
            engine: service.engineName
        )
        try AppPaths.writeState(state)
        RunLoop.main.run()
    }

    private func installSignalHandlers() {
        [SIGINT, SIGTERM].forEach { sig in
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { [weak self] in
                self?.shutdown(exitCode: 0)
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private func shutdown(exitCode: Int32) {
        server?.stop()
        AppPaths.removeStateFile()
        Foundation.exit(exitCode)
    }

    private func handle(request: HTTPRequest, completion: @escaping @Sendable (HTTPResponse) -> Void) {
        guard authorize(request: request) else {
            completion(.error(statusCode: 401, type: "unauthorized", message: "Missing or invalid \(SpokenContentBridgeConstants.tokenHeaderName) header."))
            return
        }

        switch (request.method, request.path) {
        case ("GET", "/v1/health"):
            Task {
                completion(.json(await service.health()))
            }
        case ("POST", "/v1/speak"), ("POST", "/v1/synthesize"):
            Task {
                do {
                    let payload = try JSONDecoder().decode(SpeakRequest.self, from: request.body)
                    let response = try await service.speak(payload)
                    completion(.json(response))
                } catch let error as SpokenContentBridgeError {
                    completion(.error(statusCode: 422, type: error.type, message: error.message))
                } catch {
                    completion(.error(statusCode: 400, type: "bad_request", message: "Could not decode the request JSON payload."))
                }
            }
        default:
            completion(.error(statusCode: 404, type: "not_found", message: "Unknown helper endpoint."))
        }
    }

    private func authorize(request: HTTPRequest) -> Bool {
        request.header(SpokenContentBridgeConstants.tokenHeaderName) == token
    }
}

do {
    try HelperApp().run()
} catch let error as SpokenContentBridgeError {
    fputs("spoken-content-bridge-helper error: \(error.message)\n", stderr)
    Foundation.exit(1)
} catch {
    fputs("spoken-content-bridge-helper error: \(error.localizedDescription)\n", stderr)
    Foundation.exit(1)
}
