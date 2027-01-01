import CLiteRTLM
import Foundation
import LiteRTLM

actor GemmaModel: AnswerModel {
    static let file = "model.litertlm"
    private static let tokens = 4096

    private var engine: Engine?

    init(_ url: URL, cache: URL) async throws {
        litert_lm_set_min_log_level(kLiteRtLmLogSeveritySilent)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        let engine = try Engine(engineConfig: EngineConfig(modelPath: url.path, backend: .cpu(), maxNumTokens: Self.tokens, cacheDir: cache.path))
        try await engine.initialize()
        self.engine = engine
    }

    func close() { engine = nil }

    func write(_ prompt: AnswerPrompt) async throws -> String {
        try Task.checkCancellation()
        guard let engine else { throw CancellationError() }
        let conversation = try await engine.createConversation(with: ConversationConfig(
            systemMessage: Message(prompt.instructions, role: .system), samplerConfig: SamplerConfig(topK: 1, topP: 1, temperature: 1)
        ))
        defer { conversation.close() }
        return try await withTaskCancellationHandler {
            var text = "", isComplete = false
            do {
                for try await part in conversation.sendMessageStream(Message(prompt.text)) {
                    try Task.checkCancellation()
                    text += part.toString
                    if let reason = part.finishReason { isComplete = reason == "stop" }
                }
            } catch {
                try Task.checkCancellation()
                throw error
            }
            try Task.checkCancellation()
            guard isComplete else { throw AnswerModelError.incomplete }
            return text
        } onCancel: { try? conversation.cancel() }
    }
}
