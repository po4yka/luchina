import Accelerate
import Foundation

final class TranslationNetwork {
    typealias Vector = [Float]

    private struct Matrix {
        let pointer: UnsafePointer<UInt8>
        let rows: Int
        let cols: Int
        let kind: Int32
        let stride: Int
    }

    private final class Cache {
        var keys = Vector()
        var values = Vector()
    }

    private var matrices = [String: Matrix]()
    private var cache = [String: Cache]()

    init(bytes: UnsafeRawBufferPointer, tensors: [String: [Int]]) throws {
        guard let base = bytes.baseAddress else { throw TranslationFailure.invalid }
        for (name, t) in tensors {
            guard t.count == 4, (1...300000).contains(t[1]), (1...300000).contains(t[2]), [0, 12, 14].contains(t[3]),
                  t[3] == 0 || t[2].isMultiple(of: 256) else { throw TranslationFailure.invalid }
            let stride = t[3] == 0 ? t[2]*4 : t[2]/256 * (t[3] == 12 ? 144 : 210)
            guard t[0] >= 0, t[0] <= bytes.count - stride*t[1], t[0].isMultiple(of: 4) else { throw TranslationFailure.invalid }
            matrices[name] = Matrix(pointer: base.advanced(by: t[0]).assumingMemoryBound(to: UInt8.self),
                                    rows: t[1], cols: t[2], kind: Int32(t[3]), stride: stride)
        }
    }

    private func row(_ name: String, _ id: Int = 0) throws -> Vector {
        guard let m = matrices[name], (0..<m.rows).contains(id) else { throw TranslationFailure.invalid }
        var x = Vector(repeating: 0, count: m.cols)
        translationRow(m.pointer.advanced(by: id*m.stride), m.kind, Int32(m.cols), &x)
        return x
    }

    private func project(_ x: Vector, _ name: String, bias: Bool = false) throws -> Vector {
        guard let m = matrices[name + ".weight"], !x.isEmpty, x.count.isMultiple(of: m.cols) else { throw TranslationFailure.invalid }
        let count = x.count/m.cols
        var y = Vector(repeating: 0, count: count*m.rows)
        translationProject(m.pointer, m.kind, Int32(m.rows), Int32(m.cols), x, Int32(count), &y)
        guard y[0].isFinite else { throw TranslationFailure.invalid }
        if bias {
            let b = try row(name + ".bias")
            guard b.count == m.rows else { throw TranslationFailure.invalid }
            y.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                for i in 0..<count {
                    let p = base.advanced(by: i*m.rows)
                    vDSP_vadd(p, 1, b, 1, p, 1, vDSP_Length(m.rows))
                }
            }
        }
        return y
    }

    private func norm(_ x: Vector, _ name: String, epsilon: Float? = nil) throws -> Vector {
        let w = try row(name + ".weight")
        guard x.count.isMultiple(of: w.count) else { throw TranslationFailure.invalid }
        var y = x
        let n = Int32(x.count/w.count), d = Int32(w.count)
        if let epsilon {
            let b = try row(name + ".bias")
            guard b.count == w.count else { throw TranslationFailure.invalid }
            translationNorm(&y, n, d, w, b, epsilon)
        } else {
            translationNorm(&y, n, d, w, nil, 1e-6)
        }
        return y
    }

    private func gelu(_ x: Vector, _ gate: Vector? = nil) throws -> Vector {
        var y = x
        if let gate {
            guard gate.count == x.count else { throw TranslationFailure.invalid }
            translationActivate(&y, gate, Int32(x.count))
        } else { translationActivate(&y, nil, Int32(x.count)) }
        return y
    }

    private func attention(_ x: Vector, _ name: String, model: TravelModel, offset: Int? = nil,
                           context: Vector? = nil, bias: Vector? = nil, global: Bool = false) throws -> Vector {
        let roberta = model == .tbilisi, gemma = model == .translategemma
        let width = gemma ? 256 : roberta ? 64 : 128
        let heads = gemma ? 8 : roberta ? 12 : 16
        let groups = gemma ? 4 : heads
        let scale: Float = gemma ? 1/16 : roberta ? 1/8 : 1
        let state = cache[name] ?? Cache()
        if offset != nil || context != nil { cache[name] = state }
        var q = try project(x, name + (roberta ? "self.query" : "q"), bias: roberta)
        let count = q.count/(heads*width)
        guard count > 0, q.count == count*heads*width else { throw TranslationFailure.invalid }
        if context == nil || state.keys.isEmpty {
            var k = try project(context ?? x, name + (roberta ? "self.key" : "k"), bias: roberta)
            let v = try project(context ?? x, name + (roberta ? "self.value" : "v"), bias: roberta)
            if gemma {
                guard k.count == count*groups*width else { throw TranslationFailure.invalid }
                q = try norm(q, name + "q_norm")
                k = try norm(k, name + "k_norm")
                translationRotate(&q, Int32(count), Int32(heads), Int32(offset ?? 0), global ? 1 : 0)
                translationRotate(&k, Int32(count), Int32(groups), Int32(offset ?? 0), global ? 1 : 0)
            }
            state.keys += k
            state.values += v
        }
        let length = state.keys.count/(groups*width)
        guard (1...1024).contains(length), state.values.count == length*groups*width, state.keys.count == state.values.count,
              offset.map({ $0 >= 0 && $0 + count == length }) ?? true else { throw TranslationFailure.invalid }
        var output = Vector(repeating: 0, count: q.count)
        func apply(_ ptr: UnsafePointer<Float>?) {
            translationAttend(q, state.keys, state.values, &output, Int32(count), Int32(length), Int32(heads), Int32(groups),
                              Int32(width), scale, ptr, offset == nil ? 0 : 1, Int32(offset ?? 0))
        }
        if let bias {
            guard bias.count == heads*32 else { throw TranslationFailure.invalid }
            bias.withUnsafeBufferPointer { apply($0.baseAddress) }
        } else { apply(nil) }
        return try project(output, name + (roberta ? "output.dense" : gemma ? "output" : "o"), bias: roberta)
    }

    private func gemma(_ tokens: [Int], _ offset: Int) throws -> Vector {
        var x = try vDSP.multiply(sqrtf(2560), tokens.flatMap { try row("token_embd.weight", $0) })
        for i in 0..<34 {
            try Task.checkCancellation()
            let p = "blk.\(i)."
            let a = try attention(norm(x, p + "attn_norm"), p + "attn_", model: .translategemma, offset: offset, global: (i+1)%6 == 0)
            x = try vDSP.add(x, norm(a, p + "post_attention_norm"))
            let h = try norm(x, p + "ffn_norm")
            let f = try gelu(project(h, p + "ffn_gate"), project(h, p + "ffn_up"))
            x = try vDSP.add(x, norm(project(f, p + "ffn_down"), p + "post_ffw_norm"))
        }
        return try project(norm(Array(x.suffix(2560)), "output_norm"), "token_embd")
    }

    private func madlad(_ tokens: [Int], context: Vector? = nil, offset: Int? = nil) throws -> Vector {
        let stack = context == nil ? "encoder." : "decoder."
        var x = try tokens.flatMap { try row("decoder.embed_tokens.weight", $0) }
        let b = try (0..<32).flatMap { try row(stack + "block.0.layer.0.SelfAttention.relative_attention_bias.weight", $0) }
        for i in 0..<32 {
            try Task.checkCancellation()
            let p = stack + "block.\(i).layer."
            let a = try attention(norm(x, p + "0.layer_norm"), p + "0.SelfAttention.", model: .madlad, offset: offset, bias: b)
            x = vDSP.add(x, a)
            if let context {
                let c = try attention(norm(x, p + "1.layer_norm"), p + "1.EncDecAttention.", model: .madlad, context: context)
                x = vDSP.add(x, c)
            }
            let layer = p + (context == nil ? "1." : "2.")
            let h = try norm(x, layer + "layer_norm")
            let f = layer + "DenseReluDense."
            x = try vDSP.add(x, project(gelu(project(h, f + "wi_0"), project(h, f + "wi_1")), f + "wo"))
        }
        x = try norm(x, stack + "final_layer_norm")
        return context == nil ? x : try project(x, "lm_head")
    }

    private func tbilisi(_ tokens: [Int], context: Vector? = nil, offset: Int? = nil) throws -> Vector {
        let encoder = context == nil
        let p = encoder ? "encoder." : "decoder.roberta."
        let e = p + "embeddings."
        let epsilon: Float = encoder ? 1e-12 : 1e-5
        var position = (offset ?? 0) + 1
        let type = try row(e + "token_type_embeddings.weight")
        var x = try tokens.flatMap { token -> Vector in
            if token != 1 { position += 1 }
            let a = try row(e + "word_embeddings.weight", token)
            let b = try row(e + "position_embeddings.weight", token == 1 ? 1 : position)
            return vDSP.add(vDSP.add(a, type), b)
        }
        x = try norm(x, e + "LayerNorm", epsilon: epsilon)
        for i in 0..<12 {
            try Task.checkCancellation()
            let l = p + "encoder.layer.\(i)."
            let h = encoder ? try norm(x, l + "attention.LayerNorm", epsilon: epsilon) : x
            x = try vDSP.add(x, attention(h, l + "attention.", model: .tbilisi, offset: offset))
            if let context {
                x = try norm(x, l + "attention.output.LayerNorm", epsilon: epsilon)
                x = try vDSP.add(x, attention(x, l + "crossattention.", model: .tbilisi, context: context))
                x = try norm(x, l + "crossattention.output.LayerNorm", epsilon: epsilon)
            }
            let y = encoder ? try norm(x, l + "intermediate.LayerNorm", epsilon: epsilon) : x
            x = try vDSP.add(x, project(gelu(project(y, l + "intermediate.dense", bias: true)), l + "output.dense", bias: true))
            if !encoder { x = try norm(x, l + "output.LayerNorm", epsilon: epsilon) }
        }
        if encoder { return try norm(x, "encoder.LayerNorm", epsilon: epsilon) }
        x = try norm(gelu(project(x, "decoder.lm_head.dense", bias: true)), "decoder.lm_head.layer_norm", epsilon: epsilon)
        return try vDSP.add(project(x, e + "word_embeddings"), row("decoder.lm_head.bias"))
    }

    func generate(_ input: [Int], model: TravelModel) throws -> [Int] {
        let context: Vector
        switch model {
        case .tbilisi: context = try tbilisi(input)
        case .madlad: context = try madlad(input)
        case .translategemma: context = []
        }
        var tokens = [Int]()
        for step in 0..<384 {
            try Task.checkCancellation()
            let logits: Vector
            let previous = tokens.last ?? 0
            switch model {
            case .tbilisi: logits = try tbilisi([previous], context: context, offset: step)
            case .madlad: logits = try madlad([previous], context: context, offset: step)
            case .translategemma: logits = try gemma(step == 0 ? input : [previous], step == 0 ? 0 : input.count + step - 1)
            }
            let (index, peak) = vDSP.indexOfMaximum(logits)
            guard peak.isFinite else { throw TranslationFailure.invalid }
            let id = Int(index)
            if model == .translategemma ? (id == 106 || id == 1) : id == 2 { return tokens }
            if model == .tbilisi, [5, 38, 32].contains(previous), logits[2] > peak - 7 {
                let sum = vDSP.sum(vForce.exp(vDSP.add(-peak, logits)))
                if expf(logits[2]-peak) >= sum * 0.001 { return tokens }
            }
            tokens.append(id)
            if tokens.count >= 16 && tokens.suffix(8).elementsEqual(tokens.dropLast(8).suffix(8)) { throw TranslationFailure.incomplete }
        }
        throw TranslationFailure.incomplete
    }
}
