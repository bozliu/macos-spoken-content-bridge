import Foundation

public enum SpokenContentBridgeConstants {
    public static let provider = "apple"
    public static let engine = HelperEngine.spokenContent.rawValue
    public static let launcherLabel = "dev.spokencontent.bridge.launcher"
    public static let bootstrapPort: UInt16 = 57990
    public static let tokenHeaderName = "X-Spoken-Content-Bridge-Token"
}

public struct HelperState: Codable, Sendable {
    public let port: Int
    public let token: String
    public let pid: Int32
    public let startedAt: String
    public let provider: String
    public let engine: String

    public init(
        port: Int,
        token: String,
        pid: Int32,
        startedAt: String,
        provider: String = SpokenContentBridgeConstants.provider,
        engine: String = SpokenContentBridgeConstants.engine
    ) {
        self.port = port
        self.token = token
        self.pid = pid
        self.startedAt = startedAt
        self.provider = provider
        self.engine = engine
    }
}

public struct HealthResponse: Codable, Sendable {
    public let ok: Bool
    public let provider: String
    public let engine: String

    public init(
        ok: Bool = true,
        provider: String = SpokenContentBridgeConstants.provider,
        engine: String = SpokenContentBridgeConstants.engine
    ) {
        self.ok = ok
        self.provider = provider
        self.engine = engine
    }
}

public struct SpeakRequest: Codable, Sendable {
    public let text: String
    public let language: String
    public let voiceId: String?
    public let rate: Double?

    public init(text: String, language: String, voiceId: String? = nil, rate: Double? = nil) {
        self.text = text
        self.language = language
        self.voiceId = voiceId
        self.rate = rate
    }
}

public struct SpeakResponse: Codable, Sendable {
    public let ok: Bool
    public let audioFormat: String
    public let audioURL: String
    public let voiceId: String
    public let voiceName: String
    public let language: String
    public let rate: Double

    public init(
        ok: Bool = true,
        audioFormat: String = "mp3",
        audioURL: String,
        voiceId: String,
        voiceName: String,
        language: String,
        rate: Double
    ) {
        self.ok = ok
        self.audioFormat = audioFormat
        self.audioURL = audioURL
        self.voiceId = voiceId
        self.voiceName = voiceName
        self.language = language
        self.rate = rate
    }
}

public struct ErrorEnvelope: Codable, Sendable {
    public let error: ServiceError

    public init(error: ServiceError) {
        self.error = error
    }
}

public struct ServiceError: Codable, Sendable {
    public let type: String
    public let message: String

    public init(type: String, message: String) {
        self.type = type
        self.message = message
    }
}

public struct SpokenContentBridgeError: Error, Sendable {
    public let type: String
    public let message: String

    public init(type: String, message: String) {
        self.type = type
        self.message = message
    }
}

public enum DateStamp {
    public static func nowISO8601() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: Date())
    }
}
