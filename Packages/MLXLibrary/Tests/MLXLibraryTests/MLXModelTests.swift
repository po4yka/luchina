import Foundation
import MLX
import MLXLibrary
import Testing

@Suite(.serialized) struct MLXModelTests {
    @Test func aDamagedFolderGivesAnError() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data(#"{"model_type": "qwen3"}"#.utf8).write(to: folder.appending(path: "config.json"))
        await #expect(throws: (any Error).self) { _ = try await MLXModel(folder) }
    }

    /// Runs a real model. Set `TEST_RUNNER_MLX_MODEL` to its folder.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MLX_MODEL"] != nil)) func aRealModelWritesStopsAndCloses() async throws {
        let path = try #require(ProcessInfo.processInfo.environment["MLX_MODEL"])
        let clock = ContinuousClock(), start = clock.now
        let model = try await MLXModel(URL(filePath: path))
        print("MLX_MODEL open:", clock.now - start, "active MB:", Memory.activeMemory >> 20)
        let rules = "Answer with one short sentence. Use only the passage."
        let texts = [
            "Passage: A ferry ticket costs 4 coins.\n\nQuestion: How much is a ferry ticket?",
            "Translate from English to Russian. Write only the translation: Boil the water before you drink it.",
        ]
        for (index, text) in texts.enumerated() {
            let start = clock.now
            let output = try await model.write(instructions: index == 0 ? rules : "You are a translator.", text: text)
            print("MLX_MODEL text:", output, clock.now - start)
            #expect(!output.isEmpty && !output.contains("<think>"))
            if index == 0 { #expect(output.contains("4") || output.localizedCaseInsensitiveContains("four")) }
        }
        print("MLX_MODEL peak MB:", Memory.peakMemory >> 20)
        await #expect(throws: MLXModel.Failure.self) { try await model.write(instructions: rules, text: String(repeating: "water ", count: 5000)) }
        let work = Task { try await model.write(instructions: "You write long stories.", text: "Write a story of 1000 words about a lamp.") }
        try await Task.sleep(for: .milliseconds(700))
        work.cancel()
        await #expect(throws: CancellationError.self) { try await work.value }
        // A stopped text does not block the next one.
        #expect(try await !model.write(instructions: rules, text: texts[0]).isEmpty)
        await model.close()
        #expect(Memory.activeMemory < 200 << 20)
    }
}
