#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct CareSearchStudyTests {
    private func parts(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [SceneDrawing.Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    @Test(arguments: [false, true])
    func medicinesAndPassengerStayOnTheSameSideAwayFromTheWheel(_ ambulance: Bool) throws {
        for frame in 0 ... 16 {
            let model = parts(.noseTransport, Float(frame) / 16, ambulance)
            let patient = try #require(model.first { $0.tint == .amber && $0.size.y == 0.441 })
            let steering = try #require(model.first { $0.tint == .graphite && $0.shape == .cylinder })
            let medicines = try #require(model.first { $0.tint == .teal && $0.size.x > 0.5 })
            #expect(patient.center.z > 0 && medicines.center.z > 0 && steering.center.z < 0)
            #expect(abs(patient.center.x - medicines.center.x - 0.709) < 0.0001)
        }
    }

    @Test func noseContactStaysAboveTheNostrilsAndTheMouthStaysOpen() throws {
        let pose = simd_quatf(angle: 0.173, axis: [1, 0, 0])
        let expected = V3(0, 0.36, 0) + pose.act([0, -0.03, 0.182])
        // The hand leans with the forearm, so the thumb is a little higher than the index finger.
        let across = simd_quatf(angle: 0.21, axis: [0, 0, 1]).act([1, 0, 0])
        for t: Float in [1, 0.83, 0.75, 0.94] {
            let model = parts(.noseContact, t)
            let mouth = try #require(model.first { $0.tint == .ink && $0.size.x == 0.057 })
            let nostrils = model.filter { $0.tint == .leather && $0.size.x == 0.014 }
            #expect(mouth.center.y < expected.y && mouth.size.y > 0.03)
            for i in [0, 4] {
                let radius = (WorkingHand.widths[i] - 0.012) * 0.204 / 2
                let target = expected + across * (i == 4 ? 1 : -1) * (0.023 + radius)
                #expect(model.contains {
                    $0.tint == .skin && $0.shape == .ball && simd_distance($0.center, target) < 0.0001
                })
                #expect(nostrils.count == 2 && nostrils.allSatisfy { $0.center.y < target.y - radius })
            }
        }
    }

    @Test func thePersonPinchesTheirOwnNose() throws {
        for i in 0 ... 50 {
            let model = parts(.noseContact, Float(i) / 50).filter(\.visible)
            // One arm goes from the shirt of this person to the hand. Nobody else is in the scene.
            #expect(!model.contains { [.blue, .helperSkin].contains($0.tint) })
            let sleeve = try #require(model.first { $0.shape == .turned(.sleeve) })
            let forearm = try #require(model.first { $0.shape == .turned(.forearm) })
            #expect(sleeve.tint == .teal && forearm.tint == .skin)
            #expect(abs(sleeve.size.y - AdultFigure.upperArm - 0.123) < 0.0001 && abs(forearm.size.y - AdultFigure.forearm - 0.041) < 0.0001)
            let wrist = forearm.center + forearm.rotation.act([0, 0.185, 0])
            let palm = try #require(model.first { $0.shape == .turned(.palm) })
            #expect(simd_distance(wrist, palm.center) < 0.08)
            // A wrist bends by about 70 degrees to the palm and 20 degrees to the thumb.
            let arm = forearm.rotation.act([0, 1, 0]), hand = palm.rotation.act([0, 1, 0])
            #expect(simd_dot(arm, hand) > cos(70 * .pi / 180), "The wrist bends by \(acos(simd_dot(arm, hand))) at \(i)")
            let aside = asin(simd_dot(arm, palm.rotation.act([1, 0, 0])))
            #expect(abs(aside) < 20 * .pi / 180, "The wrist bends aside by \(aside) at \(i)")
        }
    }

    @Test func theCareIntervalFollowsTheEndOfBleeding() throws {
        for t: Float in [0, 0.5, 1] {
            func strip(_ late: Bool) throws -> SceneDrawing.Part {
                try #require(parts(.noseInterval, t, late).first { $0.tint == .gold && $0.shape != .ball })
            }
            let early = try strip(false), late = try strip(true)
            #expect(early.size == late.size)
            #expect(abs(early.center.x - early.size.x / 2 + 1.113) < 0.0001)
            #expect(abs(late.center.x - late.size.x / 2 + 0.215) < 0.0001)
        }
    }

    @Test func theGapToTheSnakeOnlyIncreases() throws {
        var last: Float = 0
        for i in 0 ... 32 {
            let parts = parts(.snakeDistance, Float(i) / 32)
            let line = try #require(parts.first { $0.tint == .amber && $0.shape == .cylinder && $0.size.x == 0.038 })
            #expect(line.size.y >= last)
            #expect(abs(line.center.x - line.size.y / 2 + 0.942) < 0.0001)
            last = line.size.y
        }
        #expect(last > 2.49)
    }

    @Test(arguments: [true, false])
    func breathingDoesNotTurnThePersonOrMoveTheLeg(_ side: Bool) {
        func supports(_ t: Float) -> [V3] {
            // The two thin slate rods on the jacket follow the ribs. Test both shins and soles.
            parts(.snakeSupport, t, side).filter {
                $0.shape == .turned(.shin) || $0.shape == .turned(.outsole)
            }.map(\.center)
        }
        let initial = supports(0)
        #expect(initial.count == 4)
        for i in 1 ... 20 { #expect(supports(Float(i) / 20) == initial) }
    }

    @Test func inTheSidePositionTheUpperKneeRestsOnTheMat() throws {
        let model = parts(.snakeSupport, 0.5, true)
        let knee = try #require(model.first {
            $0.shape == .ball && $0.tint == .graphite && $0.size.x == 0.208 && $0.center.z > 0
        })
        #expect(abs(knee.center.y - knee.size.y / 2) < 0.0001)
        #expect(abs(simd_distance(knee.center, V3(0, 0.533, -0.181)) - 0.57) < 0.0001)
    }

    @Test func theOpenBraceletClearsTheWristBeforeItRises() throws {
        let start = parts(.snakeClasp, 0)
        let arm = try #require(start.firstIndex { $0.tint == .skin && $0.size.x == 0.334 })
        for i in 0 ... 40 {
            let model = parts(.snakeClasp, Float(i) / 40)
            #expect(model[arm].center == start[arm].center)
            let clasps = model.filter { $0.tint == .brass && $0.size.x == 0.079 }
            #expect(clasps.count == 2)
            for clasp in clasps where clasp.center.y > 0.692 {
                #expect(abs(clasp.center.z) > 0.38)
            }
        }
    }

    @Test func eitherAllergySignShowsThePhoneAtOnceAndLeavesTheAirwayClear() throws {
        for t: Float in [0, 0.25, 0.5, 0.75, 1] {
            let lungs = parts(.tickAllergy, t)
            let child = parts(.tickAllergy, t, true)
            for model in [lungs, child] {
                #expect(model.contains { $0.tint == .teal && $0.shape == .cylinder && $0.size.x > 0.6 })
            }
            let airway = try #require(lungs.first { $0.tint == .sky && $0.shape == .cylinder && $0.size.x == 0.128 })
            let marks = lungs.filter { $0.tint == .gold }
            #expect(!marks.isEmpty)
            #expect(marks.allSatisfy { $0.shape == .cylinder && abs($0.center.x - airway.center.x) > 0.011 })
            let elbows = child.filter { $0.tint == .skin && $0.shape == .ball && $0.size.x == 0.128 }
            #expect(elbows.count == 2)
        }
    }

    @Test func tweezersEndAtTheStartOfTheLiftWithoutRaisingTheAbdomen() throws {
        func points(_ model: [SceneDrawing.Part]) -> [V3] {
            model.filter { $0.tint == .aluminum && $0.size.x == 0.024 }.map(\.center)
        }
        let start = parts(.tickTips, 0)
        let abdomen = try #require(start.firstIndex { $0.tint == .leather && $0.size.x == 0.376 })
        let closed = points(parts(.tickLift, 0.33))
        #expect(closed.count == 2)
        #expect(points(parts(.tickTips, 1)) == closed)
        for i in 0 ... 20 {
            let model = parts(.tickTips, Float(i) / 20)
            #expect(model[abdomen].center == start[abdomen].center)
            #expect(points(model).allSatisfy { abs($0.y - 0.328) < 0.0001 && abs($0.x) >= 0.0549 })
        }
    }

    @Test func theSockOpeningStaysWiderThanTheMovingHem() throws {
        for i in 0 ... 20 {
            let t = Float(i) / 20
            let model = parts(.tickCuff, t)
            let hem = try #require(model.first { $0.tint == .brass })
            let rim = model.filter { $0.tint == .sky }
            #expect(rim.count == 21)
            for p in rim {
                let offset = SIMD2(p.center.x - hem.center.x, p.center.z - hem.center.z)
                #expect(simd_length(offset) - p.size.z / 2 > hem.size.x / 2)
            }
            if i == 0 { #expect(hem.center.y > 1.18) }
            if i == 20 { #expect(hem.center.y < 1.05) }
        }
    }

    @Test func reportingDoesNotRequireACompletedSearch() {
        for t: Float in [0, 0.02, 0.5, 1] {
            for model in [parts(.searchPriority, t, true), parts(.searchNoWait, t)] {
                #expect(model.contains { $0.tint == .teal && $0.shape == .cylinder && $0.size.x > 0.6 })
            }
        }
    }

    @Test func theShopCallStartsWithTheStaffAlert() throws {
        func signalEdge(_ t: Float) throws -> Float {
            let waves = parts(.searchPriority, t, true).filter { $0.tint == .blue && $0.center.x > 0 }
            return try #require(waves.map { $0.center.z }.min())
        }

        let start = try signalEdge(0)
        #expect(try signalEdge(0.02) < start)
    }

    @Test func lastSightingStaysFixedWhenTheTimeOfDiscoveryChanges() throws {
        func pin(_ tint: SceneTint, _ t: Float) throws -> V3 {
            try #require(parts(.searchTimes, t).first { $0.tint == tint && $0.size.x == 0.179 }).center
        }
        let last = try pin(.teal, 0)
        #expect(try pin(.teal, 1) == last)
        #expect(try pin(.amber, 0).x > last.x)
        #expect(try pin(.amber, 1).x > pin(.amber, 0).x + 1.2)
    }

    @Test func theVehicleIsOptionalAndThePhotoSlotDoesNotChange() throws {
        for t: Float in [0, 0.5, 1] {
            let usual = parts(.searchFolder, t)
            let vehicle = parts(.searchFolder, t, true)
            #expect(usual.allSatisfy { $0.tint != .rubber })
            #expect(vehicle.filter { $0.tint == .rubber }.count == 4)
            let slot = try #require(usual.firstIndex { $0.tint == .sky })
            #expect(usual[slot].center == vehicle[slot].center)
        }
    }
}
#endif
