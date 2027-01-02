import Accelerate
import CryptoKit
import Foundation

enum TranslationFailure: Error { case invalid, unavailable, tooLong, incomplete }

private struct TranslationIndex: Decodable {
    let pieces: [String]
    let output: [String]?
    let scores: [Float]?
    let merges: [String]?
    let tensors: [String: [Int]]
}

private final class TravelVocabulary {
    let index: TranslationIndex
    let model: TravelModel
    let ids: [Data: Int]
    let ranks: [Data: Int]

    init(index: TranslationIndex, model: TravelModel) {
        self.index = index
        self.model = model
        ids = Dictionary(index.pieces.enumerated().lazy.map { (Data($1.utf8), $0) }, uniquingKeysWith: min)
        ranks = Dictionary((index.merges ?? []).enumerated().lazy.map { (Data($1.utf8), $0) }, uniquingKeysWith: min)
    }

    func bpe(_ text: String) throws -> [Int] {
        var parts = text.replacingOccurrences(of: " ", with: "▁").unicodeScalars.map(String.init)
        while parts.count > 1 {
            try Task.checkCancellation()
            var rank = Int.max, at = 0
            for i in 1..<parts.count {
                if let value = ranks[Data((parts[i-1] + " " + parts[i]).utf8)], value < rank {
                    rank = value
                    at = i
                }
            }
            if rank == Int.max { break }
            parts[at-1] += parts.remove(at: at)
        }
        return parts.flatMap { piece -> [Int] in
            if let id = ids[Data(piece.utf8)], id >= (model == .tbilisi ? 259 : 494) || (model == .translategemma && piece.first == "\n") { return [id] }
            return piece.utf8.map { Int($0) + (model == .tbilisi ? 3 : 238) }
        }
    }

    func unigram(_ text: String, scores: [Float]) throws -> [Int] {
        let data = Array(("▁" + text.replacingOccurrences(of: " ", with: "▁")).utf8)
        var best = [Float](repeating: -.infinity, count: data.count + 1)
        var back = [(Int, Int)](repeating: (0, 0), count: best.count)
        best[0] = 0
        for i in data.indices where best[i].isFinite {
            try Task.checkCancellation()
            var single = false
            for end in (i+1)...min(data.count, i+128) where end == data.count || data[end] & 192 != 128 {
                guard let id = ids[Data(data[i..<end])], id > 2 else { continue }
                if String(decoding: data[i..<end], as: UTF8.self).unicodeScalars.count == 1 { single = true }
                let score = best[i] + scores[id]
                if score > best[end] { best[end] = score; back[end] = (i, id) }
            }
            if !single {
                var end = i + 1
                while end < data.count && data[end] & 192 == 128 { end += 1 }
                if best[i] - 100 > best[end] { best[end] = best[i] - 100; back[end] = (i, 0) }
            }
        }
        var result = [Int](), i = data.count
        while i > 0 {
            let (previous, token) = back[i]
            result.append(token)
            i = previous
        }
        return result.reversed()
    }

    func encode(_ text: String, _ source: String, _ target: String) throws -> [Int] {
        switch model {
        case .tbilisi: return try [0, 1] + bpe("▁" + text) + [2]
        case .madlad:
            guard let scores = index.scores else { throw TranslationFailure.invalid }
            return try unigram("<2\(target)> " + text, scores: scores) + [2]
        case .translategemma:
            let names = ["ka": "Georgian", "ru": "Russian", "en": "English"]
            guard let a = names[source], let b = names[target] else { throw TranslationFailure.unavailable }
            let request = """
            user
            You are a professional \(a) (\(source)) to \(b) (\(target)) translator. Your goal is to accurately convey the meaning and nuances of the original \(a) text while adhering to \(b) grammar, vocabulary, and cultural sensitivities.
            Produce only the \(b) translation, without any additional explanations or commentary. Please translate the following \(a) text into \(b):


            \(text)
            """
            var tokens = try [2, 105] + bpe(request)
            tokens += try [106] + bpe("\n") + [105] + bpe("model\n")
            return tokens
        }
    }

    func decode(_ tokens: [Int]) throws -> String {
        let pieces = index.output ?? index.pieces
        var bytes = [UInt8]()
        for id in tokens {
            if model == .tbilisi && (id == 0 || id == 1) { continue }
            guard pieces.indices.contains(id) else { throw TranslationFailure.invalid }
            if model == .translategemma, (238..<494).contains(id) { bytes.append(UInt8(id-238)) }
            else { bytes += pieces[id].utf8 }
        }
        let result = String(decoding: bytes, as: UTF8.self).replacingOccurrences(of: "▁", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { throw TranslationFailure.incomplete }
        return result
    }
}

actor TravelInference {
    static let shared = TravelInference()
    private var loaded: (folder: URL, vocabulary: TravelVocabulary, data: Data)?

    private func read(_ url: URL, _ file: (size: Int, digest: String)) throws -> Data {
        guard try url.resourceValues(forKeys: [.fileSizeKey]).fileSize == file.size else { throw TranslationFailure.invalid }
        let data = try Data(contentsOf: url, options: .alwaysMapped)
        var hash = SHA256()
        try data.withUnsafeBytes { bytes in
            for i in stride(from: 0, to: bytes.count, by: 1<<20) {
                try Task.checkCancellation()
                hash.update(bufferPointer: UnsafeRawBufferPointer(rebasing: bytes[i..<min(i+(1<<20), bytes.count)]))
            }
        }
        guard data.count == file.size, hash.finalize().map({ String(format: "%02x", $0) }).joined() == file.digest else {
            throw TranslationFailure.invalid
        }
        return data
    }

    func release() { loaded = nil }

    func translate(_ text: String, from: String, to: String, model: TravelModel, folder: URL) throws -> String {
        try Task.checkCancellation()
        guard model.supports(from, to), !text.isEmpty, text.utf8.count <= 32000 else { throw TranslationFailure.unavailable }
        if loaded?.folder != folder || loaded?.vocabulary.model != model {
            loaded = nil
            let data = try read(folder.appendingPathComponent("index.json"), model.index)
            let index = try JSONDecoder().decode(TranslationIndex.self, from: data)
            let weights = try read(folder.appendingPathComponent("weights.bin"), model.weights)
            loaded = (folder, TravelVocabulary(index: index, model: model), weights)
        }
        guard let loaded else { throw TranslationFailure.unavailable }
        let vocabulary = loaded.vocabulary
        var results = [String]()
        var pending = text.split(whereSeparator: \.isNewline).map(String.init)
        if model == .tbilisi {
            pending = pending.flatMap { $0.replacingOccurrences(of: #"(?<=[.!?…])\s+"#, with: "\n", options: .regularExpression).components(separatedBy: "\n") }
        }
        while !pending.isEmpty {
            try Task.checkCancellation()
            let part = pending.removeFirst().split(whereSeparator: \.isWhitespace).joined(separator: " ")
            guard !part.isEmpty else { continue }
            let period = model == .tbilisi && !".!?…".contains(part.last ?? ".")
            let input = part.count <= 600 ? try vocabulary.encode(part + (period ? "." : ""), from, to) : []
            if input.isEmpty || input.count > (model == .tbilisi ? 128 : 384) {
                guard part.count > 1 else { throw TranslationFailure.tooLong }
                let half = part.index(part.startIndex, offsetBy: min(500, part.count/2))
                let split = part[..<half].lastIndex(of: " ") ?? half
                pending.insert(contentsOf: [String(part[..<split]), String(part[split...])], at: 0)
                continue
            }
            let tokens = try loaded.data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
                try TranslationNetwork(bytes: bytes, tensors: vocabulary.index.tensors).generate(input, model: model)
            }
            var output = try vocabulary.decode(tokens)
            if model == .tbilisi {
                output = output.replacingOccurrences(of: #" +([.,!?:;])"#, with: "$1", options: .regularExpression)
                if period && output.hasSuffix(".") { output.removeLast() }
            }
            guard !output.isEmpty else { throw TranslationFailure.incomplete }
            results.append(output)
        }
        guard !results.isEmpty else { throw TranslationFailure.incomplete }
        return results.joined(separator: "\n")
    }
}
