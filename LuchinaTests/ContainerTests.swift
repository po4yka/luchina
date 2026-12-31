import ARKit
import Foundation
@testable import Luchina
import Testing

private let english = AppLocale(language: .english, region: "001")
private let german = AppLocale(language: .german, region: "DE")

private func box(_ length: String = "40", _ width: String = "30", _ height: String = "50") -> ContainerForm {
    var form = ContainerForm()
    form.entries = [.length: length, .width: width, .height: height]
    form.fill = .full
    return form
}

@Test func `a container form gives rounded litres with a range`() throws {
    let volume = try #require(box().volume(in: english.locale))
    #expect(volume.water.litres == 60 && volume.water.low == 55 && volume.water.high == 65)
    #expect(box("40,5").volume(in: german.locale) == box("40.5").volume(in: english.locale))

    var form = box()
    form.shape = .cylinder
    form.entries[.diameter] = "60"
    form.entries[.height] = "90"
    #expect(form.volume(in: english.locale)?.full.litres == 250)
    form.shape = .lying
    form.entries[.length] = "90"
    #expect(form.volume(in: english.locale)?.full.litres == 250)
    form.shape = .tapered
    form.entries[.bottom] = "20"
    form.entries[.top] = "28"
    form.entries[.height] = "25"
    #expect(form.volume(in: english.locale)?.full.litres == 11)
}

@Test func `the water level is necessary and is never assumed`() {
    var form = box()
    form.fill = nil
    #expect(!form.isComplete && form.volume(in: english.locale) == nil)
    form.fill = .partial
    #expect(!form.isComplete && form.volume(in: english.locale) == nil)
    form.entries[.water] = "20"
    #expect(form.isComplete)
    #expect(form.volume(in: english.locale)?.water.litres == 24)
    #expect(form.volume(in: english.locale)?.full.litres == 60)
    form.entries[.water] = "51"
    #expect(form.volume(in: english.locale) == nil)
}

@Test func `wrong sizes give no volume`() {
    for bad in ["", "0", "-5", "abc", "1001", "1e3"] {
        #expect(box(bad).volume(in: english.locale) == nil, "\(bad)")
    }
}

@Test func `a camera size is readable in each language and uses a more careful error`() {
    for language in AppLanguage.allCases {
        for region in ["001", "DE", "US"] {
            let app = AppLocale(language: language, region: region)
            var form = box()
            form.set(40.26, for: .length, app: app)
            #expect(form.entries[.length]?.number(in: app.locale) == 40.3)
            #expect(form.error == ContainerForm.cameraError)
        }
    }
    var form = box()
    form.error = 5
    form.set(40, for: .length, app: english)
    #expect(form.error == 5)
    #expect(ContainerForm.errors.contains(ContainerForm.cameraError))
}

@Test func `only drinking water counts in the estimate`() throws {
    var plan = Household()
    plan.stocks[.water] = Stock(amount: 0, person: 2)
    for app in AppLanguage.allCases.map({ AppLocale(language: $0, region: "GE") }) {
        plan.inventory.batches = [Batch(item: WaterUse.drinking.item(app), place: "", expires: nil, amount: 10)]
        let before = plan.report(at: .now)
        #expect(before.known.first { $0.resource == .water }?.days == 5)
        plan.inventory.batches.append(Batch(item: WaterUse.other.item(app), place: "", expires: nil, amount: 200))
        #expect(plan.valid)
        #expect(plan.report(at: .now).known == before.known)
        // Other water alone is not an estimate of zero days.
        plan.inventory.batches.removeFirst()
        #expect(plan.report(at: .now).missing.contains(.water))
    }
    #expect(Set(AppLanguage.allCases.map { WaterUse.other.item(AppLocale(language: $0, region: "GE")).name }).count == AppLanguage.allCases.count)
}

@Test @MainActor func `two points give a distance`() throws {
    let measurer = PointMeasurer()
    measurer.aim = [0, 0, -1]
    // Without good tracking, no point is possible.
    #expect(!measurer.canPlace)
    measurer.place()
    #expect(measurer.first == nil)

    measurer.update(.ready)
    measurer.place()
    measurer.aim = [0.3, 0.4, -1]
    #expect(abs(try #require(measurer.centimetres) - 50) < 0.001)
    measurer.update(.tooFast)
    measurer.place()
    #expect(measurer.second == nil && measurer.first != nil)
    measurer.update(.ready)
    measurer.place()
    measurer.aim = [9, 9, 9]
    #expect(abs(try #require(measurer.centimetres) - 50) < 0.001)
    #expect(!measurer.canPlace)
    measurer.reset()
    #expect(measurer.centimetres == nil && measurer.canPlace)
}

@Test @MainActor func `a height ignores the horizontal part of the distance`() throws {
    // Half the depth of a lying barrel of 100 cm: the line along the wall is 70.7 cm long.
    let measurer = PointMeasurer()
    measurer.update(.ready)
    measurer.aim = [0, -1, -1]
    measurer.place()
    measurer.aim = [0.5, -0.5, -1]
    #expect(abs(try #require(measurer.centimetres) - 70.71) < 0.01)
    measurer.isVertical = true
    #expect(abs(try #require(measurer.centimetres) - 50) < 0.001)
    let vertical = ContainerForm.Shape.allCases.flatMap(\.sizes).filter(\.isVertical)
    #expect(Set(vertical) == [.height] && ContainerForm.Size.water.isVertical)
}

@Test @MainActor func `an interruption removes the points`() {
    for status in [PointMeasurer.Status.interrupted, .failed] {
        let measurer = PointMeasurer()
        measurer.update(.ready)
        measurer.aim = .zero
        measurer.place()
        measurer.update(status)
        #expect(measurer.first == nil && measurer.aim == nil && !measurer.canPlace)
    }
}

@Test @MainActor func `each camera state has its own text`() {
    #expect(PointMeasurer.status(for: .normal) == .ready)
    #expect(PointMeasurer.status(for: .notAvailable) == .starting)
    #expect(PointMeasurer.status(for: .limited(.initializing)) == .starting)
    #expect(PointMeasurer.status(for: .limited(.relocalizing)) == .starting)
    #expect(PointMeasurer.status(for: .limited(.excessiveMotion)) == .tooFast)
    #expect(PointMeasurer.status(for: .limited(.insufficientFeatures)) == .unclear)
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "001")
        #expect(Set(PointMeasurer.Status.allCases.map { $0.text(app) }).count == PointMeasurer.Status.allCases.count)
    }
    // A simulator cannot track the world.
    let measurer = PointMeasurer()
    measurer.start()
    #expect(measurer.status == .unsupported)
    measurer.stop()
}
