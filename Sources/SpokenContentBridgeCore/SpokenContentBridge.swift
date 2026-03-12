import AppKit
import Foundation

@MainActor
public final class SpokenContentBridge {
    public static let shared = SpokenContentBridge()

    private let textView: NSTextView

    private init() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 1, height: 1))
        textView.isEditable = true
        textView.isSelectable = true
        textView.importsGraphics = false
        textView.isRichText = false
        textView.usesAdaptiveColorMappingForDarkAppearance = false
        self.textView = textView
    }

    public func speak(_ text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SpokenContentBridgeError(type: "param", message: "The 'text' field is required.")
        }

        textView.stopSpeaking(nil)
        textView.string = trimmed
        textView.setSelectedRange(NSRange(location: 0, length: (trimmed as NSString).length))
        textView.startSpeaking(nil)
    }

    public static func speakOnMainThread(_ text: String) async throws {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                do {
                    try SpokenContentBridge.shared.speak(text)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
