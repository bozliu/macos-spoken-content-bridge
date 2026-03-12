import Foundation

public enum HelperEngine: String, Codable, Sendable {
    case spokenContent = "spoken-content"
}

public struct RuntimeConfig: Codable, Sendable {
    public let engine: HelperEngine

    public init(engine: HelperEngine = .spokenContent) {
        self.engine = engine
    }
}

public enum RuntimeConfiguration {
    public static let environmentKey = "SPOKEN_CONTENT_BRIDGE_ENGINE"

    public static func current() -> RuntimeConfig {
        if
            let rawValue = ProcessInfo.processInfo.environment[environmentKey]?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased(),
            let engine = HelperEngine(rawValue: rawValue)
        {
            return RuntimeConfig(engine: engine)
        }

        if let storedConfig = AppPaths.readRuntimeConfig() {
            return storedConfig
        }

        return RuntimeConfig()
    }
}
