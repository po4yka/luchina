import RealityKit
import simd

/// Revolve a cross section around Y. A single unit mesh can fit many different body parts or fittings.
struct ProfileSurface {
    private(set) var positions: [V3] = []
    private(set) var normals: [V3] = []
    private(set) var coordinates: [SIMD2<Float>] = []
    private(set) var triangles: [UInt32] = []

    init(_ profile: SceneProfile, sides: Int = 32) {
        guard sides >= 3, let first = profile.points.first, let last = profile.points.last else { return }
        var points = profile.points
        if profile.hollow {
            if first != last { points.append(first) }
        } else {
            if first.y > 0 { points.insert([first.x, 0], at: 0) }
            if last.y > 0 { points.append([last.x, 0]) }
        }
        let ring = (0 ... sides).map { i in
            let angle = Float(i % sides) * 2 * Float.pi / Float(sides)
            return V3(cos(angle), 0, sin(angle))
        }
        // Use different normals on either side of a machined edge. Blend shallow bends on curved parts.
        func slope(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> SIMD2<Float> {
            let d = b - a
            return d == .zero ? .zero : simd_normalize(SIMD2(d.x, -0.5 * d.y))
        }
        func joined(_ n: SIMD2<Float>, _ adjacent: SIMD2<Float>) -> SIMD2<Float> {
            simd_dot(n, adjacent) > 0.62 ? simd_normalize(n + adjacent) : n
        }

        for i in 1 ..< points.count {
            let lower = points[i - 1], upper = points[i]
            guard lower != upper, lower.y > 0 || upper.y > 0 else { continue }
            let n = slope(lower, upper)
            let before = i > 1 ? points[i - 2] : profile.hollow ? points[points.count - 2] : lower
            let after = i + 1 < points.count ? points[i + 1] : profile.hollow ? points[1] : upper
            let bottom = joined(n, slope(before, lower))
            let top = joined(n, slope(upper, after))
            let start = UInt32(positions.count)
            // Duplicate the seam so that the last triangle does not sample across the full texture.
            for j in 0 ... sides {
                let radial = ring[j]
                for (point, normal) in [(lower, bottom), (upper, top)] {
                    positions.append(radial * (0.5 * point.y) + V3(0, point.x - 0.5, 0))
                    normals.append(radial * normal.x + V3(0, normal.y, 0))
                    coordinates.append([Float(j) / Float(sides), point.x])
                }
                guard j < sides else { continue }
                let a = start + UInt32(2 * j)
                if lower.y > 0 { triangles.append(contentsOf: [a, a + 1, a + 2]) }
                if upper.y > 0 { triangles.append(contentsOf: [a + 2, a + 1, a + 3]) }
            }
        }
    }

    @MainActor func mesh() throws -> MeshResource {
        var descriptor = MeshDescriptor()
        descriptor.positions = .init(positions)
        descriptor.normals = .init(normals)
        descriptor.textureCoordinates = .init(coordinates)
        descriptor.primitives = .triangles(triangles)
        return try MeshResource.generate(from: [descriptor])
    }
}

/// Share immutable geometry within the open scene. Rounded boxes have a physical bevel radius.
@MainActor struct SceneMeshes {
    private struct Key: Hashable {
        let shape: SceneDrawing.Shape
        let size: V3
    }

    private var resources: [Key: MeshResource] = [:]

    mutating func mesh(for part: SceneDrawing.Part) throws -> (mesh: MeshResource, size: V3) {
        var size = V3(repeating: 1)
        if case .box(let radius) = part.shape, radius > 0 { size = part.size }
        let key = Key(shape: part.shape, size: size)
        if let mesh = resources[key] { return (mesh, size) }

        let mesh: MeshResource
        switch part.shape {
        case .ball: mesh = .generateSphere(radius: 0.5)
        case .cylinder: mesh = .generateCylinder(height: 1, radius: 0.5)
        case .box(let radius): mesh = .generateBox(size: size, cornerRadius: radius)
        case .turned(let profile): mesh = try ProfileSurface(profile).mesh()
        }
        resources[key] = mesh
        return (mesh, size)
    }
}
