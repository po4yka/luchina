import simd
@testable import Luchina
import Testing

@Suite struct ObjectHandStudyTests {
    private typealias Part = SceneDrawing.Part
    private let tolerance: Float = 0.0001

    private func item(_ parts: [Part], _ size: V3) throws -> Part {
        try #require(parts.first { $0.visible && simd_distance($0.size, size) < tolerance })
    }

    @Test(arguments: [false, true])
    func backOfHandChecksPanelThenHandleBeforeAnyGrip(_ alternate: Bool) throws {
        for t: Float in [0.19, 0.48] {
            let parts = VisualScene.doorBackCheck.drawing(at: t, alternate: alternate).parts
            let palm = try item(parts, V3(0.545, 0.649, 0.23) * 0.6)
            let back = palm.rotation.act([0, 0, 1])
            #expect(back.z < -0.99)
            let contact = palm.center + back * (palm.size.z / 2)
            let cap = try item(parts, [0.19, 0.028, 0.19])
            if t < 0.3 {
                let panel = try item(parts, [2.08, 2.45, 0.106])
                #expect(abs(contact.z - panel.center.z - panel.size.z / 2) < tolerance)
                #expect(contact.y > cap.center.y + cap.size.x)
            } else {
                let outerFace = cap.center + cap.rotation.act([0, cap.size.y / 2, 0])
                #expect(simd_distance(contact, outerFace) < tolerance)
            }
        }
    }

    @Test func smokeAtTheDoorPreventsOpeningAndSmokeBehindItReversesTheSwing() throws {
        let scene = VisualScene.doorBackCheck
        let latch = V3(0.124, 0.316, 0.124)
        let shut = try item(scene.drawing(at: 0).parts, latch)
        func smoke(_ parts: [Part]) -> Bool {
            parts.contains { $0.visible && $0.shape == .ball && $0.tint == .graphite }
        }
        var previous = shut.center.z
        var grip: V3?
        for i in 0 ... 100 {
            let t = Float(i) / 100
            let first = scene.drawing(at: t).parts
            let second = scene.drawing(at: t, alternate: true).parts
            let warning = try item(first, latch)
            let opening = try item(second, latch)
            #expect(warning.center == shut.center)
            if i == 50 { #expect(smoke(first) && !smoke(second)) }
            if i <= 74 || i == 100 { #expect(opening.center == shut.center) }
            if i == 90 { #expect(smoke(second) && opening.center.z < shut.center.z - 0.8) }
            if i <= 90 { #expect(opening.center.z <= previous) }
            else { #expect(opening.center.z >= previous) }
            previous = opening.center.z
            if i >= 77 {
                let palm = try item(second, V3(0.545, 0.649, 0.23) * 0.6)
                let relative = opening.rotation.inverse.act(palm.center - opening.center)
                if let grip { #expect(simd_distance(grip, relative) < tolerance) }
                else { grip = relative }
            }
        }
    }

    @Test func bothRecordsComeBeforeThePaperMovesAndTheFloodCanStaysSealed() throws {
        let scene = VisualScene.floodTin
        let initial = scene.drawing(at: 0).parts
        let written = scene.drawing(at: 0.227).parts
        let field = V3(0.056, 0.481, 0.014)
        let label = try item(initial, field)
        let unchanged = try item(written, field)
        #expect(unchanged.center == label.center)
        for size: V3 in [[0.489, 0.013, 0.073], [0.357, 0.013, 0.073]] {
            let record = try item(written, size)
            #expect(record.center.x < -0.75)
        }
        let sheet = try item(scene.drawing(at: 0.46).parts, field)
        #expect(sheet.center.x > label.center.x + 1.7)
        for i in 0 ... 20 {
            let lid = try item(scene.drawing(at: Float(i) / 20).parts, [0.594, 0.029, 0.594])
            #expect(abs(lid.center.y - 0.789) < tolerance)
        }
    }

    @Test func cleanTheLidBeforeOpeningWithTheHeatOff() throws {
        let scene = VisualScene.tinBeforeHeat
        let rinse = scene.drawing(at: 0.401).parts
        #expect(rinse.contains { $0.visible && $0.tint == .water })
        #expect(!scene.drawing(at: 0.72).parts.contains { $0.visible && $0.tint == .water })
        for i in 0 ... 32 {
            let t = Float(i) / 32
            let parts = scene.drawing(at: t).parts
            let lid = try item(parts, [0.594, 0.029, 0.594])
            #expect(!parts.contains { $0.visible && $0.tint == .glass })
            if t >= 0.77 { #expect(!parts.contains { $0.visible && $0.tint == .water }) }
            let dial = try item(parts, [0.039, 0.015, 0.155])
            #expect(simd_distance(dial.center, [-1.118, 0.254, -0.083]) < tolerance)
            if t <= 0.77 { #expect(abs(lid.center.y - 0.789) < tolerance) }
            if t >= 0.95 { #expect(lid.center.y > 1.065) }
        }
    }

    @Test func theDropsFallOntoTheSameWristBeforeTheHotBottleIsSetAside() throws {
        let scene = VisualScene.wristDrops
        for t: Float in [0.359, 0.417, 0.502, 0.584] {
            let parts = scene.drawing(at: t).parts
            let wrist = try item(parts, V3(0.314, 0.213, 0.363) * 0.826)
            let teat = try item(parts, [0.157, 0.192, 0.157])
            let tip = teat.center + teat.rotation.act([0, 0.096, 0])
            let drop = try item(parts, [0.041, 0.061, 0.041])
            let second = try item(scene.drawing(at: t, alternate: true).parts, [0.041, 0.061, 0.041])
            #expect(drop.center == second.center)
            #expect(abs(wrist.center.x - drop.center.x) < tolerance)
            #expect(abs(wrist.center.z - drop.center.z) < tolerance)
            #expect(drop.center.y < tip.y && drop.center.y > wrist.center.y + wrist.size.y / 2)
        }
        let base = try item(scene.drawing(at: 1, alternate: true).parts, [0.232, 0.02, 0.232])
        #expect(abs(base.center.y - base.size.y / 2) < tolerance)
    }

    @Test(arguments: [false, true])
    func theTieClosesBeforeTheLinerClearsBothRims(_ alternate: Bool) throws {
        let scene = VisualScene.linerChange
        func draw(_ t: Float) -> [Part] { scene.drawing(at: t, alternate: alternate).parts }
        let body = V3(0.722, alternate ? 0.237 : 0.44, 0.722)
        let tied = draw(0.31)
        let bag = try item(tied, body)
        #expect(abs(bag.center.y - body.y / 2 - 0.019) < tolerance)
        _ = try item(tied, [0.151, 0.036, 0.087])
        for t: Float in [0.44, 0.49, 0.55] {
            let carried = try item(draw(t), body)
            #expect(carried.center.y - body.y / 2 > 0.732)
        }
        let end = draw(1)
        let lid = try item(end, [0.974, 0.068, 0.974])
        let old = try item(end, body)
        let replacement = try item(end, [0.722, 0.41, 0.722])
        #expect(abs(old.center.x - lid.center.x) < tolerance)
        #expect(abs(replacement.center.x) < tolerance)
        #expect(abs(replacement.center.y - 0.224) < tolerance)
        #expect(end.filter { $0.visible && $0.tint == .gold }.allSatisfy { $0.center.y < lid.center.y })
    }

    @Test func theKeyStaysOnTheReceivingHandWhileTheOtherPoints() throws {
        for t: Float in [0.347, 0.392, 0.66, 0.77, 0.96] {
            let parts = VisualScene.keyPass.drawing(at: t).parts
            let palm = try item(parts, V3(0.545, 0.649, 0.23) * 0.803)
            let key = try item(parts, [0.19, 0.045, 0.19])
            let radius: Float = t < 0.45 ? 0.095 : 0.0225
            #expect(abs(key.center.y - radius - palm.center.y - palm.size.z / 2) < 0.005)
            #expect(abs(key.center.x - palm.center.x) < palm.size.y / 2)
            let screen = try item(parts, [0.51, 0.025, 0.348])
            #expect(screen.tint == .ink)
            #expect(screen.center == [0.38, 0.473, -0.563])
        }
    }

    @Test func theWaterStaysLevelAndOnlyTheLadleBowlGoesBelowTheSurface() throws {
        let scene = VisualScene.storedWater
        for i in 0 ... 24 {
            let t = Float(i) / 24
            let pour = scene.drawing(at: t).parts
            let levels = pour.filter { $0.tint == .water && $0.size.x == 0.027 }
                .map { $0.center.y + $0.rotation.act([0, $0.size.y / 2, 0]).y }
            try #require(levels.count == 28)
            let highest = try #require(levels.max())
            let lowest = try #require(levels.min())
            #expect(highest - lowest < tolerance)
            let scoop = scene.drawing(at: t, alternate: true).parts
            let bowl = try item(scoop, [0.338, 0.171, 0.338])
            if t == 0.5 { #expect(bowl.center.y + bowl.size.y / 2 < 0.642) }
            let fingers = scoop.filter { $0.visible && $0.tint == .skin }
            #expect(!fingers.isEmpty)
            #expect(fingers.allSatisfy { $0.center.y - $0.size.max() / 2 > 0.642 })
        }
    }
}
