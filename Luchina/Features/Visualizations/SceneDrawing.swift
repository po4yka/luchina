import simd

typealias V3 = SIMD3<Float>

enum SceneTint: CaseIterable {
    case porcelain, silver, graphite, ink, slate, blue, sky, water, teal, amber, gold, sand, clay, sage, wood
}

/// A complete pose in model space. Y points up. The front of the model faces positive Z.
/// Keep each part in the same slot throughout a motion. The renderer reuses its mesh.
struct SceneDrawing {
    enum Shape: Equatable {
        case box(radius: Float), ball, cylinder
    }

    struct Part {
        let shape: Shape
        let center: V3
        let size: V3
        let rotation: simd_quatf
        let tint: SceneTint
    }

    private(set) var parts: [Part] = []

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
