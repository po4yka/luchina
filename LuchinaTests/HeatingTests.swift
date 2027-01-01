@testable import Luchina
import Testing

@Suite struct HeatingTests {
    private let app = AppLocale(language: .english, region: "GB")

    @Test func `the temperatures are optional but need each other`() {
        var form = HeatingForm(before: "60", after: "30", days: "3", now: "120")
        #expect(form.estimate(.metric, locale: app.locale).value?.days == DayRange(low: 9, high: 12))
        form.measured = "0"
        guard case .missing = form.estimate(.metric, locale: app.locale) else { Issue.record("One temperature is not sufficient"); return }
        form.expected = "-20"
        #expect(form.estimate(.metric, locale: app.locale).value?.days == DayRange(low: 4, high: 12))
        form.expected = "cold"
        guard case .invalid = form.estimate(.metric, locale: app.locale) else { Issue.record("Text is not a temperature"); return }
    }

    @Test func `Fahrenheit doubles the degree days`() {
        var form = HeatingForm(before: "60", after: "30", days: "3", now: "120", measured: "30", expected: "-5")
        #expect(form.estimate(.us, locale: app.locale).value?.days == DayRange(low: 4, high: 12))
        form.clearTemperatures()
        #expect(form.measured.isEmpty && form.before == "60")
    }
}
