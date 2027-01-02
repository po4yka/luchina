import Accelerate
import Foundation

actor Opus {
    static let shared = Opus()
    private var loaded: (URL, Marian)?

    func translate(_ text: String, weights: URL, vocabulary: URL) throws -> String {
        try Task.checkCancellation()
        if loaded?.0 != weights {
            loaded = nil
            loaded = (weights, try Marian(weights: weights, vocabulary: vocabulary))
        }
        guard let model = loaded?.1 else { throw CocoaError(.fileReadCorruptFile) }
        return try model.translate(text)
    }
}

private struct Marian {
    struct Vocabulary: Decodable {
        let pieces: [String]
        let scores: [String: Float]
        let unknown: Int

        func tokens(_ text: String, ids: [String: Int]) -> [Int] {
            let words = text.precomposedStringWithCompatibilityMapping.split(whereSeparator: \.isWhitespace)
            let input = Array(words.map { "▁" + $0 }.joined())
            let width = min(64, scores.keys.map(\.count).max() ?? 1)
            var best = [Float](repeating: -.infinity, count: input.count + 1)
            var path = [(Int, Int)](repeating: (0, unknown), count: best.count)
            best[0] = 0
            for start in input.indices {
                var piece = ""
                for end in start ..< min(input.count, start + width) {
                    piece.append(input[end])
                    guard let score = scores[piece] ?? (end == start ? -100 : nil) else { continue }
                    let candidate = best[start] + score
                    if candidate > best[end + 1] {
                        best[end + 1] = candidate
                        path[end + 1] = (start, ids[piece] ?? unknown)
                    }
                }
            }
            var result = [0]
            var end = input.count
            while end > 0 {
                result.append(path[end].1)
                end = path[end].0
            }
            return result.reversed()
        }
    }

    struct Reader {
        let data: Data
        var offset = 0

        mutating func take(_ count: Int) throws -> [Float] {
            let end = offset + count * MemoryLayout<Float>.stride
            guard end <= data.count else { throw CocoaError(.fileReadCorruptFile) }
            defer { offset = end }
            return data.withUnsafeBytes { Array(UnsafeRawBufferPointer(rebasing: $0[offset ..< end]).bindMemory(to: Float.self)) }
        }
    }

    struct Linear {
        let weight: [Float]
        let bias: [Float]

        init(_ reader: inout Reader, input: Int = 512, output: Int = 512) throws {
            weight = try reader.take(input * output)
            bias = try reader.take(output)
        }

        func callAsFunction(_ x: [Float]) -> [Float] {
            let width = weight.count / bias.count
            let rows = x.count / width
            var y = Array(repeating: bias, count: rows).flatMap { $0 }
            cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasTrans, Int32(rows), Int32(bias.count), Int32(width),
                        1, x, Int32(width), weight, Int32(width), 1, &y, Int32(bias.count))
            return y
        }
    }

    struct Norm {
        let scale: [Float]
        let bias: [Float]

        init(_ reader: inout Reader) throws {
            scale = try reader.take(512)
            bias = try reader.take(512)
        }

        func add(_ x: [Float], _ residual: [Float]) -> [Float] {
            var y = vDSP.add(x, residual)
            for row in stride(from: 0, to: x.count, by: 512) {
                let range = row ..< row + 512
                let mean = vDSP.mean(y[range])
                var variance: Float = 0
                for i in range { variance += (y[i] - mean) * (y[i] - mean) }
                let gain = 1 / sqrt(variance / 512 + 0.00001)
                for i in 0 ..< 512 { y[row + i] = (y[row + i] - mean) * gain * scale[i] + bias[i] }
            }
            return y
        }
    }

    struct Memory {
        var keys: [Float] = []
        var values: [Float] = []
    }

    struct Attention {
        let query, key, value, out: Linear
        let norm: Norm

        init(_ reader: inout Reader) throws {
            query = try Linear(&reader)
            key = try Linear(&reader)
            value = try Linear(&reader)
            out = try Linear(&reader)
            norm = try Norm(&reader)
        }

        func project(_ x: [Float]) -> Memory { Memory(keys: key(x), values: value(x)) }

        func apply(_ x: [Float], memory: Memory) -> [Float] {
            let q = query(x)
            let rows = x.count / 512
            let columns = memory.keys.count / 512
            var result = [Float](repeating: 0, count: x.count)
            var scores = [Float](repeating: 0, count: rows * columns)
            for head in stride(from: 0, to: 512, by: 64) {
                q.withUnsafeBufferPointer { queries in
                    memory.keys.withUnsafeBufferPointer { keys in
                        cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasTrans, Int32(rows), Int32(columns), 64,
                                    0.125, queries.baseAddress! + head, 512, keys.baseAddress! + head, 512, 0, &scores, Int32(columns))
                    }
                }
                for row in 0 ..< rows {
                    let range = (row * columns) ..< ((row + 1) * columns)
                    let peak = vDSP.maximum(scores[range])
                    var sum: Float = 0
                    for i in range {
                        scores[i] = exp(scores[i] - peak)
                        sum += scores[i]
                    }
                    for i in range { scores[i] /= sum }
                }
                result.withUnsafeMutableBufferPointer { y in
                    memory.values.withUnsafeBufferPointer { values in
                        cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, Int32(rows), 64, Int32(columns),
                                    1, scores, Int32(columns), values.baseAddress! + head, 512, 0, y.baseAddress! + head, 512)
                    }
                }
            }
            return norm.add(out(result), x)
        }
    }

    struct Layer {
        let attention: Attention
        let cross: Attention?
        let expand, reduce: Linear
        let norm: Norm

        init(_ reader: inout Reader, decoder: Bool) throws {
            attention = try Attention(&reader)
            cross = decoder ? try Attention(&reader) : nil
            expand = try Linear(&reader, output: 2048)
            reduce = try Linear(&reader, input: 2048)
            norm = try Norm(&reader)
        }

        func feed(_ x: [Float]) -> [Float] {
            let hidden = expand(x)
            return norm.add(reduce(hidden.map { $0 / (1 + exp(-$0)) }), x)
        }
    }

    let vocabulary: Vocabulary
    let ids: [String: Int]
    let embedding: Linear
    let sourcePositions, targetPositions: [Float]
    let encoder, decoder: [Layer]

    init(weights: URL, vocabulary url: URL) throws {
        vocabulary = try JSONDecoder().decode(Vocabulary.self, from: Data(contentsOf: url))
        ids = Dictionary(vocabulary.pieces.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        guard (3 ... 32000).contains(ids.count), ids.count == vocabulary.pieces.count, !vocabulary.scores.isEmpty,
              ids["</s>"] == 0, ids["<pad>"] == ids.count - 1, ids["<unk>"] == vocabulary.unknown else { throw CocoaError(.fileReadCorruptFile) }
        var reader = Reader(data: try Data(contentsOf: weights, options: .mappedIfSafe))
        embedding = try Linear(&reader, output: ids.count)
        sourcePositions = try reader.take(512 * 512)
        targetPositions = try reader.take(512 * 512)
        encoder = try (0 ..< 6).map { _ in try Layer(&reader, decoder: false) }
        decoder = try (0 ..< 6).map { _ in try Layer(&reader, decoder: true) }
        guard reader.offset == reader.data.count else { throw CocoaError(.fileReadCorruptFile) }
    }

    func embed(_ token: Int, _ position: Int, _ positions: [Float]) -> [Float] {
        let start = token * 512
        let offset = position * 512
        return (0 ..< 512).map { embedding.weight[start + $0] * sqrt(Float(512)) + positions[offset + $0] }
    }

    func translate(_ text: String) throws -> String {
        var remainder = text[...]
        var parts: [String] = []
        while !remainder.isEmpty {
            try Task.checkCancellation()
            var part = remainder.prefix(320)
            if part.endIndex < remainder.endIndex, let space = part.lastIndex(where: \.isWhitespace), space != part.startIndex {
                part = part[...space]
            }
            remainder = remainder[part.endIndex...]
            if part.allSatisfy(\.isWhitespace) { continue }
            let tokens = vocabulary.tokens(String(part), ids: ids)
            parts.append(try decode(tokens))
        }
        return parts.joined(separator: " ")
    }

    private func decode(_ tokens: [Int]) throws -> String {
        guard tokens.count <= 512 else { throw CocoaError(.fileReadTooLarge) }
        var x = tokens.enumerated().flatMap { embed($1, $0, sourcePositions) }
        for layer in encoder {
            try Task.checkCancellation()
            x = layer.feed(layer.attention.apply(x, memory: layer.attention.project(x)))
        }
        let cross = decoder.map { $0.cross?.project(x) }
        var history = [Memory](repeating: Memory(), count: decoder.count)
        var token = ids.count - 1
        var result = ""
        for position in 0 ..< min(512, tokens.count * 3 + 24) {
            try Task.checkCancellation()
            var y = embed(token, position, targetPositions)
            for (i, layer) in decoder.enumerated() {
                let step = layer.attention.project(y)
                history[i].keys += step.keys
                history[i].values += step.values
                y = layer.attention.apply(y, memory: history[i])
                if let memory = cross[i], let attention = layer.cross { y = attention.apply(y, memory: memory) }
                y = layer.feed(y)
            }
            let logits = embedding(y)
            guard let best = logits.indices.dropLast().max(by: { logits[$0] < logits[$1] }), logits[best].isFinite else { break }
            if best == 0 {
                let translated = result.replacingOccurrences(of: "▁", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
                if !translated.isEmpty { return translated }
                break
            }
            token = best
            result += vocabulary.pieces[best]
        }
        throw CocoaError(.fileReadCorruptFile)
    }
}
