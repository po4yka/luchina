#if DEBUG
import Foundation
import simd

/// The anchor is the palm surface, the index pad, the middle of a pinch
/// or the axis of a handle. Opening a grip never changes the object size.
enum HandAction {
    case palm(curl: Float, spread: Float)
    case index(bend: Float)
    case pinch(gap: Float, open: Float)
    case grip(radius: Float, open: Float)
}

/// A chain starts at the knuckle. The thumb starts at the base of its metacarpal.
/// In the local right hand the fingertips point along -X and the nails face +Y.
struct WorkingHand {
    static let lengths: [V3] = [[0.271, 0.181, 0.136], [0.282, 0.201, 0.14],
                                [0.263, 0.189, 0.129], [0.219, 0.147, 0.103], [0.323, 0.209, 0.16]]
    static let widths: [Float] = [0.132, 0.139, 0.129, 0.111, 0.146]
    private static let roots: [V3] = [[0, 0, 0.19], [-0.016, 0, 0.062], [0, 0, -0.066],
                                     [0.046, -0.004, -0.181], [0.163, -0.046, 0.23]]
    private static let pinchCenter = V3(-0.385, -0.282, 0.26)
    let joints: [[V3]]
    let base: V3
    let nails: [V3]

    init(_ action: HandAction, side: Float = 1, scale: Float = 1) {
        var rows = [[V3]]()
        var normals = [V3]()
        let mirror = V3(1, 1, side)
        for i in 0 ... 4 {
            let chain: [V3]
            switch action {
            case let .pinch(gap, open) where i == 0 || i == 4:
                chain = Self.opposition(i, gap: gap / scale, open: open)
            case let .grip(radius, open):
                chain = Self.handle(i, radius: radius / scale, open: open)
            case let .palm(curl, spread):
                chain = Self.flex(i, curl: curl, spread: spread)
            case let .index(bend) where i == 0:
                chain = Self.flex(i, curl: bend * 0.43, spread: 0)
            default:
                chain = Self.flex(i, curl: 0.71 + 0.04 * Float(i), spread: 0.08)
            }
            let distal = simd_normalize(chain[3] - chain[2])
            let dorsal: V3
            if i == 4 {
                dorsal = [0.12, 0.38, 1]
            } else if case .pinch = action, i == 0 {
                dorsal = [-0.68, 0.26, -0.88]
            } else {
                dorsal = simd_cross(distal, [0, 0, 1])
            }
            normals.append(simd_normalize(dorsal - distal * simd_dot(distal, dorsal)) * mirror)
            rows.append(chain)
        }
        let offset: V3
        switch action {
        case .palm: offset = [-0.20, 0.115, 0]
        case .index: offset = [0, 0.06, 0] - rows[0][3]
        case .pinch: offset = -Self.pinchCenter
        case let .grip(radius, _): offset = [0, radius / scale + 0.115, 0]
        }
        base = offset * mirror * scale
        joints = rows.map { chain in chain.map { ($0 + offset) * mirror * scale } }
        nails = normals
    }

    /// Resolve the two proximal links in the plane through the knuckle and the desired pad.
    private static func opposition(_ i: Int, gap: Float, open: Float) -> [V3] {
        let thumb = i == 4
        let root = roots[i]
        let lengths = Self.lengths[i]
        let sign: Float = thumb ? 1 : -1
        let pad = pinchCenter + V3(0, 0, sign * (gap / 2 + widths[i] / 2 - 0.006))
        let direction: V3 = thumb ? [-0.97, -0.15, -0.19] : [-0.205, -0.948, 0.23]
        let last = pad - simd_normalize(direction) * lengths.z
        let ray = simd_normalize(last - root)
        let pole: V3 = thumb ? [0, 0.07, 1] : [0, 1, -0.18]
        let normal = simd_normalize(pole - ray * simd_dot(ray, pole))
        let distance = simd_length(last - root)
        let run = (lengths.x * lengths.x - lengths.y * lengths.y + distance * distance) / (2 * distance)
        let height = sqrt(max(0, lengths.x * lengths.x - run * run))
        let first = root + ray * run + normal * height
        let rotate = simd_quatf(angle: sign * 0.244 * open, axis: [0, 1, 0])
        return [root, first, last, pad].map { root + rotate.act($0 - root) }
    }

    private static func flex(_ i: Int, curl: Float, spread: Float) -> [V3] {
        var p = roots[i]
        var result = [p]
        let fan: Float = [0.21, 0.063, -0.116, -0.293, 0.39][i] * spread
        let first = curl * 0.88
        let middle = curl * 1.34
        let distal = 0.68 * middle
        let angles = V3(first, first + middle, first + middle + distal)
        for j in 0 ... 2 {
            let axis: V3
            if i == 4 {
                let yaw: Float = [0.695, 0.21, 0.068][j] + fan - curl * Float(j) * 0.62
                let bend: Float = [-0.025, 0.013, 0.008][j] + curl * (0.59 + Float(j) * 0.21)
                axis = [-cos(bend) * cos(yaw), -sin(bend), cos(bend) * sin(yaw)]
            } else {
                let slope = asin((0.115 + roots[i].y - widths[i] / 2 + 0.006) / lengths[i].sum())
                let angle = angles[j] + slope * (1 - curl)
                axis = [-cos(angle) * cos(fan), -sin(angle), cos(angle) * sin(fan)]
            }
            p += axis * lengths[i][j]
            result.append(p)
        }
        return result
    }

    /// Place successive links on tangents of a cylinder. Interpolate the joint angles,
    /// not the pad positions, so opening the hand preserves the length of each link.
    private static func handle(_ i: Int, radius: Float, open: Float) -> [V3] {
        let shift = V3(0, radius + 0.115, 0)
        var p = roots[i] + shift
        var result = [roots[i]]
        for j in 0 ... 2 {
            let clearance = radius + widths[i] / 2 - 0.003 * Float(j)
            let angle = atan2(p.y, p.x)
            let tangent = acos(min(1, clearance / hypot(p.x, p.y)))
            let turn = Float.pi / 2 + tangent
            let closed = i == 4 ? angle - turn : angle + turn
            let along = i == 4 ? -0.17 * Float(j + 1) : 0
            let relaxed = i == 4 ? -Float.pi * 0.29 : Float.pi
            let a = closed + atan2(sin(relaxed - closed), cos(relaxed - closed)) * open
            let d = V3(cos(a) * cos(along), sin(a) * cos(along), sin(along))
            result.append(result[j] + d * lengths[i][j])
            p += V3(cos(closed) * cos(along), sin(closed) * cos(along), sin(along)) * lengths[i][j]
        }
        return result
    }
}

extension SceneDrawing {
    mutating func workingHand(at target: V3, _ action: HandAction,
                              rotation: simd_quatf = simd_quatf(real: 1, imag: .zero),
                              side: Float = 1, scale: Float = 1, glove: Bool = false, sleeve: Bool = true) {
        let hand = WorkingHand(action, side: side, scale: scale)
        let skin: SceneTint = glove ? .teal : .skin
        func world(_ p: V3) -> V3 { target + rotation.act(p) }
        func point(_ p: V3) -> V3 { world(hand.base + p * scale) }
        let frame = rotation * simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            * simd_quatf(angle: .pi / 2, axis: [0, 1, 0])
        turned(point([0.246, 0, 0]), V3(0.545, 0.649, 0.23) * scale, .palm, skin, rotation: frame)
        ball(point([0.512, 0, 0]), V3(0.314, 0.213, 0.363) * scale, skin, rotation: rotation)
        ball(point([0.266, -0.026, side * 0.17]), V3(0.32, 0.165, 0.197) * scale, skin, rotation: rotation)
        group(visible: sleeve) { drawing in
            drawing.turned(point([0.795, 0, 0]), V3(0.385, 0.447, 0.322) * scale, .sleeve, .blue, rotation: frame)
            drawing.turned(point([0.619, 0, 0]), V3(0.373, 0.123, 0.304) * scale, .knuckle, .fabric, rotation: frame)
            drawing.turned(point([0.668, 0, 0]), V3(0.384, 0.026, 0.314) * scale, .knuckle, .sky, rotation: frame)
        }
        for (i, row) in hand.joints.enumerated() {
            let chain = row.map(world)
            for j in 0 ..< 3 {
                let width = (WorkingHand.widths[i] - Float(j) * 0.006) * scale
                let a = chain[j], b = chain[j + 1]
                limb(a, b, width: width, overlap: width * 0.5, profile: .knuckle, tint: skin)
                ball(a, V3(repeating: width), skin)
            }
            let width = (WorkingHand.widths[i] - 0.012) * scale
            let axis = simd_normalize(chain[3] - chain[2])
            let normal = rotation.act(hand.nails[i])
            let nail = simd_quatf(simd_float3x3(columns: (simd_cross(axis, normal), axis, normal)))
            ball(chain[3], V3(repeating: width), skin)
            ball(chain[3] - axis * (0.234 * width) + normal * (0.46 * width),
                 V3(0.614, 0.803, 0.113) * width, glove ? .water : .nail, rotation: nail)
        }
    }
}
#endif
