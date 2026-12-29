import RealityKit
import simd

extension SceneProfile {
    /// The outline of a unit sphere with the given number of rings.
    static func sphere(rings: Int) -> SceneProfile {
        SceneProfile((0 ... rings).map { ring in
            let angle = Float.pi * Float(ring) / Float(rings)
            return [(1 - cos(angle)) / 2, ring == rings ? 0 : sin(angle)]
        })
    }
}

/// Revolve a cross section around Y, or put a bevel on a box.
/// A single unit mesh can fit many different body parts or fittings.
struct ProfileSurface {
    private(set) var positions: [V3] = []
    private(set) var normals: [V3] = []
    private(set) var coordinates: [SIMD2<Float>] = []
    private(set) var triangles: [UInt32] = []

    /// `rounds` puts a curve through the outline. An outline with enough points of its own does not need it.
    init(_ profile: SceneProfile, sides: Int = 32, rounds: Bool = true) {
        guard sides >= 3, let first = profile.points.first, let last = profile.points.last else { return }
        var points = profile.points
        if profile.hollow {
            if first != last { points.append(first) }
        } else {
            if first.y > 0 { points.insert([first.x, 0], at: 0) }
            if last.y > 0 { points.append([last.x, 0]) }
            if rounds { points = Self.rounded(points, bend: 2 * .pi / Float(sides)) }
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

    /// Put a curve through the drawn points. The curve turns by at most `bend` between rings.
    /// Upright walls, flat ends and sharp edges keep their shape. The curve stays between adjacent points.
    private static func rounded(_ drawn: [SIMD2<Float>], bend: Float) -> [SIMD2<Float>] {
        var points: [SIMD2<Float>] = []
        for point in drawn where point != points.last { points.append(point) }
        guard points.count > 2 else { return points }
        // The second coordinate is a fraction of the radius, which is half of the unit height.
        func direction(_ v: SIMD2<Float>) -> SIMD2<Float> { simd_normalize(v * [1, 0.5]) }
        func length(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float { simd_length((b - a) * [1, 0.5]) }
        func slopes(_ i: Int) -> (arriving: SIMD2<Float>, leaving: SIMD2<Float>) {
            // The outline continues on the other side of the axis. A closed end becomes a dome.
            let point = points[i]
            let before = i > 0 ? points[i - 1] : points[1] * [1, -1]
            let after = i + 1 < points.count ? points[i + 1] : points[i - 1] * [1, -1]
            let near = length(before, point), far = length(point, after)
            let a = (point - before) / near, b = (after - point) / far
            guard simd_dot(direction(a), direction(b)) > 0.62 else { return (a, b) }
            var slope = SIMD2<Float>.zero
            for axis in 0 ..< 2 where a[axis] * b[axis] > 0 {
                slope[axis] = 3 * (near + far) / ((2 * far + near) / a[axis] + (far + 2 * near) / b[axis])
            }
            return (slope, slope)
        }

        var result = [points[0]]
        for i in 1 ..< points.count {
            let from = points[i - 1], to = points[i]
            let span = length(from, to), chord = direction(to - from)
            let start = slopes(i - 1).leaving, end = slopes(i).arriving
            let turn = [start, end].reduce(0) { $0 + acos(min(1, simd_dot(direction($1), chord))) }
            let steps = max(1, Int((turn / bend - 0.01).rounded(.up)))
            for step in 1 ..< steps {
                let t = Float(step) / Float(steps)
                let bow = (start * (1 - t) - end * t) * span + (to - from) * (2 * t - 1)
                result.append(from + (to - from) * t + bow * t * (1 - t))
            }
            result.append(to)
        }
        return result
    }

    /// One closed surface for the skull, cheeks, chin and nose. Soft joins replace the seams between separate balls.
    /// Each point lies on a ray from the center of the head. The mesh is finer at the front.
    init(faceDetail detail: Int) {
        let size = SceneProfile.faceSize, sides = 3 * detail, rings = 2 * detail
        let outline = Self.rounded([[0, 0]] + SceneProfile.face.points + [[1, 0]], bend: 0.05)
        func radius(_ height: Float) -> Float {
            guard let next = outline.firstIndex(where: { $0.x >= height }), next > 0 else { return 0 }
            let a = outline[next - 1], b = outline[next]
            return b.x > a.x ? a.y + (b.y - a.y) * (height - a.x) / (b.x - a.x) : b.y
        }
        let level = simd_quatf(real: 1, imag: .zero), bridge = simd_quatf(angle: 0.32, axis: [1, 0, 0])
        // Center, radii, turn and the width of the soft join.
        let features: [(center: V3, radii: V3, turn: simd_quatf, join: Float)] = [
            ([-0.062, -0.041, 0.112], [0.05, 0.043, 0.046], level, 0.045),
            ([0.062, -0.041, 0.112], [0.05, 0.043, 0.046], level, 0.045),
            ([0, -0.123, 0.101], [0.055, 0.037, 0.039], level, 0.045),
            ([0, -0.004, 0.166], [0.015, 0.045, 0.024], bridge, 0.024),
            ([0, -0.031, 0.18], [0.023, 0.018, 0.026], level, 0.016),
            ([-0.019, -0.036, 0.171], [0.013, 0.012, 0.017], level, 0.01),
            ([0.019, -0.036, 0.171], [0.013, 0.012, 0.017], level, 0.01),
        ]
        func depth(_ p: V3, skull: Float) -> Float {
            var result = simd_length(p) - skull
            for f in features {
                let q = f.turn.act(p - f.center)
                let scaled = simd_length(q / f.radii), slope = simd_length(q / (f.radii * f.radii))
                let distance = slope > 0 ? scaled * (scaled - 1) / slope : -f.radii.min()
                let blend = max(f.join - abs(result - distance), 0) / f.join
                result = min(result, distance) - blend * blend * f.join / 4
            }
            return result
        }
        var grid: [V3] = []
        for ring in 0 ... rings {
            let height = (1 - cos(Float.pi * Float(ring) / Float(rings))) / 2
            let width = ring == rings ? 0 : radius(height) / 2
            for side in 0 ... sides {
                let u = 2 * Float.pi * Float(side % sides) / Float(sides), angle = u - 0.5 * sin(u)
                let skull = V3(sin(angle) * width, height - 0.5, cos(angle) * width) * size
                let reach = simd_length(skull), ray = skull / reach
                var inside = reach, outside = reach + 0.06
                // The features are all on the front half.
                for _ in 0 ..< (ray.z > 0 ? 10 : 0) {
                    let middle = (inside + outside) / 2
                    if depth(ray * middle, skull: reach) < 0 { inside = middle } else { outside = middle }
                }
                grid.append(ray * inside)
                coordinates.append([Float(side) / Float(sides), height])
            }
        }
        let row = sides + 1
        for ring in 0 ... rings {
            for side in 0 ... sides {
                let across = grid[ring * row + (side + 1) % sides] - grid[ring * row + (side + sides - 1) % sides]
                let up = grid[min(ring + 1, rings) * row + side] - grid[max(ring - 1, 0) * row + side]
                let normal = ring == 0 ? V3(0, -1, 0) : ring == rings ? V3(0, 1, 0) : simd_normalize(simd_cross(across, up))
                positions.append(grid[ring * row + side] / size)
                normals.append(simd_normalize(normal * size))
                guard ring < rings, side < sides else { continue }
                let a = UInt32(ring * row + side), b = a + UInt32(row)
                if ring > 0 { triangles.append(contentsOf: [a, a + 1, b]) }
                if ring < rings - 1 { triangles.append(contentsOf: [a + 1, b + 1, b]) }
            }
        }
    }

    /// A box with a bevel of `steps` flat strips on its half of each edge.
    /// The texture directions match `MeshResource.generateBox`.
    init(box size: V3, radius: Float, steps: Int) {
        let core = size / 2 - radius
        let line = (-steps - 1 ... steps + 1).filter { $0 != 0 }.map { step -> (side: Float, rise: Float) in
            (step < 0 ? -1 : 1, tan(Float(abs(step) - 1) / Float(steps) * .pi / 4))
        }
        for axis in 0 ..< 3 {
            for sign: Float in [-1, 1] {
                var out = V3.zero, right = V3.zero
                out[axis] = sign
                right[axis == 0 ? 2 : 0] = axis == 0 ? -sign : axis == 1 ? 1 : sign
                let up = simd_cross(out, right)
                let start = UInt32(positions.count), width = UInt32(line.count)
                for (row, v) in line.enumerated() {
                    for (column, u) in line.enumerated() {
                        let corner = core * (out + right * u.side + up * v.side)
                        let slant = out + right * (u.side * u.rise) + up * (v.side * v.rise)
                        let normal = simd_normalize(slant), flat = corner + slant * radius
                        positions.append(corner + normal * radius)
                        normals.append(normal)
                        coordinates.append([0.5 + simd_dot(flat, right) / simd_dot(size, abs(right)),
                                            0.5 + simd_dot(flat, up) / simd_dot(size, abs(up))])
                        guard row + 1 < line.count, column + 1 < line.count else { continue }
                        let a = start + UInt32(row) * width + UInt32(column)
                        triangles.append(contentsOf: [a, a + 1, a + width, a + width, a + 1, a + width + 1])
                    }
                }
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
        let detail: Int
    }

    private var resources: [Key: MeshResource] = [:]

    /// Up to a radius of 0.8, chords leave the true circle by at most 0.001.
    /// That is less than a pixel before the reader zooms in.
    /// RealityKit gives a 3 cm box 13,068 triangles and each sphere 8,064, whatever their size on screen.
    private static func segments(radius: Float, atLeast least: Int) -> Int {
        let exact = Float.pi * (radius / 0.002).squareRoot()
        return min(64, max(least, 8 * Int((exact / 8).rounded(.up))))
    }

    /// `reach` is the largest size of the part during the whole motion.
    mutating func mesh(for part: SceneDrawing.Part, reach: V3) throws -> (mesh: MeshResource, size: V3) {
        var size = V3(repeating: 1)
        let detail: Int
        switch part.shape {
        case .ball: detail = Self.segments(radius: reach.max() / 2, atLeast: 16)
        case .turned, .face: detail = Self.segments(radius: max(reach.x, reach.z) / 2, atLeast: 16)
        case .box(let radius) where radius > 0:
            size = part.size
            detail = Self.segments(radius: radius, atLeast: 8) / 8
        case .box, .cylinder: detail = 0
        }
        let key = Key(shape: part.shape, size: size, detail: detail)
        if let mesh = resources[key] { return (mesh, size) }

        let mesh: MeshResource
        switch part.shape {
        case .ball: mesh = try ProfileSurface(.sphere(rings: detail / 2), sides: detail, rounds: false).mesh()
        case .cylinder: mesh = .generateCylinder(height: 1, radius: 0.5)
        case .box(let radius):
            mesh = radius > 0 ? try ProfileSurface(box: size, radius: radius, steps: detail).mesh() : .generateBox(size: size)
        case .turned(let profile): mesh = try ProfileSurface(profile, sides: detail).mesh()
        case .face: mesh = try ProfileSurface(faceDetail: detail).mesh()
        }
        resources[key] = mesh
        return (mesh, size)
    }
}
