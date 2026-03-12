import Foundation

public actor LocalSpeechService {
    public nonisolated let engineName: String

    public init(config: RuntimeConfig = RuntimeConfiguration.current()) {
        self.engineName = config.engine.rawValue
    }

    public func health() -> HealthResponse {
        HealthResponse(engine: engineName)
    }

    public func speak(_ request: SpeakRequest) async throws -> SpeakResponse {
        let trimmed = request.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SpokenContentBridgeError(type: "param", message: "The 'text' field is required.")
        }

        let normalizedLanguage = normalizeLanguage(request.language)
        let clampedRate = max(0.5, min(2.0, request.rate ?? 1.0))
        try AppPaths.ensureDirectories()
        try await SpokenContentBridge.speakOnMainThread(trimmed)

        let placeholderURL = try SilentAudioAsset.placeholderURL()
        return SpeakResponse(
            audioFormat: "mp3",
            audioURL: placeholderURL.absoluteString,
            voiceId: "spoken-content:auto",
            voiceName: "System Spoken Content",
            language: normalizedLanguage,
            rate: clampedRate
        )
    }

    private func normalizeLanguage(_ language: String) -> String {
        let lowercased = language.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lowercased.hasPrefix("en") {
            return "en-US"
        }
        if lowercased == "zh-hant" || lowercased == "zh-tw" {
            return "zh-TW"
        }
        if lowercased.hasPrefix("zh") {
            return "zh-CN"
        }
        return language.isEmpty ? "und" : language
    }
}
