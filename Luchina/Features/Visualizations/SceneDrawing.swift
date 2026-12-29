import simd

typealias V3 = SIMD3<Float>

enum SceneTint: CaseIterable {
    case porcelain, silver, graphite, ink, slate, blue, sky, water, teal, amber, gold, sand, clay, sage, wood
    case mat, still
    case skin, nail, helperSkin, helperNail, grayHair, chestnut, darkHair, fairHair, bone, fabric, rubber, brass, aluminum, leather, glass
}

/// Each point is [height from the bottom, fraction of the outer radius].
/// Trace the outside from bottom to top. A hollow profile returns along its inside.
struct SceneProfile: Hashable {
    let points: [SIMD2<Float>]
    let hollow: Bool

    init(_ points: [SIMD2<Float>], hollow: Bool = false) {
        self.points = points
        self.hollow = hollow
    }
}

/// A complete pose in model space. Y points up. The front of the model faces positive Z.
/// Keep each part in the same slot throughout a motion. The renderer reuses its mesh.
struct SceneDrawing {
    let showsJoints: Bool

    init(showsJoints: Bool = false) {
        self.showsJoints = showsJoints
    }

    enum Shape: Hashable {
        case box(radius: Float), ball, cylinder, turned(SceneProfile), face
    }

    struct Part {
        let shape: Shape
        var center: V3
        let size: V3
        var rotation: simd_quatf
        var tint: SceneTint
        var visible = true
    }

    private(set) var parts: [Part] = []
    private(set) var contacts: [Contact] = []
    /// The people keep their order and look during a motion. The renderer reuses their models.
    private(set) var people: [Figure] = []
    /// The camera frames the whole motion if this is empty.
    var focus: SceneFocus?

    struct Contact: Equatable {
        let center: V3
        let width: Float
        let depth: Float
        let strength: Float
        let yaw: Float
    }

    mutating func person(_ person: ScenePerson) { people.append(Figure(person)) }

    /// Keep the same mesh slots in both branches of an interactive comparison.
    mutating func group(visible: Bool, draw: (inout SceneDrawing) -> Void) {
        let start = parts.count
        draw(&self)
        if !visible {
            for index in start ..< parts.count { parts[index].visible = false }
        }
    }

    /// Give the helper a warmer light skin tone. The hands then stay distinct where they touch the other person.
    mutating func asHelper(draw: (inout SceneDrawing) -> Void) {
        let start = parts.count
        draw(&self)
        for index in start ..< parts.count {
            switch parts[index].tint {
            case .skin: parts[index].tint = .helperSkin
            case .nail: parts[index].tint = .helperNail
            case .clay: parts[index].tint = .leather
            case .leather: parts[index].tint = .ink
            default: break
            }
        }
    }

    /// Turn everything in the closure about the origin of the scene.
    mutating func rotated(_ turn: simd_quatf, draw: (inout SceneDrawing) -> Void) {
        let start = parts.count
        draw(&self)
        for index in start ..< parts.count {
            parts[index].center = turn.act(parts[index].center)
            parts[index].rotation = turn * parts[index].rotation
        }
    }

    /// Move everything in the closure from the origin to a place in the scene.
    mutating func placed(_ turn: simd_quatf, at center: V3, draw: (inout SceneDrawing) -> Void) {
        let start = parts.count
        rotated(turn, draw: draw)
        for index in start ..< parts.count { parts[index].center += center }
    }

    /// Place a soft footprint on a support surface. It must not affect framing or selection.
    mutating func contact(_ center: V3, width: Float, depth: Float, strength: Float = 0.35, yaw: Float = 0) {
        contacts.append(Contact(center: center, width: width, depth: depth, strength: strength, yaw: yaw))
    }

    mutating func turned(_ center: V3, _ size: V3, _ profile: SceneProfile, _ tint: SceneTint,
                         rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        parts.append(Part(shape: .turned(profile), center: center, size: size, rotation: rotation, tint: tint))
    }

    /// The mesh joins the skull, cheeks, chin and nose. Ears, hair and eyes are separate parts.
    /// shortcut: the nose goes 0.034 past the size of the part. Count it before a scene frames a face without a margin.
    mutating func wholeFace(_ center: V3, rotation: simd_quatf) {
        parts.append(Part(shape: .face, center: center, size: SceneProfile.faceSize, rotation: rotation, tint: .skin))
    }

    mutating func box(_ center: V3, _ size: V3, _ tint: SceneTint, radius: Float = 0,
                      rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        let corner = min(radius, size.min() * 0.49)
        parts.append(Part(shape: .box(radius: corner), center: center, size: size, rotation: rotation, tint: tint))
    }

    mutating func ball(_ center: V3, _ size: V3, _ tint: SceneTint, rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        parts.append(Part(shape: .ball, center: center, size: size, rotation: rotation, tint: tint))
    }

    mutating func cylinder(_ center: V3, radius: Float, height: Float, _ tint: SceneTint,
                           rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        parts.append(Part(shape: .cylinder, center: center, size: [2 * radius, height, 2 * radius], rotation: rotation, tint: tint))
    }

    mutating func rod(_ from: V3, _ to: V3, radius: Float, _ tint: SceneTint) {
        let axis = to - from
        let length = simd_length(axis)
        let orientation = length > 0 ? simd_quatf(from: [0, 1, 0], to: axis / length) : simd_quatf(real: 1, imag: .zero)
        cylinder((from + to) / 2, radius: radius, height: max(0.0001, length), tint, rotation: orientation)
    }
}

extension SceneDrawing {
    /// Faces at the same depth flicker as the model turns. Where flat faces of two colors share a plane,
    /// the part drawn later lies above. The result is the growth of each part on every side.
    /// One step is about a tenth of a pixel, so it does not move an edge that the reader can see.
    static func lifts(in poses: [[Part]]) -> [Float] {
        guard let start = poses.first else { return [] }
        var steps = Array(repeating: 0, count: start.count)
        let flat = start.indices.filter { start[$0].shape != .ball }
        for (order, upper) in flat.enumerated() {
            for lower in flat[..<order] where steps[lower] >= steps[upper] {
                if poses.contains(where: { $0[upper].sharesPlane(with: $0[lower]) }) { steps[upper] = steps[lower] + 1 }
            }
        }
        return steps.map { 0.0002 * Float($0) }
    }
}

extension SceneDrawing.Part {
    private var axes: simd_float3x3 { simd_float3x3(rotation) }

    /// Neither part is a ball. Test a face plane of each, then look for a gap along the edges of both.
    /// A round end counts as its bounding square. An extra step there is harmless.
    func sharesPlane(with other: Self) -> Bool {
        guard visible, other.visible, tint != other.tint else { return false }
        let offset = other.center - center
        let reach = simd_length(size) + simd_length(other.size)
        guard simd_length_squared(offset) < reach * reach / 4 else { return false }
        let own = axes, others = other.axes
        func half(_ axes: simd_float3x3, _ size: V3, _ direction: V3) -> Float {
            simd_dot(abs(direction * axes), size) / 2
        }
        func isFlat(_ part: Self, _ axes: simd_float3x3, along direction: V3) -> Bool {
            let turn = abs(direction * axes)
            if case .box = part.shape { return turn.max() > 0.99999 }
            return turn.y > 0.99999
        }
        let level = [own.columns.0, own.columns.1, own.columns.2].contains { normal in
            guard isFlat(self, own, along: normal), isFlat(other, others, along: normal) else { return false }
            let ends = half(own, size, normal) - half(others, other.size, normal)
            return abs(abs(simd_dot(offset, normal)) - abs(ends)) < 0.0001
        }
        guard level else { return false }
        return [own.columns.0, own.columns.1, own.columns.2, others.columns.0, others.columns.1, others.columns.2].allSatisfy {
            abs(simd_dot(offset, $0)) < half(own, size, $0) + half(others, other.size, $0) - 0.001
        }
    }
}
