import Foundation
import FoundationModels

/// Polish ⚡︎: rewrites the text before the cursor with Apple's on-device model (nothing leaves
/// the phone). Same language in, same language out.
@available(iOS 26.0, *)
enum Polish {
    enum Failure: LocalizedError {
        case unavailable
        var errorDescription: String? { "呢部機未有 Apple Intelligence 本機模型，用唔到 polish" }
    }

    static func run(_ text: String) async throws -> String {
        guard case .available = SystemLanguageModel.default.availability else { throw Failure.unavailable }
        let session = LanguageModelSession(instructions: """
            Polish the user's message: fix typos, grammar and punctuation, keep the meaning, tone \
            and language (Cantonese stays Cantonese in Traditional Chinese, English stays English, \
            mixed stays mixed). Reply with the polished message only.
            """)
        return try await session.respond(to: text).content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
