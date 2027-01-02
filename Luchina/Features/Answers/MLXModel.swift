import MLXLibrary

extension MLXModel: AnswerModel {
    static let file = "config.json"

    func write(_ prompt: AnswerPrompt) async throws -> String {
        try await write(instructions: prompt.instructions, text: prompt.text)
    }
}
