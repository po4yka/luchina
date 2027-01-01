@testable import Luchina
import Testing

@Suite struct CarFuelTests {
    private let app = AppLocale(language: .german, region: "DE")

    @Test func `the verdict uses the worst case and the reserve`() throws {
        var form = CarFuelForm(distance: "100", detour: "50", fuel: "40", reserve: "5", consumption: "6", delay: "2")
        let estimate = try #require(form.estimate(.metric, locale: app.locale).value)
        #expect(estimate.verdict == .covers)
        #expect(app.amount(estimate.need, .litre, from: .litre, .up, digits: 1) == "6–18,8 l")
        #expect(app.amount(estimate.range, .kilometre, from: .kilometre, .down) == "312–583 km")
        form.fuel = "12"
        #expect(form.estimate(.metric, locale: app.locale).value?.verdict == .doubtful)
        form.fuel = "0"
        #expect(form.estimate(.metric, locale: app.locale).value?.verdict == .notEnough)
    }

    @Test func `an empty detour is missing and zero is a value`() {
        var form = CarFuelForm(distance: "100", fuel: "40", reserve: "5", consumption: "6", delay: "0")
        guard case .missing = form.estimate(.metric, locale: app.locale) else { Issue.record("The detour is unknown"); return }
        form.detour = "0"
        #expect(form.estimate(.metric, locale: app.locale).value != nil)
    }

    @Test func `US units use miles for one gallon`() throws {
        let form = CarFuelForm(distance: "90", detour: "0", fuel: "10", reserve: "2", consumption: "30", delay: "1")
        let estimate = try #require(form.estimate(.us, locale: app.locale).value)
        // 3 gallons in the best case, and 5 gallons with half a gallon for the delay in the worst case.
        #expect(abs(estimate.need.low / 3.785_411_784 - 3) < 1e-3)
        #expect(abs(estimate.need.high / 3.785_411_784 - 5.5) < 1e-3)
        var changed = form
        changed.clearSizes()
        #expect(changed.consumption.isEmpty && changed.delay == "1")
    }
}
