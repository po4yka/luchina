import CLiteRTLM
import Foundation
import LiteRTLM

/// Runs a model file with LiteRT-LM on the processor. The graphics chip is faster but needs more than twice the memory, see `docs/ANSWERS.md`.
actor GemmaModel: AnswerModel {
    static let file = "model.litertlm"
    /// The input and the output together. The library reports only this limit when it cuts a text, so there is no separate limit for the output.
    private static let tokens = 4096

    private var engine: Engine?

    /// `cache` must not be the default folder of the library, which is the folder with the signed files.
    init(_ url: URL, cache: URL) async throws {
        // The log of the library must not contain a text of the user.
        litert_lm_set_min_log_level(kLiteRtLmLogSeveritySilent)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        let engine = try Engine(engineConfig: EngineConfig(modelPath: url.path, backend: .cpu(), maxNumTokens: Self.tokens, cacheDir: cache.path))
        try await engine.initialize()
        self.engine = engine
    }

    func close() { engine = nil }

    func write(_ prompt: any ModelPrompt) async throws -> String {
        try Task.checkCancellation()
        guard let engine else { throw CancellationError() }
        // The most probable word each time: the same input gives the same text.
        let conversation = try await engine.createConversation(with: ConversationConfig(
            systemMessage: Message(prompt.instructions, role: .system), samplerConfig: SamplerConfig(topK: 1, topP: 1, temperature: 1)
        ))
        // This also stops a text in progress, for example after an error.
        defer { conversation.close() }
        return try await withTaskCancellationHandler {
            var text = "", isComplete = false
            do {
                for try await part in conversation.sendMessageStream(Message(prompt.text)) {
                    // A cancellation before the start of the stream has no effect in the library.
                    try Task.checkCancellation()
                    text += part.toString
                    if let reason = part.finishReason { isComplete = reason == "stop" }
                }
            } catch {
                // The library reports its own error after a cancellation.
                try Task.checkCancellation()
                throw error
            }
            try Task.checkCancellation()
            guard isComplete else { throw AnswerModelError.incomplete }
            return text
        } onCancel: { try? conversation.cancel() }
    }
}
