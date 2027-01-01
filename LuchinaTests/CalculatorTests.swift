import Foundation
@testable import Luchina
import Testing

@Suite @MainActor struct CalculatorTests {
    private let english = AppLocale(language: .english, region: "GB")

    @Test func `the region selects the units and not the language`() {
        #expect(CalculatorUnits(locale: AppLocale(language: .russian, region: "US").locale) == .us)
        for region in ["GE", "DE", "001"] {
            #expect(CalculatorUnits(locale: AppLocale(language: .english, region: region).locale) == .metric)
        }
    }

    @Test func `a unit has a symbol in each interface language`() {
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            for unit in [MeasureUnit.kilogram, .pound, .gram, .ounce, .litre, .usGallon, .kilometre, .mile, .celsius, .fahrenheit] {
                #expect(!app.symbol(unit).isEmpty)
            }
        }
        #expect(AppLocale(language: .russian, region: "DE").symbol(.kilogram) == "кг")
        #expect(english.symbol(.celsius) == "°C")
        #expect(english.symbol(.pound) == "lb")
        #expect(english.symbol(.gram) == "g")
    }

    @Test func `a value rounds only to the selected side`() {
        #expect(english.rounded(1.01, .up) == "2")
        #expect(english.rounded(1.99, .down) == "1")
        #expect(english.rounded(0.3, .up, digits: 1) == "0.3")
        #expect(english.rounded(0.3, .down, digits: 1) == "0.3")
    }

    @Test func `less than one day is not zero`() {
        #expect(english.count(DayRange(low: 0, high: 0), isZero: true) == "0")
        #expect(english.count(DayRange(low: 0, high: 0), isZero: false) == "Less than 1")
        #expect(english.count(DayRange(low: 0, high: 2), isZero: false) == "From less than 1 to 2")
        #expect(english.count(DayRange(low: 2, high: 2), isZero: false) == "2")
        #expect(english.count(DayRange(low: 2, high: 5), isZero: false) == "2–5")
    }

    @Test func `the search finds tools by title, description and other words`() {
        func found(_ query: String, _ app: AppLocale) -> [String] { Tool.all.filter { $0.matches(query, app: app) }.map(\.id) }
        #expect(found("", english).count == Tool.all.count)
        #expect(found("nothing like this", english).isEmpty)
        #expect(found("SOLAR pan", english) == ["solar"])
        let russian = AppLocale(language: .russian, region: "GE")
        for (query, id) in [("рюкзак", "pack"), ("бензин", "carFuel"), ("дрова", "heating"), ("баллон", "cookingFuel"),
                            ("мороз", "feltTemperature"), ("унитаз", "hygieneWater"), ("солнечная", "solar")] {
            #expect(found(query, russian).contains(id), "\(query)")
        }
    }

    @Test func `each linked guide exists`() {
        let guides = Set(Guide.catalog(english).map(\.id))
        for tool in Tool.all { #expect(tool.guides.isSubset(of: guides), "\(tool.id)") }
    }
}
