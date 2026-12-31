import Foundation
@testable import Luchina
import Testing

private let german = Locale(identifier: "de_DE")

@Test func `the water calculator agrees with the guide`() throws {
    let guide = try GuideDocument.load(#require(GuideLibrary.bundledFiles["safer-water"]), id: "safer-water")
    func value(_ name: String) throws -> Double { try #require(guide.values[name]).amount }

    let low = try value("strength-low"), high = try value("strength-high")
    for percent in [low, high, try value("epa-low"), try value("epa-high")] {
        guard case .dose(let drops, _, _, let wait) = bleachDose(litres: try value("volume"), percent: percent, water: .clear),
              case .dose(let double, _, _, _) = bleachDose(litres: try value("volume"), percent: percent, water: .cloudy) else {
            Issue.record("No dose for \(percent)%")
            continue
        }
        #expect(Double(drops) == (try value("drops")) && double == drops * 2)
        #expect(Double(wait) == (try value("stand")))
    }
    #expect(bleachDose(litres: 1, percent: low - 0.1, water: .clear) == .unsupportedConcentration)
    #expect(bleachDose(litres: 1, percent: high + 0.1, water: .clear) == .unsupportedConcentration)

    let limit = try value("altitude")
    #expect(Double(try #require(boilingTime(altitudeMetres: limit)).minutes) == (try value("boil")))
    #expect(Double(try #require(boilingTime(altitudeMetres: limit + 1)).minutes) == (try value("boil-high")))
}

@Test func `a missing water value gives no dose`() {
    func dose(_ volume: String, _ percent: String, unknown: Bool = false, _ condition: WaterCondition? = .clear) -> BleachDose? {
        WaterView.dose(volume: volume, percent: percent, unknown: unknown, condition: condition, locale: german)
    }
    #expect(dose("", "5") == nil && dose("10", " \n") == nil && dose("10", "5", nil) == nil)
    #expect(dose("10", "", unknown: true) == .unknownConcentration)
    // A hidden percentage from before must not give a dose.
    #expect(dose("10", "5", unknown: true) == .unknownConcentration)
    #expect(dose("10", "2,6", nil) == .unsupportedConcentration)
    #expect(dose("0", "5") == .invalid && dose("-1", "5") == .invalid && dose("x", "5") == .invalid && dose("10", "101") == .invalid)
    #expect(dose("0,5", "5") == .unsupportedVolume && dose("31", "5") == .unsupportedVolume)
    guard case .dose(let drops, _, _, let wait) = dose("1,5", "8,25") else { Issue.record("No dose"); return }
    #expect(drops == 3 && wait == 30)
}

@Test func `an empty altitude is not an unknown altitude`() {
    #expect(WaterView.boilingTime("", unknown: false, locale: german) == nil)
    #expect(WaterView.boilingTime("abc", unknown: false, locale: german) == nil)
    #expect(WaterView.boilingTime("9001", unknown: false, locale: german) == nil)
    #expect(WaterView.boilingTime("0", unknown: false, locale: german)?.minutes == 1)
    #expect(WaterView.boilingTime("", unknown: true, locale: german)?.minutes == 3)
}

@Test(arguments: ["en_US", "de_DE", "ru_RU", "uk_UA", "fr_FR", "pl_PL", "ka_GE"])
func `a separator never makes an altitude lower`(identifier: String) {
    let locale = Locale(identifier: identifier)
    for text in ["2500", "2 500", "2\u{00A0}500", "2\u{202F}500\n"] {
        #expect(WaterView.boilingTime(text, unknown: false, locale: locale)?.minutes == 3, "\(text)")
    }
    for text in ["2.500", "2,500", "2.5", "2,5", "-5"] {
        #expect(WaterView.boilingTime(text, unknown: false, locale: locale) == nil, "\(text)")
    }
}

@Test(arguments: AppLanguage.allCases) func `water results use the region and not the language`(language: AppLanguage) throws {
    let ukraine = try #require(WaterView.nationalAdvice(AppLocale(language: language, region: "UA")))
    let russia = try #require(WaterView.nationalAdvice(AppLocale(language: language, region: "RU")))
    #expect(ukraine.contains("10") && russia.contains("10–15"))
    #expect(WaterView.sources(region: "UA").count == 3 && WaterView.sources(region: "RU").count == 3)
    for region in ["001", "GE", "DE"] {
        #expect(WaterView.nationalAdvice(AppLocale(language: language, region: region)) == nil)
        #expect(WaterView.sources(region: region).count == 2)
    }
}

@Test func `the millilitre range uses the number format and the translation`() {
    #expect(WaterView.range(0.1, 0.132, app: AppLocale(language: .english, region: "US")) == "0.1 to 0.13 mL")
    #expect(WaterView.range(2, 2.64, app: AppLocale(language: .russian, region: "GE")) == "от 2 до 2,6 мл")
    #expect(WaterView.range(2, 2.64, app: AppLocale(language: .georgian, region: "GE")) == "2-დან 2,6 მლ-მდე")
}
