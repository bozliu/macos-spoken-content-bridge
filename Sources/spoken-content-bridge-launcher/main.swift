import Foundation
import SpokenContentBridgeCore

actor LauncherController {
    private var helperProcess: Process?
    private var helperState: HelperState?

    func bootstrapState() async -> HTTPResponse {
        await ensureHelperRunning()

        if let process = helperProcess, process.isRunning, let helperState {
            return .json(helperState)
        }

        if let fileState = AppPaths.readState() {
            helperState = fileState
            return .json(fileState)
        }

        return .error(statusCode: 503, type: "helper_not_ready", message: "The helper is not ready yet.")
    }

    func ensureHelperRunning() async {
        if let process = helperProcess, process.isRunning, let helperState {
            self.helperState = helperState
            return
        }

        if let fileState = AppPaths.readState() {
            helperState = fileState
            return
        }

        guard FileManager.default.isExecutableFile(atPath: AppPaths.helperBinary.path) else {
            NSLog("macos-spoken-content-bridge launcher could not find helper binary at %@", AppPaths.helperBinary.path)
            return
        }

        AppPaths.removeStateFile()

        let process = Process()
        process.executableURL = AppPaths.helperBinary
        process.arguments = []
        process.currentDirectoryURL = AppPaths.root
        process.standardOutput = openLogFile(at: AppPaths.helperStdoutLog)
        process.standardError = openLogFile(at: AppPaths.helperStderrLog)
        process.terminationHandler = { _ in
            Task {
                await self.handleHelperExit()
            }
        }

        do {
            try process.run()
            helperProcess = process
        } catch {
            NSLog("macos-spoken-content-bridge launcher failed to start helper: %@", error.localizedDescription)
            helperProcess = nil
            helperState = nil
            return
        }

        let deadline = Date().addingTimeInterval(2.0)
        while Date() < deadline {
            if let fileState = AppPaths.readState(), fileState.pid == process.processIdentifier {
                helperState = fileState
                return
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }

        NSLog("macos-spoken-content-bridge launcher timed out waiting for helper state.json")
    }

    func stopHelper() async {
        guard let process = helperProcess else {
            helperState = nil
            AppPaths.removeStateFile()
            return
        }

        if process.isRunning {
            process.terminate()
            let deadline = Date().addingTimeInterval(1.0)
            while process.isRunning && Date() < deadline {
                try? await Task.sleep(nanoseconds: 50_000_000)
            }

            if process.isRunning {
                kill(process.processIdentifier, SIGKILL)
            }
        }

        helperProcess = nil
        helperState = nil
        AppPaths.removeStateFile()
    }

    func handleHelperExit() {
        helperProcess = nil
        helperState = nil
        AppPaths.removeStateFile()
    }

    private func openLogFile(at url: URL) -> FileHandle? {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            fm.createFile(atPath: url.path, contents: nil)
        }
        return try? FileHandle(forWritingTo: url)
    }
}

final class LauncherApp: @unchecked Sendable {
    private let controller = LauncherController()
    private var signalSources: [DispatchSourceSignal] = []
    private var heartbeatTimer: Timer?
    private var bootstrapServer: HTTPServer?

    func run() throws {
        try AppPaths.ensureDirectories()
        installSignalHandlers()
        try startBootstrapServer()
        startHeartbeat()

        Task {
            await controller.ensureHelperRunning()
        }

        RunLoop.main.run()
    }

    private func startBootstrapServer() throws {
        let server = try HTTPServer(port: SpokenContentBridgeConstants.bootstrapPort, queueLabel: "dev.spokencontent.bridge.launcher.http") { [weak self] request, completion in
            self?.handleBootstrapRequest(request: request, completion: completion)
        }
        bootstrapServer = server
        server.start()

        guard server.waitUntilReady(timeout: 3) != nil else {
            throw SpokenContentBridgeError(type: "api", message: "The launcher bootstrap HTTP listener could not start on 127.0.0.1:\(SpokenContentBridgeConstants.bootstrapPort).")
        }
    }

    private func handleBootstrapRequest(request: HTTPRequest, completion: @escaping @Sendable (HTTPResponse) -> Void) {
        guard request.method == "GET", request.path == "/v1/state" else {
            completion(.error(statusCode: 404, type: "not_found", message: "Unknown launcher endpoint."))
            return
        }

        Task {
            completion(await controller.bootstrapState())
        }
    }

    private func startHeartbeat() {
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task {
                await self?.controller.ensureHelperRunning()
            }
        }
    }

    private func installSignalHandlers() {
        [SIGINT, SIGTERM].forEach { sig in
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { [weak self] in
                self?.shutdown()
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private func shutdown() {
        bootstrapServer?.stop()
        heartbeatTimer?.invalidate()
        Task {
            await controller.stopHelper()
            Foundation.exit(0)
        }
    }
}

do {
    try LauncherApp().run()
} catch let error as SpokenContentBridgeError {
    fputs("spoken-content-bridge-launcher error: \(error.message)\n", stderr)
    Foundation.exit(1)
} catch {
    fputs("spoken-content-bridge-launcher error: \(error.localizedDescription)\n", stderr)
    Foundation.exit(1)
}
