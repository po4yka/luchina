import Accelerate
import CLiteRTLM
import CryptoKit
import Foundation
import LiteRTLM
import UIKit

/// Compares the meaning of a question with the texts of the guides. `docs/ANSWERS.md` describes the package.
actor MeaningModel {
    static let file = "model.litertlm"
    static let vectorFile = "vectors.bin"
    /// The first numbers of a vector are the most important ones. More numbers gave no better result.
    private static let size = 256
    /// The first bytes of the hash of the text, then one byte for each number.
    private static let keySize = 8

    /// The model needs these words, see the description of the authors. A phrase is a question of a user.
    static func question(_ text: String) -> String { "task: search result | query: " + text.trimmed }
    static func document(_ text: String) -> String { "title: none | text: " + text.trimmed }

    private let engine: EmbeddingEngine
    private let texts: [GuideMeaningText]
    private var vectors: [Float] = []

    /// The package has the values of the guides. A new text of the app is not in an older package, so the iPhone calculates its value one time and keeps it next to the signed files.
    init(_ model: URL, vectors file: URL?, cache: URL, texts: [GuideMeaningText] = GuideMeaningText.bundled) async throws {
        // The log of the library must not contain a text of the user.
        litert_lm_set_min_log_level(kLiteRtLmLogSeveritySilent)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        self.texts = texts
        engine = EmbeddingEngine(config: EmbeddingEngineConfig(modelPath: model.path, backend: .cpu(), cacheDir: cache.path))
        try await engine.initialize()
        let saved = cache.appending(path: Self.vectorFile), keys = texts.map { Self.key($0.text) }
        var known = Self.read(saved)
        if let file { known.merge(Self.read(file)) { _, signed in signed } }
        do {
            var new = 0
            for (index, key) in keys.enumerated() where known[key] == nil {
                try Task.checkCancellation()
                // Many new texts can need some minutes. The words find the guides until then.
                guard !ProcessInfo.processInfo.isLowPowerModeEnabled, ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue else { throw CancellationError() }
                known[key] = Self.pack(try await vector(texts[index].text))
                new += 1
                if new % 200 == 0 { try? Self.write(keys, known, to: saved) }
            }
            if new > 0 { try? Self.write(keys, known, to: saved) }
        } catch {
            // The next start continues.
            try? Self.write(keys, known, to: saved)
            await engine.close()
            throw error
        }
        vectors = keys.flatMap { Self.unit(known[$0]!.map { Float(Int8(bitPattern: $0)) }) }
    }

    func close() async { await engine.close() }

    /// What the texts near the question tell about its guide and about danger.
    func near(_ question: String) async throws -> QuestionMeaning? {
        try Task.checkCancellation()
        let asked = try await vector(Self.question(question))
        var values = [Float](repeating: 0, count: texts.count)
        vDSP_mmul(vectors, 1, asked, 1, &values, 1, vDSP_Length(texts.count), 1, vDSP_Length(Self.size))
        return questionMeaning(texts: zip(texts, values).map { TextMeaning(id: $0.id, score: $1, danger: $0.danger) })
    }

    /// How near each passage is to the question, from -1 to 1.
    func near(_ question: String, passages: [String]) async throws -> [Float] {
        try Task.checkCancellation()
        let asked = try await vector(Self.question(question))
        var values: [Float] = []
        for passage in passages {
            try Task.checkCancellation()
            values.append(vDSP.dot(asked, try await vector(Self.document(passage))))
        }
        return values
    }

    private func vector(_ text: String) async throws -> [Float] {
        let values = try await engine.computeEmbedding(contents: [.text(text)]).embedding
        guard values.count >= Self.size, values.allSatisfy(\.isFinite) else { throw CocoaError(.fileReadCorruptFile) }
        return Self.unit(Array(values.prefix(Self.size)))
    }

    private static func unit(_ values: [Float]) -> [Float] {
        let length = vDSP.sumOfSquares(values).squareRoot()
        return length > 0 ? vDSP.divide(values, length) : values
    }

    private static func key(_ text: String) -> Data { Data(SHA256.hash(data: Data(text.utf8)).prefix(keySize)) }

    private static func pack(_ values: [Float]) -> Data {
        let top = max(vDSP.maximumMagnitude(values), .leastNormalMagnitude)
        return Data(values.map { UInt8(bitPattern: Int8(($0 / top * 127).rounded())) })
    }

    private static func read(_ url: URL) -> [Data: Data] {
        guard let data = try? Data(contentsOf: url), data.count.isMultiple(of: keySize + size) else { return [:] }
        return Dictionary(stride(from: 0, to: data.count, by: keySize + size).map { (Data(data[$0 ..< $0 + keySize]), Data(data[$0 + keySize ..< $0 + keySize + size])) }) { first, _ in first }
    }

    private static func write(_ keys: [Data], _ known: [Data: Data], to url: URL) throws {
        var seen = Set<Data>()
        try keys.filter { seen.insert($0).inserted }.reduce(into: Data()) { data, key in if let value = known[key] { data += key + value } }.write(to: url, options: .atomic)
    }
}

/// Keeps the model open while the screen for questions is open. The app is complete without it, so an error has no message.
@MainActor
final class MeaningHost {
    private var model: (folder: URL, value: Task<MeaningModel, any Error>)?
    /// The last model that closes. Two models must not be in memory at the same time.
    private var closing: Task<Void, Never>?
    private var observer: (any NSObjectProtocol)?

    init() {
        observer = NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.release() }
        }
    }

    isolated deinit {
        release()
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    func prepare(_ package: InstalledPackage?) {
        guard let package, let url = package.url(MeaningModel.file) else { return release() }
        guard model?.folder != package.folder else { return }
        release()
        // Next to the signed files, so the removal of this version also removes the cache.
        let closing = closing
        model = (package.folder, Task.detached(priority: .userInitiated) {
            await closing?.value
            try Task.checkCancellation()
            return try await MeaningModel(url, vectors: package.url(MeaningModel.vectorFile), cache: package.folder.appending(path: "Cache"))
        })
    }

    /// Nothing without the package or after an error.
    func values(_ question: String) async -> QuestionMeaning? { await use { try await $0.near(question) } ?? nil }

    /// Empty without the package or after an error.
    func values(_ question: String, passages: [String]) async -> [Float] { await use { try await $0.near(question, passages: passages) } ?? [] }

    private func use<Value: Sendable>(_ work: @Sendable (MeaningModel) async throws -> Value) async -> Value? {
        guard let current = model else { return nil }
        do { return try await work(current.value.value) } catch {
            // The next question can try again.
            if !Task.isCancelled, model?.value == current.value { release() }
            return nil
        }
    }

    func release() {
        guard let value = model?.value else { return }
        model = nil
        value.cancel()
        closing = Task.detached { if let model = try? await value.value { await model.close() } }
    }
}
