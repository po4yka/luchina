import RealityKit
import simd
@testable import Luchina
import Testing

@Suite struct SceneModelTests {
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

    @Test func allProfilesHaveFiniteNormalsAndNondegenerateFaces() {
        var profiles: Set<SceneProfile> = []
        for scene in VisualScene.allCases {
            for part in scene.drawing(at: 0).parts {
                if case let .turned(profile) = part.shape { profiles.insert(profile) }
            }
        }
        #expect(!profiles.isEmpty)
        for profile in profiles {
            let surface = ProfileSurface(profile)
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
            #expect(valid, "Invalid face in \(profile)")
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

    @Test @MainActor func theRendererSharesTurnedMeshesAndCreatesTheSoftShadowMap() throws {
        let part = SceneProfile([[0, 0.6], [0.5, 1], [1, 0.8]])
        var drawing = SceneDrawing()
        drawing.turned(.zero, [1, 2, 1], part, .brass)
        drawing.turned([0, 2, 0], [0.6, 1, 0.8], part, .aluminum)
        var meshes = SceneMeshes()
        let first = try meshes.mesh(for: drawing.parts[0])
        let second = try meshes.mesh(for: drawing.parts[1])
        #expect(first.mesh === second.mesh)
        #expect(SceneDrawing.Contact.material() != nil)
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
