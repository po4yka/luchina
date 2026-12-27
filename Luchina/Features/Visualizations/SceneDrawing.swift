import simd

typealias V3 = SIMD3<Float>

enum SceneTint: CaseIterable {
    case porcelain, silver, graphite, ink, slate, blue, sky, water, teal, amber, gold, sand, clay, sage, wood
    case skin, nail, grayHair, bone, fabric, rubber, brass, aluminum, leather, glass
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
        case box(radius: Float), ball, cylinder, turned(SceneProfile)
    }

    struct Part {
        let shape: Shape
        let center: V3
        let size: V3
        let rotation: simd_quatf
        let tint: SceneTint
        var visible = true
    }

    private(set) var parts: [Part] = []
    private(set) var contacts: [Contact] = []

    struct Contact: Equatable {
        let center: V3
        let width: Float
        let depth: Float
        let strength: Float
        let yaw: Float
    }

    /// Keep the same mesh slots in both branches of an interactive comparison.
    mutating func group(visible: Bool, draw: (inout SceneDrawing) -> Void) {
        let start = parts.count
        draw(&self)
        if !visible {
            for index in start ..< parts.count { parts[index].visible = false }
        }
    }

    /// Place a soft footprint on a support surface. It must not affect framing or selection.
    mutating func contact(_ center: V3, width: Float, depth: Float, strength: Float = 0.35, yaw: Float = 0) {
        contacts.append(Contact(center: center, width: width, depth: depth, strength: strength, yaw: yaw))
    }

    mutating func turned(_ center: V3, _ size: V3, _ profile: SceneProfile, _ tint: SceneTint,
                         rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        parts.append(Part(shape: .turned(profile), center: center, size: size, rotation: rotation, tint: tint))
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
