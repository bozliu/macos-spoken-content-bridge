import Foundation

public enum AppPaths {
    public static let home = FileManager.default.homeDirectoryForCurrentUser
    public static let root = home.appendingPathComponent("Library/Application Support/dev.spokencontent.bridge", isDirectory: true)
    public static let bin = root.appendingPathComponent("bin", isDirectory: true)
    public static let logs = root.appendingPathComponent("logs", isDirectory: true)
    public static let configFile = root.appendingPathComponent("config.json", isDirectory: false)
    public static let placeholderAudio = root.appendingPathComponent("spoken-content-silence.mp3", isDirectory: false)
    public static let stateFile = root.appendingPathComponent("state.json", isDirectory: false)
    public static let launchAgents = home.appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    public static let launchAgentPlist = launchAgents.appendingPathComponent("\(SpokenContentBridgeConstants.launcherLabel).plist", isDirectory: false)
    public static let helperBinary = bin.appendingPathComponent("spoken-content-bridge-helper", isDirectory: false)
    public static let launcherBinary = bin.appendingPathComponent("spoken-content-bridge-launcher", isDirectory: false)
    public static let helperStdoutLog = logs.appendingPathComponent("helper.stdout.log", isDirectory: false)
    public static let helperStderrLog = logs.appendingPathComponent("helper.stderr.log", isDirectory: false)
    public static let launcherStdoutLog = logs.appendingPathComponent("launcher.stdout.log", isDirectory: false)
    public static let launcherStderrLog = logs.appendingPathComponent("launcher.stderr.log", isDirectory: false)

    public static func ensureDirectories() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        try fm.createDirectory(at: bin, withIntermediateDirectories: true)
        try fm.createDirectory(at: logs, withIntermediateDirectories: true)
        try fm.createDirectory(at: launchAgents, withIntermediateDirectories: true)
    }

    public static func writeState(_ state: HelperState) throws {
        try ensureDirectories()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(state)
        try data.write(to: stateFile, options: [.atomic])
    }

    public static func readState() -> HelperState? {
        guard let data = try? Data(contentsOf: stateFile) else {
            return nil
        }
        return try? JSONDecoder().decode(HelperState.self, from: data)
    }

    public static func writeRuntimeConfig(_ config: RuntimeConfig) throws {
        try ensureDirectories()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try data.write(to: configFile, options: [.atomic])
    }

    public static func readRuntimeConfig() -> RuntimeConfig? {
        guard let data = try? Data(contentsOf: configFile) else {
            return nil
        }
        return try? JSONDecoder().decode(RuntimeConfig.self, from: data)
    }

    public static func removeStateFile() {
        try? FileManager.default.removeItem(at: stateFile)
    }
}
