import Foundation
import MLX
import MLXLLM
import MLXLMCommon
import Tokenizers

/// Runs the text part of a model folder in the MLX format on the graphics chip. It uses only local files.
public actor MLXModel {
    public enum Failure: Error { case unsupportedDevice, incomplete }

    /// The input and the output together, the same as for Gemma.
    private static let tokens = 4096

    private var container: ModelContainer?

    public init(_ folder: URL) async throws {
        #if targetEnvironment(simulator)
        // MLX stops the app in the simulator.
        throw Failure.unsupportedDevice
        #else
        // Without a limit, MLX keeps the memory of old results. This is the value of the examples for the iPhone.
        Memory.cacheLimit = 20 << 20
        await LLMTypeRegistry.shared.registerModelType("lfm3_omni") { data in
            LFM3Model(try JSONDecoder().decode(OmniConfiguration.self, from: data).text)
        }
        // Without this handler, an error of the library stops the app.
        container = try await withError { try await LLMModelFactory.shared.loadContainer(from: folder, using: LocalTokenizer.Loader()) }
        #endif
    }

    public func close() {
        container = nil
        Memory.clearCache()
    }

    public func write(instructions: String, text: String) async throws -> String {
        try Task.checkCancellation()
        guard let container else { throw CancellationError() }
        return try await withError {
            // The models can write their thoughts before the answer. This needs time and memory, and the app does not show them.
            let input = try await container.prepare(input: UserInput(
                chat: [.system(instructions), .user(text)], additionalContext: ["enable_thinking": false]
            ))
            try Task.checkCancellation()
            let rest = Self.tokens - input.text.tokens.size
            guard rest > 0 else { throw Failure.incomplete }
            var output = "", isComplete = false
            // The most probable word each time: the same input gives the same text.
            for await part in try await container.generate(input: input, parameters: GenerateParameters(maxTokens: rest, temperature: 0)) {
                try Task.checkCancellation()
                switch part {
                case let .chunk(text): output += text
                case let .info(info): if case .stop = info.stopReason { isComplete = true }
                default: break
                }
            }
            try Task.checkCancellation()
            guard isComplete else { throw Failure.incomplete }
            return output
        }
    }
}

/// LFM3-Omni has the settings of its text model in a part of the file. `LFM3Model` ignores the weights for images and sound.
private struct OmniConfiguration: Decodable {
    let text: LFM3Configuration
    enum CodingKeys: String, CodingKey { case text = "text_config" }
}

/// The macro of `mlx-swift-lm` makes the same code, but each build then needs a permission for the macro.
private struct LocalTokenizer: MLXLMCommon.Tokenizer {
    struct Loader: TokenizerLoader {
        func load(from directory: URL) async throws -> any MLXLMCommon.Tokenizer {
            LocalTokenizer(value: try await AutoTokenizer.from(modelFolder: directory))
        }
    }

    let value: any Tokenizers.Tokenizer

    var bosToken: String? { value.bosToken }
    var eosToken: String? { value.eosToken }
    var unknownToken: String? { value.unknownToken }

    func encode(text: String, addSpecialTokens: Bool) -> [Int] { value.encode(text: text, addSpecialTokens: addSpecialTokens) }
    func decode(tokenIds: [Int], skipSpecialTokens: Bool) -> String { value.decode(tokens: tokenIds, skipSpecialTokens: skipSpecialTokens) }
    func convertTokenToId(_ token: String) -> Int? { value.convertTokenToId(token) }
    func convertIdToToken(_ id: Int) -> String? { value.convertIdToToken(id) }
    func applyChatTemplate(messages: [[String: any Sendable]], tools: [[String: any Sendable]]?, additionalContext: [String: any Sendable]?) throws -> [Int] {
        try value.applyChatTemplate(messages: messages, tools: tools, additionalContext: additionalContext)
    }
}
