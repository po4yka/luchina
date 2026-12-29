import MLXLibrary

extension MLXModel: AnswerModel {
    /// Each model in the MLX format has this file.
    static let file = "config.json"

    func write(_ prompt: AnswerPrompt) async throws -> String {
        try await write(instructions: prompt.instructions, text: prompt.text)
    }
}
