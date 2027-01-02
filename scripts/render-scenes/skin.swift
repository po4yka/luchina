import Foundation
import RealityKit
import simd

struct Vertex {
    let position, normal: V3
    let weights: [(joint: Int, weight: Float)]
    let top: Int
}

struct Cell: Hashable {
    var x: Int32, y: Int32, z: Int32

    init(_ point: V3, _ shift: (Int32, Int32, Int32) = (0, 0, 0)) {
        let q = (point / 0.04).rounded(.down)
        (x, y, z) = (Int32(q.x) + shift.0, Int32(q.y) + shift.1, Int32(q.z) + shift.2)
    }
}

struct Cloud {
    let points: [(position: V3, normal: V3)]
    private var cells: [Cell: [Int]] = [:]

    init(_ points: [(position: V3, normal: V3)]) {
        self.points = points
        for (index, point) in points.enumerated() { cells[Cell(point.position), default: []].append(index) }
    }

    func depth(of point: V3) -> (depth: Float, index: Int)? {
        var nearest: Float = 0.0016, found: Int?
        for x: Int32 in -1 ... 1 { for y: Int32 in -1 ... 1 { for z: Int32 in -1 ... 1 {
            for index in cells[Cell(point, (x, y, z))] ?? [] {
                let distance = simd_distance_squared(points[index].position, point)
                if distance < nearest { (nearest, found) = (distance, index) }
            }
        } } }
        return found.map { (-simd_dot(point - points[$0].position, points[$0].normal), $0) }
    }
}

@MainActor final class Skin {
    private static var loaded: [ScenePerson.Look: Skin] = [:]
    let names: [String]
    let vertices: [Vertex]

    static func of(_ look: ScenePerson.Look) async throws -> Skin {
        if let skin = loaded[look] { return skin }
        let skin = try await Skin(look)
        loaded[look] = skin
        return skin
    }

    private init(_ look: ScenePerson.Look) async throws {
        func find(_ entity: Entity) -> ModelEntity? {
            if let model = entity as? ModelEntity, !model.jointNames.isEmpty { return model }
            return entity.children.lazy.compactMap { find($0) }.first
        }
        guard let model = find(try await SceneBody.load(look))?.model, let skeleton = model.mesh.contents.skeletons.first(where: { _ in true })
        else { throw SceneBody.Failure.noSkeleton }
        names = skeleton.joints.map { String($0.name.split(separator: "/").last ?? "") }
        var vertices: [Vertex] = []
        for part in model.mesh.contents.models.flatMap({ Array($0.parts) }) {
            guard let joints = part.jointInfluences, let normals = part.normals?.elements,
                  !["Hair", "Eyes", "SkinUnderShirt"].contains(model.materials[part.materialIndex].name ?? "") else { continue }
            let positions = part.positions.elements, influences = joints.influences.elements, count = influences.count / positions.count
            for index in positions.indices {
                let weights = (0 ..< count).map { influences[index * count + $0] }.filter { $0.weight > 0.01 }.map { (joint: $0.jointIndex, weight: $0.weight) }
                guard let top = weights.max(by: { $0.weight < $1.weight }) else { continue }
                vertices.append(Vertex(position: positions[index], normal: normals[index], weights: weights, top: top.joint))
            }
        }
        self.vertices = vertices
    }

    func pose(_ figure: SceneDrawing.Figure) -> [(position: V3, normal: V3)] {
        let scale = figure.person.scale, rig = figure.person.look.rig
        let places = names.map { figure.joints.position($0) }, turns = names.map { figure.joints.turn($0) }, rest = names.map { rig.position($0) }
        return vertices.map { vertex in
            var position = V3.zero, normal = V3.zero, total: Float = 0
            for (joint, weight) in vertex.weights {
                position += weight * (places[joint] + turns[joint].act(vertex.position - rest[joint]) * scale)
                normal += weight * turns[joint].act(vertex.normal)
                total += weight
            }
            return (position / total, simd_normalize(normal))
        }
    }
}

@MainActor func report(_ scene: VisualScene, alternate: Bool, steps: Int, floor: Float) async throws {
    var worst: [String: (depth: Float, time: Float)] = [:]
    for step in 0 ... steps {
        let time = Float(step) / Float(steps), people = scene.drawing(at: time, alternate: alternate).people
        func note(_ name: String, _ depth: Float) { if depth > worst[name]?.depth ?? 0 { worst[name] = (depth, time) } }
        var skins: [Skin] = [], poses: [[(position: V3, normal: V3)]] = []
        for (index, figure) in people.enumerated() {
            let skin = try await Skin.of(figure.person.look)
            skins.append(skin)
            poses.append(skin.pose(figure))
            for side in BodyPose.Side.allCases {
                let miss = simd_distance(figure.joints.position("wrist" + side.suffix), figure.person.pose[side].wrist)
                if miss > 0.006 * figure.person.scale { note("\(index).wrist\(side.suffix) does not reach", miss) }
            }
        }
        let clouds = poses.map(Cloud.init)
        for (index, points) in poses.enumerated() {
            for (vertex, point) in zip(skins[index].vertices, points) {
                let name = "\(index).\(skins[index].names[vertex.top])"
                if point.position.y < floor - 0.004 { note(name + " below the floor", floor - point.position.y) }
                for other in poses.indices where other != index {
                    guard let hit = clouds[other].depth(of: point.position), hit.depth > 0.005 else { continue }
                    note("\(name) in \(other).\(skins[other].names[skins[other].vertices[hit.index].top])", hit.depth)
                }
            }
        }
    }
    print(scene.rawValue)
    for (name, hit) in worst.sorted(by: { $0.value.depth > $1.value.depth }).prefix(16) {
        print(String(format: "  %4.0f mm at %.2f  %@", hit.depth * 1000, hit.time, name))
    }
}
