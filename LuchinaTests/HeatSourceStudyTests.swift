import Foundation
import simd
@testable import Luchina
import Testing

@Suite struct HeatSourceStudyTests {
    @Test(arguments: [VisualScene.coEscape, .cylinderRetreat, .chimneySparks, .smokeRetreat, .fluePath,
                      .cylinderHeat, .stairwellExit, .detectorExit])
    func bothPeopleClearTheHazardBeforeCalling(_ scene: VisualScene) {
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let parts = scene.drawing(at: t).parts.filter(\.visible)
            let heads = parts.filter { $0.tint == .skin && $0.size == V3(repeating: 0.171) }
            #expect(heads.count == 2)
            let phone = parts.contains { $0.size == V3(0.555, 0.098, 0.882) }
            if phone { #expect(heads.allSatisfy { $0.center.x > 1.5 }) }
            if frame == 32 { #expect(phone) }
            if frame == 0 { #expect(!phone) }
        }
    }

    @MainActor @Test func heatingStudiesRenderWithTheCurrentGuideInBothLanguages() async throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let available = Set(VisualScene.studies(in: library))
        let url = try #require(Bundle.main.url(forResource: "StudySources", withExtension: "json"))
        struct Source: Decodable { let guide: String }
        let sources = try JSONDecoder().decode([String: Source].self, from: Data(contentsOf: url))
            .filter { Guide.heatingGuides.contains($0.value.guide) }
        #expect(Set(sources.values.map(\.guide)) == Guide.heatingGuides)
        #expect(sources.count == 29)
        for id in sources.keys.sorted() {
            let scene = try #require(VisualScene(rawValue: id))
            #expect(available.contains(scene))
            for language in [AppLanguage.english, .russian] {
                let label = try #require(scene.reviewSource(in: library, language: language))
                #expect(!label.contains("{"))
            }
            let renderer = try await SceneRenderer(scene)
            for t: Float in [0, 0.5, 1, 0.25] {
                renderer.render(at: t, view: .overview(scene), aspect: 1, dark: t == 1, contrast: t == 0.25,
                                highlight: t == 0.5, alternate: false, showsJoints: false)
            }
        }
    }

    private let tolerance: Float = 0.0001

    private func part(_ scene: VisualScene, _ t: Float, _ size: V3, alternate: Bool = false) throws -> SceneDrawing.Part {
        let parts = scene.drawing(at: t, alternate: alternate).parts
        return try #require(parts.first { $0.visible && simd_distance($0.size, size) < tolerance })
    }

    @Test func openingTheTentNeverMovesAnyApplianceThroughTheDoor() throws {
        let start = VisualScene.tentFlap.drawing(at: 0).parts
        let outside = start.indices.filter { start[$0].center.x > 0 }
        try #require(outside.count > 15)
        for frame in 0 ... 40 {
            let draw = VisualScene.tentFlap.drawing(at: Float(frame) / 40)
            for i in outside {
                #expect(draw.parts[i].center == start[i].center)
                #expect(draw.parts[i].rotation.vector == start[i].rotation.vector)
            }
        }
    }

    @Test func cylinderValveClosesBeforeTheExchangeAndTheNewFootLandsOnThePad() throws {
        let first = try part(.outsideCylinder, 0, [0.509, 0.088, 0.124])
        for frame in 0 ... 60 {
            let t = Float(frame) / 60
            let draw = VisualScene.outsideCylinder.drawing(at: t)
            let valve = try part(.outsideCylinder, t, first.size)
            let feet = draw.parts.filter { $0.tint == .slate && $0.shape == .cylinder && $0.size.y == 0.094 }
            try #require(feet.count == 2)
            if valve.center.x < first.center.x {
                #expect(abs(valve.rotation.act([1, 0, 0]).x) < tolerance)
            }
            if feet[1].center.x < 1.338 - tolerance {
                #expect(abs(feet[0].center.y - 0.047) < tolerance)
            }
            if frame == 60 {
                #expect(simd_distance(feet[1].center, [0.166, 0.112, 0.314]) < tolerance)
            }
        }
    }

    @Test func aButtonPressAndAnAlarmResponseAreDifferentEvents() throws {
        func button(_ t: Float, _ alternate: Bool) throws -> Float {
            let parts = VisualScene.cabinAlarm.drawing(at: t, alternate: alternate).parts
            return try #require(parts.first { $0.tint == .teal }).center.z
        }
        let start = try button(0, false)
        let down = try button(0.34, false)
        #expect(down < start)
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let press = try button(t, false), silentPress = try button(t, true)
            #expect(press == silentPress)
            for silent in [true, false] {
                let parts = VisualScene.cabinAlarm.drawing(at: t, alternate: silent).parts
                let rings = parts.filter { $0.visible && $0.tint == .amber }
                if silent || t <= 0.35 { #expect(rings.isEmpty) }
                if !silent && t > 0.8 { #expect(rings.count == 18) }
            }
        }
    }

    @Test func bothStartersClearTheSillAndSettleOnTheHearth() throws {
        for paper in [false, true] {
            let size: V3 = paper ? [0.636, 0.022, 0.366] : [0.663, 0.066, 0.057]
            for frame in 0 ... 40 {
                let t = Float(frame) / 40
                let fuel = try part(.stoveStarters, t, size, alternate: paper)
                let bottom = fuel.center.y - size.y / 2
                if frame == 0 { #expect(abs(bottom) < tolerance) }
                if abs(fuel.center.z + 0.17) < 0.2 { #expect(bottom > 0.37) }
                if frame == 40 { #expect(abs(bottom - 0.37) < tolerance) }
            }
        }
    }

    @Test func serviceDoorKeepsItsPivotAndClosesOnlyAfterTheLogClearsTheFrame() throws {
        let pivot = V3(-0.557, 0.684, -0.185)
        for frame in 0 ... 80 {
            let t = Float(frame) / 80
            let pane = try part(.stoveService, t, [0.961, 0.622, 0.024])
            let log = try part(.stoveService, t, [0.764, 0.094, 0.258])
            let hinge = pane.center - pane.rotation.act([0.55, 0, 0])
            #expect(simd_distance(hinge, pivot) < tolerance)
            if abs(log.center.z - pivot.z) < 0.172 {
                #expect(pane.center.x < pivot.x && log.center.y - 0.047 > 0.37)
            }
            if frame == 80 {
                #expect(abs(log.center.y - 0.047 - 0.37) < tolerance)
                #expect(abs(pane.center.z - pivot.z) < tolerance)
            }
        }
    }

    @Test func basketTransferClearsTheSideWallsAndLeavesTheRejectedTrayInPlace() throws {
        let tray = try part(.fuelBasket, 0, [1.064, 0.138, 0.352])
        for frame in 0 ... 60 {
            let t = Float(frame) / 60
            let logs = VisualScene.fuelBasket.drawing(at: t).parts.filter { $0.tint == .leather && $0.size.y == 0.094 }
            let rejected = try part(.fuelBasket, t, tray.size)
            #expect(rejected.center == tray.center)
            try #require(logs.count == 3)
            for log in logs {
                if abs(log.center.x - 0.273) < 0.574 {
                    #expect(log.center.y - 0.047 > 0.7575)
                }
                if frame == 60 { #expect(abs(log.center.y - 0.047 - 0.102) < tolerance) }
            }
        }
    }

    @Test func ashSettlesBeforeTheCoverDescendsAndTheCoverMeetsTheMetalRim() throws {
        let bin = try part(.ashLid, 0, [1.123, 1.062, 1.123])
        let top = bin.center.y + bin.size.y / 2
        for frame in 0 ... 60 {
            let t = Float(frame) / 60
            let cover = try part(.ashLid, t, [1.176, 0.084, 1.176])
            let bottom = cover.center.y - cover.size.y / 2
            #expect(bottom >= top - tolerance)
            if bottom < top + 0.74 {
                let ash = VisualScene.ashLid.drawing(at: t).parts.filter { $0.tint == .grayHair }
                #expect(ash.count == 9 && ash.allSatisfy { $0.center.y < top })
                #expect(abs(cover.center.x - bin.center.x) < tolerance)
            }
            if frame == 60 { #expect(abs(bottom - top) < tolerance) }
        }
    }

    @Test func theDistantBagStaysBehindWithoutDelayingAnyone() throws {
        let bag: V3 = [0.221, 0.288, 0.169]
        let away = try part(.wildfireLeave, 0, bag, alternate: true)
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let carried = try part(.wildfireLeave, t, bag)
            let left = try part(.wildfireLeave, t, bag, alternate: true)
            let person = try part(.wildfireLeave, t, [0.212, 0.255, 0.212])
            let other = try part(.wildfireLeave, t, person.size, alternate: true)
            #expect(person.center == other.center && carried.center.z == person.center.z)
            #expect(left.center == away.center)
        }
    }

    @Test func theCallerIdentifiesTheBlockedHouseBeforeItsWindowsLightUp() {
        for frame in 0 ... 32 {
            let visible = VisualScene.wildfireLights.drawing(at: Float(frame) / 32).parts.filter(\.visible)
            let roofs = visible.filter { $0.tint == .teal }
            let windows = visible.filter { $0.tint == .gold }
            if frame == 0 { #expect(roofs.count == 2) }
            if frame >= 13 { #expect(roofs.count == 4) }
            if frame <= 17 { #expect(windows.isEmpty) }
            if frame >= 18 { #expect(windows.count == 4) }
        }
    }

    @Test func smokeAtTheWindowNeverCoversTheExitOnThePlan() throws {
        let view = SceneViewpoint.overview(.smokeRoom)
        let right = simd_normalize(simd_cross(V3(0, 1, 0), view.direction))
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let person = try part(.smokeRoom, t, [0.212, 0.255, 0.212], alternate: true)
            let stay = try part(.smokeRoom, t, person.size)
            let door = try part(.smokeRoom, t, [0.922, 1.606, 0.076], alternate: true)
            let smoke = VisualScene.smokeRoom.drawing(at: t, alternate: true).parts.filter { $0.tint == .grayHair }
            #expect(!smoke.isEmpty && smoke.allSatisfy { $0.center.x + $0.size.x / 2 < -0.54 })
            #expect(stay.center.z == 0.85)
            let edge = door.center + door.rotation.act([-door.size.x / 2, 0, 0])
            #expect(simd_dot(edge - person.center, right) > 0.126 + door.size.z / 2)
            if frame == 40 {
                #expect(person.center.z < -0.75)
                let shut = try part(.smokeRoom, t, door.size)
                #expect(abs(shut.center.x - person.center.x) < 0.01)
            }
        }
    }

    @Test func theHoseReachesAllFourCornersWithoutCrossingTheHouse() throws {
        var corners = Set<Int>()
        var previous: [V3] = []
        var lastDiameter: Float = 1
        for frame in 0 ... 120 {
            let t = Float(frame) / 120
            let parts = VisualScene.clearLot.drawing(at: t).parts.filter(\.visible)
            let drum = try #require(parts.first { $0.tint == .blue && $0.size.y == 0.285 })
            #expect(drum.size.x <= lastDiameter)
            lastDiameter = drum.size.x
            let joints = parts.filter { $0.tint == .blue && $0.shape == .ball }.map(\.center)
            #expect(joints.starts(with: previous))
            previous = joints
            let tip = try #require(parts.first { $0.tint == .graphite && $0.shape == .ball })
            if abs(tip.center.x) > 1.62 && abs(tip.center.z) > 1.38 {
                corners.insert((tip.center.x > 0 ? 1 : 0) + (tip.center.z > 0 ? 2 : 0))
            }
            for (a, b) in zip(joints, (joints + [tip.center]).dropFirst()) {
                let outsideX = a.x * b.x > 0 && min(abs(a.x), abs(b.x)) > 0.61
                let outsideZ = a.z * b.z > 0 && min(abs(a.z), abs(b.z)) > 0.41
                #expect(outsideX || outsideZ)
            }
            if frame > 43 {
                #expect(!parts.contains { $0.tint == .wood && $0.shape == .ball })
            }
        }
        #expect(corners == Set(0 ... 3))
        #expect(lastDiameter < 0.21)
    }

    @Test func distanceMarksMatchTheMetresInTheGuides() {
        let plot = VisualScene.clearLot.drawing(at: 1).parts.filter { $0.visible && $0.size.z == 0.271 }
        #expect(plot.count == 3)
        let short = VisualScene.clearLot.drawing(at: 1).parts.filter { $0.visible && $0.size.z == 0.106 }
        #expect(short.count == 8)
        let gap = VisualScene.stoveGap.drawing(at: 1).parts.filter { $0.visible && $0.size == [0.034, 0.036, 0.259] }
        #expect(gap.count == 2)
    }

    @Test func symptomsOrAnAlarmBothLeadOutsideBeforeTheCall() {
        for alternate in [false, true] {
            var called = false
            for frame in 0 ... 50 {
                let parts = VisualScene.stoveExit.drawing(at: Float(frame) / 50, alternate: alternate).parts.filter(\.visible)
                let call = parts.contains { $0.tint == .sky && $0.size == [0.487, 0.023, 0.753] }
                let heads = parts.filter { $0.tint == .skin }
                #expect(heads.count == 2)
                // The door frame is at z 0.096.
                if call { #expect(heads.allSatisfy { $0.center.z > 0.15 }) }
                called = called || call
            }
            #expect(called)
        }
    }

    @Test func practiceRoutesSplitAroundTheTreesAndMeetAtTheSamePoint() throws {
        for t: Float in [0, 0.5, 1] {
            let first = try part(.wildfireDrill, t, [0.212, 0.255, 0.212])
            let other = try part(.wildfireDrill, t, first.size, alternate: true)
            if t == 0.5 {
                #expect(first.center.x < -1 && other.center.x > 1)
            } else {
                #expect(first.center == other.center)
            }
        }
    }

    @Test func retractingTheNoticeDoesNotUnplugThePhone() throws {
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let plug = try part(.shelterBulletin, t, [0.268, 0.138, 0.353])
            let other = try part(.shelterBulletin, t, plug.size, alternate: true)
            #expect(plug.center == other.center)
            for withdrawn in [true, false] {
                let draw = VisualScene.shelterBulletin.drawing(at: t, alternate: withdrawn)
                let fill = try #require(draw.parts.first { $0.tint == .gold })
                if fill.size.x > 0.088 {
                    #expect(abs(plug.center.z - plug.size.z / 2 - 0.5785) < tolerance)
                }
                if t > 0.3 { #expect(draw.parts.contains { $0.visible && $0.tint == .teal } != withdrawn) }
            }
        }
    }

    @Test func liftingTheBarrierDoesNotRemoveBuriedEmbers() throws {
        for permission in [false, true] {
            let draw = VisualScene.buriedHeat.drawing(at: 1, alternate: permission)
            let embers = draw.parts.filter { $0.visible && $0.tint == .amber }
            #expect(embers.count == 7 && embers.allSatisfy { $0.center.y < 0.474 })
            #expect(!draw.parts.contains { $0.visible && $0.tint == .silver })
            let arm = try part(.buriedHeat, 1, [1.393, 0.133, 0.071], alternate: permission)
            #expect((arm.center.y > 1.4) == permission)
        }
    }

    @Test func theDampClothReachesOnlyAThinLayerOfAshOnTheSurface() throws {
        var remaining = 24
        for frame in 0 ... 32 {
            let parts = VisualScene.wetRubble.drawing(at: Float(frame) / 32).parts.filter(\.visible)
            #expect(parts.filter { $0.tint == .rubber }.count == 2)
            #expect(parts.filter { $0.tint == .gold }.count == 4)
            #expect(parts.contains { $0.tint == .porcelain && $0.center.y > 1.8 })
            #expect(parts.contains { $0.tint == .glass && $0.center.y > 2 })
            #expect(!parts.contains { $0.tint == .water })
            let cloth = try #require(parts.first { $0.size == [0.319, 0.076, 0.879] })
            let ash = parts.filter { $0.tint == .grayHair }
            #expect(ash.count <= remaining)
            #expect(ash.allSatisfy { $0.center.y == 0.394 && $0.size.y == 0.008 && $0.center.x > cloth.center.x })
            if frame < 15 { #expect(ash.count == 24) }
            remaining = ash.count
        }
        #expect(remaining == 0)
    }
}
