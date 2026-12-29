#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct ObserverPairStudyTests {
    private typealias Part = SceneDrawing.Part
    private let sole = V3(0.181, 0.398, 0.058)

    @Test(arguments: [VisualScene.selfCheck, .uprightSeat, .responseWatch, .coolingWatch, .warmConversation,
                      .conversationCheck, .introduction, .rinseAndCall, .handSupervision])
    func footSupportsAndArmLengthsStayFixed(_ scene: VisualScene) throws {
        let start = scene.drawing(at: 0).parts
        let feet = start.filter { $0.size == sole }.map(\.center)
        if [.responseWatch, .warmConversation, .conversationCheck].contains(scene) {
            #expect(feet.count == 4)
            #expect(feet.allSatisfy { abs($0.y - sole.z / 2 - 0.09) < 0.0001 })
        }
        func arms(_ parts: [Part]) -> [Float] {
            parts.filter { $0.shape == .turned(.sleeve) && $0.size.x == AdultFigure.sleeve ||
                $0.shape == .turned(.forearm) && $0.size.x == AdultFigure.forearmWidth }.map { $0.size.y }
        }
        let lengths = arms(start)
        try #require(lengths.count >= 4)
        for i in 0 ... 60 {
            let parts = scene.drawing(at: Float(i) / 60).parts
            #expect(parts.filter { $0.size == sole }.map(\.center) == feet)
            let current = arms(parts)
            #expect(current.count == lengths.count && zip(lengths, current).allSatisfy { abs($0 - $1) < 0.0001 })
        }
    }

    @Test func seatCarriesThePelvisWhileTheTrunkStraightens() throws {
        for i in 0 ... 40 {
            let parts = VisualScene.uprightSeat.drawing(at: Float(i) / 40).parts
            let pelvis = try #require(parts.first { $0.size == [0.515, 0.302, 0.368] })
            let seat = try #require(parts.first { $0.tint == .wood && $0.size.y == 0.098 })
            let shoulders = try #require(parts.first { $0.size == [AdultFigure.jacket, 0.773, 0.419] })
            let supportRadius = simd_length(pelvis.rotation.inverse.act([0, 1, 0]) * pelvis.size / 2)
            #expect(abs(pelvis.center.y - supportRadius - seat.center.y - 0.049) < 0.0001)
            let y = shoulders.rotation.act([0, 1, 0]).y
            if i == 0 { #expect(y < 0.9) }
            if i == 40 { #expect(y > 0.999) }
        }
    }

    @Test func theFanStaysInsideTheGripThroughEverySweep() throws {
        for i in 0 ... 80 {
            let parts = VisualScene.coolingWatch.drawing(at: Float(i) / 80).parts
            let palm = try #require(parts.last { $0.shape == .turned(.palm) })
            let handle = try #require(parts.first { $0.shape == .cylinder && $0.tint == .wood && $0.size.x == 0.046 })
            let axis = handle.rotation.act([0, 1, 0])
            let center = palm.center + palm.rotation.act([0, 0.07, 0.038])
            #expect(simd_length(simd_cross(center - handle.center, axis)) < 0.0001)
            #expect(simd_distance(center, handle.center) < handle.size.y / 2)
            #expect(simd_dot(axis, palm.rotation.act([1, 0, 0])) > 0.999)
        }
    }

    @Test func comparingAResponseDoesNotMoveTheSupportOrInventBreathing() throws {
        func torso(_ scene: VisualScene, _ t: Float, _ alternate: Bool) throws -> Part {
            let parts = scene.drawing(at: t, alternate: alternate).parts
            return try #require(parts.first { $0.tint == .teal && $0.shape == .turned(.jacket) })
        }
        func back(_ part: Part) -> V3 {
            part.center - part.rotation.act([0, 0, part.size.z / 2])
        }
        for scene in [VisualScene.responseWatch, .conversationCheck] {
            let rest = try torso(scene, 0, false)
            for i in 0 ... 40 {
                let t = Float(i) / 40
                let normal = try torso(scene, t, false)
                let comparison = try torso(scene, t, true)
                #expect(simd_distance(back(normal), back(rest)) < 0.0001)
                #expect(simd_distance(back(comparison), back(rest)) < 0.0001)
                #expect(comparison.size == (scene == .responseWatch ? rest.size : normal.size))
                if i == 20 || (scene == .responseWatch && i == 10) {
                    #expect(normal.size.z > rest.size.z)
                }
            }
        }
    }

    @Test func onlyTheResponsivePersonRepliesAndContinuesTheExchange() {
        let scene = VisualScene.responseWatch
        func speech(_ t: Float, alternate: Bool) -> [Part] {
            scene.drawing(at: t, alternate: alternate).parts.filter {
                $0.visible && $0.shape == .ball && $0.tint == .amber && $0.size.x == 0.035
            }
        }
        for alternate in [false, true] {
            let question = speech(0.11, alternate: alternate)
            #expect(question.count == 3 && question.allSatisfy { $0.center.x > 0 })
        }
        for t: Float in [0.32, 0.88] {
            let reply = speech(t, alternate: false)
            #expect(reply.count == 3 && reply.allSatisfy { $0.center.x < 0 })
            #expect(speech(t, alternate: true).isEmpty)
        }
        let followUp = speech(0.67, alternate: false)
        #expect(followUp.count == 3 && followUp.allSatisfy { $0.center.x > 0 })
        #expect(speech(0.67, alternate: true).isEmpty)
        let stopped = scene.drawing(at: 0.5, alternate: true).parts
        let final = scene.drawing(at: 1, alternate: true).parts
        #expect(stopped.elementsEqual(final) { a, b in
            a.visible == b.visible && a.center == b.center && a.size == b.size && a.rotation.vector == b.rotation.vector
        })
    }

    @Test func theWaterContinuesWhileThePhoneMovesAndWhenTheHelperIsAbsent() throws {
        for i in 0 ... 32 {
            let t = Float(i) / 32
            for alternate in [true, false] {
                let visible = VisualScene.rinseAndCall.drawing(at: t, alternate: alternate).parts.filter(\.visible)
                let water = visible.filter { $0.tint == .water && $0.shape == .cylinder }
                let phones = visible.filter { $0.size == [0.153, 0.279, 0.035] }
                try #require(water.count == 2 && phones.count == 1)
                let eye = water[0].center + water[0].rotation.act([0, water[0].size.y / 2, 0])
                let runoff = water[1].center - water[1].rotation.act([0, water[1].size.y / 2, 0])
                #expect(simd_distance(eye, runoff) < 0.0001)
                if !alternate {
                    let arm = try #require(visible.last { $0.shape == .turned(.forearm) })
                    let hand = try #require(visible.last { $0.shape == .turned(.palm) })
                    let upper = try #require(visible.last { $0.size == [AdultFigure.jacket, 0.773, 0.419] })
                    let elbow = try #require(visible.last { $0.size == V3(repeating: AdultFigure.elbow) })
                    let offset = upper.rotation.inverse.act(elbow.center - upper.center)
                    #expect(offset.x < -AdultFigure.jacket / 2 - 0.0745)
                    #expect(simd_dot(hand.rotation.act([0, 1, 0]), arm.rotation.act([0, 1, 0])) > 0.5)
                }
                if alternate { #expect(phones[0].center.y == 0.648) }
                else if i == 32 { #expect(phones[0].center.y > 1.5) }
            }
        }
    }

    @Test func theChildsPalmsStayTogetherAndTheAdultTracksThem() throws {
        for frame in 0 ... 80 {
            let parts = VisualScene.handSupervision.drawing(at: Float(frame) / 80).parts
            let palms = parts.filter { $0.size == [0.052, 0.128, 0.098] }
            try #require(palms.count == 2)
            let target = (palms[0].center + palms[1].center) / 2
            let head = try #require(parts.first { $0.size == [0.289, 0.362, 0.345] })
            let child = try #require(parts.first { $0.size == [0.29, 0.406, 0.342] })
            let delta = palms[0].rotation.inverse.act(palms[1].center - palms[0].center)
            #expect(abs(simd_length(delta / palms[0].size) - 1) < 0.0001)
            let forearms = parts.filter { $0.size.x == 0.105 && $0.shape == .turned(.forearm) }
            try #require(forearms.count == 2)
            for (palm, arm) in zip(palms, forearms) {
                #expect(simd_dot(palm.rotation.act([0, 1, 0]), arm.rotation.act([0, 1, 0])) > 0.48)
            }
            #expect(simd_dot(head.rotation.act([0, 0, 1]), simd_normalize(target - head.center)) > 0.999)
            #expect(child.center.y - target.y > 0.54)
        }
    }
}
#endif
