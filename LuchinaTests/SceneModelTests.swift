import RealityKit
import simd
@testable import Luchina
import Testing

@Suite struct SceneModelTests {
    @Test func eachReaderFollowsTheArrivalOfTheirCopy() throws {
        func heads(_ t: Float) -> [SIMD4<Float>] {
            VisualScene.planCopies.drawing(at: t).parts.filter {
                $0.tint == .skin && $0.size.y == 0.407
            }.map { $0.rotation.vector }
        }
        let start = heads(0), middle = heads(0.5), end = heads(1)
        try #require(start.count == 3 && end.count == 3)
        #expect(middle == [end[0], start[1], start[2]])
        #expect(zip(start, end).allSatisfy { $0 != $1 })
    }

    @Test func clockGlobeAndContactLandInOrder() throws {
        func elevations(_ t: Float) throws -> V3 {
            let parts = VisualScene.checkInTime.drawing(at: t).parts
            let clock = try #require(parts.first { $0.tint == .blue && $0.size.x == 0.974 })
            let globe = try #require(parts.first { $0.tint == .teal && $0.size.x == 0.806 })
            let contact = try #require(parts.first { $0.tint == .blue && $0.size.x == 0.99 })
            return [clock.center.y, globe.center.y, contact.center.y]
        }
        let start = try elevations(0), middle = try elevations(0.5), end = try elevations(1)
        #expect(start.x > middle.x && middle.x == end.x)
        #expect(start.y > middle.y && middle.y > end.y)
        #expect(start.z == middle.z && middle.z > end.z)
        #expect(simd_distance(end, [0.28, 0.709, 0.242]) < 0.0001)
    }

    @Test func threeCopiesMoveFromOneStackToThreePeople() throws {
        func copies(_ t: Float) -> [V3] {
            VisualScene.planCopies.drawing(at: t).parts.filter {
                $0.tint == .porcelain && $0.size.x == 1.033
            }.map(\.center)
        }
        let start = copies(0), end = copies(1)
        try #require(start.count == 3 && end.count == 3)
        let middle = copies(0.5)
        #expect(middle == [start[0], end[1], start[2]])
        #expect(start.allSatisfy { $0.x == 0 })
        #expect(end.map(\.x).sorted() == [-1.237, 0, 1.237])
        #expect(end.allSatisfy { $0.y == end[0].y && $0.z == end[0].z })
    }

    @Test func reviewPrecedesAddressingAndTheLatchWaitsForTheTile() throws {
        func widths(_ t: Float) -> [Float] {
            VisualScene.messageDraft.drawing(at: t).parts.filter { $0.tint == .gold }.map(\.size.x)
        }
        let lines = widths(0), reviewed = widths(0.5)
        #expect(lines.count == 3 && reviewed == widths(1))
        #expect(zip(lines, reviewed).allSatisfy { $0.0 < $0.1 })
        func tag(_ t: Float) throws -> V3 {
            try #require(VisualScene.messageDraft.drawing(at: t).parts.first { $0.tint == .amber }).center
        }
        let initial = try tag(0), ready = try tag(0.5), addressed = try tag(1)
        #expect(initial == ready && addressed.x < ready.x && addressed.z < ready.z)
        func shackle(_ t: Float) throws -> Float {
            let parts = VisualScene.localStatus.drawing(at: t).parts
            let stem = try #require(parts.first { $0.tint == .silver && abs($0.size.y - 0.168) < 0.0001 })
            return stem.center.y - stem.size.y / 2
        }
        let open = try shackle(0), seated = try shackle(0.59), shut = try shackle(1)
        #expect(open == seated && open > 1.025 && shut < 1.025)
    }

    @Test func theStatusSettlesBeforeTheLockClosesAndTheDraftNeverLeaves() throws {
        func tile(_ t: Float) throws -> V3 {
            let parts = VisualScene.localStatus.drawing(at: t).parts
            return try #require(parts.first { $0.tint == .porcelain && $0.size.x == 1.15 }).center
        }
        let start = try tile(0), seated = try tile(0.6), end = try tile(1)
        #expect(start.x < seated.x && seated == end)
        for frame in 0 ... 20 {
            let parts = VisualScene.messageDraft.drawing(at: Float(frame) / 20).parts
            let envelope = try #require(parts.first { $0.tint == .blue })
            let recipient = try #require(parts.first { $0.tint == .amber })
            #expect(envelope.center == [-0.29, 0.791, 0.129])
            if frame == 20 { #expect(recipient.center.x == envelope.center.x) }
        }
    }

    @Test func onlyAnExplicitReplyReturnsToTheSender() throws {
        var previous: Float = 1.28
        let layout = SceneLayout(.awaitReply)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let unknown = VisualScene.awaitReply.drawing(at: t).parts
            let example = VisualScene.awaitReply.drawing(at: t, alternate: true).parts
            let outgoing = try #require(unknown.first { $0.tint == .blue && $0.size.x == 0.724 })
            #expect(outgoing.center.x <= 0)
            #expect(unknown.map(\.shape) == example.map(\.shape))
            #expect(example.indices.allSatisfy { index in
                let a = unknown[index], b = example[index]
                return layout.moving.contains(index) ||
                    (a.center == b.center && a.size == b.size && a.visible == b.visible)
            })
            #expect(unknown.contains { $0.visible && $0.tint == .amber })
            #expect(!example.contains { $0.visible && $0.tint == .amber })
            let reply = try #require(example.last { $0.tint == .teal && $0.size.x > $0.size.y })
            #expect(reply.visible == (t > 0.48))
            #expect(reply.center.x <= previous)
            if frame <= 19 { #expect(reply.center.x == 1.28) }
            if frame == 32 { #expect(reply.center.x == -1.28) }
            previous = reply.center.x
        }
    }

    @Test(arguments: VisualScene.allCases)
    func theWholeActionFitsInTheStillCamera(_ scene: VisualScene) {
        let layout = SceneLayout(scene)
        let views: [SceneViewpoint] = [.overview(scene), .init(yaw: 0, elevation: 0),
                                       .init(yaw: .pi / 2, elevation: 0), .init(yaw: 0, elevation: .pi / 2 - 0.001)]
        for view in views {
            let aspect: Float = 358.0 / 334
            let frame = layout.framing(view, aspect: aspect)
            let right = simd_normalize(simd_cross([0, 1, 0], view.direction))
            let up = simd_cross(view.direction, right)
            #expect(frame.halfSpan > 0 && frame.halfSpan.isFinite)
            for i in 0 ... 32 {
                let t = Float(i) / 32
                var parts = scene.drawing(at: t).parts
                if scene.hasJointView { parts += scene.drawing(at: t, showsJoints: true).parts }
                if scene.comparison != nil { parts += scene.drawing(at: t, alternate: true).parts }
                let fits = parts.filter(\.visible).allSatisfy { part in
                    func reach(_ axis: V3) -> Float {
                        let projected = abs(simd_dot(part.center - frame.center, axis))
                        return projected + simd_dot(abs(part.rotation.inverse.act(axis)), part.size) / 2
                    }
                    return reach(right) < frame.halfSpan * aspect && reach(up) < frame.halfSpan
                }
                #expect(fits, "Clipped at frame \(i) in \(view)")
            }
        }
    }

    @Test func aHollowRimHasAnOpenBoreAndOppositeWindingOnTheInside() {
        let rim = SceneProfile([[0, 1], [1, 1], [1, 0.7], [0, 0.7]], hollow: true)
        let mesh = ProfileSurface(rim, sides: 12)
        #expect(mesh.triangles.count == 12 * 4 * 6)
        #expect(mesh.positions.allSatisfy { simd_length(SIMD2($0.x, $0.z)) > 0.34 })
        let outer = mesh.normals[0]
        let inner = mesh.normals[2 * 13 * 2]
        #expect(simd_dot(outer, inner) < -0.99)
        #expect(mesh.positions.first == mesh.positions[24])
        #expect(mesh.coordinates[0].x == 0 && mesh.coordinates[24].x == 1)
    }

    @Test func allSurfacesHaveFiniteNormalsAndNondegenerateFaces() {
        var profiles: Set<SceneProfile> = []
        for scene in VisualScene.allCases {
            var parts = scene.drawing(at: 0).parts
            if scene.hasJointView { parts += scene.drawing(at: 0, showsJoints: true).parts }
            for part in parts {
                if case let .turned(profile) = part.shape { profiles.insert(profile) }
            }
        }
        #expect(!profiles.isEmpty)
        var surfaces: [(name: String, surface: ProfileSurface)] = []
        for sides in [16, 64] {
            surfaces += profiles.map { ("\($0)", ProfileSurface($0, sides: sides)) }
            let sphere = ProfileSurface(.sphere(rings: sides / 2), sides: sides, rounds: false)
            #expect(sphere.triangles.count == 3 * sides * (sides - 2))
            surfaces.append(("sphere", sphere))
            surfaces.append(("box", ProfileSurface(box: [1, 0.4, 0.7], radius: 0.196, steps: sides / 8)))
        }
        for (name, surface) in surfaces {
            #expect(!surface.triangles.isEmpty)
            #expect(surface.positions.count == surface.normals.count)
            #expect(surface.positions.count == surface.coordinates.count)
            #expect(surface.normals.allSatisfy { abs(simd_length($0) - 1) < 0.0001 })
            #expect(surface.positions.allSatisfy { abs($0).max() <= 0.50001 })
            let valid = stride(from: 0, to: surface.triangles.count, by: 3).allSatisfy { index in
                let a = Int(surface.triangles[index])
                let b = Int(surface.triangles[index + 1])
                let c = Int(surface.triangles[index + 2])
                guard max(a, b, c) < surface.positions.count else { return false }
                let face = simd_cross(surface.positions[b] - surface.positions[a], surface.positions[c] - surface.positions[a])
                return simd_dot(face, surface.normals[a] + surface.normals[b] + surface.normals[c]) > 0
            }
            #expect(valid, "Invalid face in \(name)")
        }
    }

    @Test(arguments: Array(stride(from: 16, through: 64, by: 8)))
    func tightFaceBoundsIncludeEveryVertex(_ detail: Int) throws {
        let face = ProfileSurface(faceDetail: detail)
        let center: V3 = [0.5, -0.3, 0.1]
        for angle: Float in [0, .pi / 2, -0.74] {
            var drawing = SceneDrawing()
            let rotation = simd_quatf(angle: angle, axis: simd_normalize([0.2, 1, -0.4]))
            drawing.wholeFace(center, rotation: rotation)
            let part = try #require(drawing.parts.first)
            #expect(part.size == SceneProfile.faceSize)
            let bounds = part.layoutBounds(face: face.bounds)
            let points = face.positions.map { center + rotation.act($0 * SceneProfile.faceSize) }
            #expect(points.allSatisfy { (abs($0 - bounds.center) - bounds.extents * 0.5).max() < 0.000001 })
            if angle == 0 {
                #expect(bounds.max.z > center.z + part.size.z / 2 + 0.03)
                #expect(abs(bounds.max.z - (points.map(\.z).max() ?? 0)) < 0.000001)
            }
        }
    }

    @Test func theFaceIsOneClosedSurfaceWithASymmetricNose() throws {
        let face = ProfileSurface(faceDetail: 32)
        let points = face.positions.map { $0 * SceneProfile.faceSize }
        #expect(face.normals.allSatisfy { abs(simd_length($0) - 1) < 0.0001 })
        var edges: [SIMD2<Int>: Int] = [:], known: [V3: Int] = [:]
        let copies = points.map { point -> Int in
            let place = known[point, default: known.count]
            known[point] = place
            return place
        }
        func key(_ index: UInt32) -> Int { copies[Int(index)] }
        for i in stride(from: 0, to: face.triangles.count, by: 3) {
            let corner = face.triangles[i ..< i + 3].map(\.self)
            let p = corner.map { points[Int($0)] }
            #expect(simd_dot(simd_cross(p[1] - p[0], p[2] - p[0]), (p[0] + p[1] + p[2])) > 0)
            for side in 0 ..< 3 { edges[[key(corner[side]), key(corner[(side + 1) % 3])], default: 0] += 1 }
        }
        #expect(edges.allSatisfy { edge, count in count == 1 && edges[[edge.y, edge.x]] == 1 })
        let nose = try #require(points.max { $0.z < $1.z })
        #expect(abs(nose.x) < 0.02 && nose.y < 0 && nose.y > -0.05 && nose.z > 0.19)
        for index in points.indices {
            let mirror = index / 97 * 97 + 96 - index % 97
            #expect(simd_distance(points[mirror], points[index] * [-1, 1, 1]) < 0.0001)
        }
    }

    private func light(_ tint: SceneTint, dark: Bool, contrast: Bool = false) -> Double {
        SceneTint.luminance(tint.color(dark: dark, contrast: contrast)) + 0.05
    }

    @Test func eachPersonHasLightSkinAndTheHelperStaysDistinct() {
        for dark in [false, true] {
            for tint in [SceneTint.skin, .helperSkin, .nail] { #expect(light(tint, dark: dark) >= 0.5, "\(tint)") }
            #expect(light(.skin, dark: dark) / light(.helperSkin, dark: dark) >= 1.25)
            #expect(light(.skin, dark: dark, contrast: true) / light(.helperSkin, dark: dark, contrast: true) >= 1.15)
        }
    }

    @Test func increaseContrastSeparatesEachPartFromTheBackground() {
        for tint in SceneTint.allCases {
            #expect(1.05 / light(tint, dark: false, contrast: true) >= 2, "\(tint)")
            #expect(light(tint, dark: true, contrast: true) / 0.0616 >= 2.8, "\(tint)")
            #expect(light(tint, dark: false, contrast: true) <= light(tint, dark: false) + 0.0001, "\(tint)")
            #expect(light(tint, dark: true, contrast: true) >= light(tint, dark: true) - 0.0001, "\(tint)")
        }
        #expect(1.05 / light(.porcelain, dark: false) < 1.3)
    }

    @Test func aCurveIsRoundedButStraightWallsAndDrawnPointsStay() throws {
        let half = Float(0.5).squareRoot()
        let dome = SceneProfile([[0, 0], [(1 - half) / 2, half], [0.5, 1], [(1 + half) / 2, half], [1, 0]])
        let round = ProfileSurface(dome, sides: 48)
        for point in dome.points {
            #expect(round.positions.contains { simd_distance($0, [point.y / 2, point.x - 0.5, 0]) < 0.0001 })
        }
        #expect(round.positions.allSatisfy { abs(simd_length($0) - 0.5) < 0.012 })

        let fitting = ProfileSurface(SceneProfile([[0, 0.7], [0.1, 0.8], [0.9, 0.8], [1, 0.7]]), sides: 48)
        let radii = fitting.positions.map { simd_length(SIMD2($0.x, $0.z)) }
        #expect(try #require(radii.max()) < 0.40001)
        #expect(!fitting.positions.contains { abs($0.y) < 0.399 && $0.y != 0 })
        #expect(ProfileSurface(SceneProfile([[0, 1], [1, 1]]), sides: 48).triangles.count == 48 * 4 * 3)
    }

    @Test func aBevelFillsTheBoxAndKeepsTheTextureUpright() throws {
        let size = V3(2, 1, 0.6)
        let box = ProfileSurface(box: size, radius: 0.05, steps: 2)
        #expect(box.triangles.count == 6 * 5 * 5 * 2 * 3)
        for axis in 0 ..< 3 {
            #expect(abs(try #require(box.positions.map { $0[axis] }.max()) - size[axis] / 2) < 0.0001)
            #expect(abs(try #require(box.positions.map { $0[axis] }.min()) + size[axis] / 2) < 0.0001)
        }
        #expect(box.coordinates.allSatisfy { $0.min() > -0.0001 && $0.max() < 1.0001 })
        for i in box.positions.indices where box.normals[i].z > 0.9999 {
            #expect(simd_distance(box.coordinates[i], [box.positions[i].x / 2 + 0.5, box.positions[i].y + 0.5]) < 0.0001)
        }
    }

    @Test @MainActor func everySceneStaysWithinTheTriangleBudget() throws {
        var meshes = SceneMeshes()
        var counts: [ObjectIdentifier: Int] = [:]
        for scene in VisualScene.allCases {
            var total = 0
            for (part, reach) in zip(scene.drawing(at: 0).parts, SceneLayout(scene).reach) {
                let mesh = try meshes.mesh(for: part, reach: reach).mesh
                let count = counts[ObjectIdentifier(mesh)] ?? mesh.contents.models.reduce(0) { sum, model in
                    model.parts.reduce(sum) { $0 + ($1.triangleIndices?.count ?? 0) / 3 }
                }
                counts[ObjectIdentifier(mesh)] = count
                total += count
            }
            #expect(total > 0 && total < 300_000, "\(scene.id) has \(total) triangles")
        }
    }

    @Test func theLaterOfTwoSharedFacesLiesAbove() {
        var drawing = SceneDrawing()
        drawing.box([0, 0.1, 0], [2, 0.2, 1], .slate)
        drawing.box([0, 0.15, 0], [1.8, 0.1, 0.8], .silver)
        drawing.cylinder([0.5, 0.1, 0], radius: 0.1, height: 0.2, .brass)
        drawing.box([3, 0.1, 0], [2, 0.2, 1], .wood)
        drawing.box([0, 0.1, 0.2], [1, 0.2, 0.2], .slate, rotation: simd_quatf(angle: 0.3, axis: [0, 0, 1]))
        drawing.ball([0, 0.1, 0], [0.2, 0.2, 0.2], .amber)
        #expect(SceneDrawing.lifts(in: [drawing.parts]) == [0, 0.0002, 0.0004, 0, 0, 0])

        var apart = SceneDrawing()
        apart.box([0, 0.1, 0], [2, 0.2, 1], .slate)
        apart.box([0, 0.4, 0], [1.8, 0.1, 0.8], .silver)
        apart.box([0, 0.1, 0], [2, 0.2, 1], .slate)
        var met = SceneDrawing()
        met.box([0, 0.1, 0], [2, 0.2, 1], .slate)
        met.box([0, 0.15, 0], [1.8, 0.1, 0.8], .silver)
        met.box([0, 0.1, 0], [2, 0.2, 1], .slate)
        #expect(SceneDrawing.lifts(in: [apart.parts]) == [0, 0, 0])
        #expect(SceneDrawing.lifts(in: [apart.parts, met.parts]) == [0, 0.0002, 0.0004])
    }

    @Test(arguments: VisualScene.allCases)
    func aLiftedSupportStaysUnderItsContactShadow(_ scene: VisualScene) {
        let poses = scene.poses()
        let lifts = SceneDrawing.lifts(in: poses)
        #expect(lifts.allSatisfy { $0 < 0.0031 })
        let shadows = scene.drawing(at: 0).contacts.map(\.center.y)
        for parts in poses {
            for (part, lift) in zip(parts, lifts) where lift > 0.0013 {
                let top = part.center.y + simd_dot(abs(part.rotation.inverse.act([0, 1, 0])), part.size) / 2
                #expect(!shadows.contains { abs($0 - top) < 0.001 })
            }
        }
    }

    @Test(arguments: VisualScene.allCases)
    func aHandNeverFlipsBetweenTwoFrames(_ scene: VisualScene) {
        for alternate in scene.comparison == nil ? [false] : [false, true] {
            var last = scene.drawing(at: 0, alternate: alternate).parts
            let skin = last.indices.filter { index in
                if case .turned = last[index].shape { [.skin, .helperSkin].contains(last[index].tint) } else { false }
            }
            guard !skin.isEmpty else { return }
            for step in 1 ... 240 {
                let time = Float(step) / 240
                let parts = scene.drawing(at: time, alternate: alternate).parts
                let steady = skin.allSatisfy { index in
                    let from = last[index], to = parts[index]
                    let axes: [V3] = to.size.x == to.size.z ? [[0, 1, 0]] : [[0, 1, 0], [0, 0, 1]]
                    return !from.visible || !to.visible || axes.allSatisfy {
                        simd_dot(from.rotation.act($0), to.rotation.act($0)) > 0.819
                    }
                }
                #expect(steady, "A hand turns too fast at \(time), second example: \(alternate)")
                last = parts
            }
        }
    }

    @Test(arguments: VisualScene.allCases)
    func contactsStayOnTheirSurfacesAndMotionIsFullyTracked(_ scene: VisualScene) {
        let initial = scene.drawing(at: 0)
        let layout = SceneLayout(scene)
        #expect(!initial.contacts.isEmpty)
        for i in 0 ... 32 {
            let sample = scene.drawing(at: Float(i) / 32)
            #expect(sample.contacts.count == initial.contacts.count)
            #expect(sample.contacts.allSatisfy {
                $0.width > 0 && $0.depth > 0 && $0.yaw.isFinite && simd_length($0.center).isFinite
                    && (0 ... 1).contains($0.strength)
            })
            #expect(zip(initial.contacts, sample.contacts).allSatisfy { $0.center.y == $1.center.y })
            #expect(sample.parts.enumerated().allSatisfy { i, part in
                let start = initial.parts[i]
                return layout.moving.contains(i) || (start.center == part.center && start.size == part.size
                    && start.rotation.vector == part.rotation.vector)
            })
        }
    }

    @Test @MainActor func theRendererSharesTurnedMeshesAndCreatesTheSoftShadowMap() async throws {
        let part = SceneProfile([[0, 0.6], [0.5, 1], [1, 0.8]])
        var drawing = SceneDrawing()
        drawing.turned(.zero, [1, 2, 1], part, .brass)
        drawing.turned([0, 2, 0], [0.6, 1, 0.8], part, .aluminum)
        var meshes = SceneMeshes()
        let first = try meshes.mesh(for: drawing.parts[0], reach: [1, 2, 1])
        let second = try meshes.mesh(for: drawing.parts[1], reach: [1, 1, 0.9])
        #expect(first.mesh === second.mesh)
        #expect(try meshes.mesh(for: drawing.parts[1], reach: [0.1, 1, 0.1]).mesh !== second.mesh)
        #expect(await SceneDrawing.Contact.material() != nil)
    }

    @Test @MainActor func everyMaterialFillsTheSameTextureSlots() {
        for tint in SceneTint.allCases {
            let surface = tint.material(dark: false, contrast: false)
            #expect(surface.baseColor.texture != nil, "\(tint)")
            #expect(surface.roughness.texture != nil, "\(tint)")
        }
    }

    @Test func theCompassNeedleAndPivotStayAlignedWithNorth() {
        func pointer(_ t: Float) -> [V3] {
            VisualScene.compass.drawing(at: t).parts.filter {
                $0.tint == .amber && simd_length(SIMD2($0.center.x, $0.center.z)) < 0.8
            }.map(\.center)
        }
        let start = pointer(0)
        #expect(!start.isEmpty)
        for t: Float in [0.25, 0.5, 0.75, 1] { #expect(pointer(t) == start) }
    }

    @Test func theCellFitsTheBoreAndTheSpringUnloadsBeforeTheCellLeaves() throws {
        let assembled = VisualScene.flashlight.drawing(at: 0).parts
        let housing = try #require(assembled.first { $0.tint == .graphite })
        guard case let .turned(profile) = housing.shape, profile.hollow else {
            Issue.record("The cell needs a hollow sleeve")
            return
        }
        let bore = try #require(profile.points.map(\.y).min()) * housing.size.x
        let cell = try #require(assembled.first { $0.tint == .blue })
        #expect(bore > cell.size.x)
        for frame in 0 ... 32 {
            let parts = VisualScene.flashlight.drawing(at: Float(frame) / 32).parts
            let battery = try #require(parts.first { $0.tint == .blue })
            let spring = parts.filter { $0.shape == .cylinder && $0.tint == .brass }
            let end = try #require(spring.last)
            let tip = end.center + end.rotation.act([0, end.size.y / 2, 0])
            #expect(battery.center.y == housing.center.y && battery.center.z == housing.center.z)
            #expect(tip.x >= battery.center.x + battery.size.y / 2)
            if frame == 0 { #expect(abs(tip.x - (battery.center.x + 0.438)) < 0.0001) }
            if frame == 32 { #expect(tip.x > battery.center.x + 0.6) }
        }
    }
}
