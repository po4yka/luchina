@testable import Luchina
import Testing

@Suite struct CookingFuelTests {
    private let app = AppLocale(language: .russian, region: "GE")

    @Test func `a measurement gives gas, boils and days`() throws {
        var form = CookingFuelForm(before: "380", after: "340", boils: "4", step: "1", empty: "150", spare: "230")
        let supply = try #require(form.supply(.metric, locale: app.locale).value)
        #expect(supply.boils == DayRange(low: 29, high: 44) && supply.days == nil)
        form.perDay = "3"
        #expect(form.supply(.metric, locale: app.locale).value?.days == DayRange(low: 9, high: 14))
        form.harsher = true
        #expect(form.supply(.metric, locale: app.locale).value?.days == DayRange(low: 3, high: 14))
    }

    @Test func `other canisters need a value, because empty is not zero`() {
        var form = CookingFuelForm(before: "380", after: "340", boils: "4", step: "1", empty: "150")
        #expect(form.use(.metric, locale: app.locale).value != nil)
        guard case .missing = form.supply(.metric, locale: app.locale) else { Issue.record("The spare gas is unknown"); return }
        form.spare = "0"
        #expect(form.supply(.metric, locale: app.locale).value != nil)
        form.step = "10"
        #expect(form.use(.metric, locale: app.locale).value == .tooSmall)
    }

    @Test func `ounces give the same result as grams`() throws {
        let form = CookingFuelForm(before: "13,4", after: "12", boils: "4", step: "0,1", empty: "5", spare: "0")
        let supply = try #require(form.supply(.us, locale: app.locale).value)
        #expect(abs(supply.grams.low - 6.9 * 28.349_523_125) < 1e-6)
        var changed = form
        changed.clearWeights()
        #expect(changed.before.isEmpty && changed.boils == "4")
    }
}
