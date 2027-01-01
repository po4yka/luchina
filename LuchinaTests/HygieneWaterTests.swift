@testable import Luchina
import Testing

@Suite struct HygieneWaterTests {
    private let app = AppLocale(language: .english, region: "GB")

    @Test func `each stock has its own days`() throws {
        var form = HygieneWaterForm(people: "2", flush: "6", flushes: "3", washingStock: "24")
        let budget = try #require(form.budget(.metric, locale: app.locale).value)
        #expect(budget.washingDays == DayRange(low: 2, high: 6))
        // An empty stock is unknown, and zero is an empty tank.
        #expect(budget.toiletDays == nil)
        form.toiletStock = "0"
        #expect(form.budget(.metric, locale: app.locale).value?.toiletDays == DayRange(low: 0, high: 0))
    }

    @Test func `a hidden field does not change the result`() {
        var form = HygieneWaterForm(people: "2", toilet: .none, toiletStock: "x")
        #expect(form.budget(.metric, locale: app.locale).value?.toilet.high == 0)
        form.toilet = .pourFlush
        guard case .invalid = form.budget(.metric, locale: app.locale) else { Issue.record("Text is not a volume"); return }
        form.toilet = .bucket
        form.toiletStock = ""
        guard case .missing = form.budget(.metric, locale: app.locale) else { Issue.record("The flush is unknown"); return }
    }

    @Test(arguments: ["0", "1.5", "-1", "5000000000"]) func `invalid people`(_ people: String) {
        guard case .invalid = HygieneWaterForm(people: people, toilet: .pourFlush).budget(.metric, locale: app.locale) else {
            Issue.record("\(people)"); return
        }
    }

    @Test func `gallons`() throws {
        var form = HygieneWaterForm(people: "1", flush: "2", flushes: "1", toiletStock: "10")
        #expect(form.budget(.us, locale: app.locale).value?.toiletDays == DayRange(low: 5, high: 5))
        form.clearVolumes()
        #expect(form.flush.isEmpty && form.people == "1")
    }
}
