import Foundation
@testable import Luchina
import Testing

@Suite struct WaterCollectionTests {
    private let english = AppLocale(language: .english, region: "GB")

    private func value<Value>(_ result: WaterCollectionForm.Result<Value>) -> Value? {
        if case let .value(value) = result { value } else { nil }
    }

    private func isMissing<Value>(_ result: WaterCollectionForm.Result<Value>) -> Bool {
        if case .missing = result { true } else { false }
    }

    private func isInvalid<Value>(_ result: WaterCollectionForm.Result<Value>) -> Bool {
        if case .invalid = result { true } else { false }
    }

    @Test func `a roof gives a range and whole days`() throws {
        let app = AppLocale(language: .russian, region: "GE")
        var form = WaterCollectionForm(area: "50", rainfall: "7,5", people: "2", rate: "15")
        let rain = try #require(value(form.rain(.metric, locale: app.locale)))
        #expect(rain.maximum == 375)
        let volume = try #require(value(form.volume(.metric, locale: app.locale)))
        #expect(WaterCollectionForm.text(volume, .metric, app: app) == "281–337 л")
        let days = try #require(value(form.days(volume, .metric, locale: app.locale)))
        #expect(WaterCollectionForm.text(days, of: volume, app: app) == "9–11")
        form.people = "20"
        let few = try #require(value(form.days(volume, .metric, locale: app.locale)))
        #expect(WaterCollectionForm.text(few, of: volume, app: app) == "От менее 1 до 1")
    }

    @Test func `a missing value has no result and is not zero`() throws {
        var form = WaterCollectionForm()
        #expect(isMissing(form.volume(.metric, locale: english.locale)))
        form.area = "50"
        #expect(isMissing(form.volume(.metric, locale: english.locale)))
        form.rainfall = "0"
        let dry = try #require(value(form.volume(.metric, locale: english.locale)))
        #expect(WaterCollectionForm.text(dry, .metric, app: english) == "0–0 L")
        #expect(isMissing(form.days(dry, .metric, locale: english.locale)))
        #expect(WaterCollectionForm.text(DayRange(low: 0, high: 0), of: dry, app: english) == "0")
        form.rainfall = "ten"
        #expect(isInvalid(form.volume(.metric, locale: english.locale)))
    }

    @Test func `the maximum is never below the range`() throws {
        let form = WaterCollectionForm(area: "1", rainfall: "1.4")
        let rain = try #require(value(form.rain(.metric, locale: english.locale)))
        #expect(WaterCollectionForm.text(rain.range, .metric, app: english) == "1–1.2 L")
        #expect(WaterCollectionForm.text(rain.maximum, .metric, app: english) == "1.4 L")
        #expect(WaterCollectionForm.text(DayRange(low: 0, high: 0), of: rain.range, app: english) == "Less than 1")
    }

    @Test(arguments: [("0", "3"), ("1.5", "3"), ("-1", "3"), ("2", "0"), ("2", "x"), ("5000000000", "3")])
    func `invalid people and rates have no days`(_ people: String, _ rate: String) {
        let form = WaterCollectionForm(people: people, rate: rate)
        #expect(isInvalid(form.days(CollectedVolume(low: 10, high: 20), .metric, locale: english.locale)))
    }

    @Test func `each shape uses its own sizes`() throws {
        var form = WaterCollectionForm(source: .container, width: "60", depth: "30")
        #expect(isMissing(form.volume(.metric, locale: english.locale)))
        form.shape = .cylinder
        let cylinder = try #require(value(form.volume(.metric, locale: english.locale)))
        #expect(cylinder.low < 84.8 && cylinder.high > 84.8)
        form.length = "150"
        form.shape = .rectangular
        let box = try #require(value(form.volume(.metric, locale: english.locale)))
        #expect(box.low < 270 && box.high > 270)
        form.shape = .bath
        let bath = try #require(value(form.volume(.metric, locale: english.locale)))
        #expect(bath.low < box.low && bath.high == box.high)
    }

    @Test func `the region selects the units and a change clears the sizes`() throws {
        #expect(WaterCollectionForm.units(for: AppLocale(language: .russian, region: "US").locale) == .us)
        for region in ["GB", "GE", "001"] {
            #expect(WaterCollectionForm.units(for: AppLocale(language: .english, region: region).locale) == .metric)
        }
        let app = AppLocale(language: .english, region: "US")
        var form = WaterCollectionForm(area: "1000", rainfall: "1", people: "4", rate: "1")
        let volume = try #require(value(form.volume(.us, locale: app.locale)))
        #expect(WaterCollectionForm.text(volume, .us, app: app) == "467–561 gal (1769–2123 L)")
        let days = try #require(value(form.days(volume, .us, locale: app.locale)))
        #expect(days == DayRange(low: 116, high: 140))
        form.changeUnits()
        #expect(isMissing(form.volume(.metric, locale: app.locale)))
        #expect(form.people == "4" && form.rate.isEmpty)
    }

    @Test @MainActor func `the linked guide steps name other uses of water`() throws {
        let words = ["water-uses": "rain barrel", "water-supply": "flushing", "toilet-without-water": "rainwater"]
        #expect(Set(words.keys) == Set(WaterCollectionView.guideSteps.keys))
        for (id, step) in WaterCollectionView.guideSteps {
            let guide = try #require(Guide.catalog(english).first { $0.id == id })
            #expect(guide.steps[step].text.contains(try #require(words[id])))
        }
    }
}
