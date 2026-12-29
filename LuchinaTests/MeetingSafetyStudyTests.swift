#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct MeetingSafetyStudyTests {
    private func points(_ drawing: SceneDrawing, _ tint: SceneTint, _ size: V3) -> [V3] {
        drawing.parts.filter {
            $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.0001
        }.map(\.center)
    }

    @Test func theLitStoreIsReachableWithoutCrossingTheStreet() throws {
        var crossings = 0
        var onOtherSide = false
        for frame in 0 ... 80 {
            let u = Float(frame) / 80
            let direct = VisualScene.litStore.drawing(at: u)
            let detour = VisualScene.litStore.drawing(at: u, alternate: true)
            let a = try #require(points(direct, .amber, [0.241, 0.31, 0.191]).first)
            let b = try #require(points(detour, .amber, [0.241, 0.31, 0.191]).first)
            #expect(a.z < -0.14)
            if (b.z > 0.44) != onOtherSide {
                crossings += 1
                onOtherSide.toggle()
                #expect(abs(b.x - (onOtherSide ? -1.36 : 1.16)) < 0.001)
            }
            if frame == 0 || frame == 80 { #expect(simd_distance(a, b) < 0.001) }
            // The detour costs time. The direct way is complete before the second crossing starts.
            if frame == 40 { #expect(a.z < -0.48 && b.z > 1) }
        }
        #expect(crossings == 2)
    }

    @Test func thePhoneStaysInTheHolderWhileTheDriverSpeaks() throws {
        for frame in 0 ... 16 {
            let d = VisualScene.securedCar.drawing(at: Float(frame) / 16)
            let rear = try #require(points(d, .amber, [0.053, 0.238, 0.177]).first)
            let screen = try #require(points(d, .sky, [0.012, 0.35, 0.187]).first)
            let driver = try #require(points(d, .amber, V3(0.241, 0.31, 0.191) * 0.9).first)
            #expect(abs(screen.x - rear.x - 2.212) < 0.0001)
            #expect(abs(driver.x - rear.x - 1.461) < 0.0001)
            // No handset symbol is left in this scene.
            #expect(!d.parts.contains { $0.visible && $0.tint == .amber && abs($0.size.x - 0.098 * 0.574) < 0.0001 })
        }
    }

    @Test(arguments: [false, true])
    func oneHistoryEntryAndTheMessagesRemain(_ phone: Bool) {
        for frame in 0 ... 20 {
            let d = VisualScene.sharedTraces.drawing(at: Float(frame) / 20, alternate: phone)
            #expect(points(d, .porcelain, [1.132, 0.16, 0.034]).count == 1)
            #expect(points(d, .teal, [0.924, 0.345, 0.043]).count == 1)
            #expect(points(d, .blue, [0.924, 0.345, 0.043]).count == 1)
            if frame == 20 { #expect(points(d, .porcelain, [1.132, 0.612, 0.034]).isEmpty) }
        }
    }

    @Test func fourWindowsRiseBeforeTheDoorsAndBootLock() throws {
        var lastX: Float?
        for frame in 0 ... 32 {
            let d = VisualScene.securedCar.drawing(at: Float(frame) / 32)
            let windows = points(d, .glass, [0.859, 0.571, 0.032])
            let latches = points(d, .amber, [0.061, 0.186, 0.063])
            let rear = try #require(points(d, .amber, [0.053, 0.238, 0.177]).first)
            if let lastX { #expect(rear.x > lastX) }
            #expect(abs(rear.x - (-2.082 + 1.122 * Float(frame) / 32)) < 0.0001)
            lastX = rear.x
            try #require(windows.count == 4 && latches.count == 4)
            if rear.y < 0.853 || latches.contains(where: { $0.y < 0.944 }) {
                #expect(windows.allSatisfy { abs($0.y - 1.173) < 0.0001 })
            }
            if frame == 32 {
                #expect(latches.allSatisfy { $0.y < 0.8 })
                #expect(rear.y < 0.7)
            }
        }
    }

    @Test func aTrustChangeNeverExposesBankDetails() throws {
        let slot = V3(1.016, 0.564, 0.115)
        let origin = points(VisualScene.privateDetails.drawing(at: 0), .teal, slot)
        try #require(origin.count == 3)
        for frame in 0 ... 20 {
            let u = Float(frame) / 20
            let closed = VisualScene.privateDetails.drawing(at: u)
            let open = VisualScene.privateDetails.drawing(at: u, alternate: true)
            #expect(points(closed, .teal, slot) == origin)
            let drawers = points(open, .teal, slot)
            try #require(drawers.count == 3)
            #expect(drawers[2] == origin[2])
            if frame == 20 { #expect(drawers[0].z > 0.7 && drawers[1].z > 0.7) }
        }
    }

    @Test func theHelperStaysSeatedAndThePhoneStaysInTheHand() throws {
        let helper = Mannequin.seated(-0.841, 0.45, 0.063, 0)
        let initial = VisualScene.callBeside.drawing(at: 0)
        let seats = points(initial, .wood, [0.832, 0.098, 0.727])
        try #require(seats.count == 2)
        for frame in 0 ... 48 {
            let drawing = VisualScene.callBeside.drawing(at: Float(frame) / 48)
            #expect(points(drawing, .wood, [0.832, 0.098, 0.727]) == seats)
            let phone = try #require(drawing.parts.first { $0.tint == .graphite && $0.size.x == 0.161 })
            let wrist = phone.center - phone.rotation.act([0, 0.104, 0.051])
            let wrists = points(drawing, .skin, V3(repeating: 0.085))
            #expect(wrists.contains { simd_distance($0, wrist) < 0.0001 })
            let shoulder = helper.shoulder(side: -1, reach: 0.22)
            let elbows = points(drawing, .skin, V3(repeating: AdultFigure.elbow))
            #expect(elbows.contains { abs(simd_distance($0, wrist) - AdultFigure.forearm) < 0.0001
                && abs(simd_distance($0, shoulder) - AdultFigure.upperArm) < 0.0001 })
            let gap = simd_dot(helper.headCenter - phone.center, helper.right)
            #expect(gap > 0.19)
            #expect(simd_distance(shoulder, wrist) > 0.24)
            if frame == 48 {
                let earpiece = phone.center + phone.rotation.act([0.018, 0.128, 0.0235])
                let ear = helper.headCenter + helper.facing.act([-0.1675, -0.01, 0.004])
                #expect(simd_distance(earpiece, ear) < 0.01)
            }
        }
    }

    @Test(arguments: [false, true])
    func theCoverClearsTheRimAndTheLiquidNeverMoves(_ bottle: Bool) throws {
        let original = VisualScene.vesselCover.drawing(at: 0, alternate: bottle)
        let liquid = try #require(original.parts.first { $0.visible && $0.tint == .water })
        let rim: Float = 0.064 + (bottle ? 1.462 : 0.948)
        for frame in 0 ... 40 {
            let d = VisualScene.vesselCover.drawing(at: Float(frame) / 40, alternate: bottle)
            #expect(points(d, .water, liquid.size) == [liquid.center])
            let cover = try #require(d.parts.first { $0.visible && $0.tint == .amber })
            let height = cover.center.y - cover.size.y / 2
            #expect(height > rim - 0.0001)
            if height < rim + 0.16 { #expect(abs(cover.center.x) < 0.001) }
            if frame == 40 { #expect(abs(height - rim) < 0.0001) }
        }
    }

    @Test func theFamilyStaysTogetherAndTheBagDoesNotMove() throws {
        for frame in 0 ... 30 {
            let d = VisualScene.leaveTogether.drawing(at: Float(frame) / 30)
            let adults = points(d, .amber, V3(0.241, 0.31, 0.191) * 1.385)
            let adult = try #require(adults.first)
            let children = points(d, .blue, V3(0.241, 0.31, 0.191) * 0.893)
            try #require(children.count == 2)
            for child in children {
                #expect(abs(abs(child.x - adult.x) - 0.363) < 0.001)
                #expect(abs(child.z - adult.z - 0.05) < 0.001)
                if abs(child.z) < 0.18 { #expect(abs(child.x - 0.051) + 0.121 < 0.619) }
            }
            #expect(points(d, .leather, [0.761, 0.53, 0.319]) == [V3(1.417, 0.265, -1.086)])
            if frame == 30 { #expect(adult.z > 1.2) }
        }
    }
}
#endif
