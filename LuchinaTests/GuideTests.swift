import AVFoundation
import Foundation
@testable import Luchina
import SwiftUI
import Synchronization
import Testing

private let noWithdrawals = Data(#"{"format":1,"withdrawn":[]}"#.utf8)

private func object(_ id: String) throws -> [String: Any] {
    let data = try #require(GuideLibrary.bundledFiles[id])
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func recordedContent(_ data: Data) throws -> String {
    struct Record: Decodable { let content: String }
    return try JSONDecoder().decode(Record.self, from: data).content
}

@Suite struct FoodGuideTests {
    private func card(_ id: String) throws -> GuideDocument {
        let data = try #require(GuideLibrary.bundledFiles[id])
        return try GuideDocument.load(data, id: id)
    }

    @Test func bundledFoodCardsAreComplete() throws {
        let files = GuideLibrary.bundledFiles
        for id in FoodGuideSection.allIDs {
            let file = try #require(files[id])
            let guide = try GuideDocument.load(file, id: id)
            #expect(guide.medical)
            #expect(UIImage(systemName: guide.symbol) != nil, "\(id)")
            #expect(Set(guide.sources.values.map(\.url)).count == guide.sources.count, "\(id)")
            for step in guide.steps {
                let linked = (step.links?.names ?? []).map { String($0.prefix { $0 != "#" }) } + (step.links?.destinations ?? []).map(\.guide)
                #expect(linked.allSatisfy { files[$0] != nil && $0 != id })
            }
        }
    }

    @Test(arguments: [AppLanguage.english, .russian])
    func decisionsAndSpokenLimits(_ language: AppLanguage) throws {
        let ru = language == .russian
        let outage = Guide(try card("food-after-power-cut"), language)
        let fridge = Guide(try card("fridge-without-power"), language)
        let freezer = Guide(try card("thawed-food"), language)
        let food = Guide(try card("food-after-flood"), language)
        let kitchen = Guide(try card("kitchen-cleaning"), language)
        for guide in [outage, fridge, freezer] {
            #expect(guide.steps.contains { $0.text.contains("4 °C") })
            #expect(!guide.steps.contains { $0.text.contains(ru ? "4 °C и выше" : "4 °C or warmer") })
            for step in guide.steps where step.text.contains("°C") {
                #expect(step.speech?.contains(ru ? "Цельсия" : "Celsius") == true)
            }
        }
        #expect(outage.categories(at: 4).isEmpty)
        #expect(outage.categories(at: 5) == 5 ..< 8)
        #expect(outage.categories(at: 7) == 5 ..< 8)
        #expect(freezer.categories(at: 2).isEmpty)
        #expect(freezer.categories(at: 4) == 3 ..< 6)
        #expect(fridge.steps[0].links == ["cold-medicines", "insulin-outage"])
        #expect(outage.steps[0].text.contains(ru ? "Не ждите других признаков" : "Do not wait for other signs"))
        #expect(fridge.steps[3].links.contains("food-hygiene"))
        #expect(fridge.steps[5].text.contains(ru ? "оттаявшую" : "thawed"))
        #expect(outage.steps[6].text.contains(ru ? "фруктовый сок" : "fruit juice"))
        #expect(freezer.steps[1].text.contains(ru ? "мороженое" : "ice cream"))
        #expect(freezer.steps[4].text.contains(ru ? "6 часов" : "6 hours"))
        let boil = try #require(food.steps.firstIndex { $0.timer == 120 })
        #expect(food.steps[boil + 1].text.contains(ru ? "1 часа" : "1 hour"))
        #expect(food.steps[3].text.contains(ru ? "топливо" : "fuel"))
        let cleaning = try #require(food.steps.firstIndex { $0.links.contains("kitchen-cleaning") })
        #expect(cleaning < boil)
        #expect(kitchen.steps[3].text.contains(ru ? "не смешивайте" : "Never mix"))
        #expect(kitchen.steps[5].text.contains(ru ? "3,8" : "3.8"))
        #expect(try card("unsafe-cans").steps.allSatisfy { $0.timer == nil })
        #expect(try card("unsafe-cans").steps.first?.links?.names == ["botulism"])
        let cooking = try card("cook-without-power")
        #expect(cooking.steps.first?.links?.names == ["carbon-monoxide", "gas-smell", "trapped-by-fire"])
        #expect(cooking.steps[0].choices?.map(\.step) == [10, 9, 11, 2])
        #expect(cooking.steps[5].choices?.map(\.step) == [11, 7])
        #expect(cooking.steps[6].links?.names.contains("unsafe-cans") == true)
        #expect(cooking.steps[7].links?.names.contains("cooking-temperatures") == true)
        let supply = Guide(try card("food-supply"), language)
        #expect(supply.steps[8].speech?.contains(ru ? "даже при дополнительном охлаждении" : "even with extra cooling") == true)
        let illness = Guide(try card("food-poisoning"), language)
        #expect(illness.steps.contains { $0.speech?.contains(ru ? "младенцу" : "baby") == true })
        #expect(try card("leftovers").values["cool"]?.source == "rice")
        #expect(try card("food-supply").steps.contains { $0.text[language.rawValue]?.contains(ru ? "Продолжайте кормить грудью" : "Continue breastfeeding") == true })
    }
}

/// `scripts/verify-guides.py` calculates the recorded code from the source files. The app must calculate the same code.
@Test func `the app and the verifier use the same content code`() throws {
    let reviews = GuideLibrary.read("Guides/Reviews")
    #expect(Set(reviews.keys) == Set(GuideLibrary.bundledFiles.keys).subtracting(GuideLibrary.appGuides))
    for (id, data) in reviews {
        #expect(try recordedContent(data) == GuideReview.content(#require(GuideLibrary.bundledFiles[id])), "\(id)")
    }
    let text = String(decoding: GuideReview.interface, as: UTF8.self)
    for language in AppLanguage.allCases where GuideReview.languages.contains(language.rawValue) {
        #expect(text.contains(AppLocale(language: language, region: "001").text("Not reviewed by a medical professional.", table: "Guides")))
    }
}

@Test func `every bundled guide is valid and has a supported symbol`() throws {
    #expect(GuideLibrary.bundledFiles.count >= 9)
    for (id, data) in GuideLibrary.bundledFiles {
        let guide = try GuideDocument.load(data, id: id, bundled: true)
        #expect(UIImage(systemName: guide.symbol) != nil, "\(id)")
        for step in guide.steps {
            if let image = step.illustration { #expect(UIImage(named: image.name) != nil, "\(id)") }
        }
    }
    #expect(GuideLibrary(files: [:], withdrawals: GuideLibrary.bundledWithdrawals).guides.isEmpty)
}

@Test(arguments: AppLanguage.allCases)
func `every guide is in the list and in the search unless its version is withdrawn`(language: AppLanguage) throws {
    let app = AppLocale(language: language, region: "GE")
    let shown = Set(Guide.catalog(app).map(\.id))
    // Reuse one index per region. A new index for each text took more than two minutes.
    let search = GuideSearch(app)
    let worldwide = GuideSearch(AppLocale(language: language, region: AppLocale.worldwide))
    let withdrawn = try GuideWithdrawals.read(GuideLibrary.bundledWithdrawals)
    for (id, data) in GuideLibrary.bundledFiles where !GuideLibrary.appGuides.contains(id) {
        let guide = try GuideDocument.load(data, id: id, bundled: true)
        #expect(guide.medical)
        let isCurrent = !withdrawn.contains(id, guide.version)
        #expect(shown.contains(id) == isCurrent, "\(id)")
        // The English source and the text on screen must both find the same guide.
        for queryLanguage in language == .english ? [language] : [language, .english] {
            let item = Guide(guide, queryLanguage, region: app.region)
            #expect(item.language == queryLanguage, "\(id)")
            let name = "\(id) \(queryLanguage.rawValue)"
            #expect(search.find(item.title).contains { $0.id == id } == isCurrent, "\(name) title")
            #expect(search.find(item.keywords).contains { $0.id == id } == isCurrent, "\(name) keywords")
            for (index, step) in item.steps.enumerated() {
                #expect(search.find(step.text).contains { $0.id == id } == isCurrent, "\(name) step \(index + 1)")
                if step.isRegional {
                    let original = Guide(guide, queryLanguage).steps[index]
                    #expect(worldwide.find(original.text).contains { $0.id == id } == isCurrent, "\(name) worldwide step \(index + 1)")
                }
            }
        }
    }
    #expect(GuideLibrary.appGuides.isSubset(of: shown))
}

@Test func `the content code of a guide covers its illustration`() throws {
    func file(_ code: String) throws -> Data {
        var guide = try object("burns")
        var steps = try #require(guide["steps"] as? [[String: Any]])
        steps[0]["illustration"] = ["name": "cooling", "label": ["en": "Water", "ru": "Вода"], "sha256": code]
        guide["steps"] = steps
        return try JSONSerialization.data(withJSONObject: guide, options: .sortedKeys)
    }
    let first = try file("a")
    #expect(try GuideDocument.load(first, id: "burns").steps[0].illustration?.name == "cooling")
    #expect(try GuideReview.content(first) != GuideReview.content(file("b")))
}

@Test func `a guide is discreet only if its file says so`() throws {
    func guide(_ value: Any?) throws -> Guide {
        var file = try object("burns")
        file["discreet"] = value
        return try Guide(GuideDocument.load(JSONSerialization.data(withJSONObject: file), id: "burns"), .english)
    }
    #expect(try guide(true).discreet)
    #expect(try !guide(false).discreet)
    #expect(try !guide(nil).discreet)
    #expect(throws: (any Error).self) { try guide("true") }
}

/// A change of the text for discreet guides must not cancel the checks of the other guides.
@Test func `only a discreet guide includes the discreet text in its code`() throws {
    let changed = GuideReview.discreetInterface + Data("x".utf8)
    for (id, data) in GuideLibrary.bundledFiles {
        let isDiscreet = try GuideDocument.load(data, id: id, bundled: true).discreet == true
        #expect((GuideReview.content(data) != GuideReview.content(data, discreet: changed)) == isDiscreet, "\(id)")
    }
    // The first 16 hexadecimal digits of SHA-256, as in `verify-guides.py`.
    for (file, expected) in [(#"{"discreet":true}"#, "80fdb7414cf2006a"), (#"{"discreet":false}"#, "2d18167492827145")] {
        #expect(GuideReview.content(Data(file.utf8), interface: Data("a".utf8), discreet: Data("b".utf8)) == expected)
    }
}

@Test @MainActor func `the session keeps the place in a guide but not in a discreet guide`() {
    let session = Session()
    var guide = Guide(id: "test", title: "Test", icon: "book", keywords: "", steps: [.init(text: "One"), .init(text: "Two")])
    session.guide = OpenGuide(guide: guide, step: 1)
    session.lock()
    #expect(session.guide?.step == 1)
    guide.discreet = true
    session.guide = OpenGuide(guide: guide, step: 1)
    #expect(session.guide == nil)
}

@Test func `a withdrawn version is hidden and a later version is not`() throws {
    let files = GuideLibrary.bundledFiles
    func ids(_ versions: String) -> Set<String> {
        let list = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":\#(versions)}]}"#.utf8)
        return Set(GuideLibrary(files: files, withdrawals: list).guides.map(\.id))
    }
    #expect(!ids("[2]").contains("meeting-point"))
    #expect(ids("[2]").contains("share-status"))
    #expect(ids("[3]").contains("meeting-point"))
    // An unreadable list must not show a guide that it can withdraw. The emergency call stays available.
    let library = GuideLibrary(files: files, withdrawals: Data("{".utf8))
    #expect(library.guides.isEmpty)
    #expect(Guide.catalog(AppLocale(language: .russian, region: "GE"), library: library).map(\.id) == ["emergency-call"])
}

@Test func `invalid guide data is rejected and other guides stay`() throws {
    let source = try #require(GuideLibrary.bundledFiles["burns"])
    let text = try #require(String(data: source, encoding: .utf8))
    let changes = [
        ("\"format\": 1", "\"format\": 3"), ("\"id\": \"burns\"", "\"id\": \"other\""), ("https://", "http://"),
        ("{cooling} minutes", "30 minutes"), ("{cooling} minutes", "{missing} minutes"), ("\"timer\": \"cooling\"", "\"timer\": \"child\""),
        ("\"source\": \"nhs\"", "\"source\": \"none\""), ("\"soon\"", "\"later\""), ("\"scope\"", "\"range\""),
    ]
    for (old, new) in changes {
        #expect(text.contains(old))
        var files = GuideLibrary.bundledFiles
        files["burns"] = Data(text.replacingOccurrences(of: old, with: new).utf8)
        files["broken"] = Data("{".utf8)
        let ids = Set(GuideLibrary(files: files, withdrawals: noWithdrawals).guides.map(\.id))
        #expect(ids == Set(GuideLibrary.bundledFiles.keys).subtracting(["burns"]), "\(old) -> \(new)")
    }
}

@Test(arguments: [AppLanguage.english, .russian])
func `urgent guides have a fixed order in the list`(language: AppLanguage) {
    let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: noWithdrawals)
    let app = AppLocale(language: language, region: "GE")
    let list = Guide.catalog(app, library: library).filter { $0.id != "emergency-call" }
    let urgent = list.prefix { $0.urgency == .immediate }.map(\.id)
    // A new urgent guide needs a place in the order.
    #expect(urgent == GuideLibrary.urgentOrder)
    #expect(Set(list.map(\.id)) == Set(library.guides.map(\.id)))
    #expect(!list.dropFirst(urgent.count).contains { $0.urgency == .immediate })
    let found = Guide.matching(language == .russian ? "дыхание" : "breathing", in: app, library: library).filter { $0.urgency == .immediate && $0.id != "emergency-call" }.map(\.id)
    // The best match is first, so the order of the list is not important here.
    #expect(found.count > 2)
}

/// These numbers come from the sources. Keep them separate from the guide files.
@Test(arguments: [
    ("maternal-emergency", ["period": 1, "fever": 38, "drink": 8, "food": 24]),
    ("ketoacidosis", ["blood": 3, "urine": 2, "risk": 1.6, "min": 0.6, "max": 1.5, "again": 2]),
    ("sepsis", ["age": 5, "young": 3, "older": 6, "fever": 38, "high": 39, "low": 36, "dry": 12, "hours": 18]),
    ("meningitis", ["age": 5, "young": 3, "older": 6, "fever": 38, "high": 39, "low": 36]),
    ("unresponsive", ["check": 10, "alone": 1, "first-breaths": 5, "compressions": 30, "trained-compressions": 15, "breaths": 2]),
    ("difficulty-breathing", ["compressions": 30, "trained-compressions": 15, "breaths": 2, "infant": 1, "check": 10, "second": 5, "first-breaths": 5, "blows": 5, "thrusts": 5]),
    ("chemical-burn", ["rinse": 1, "eye": 20]),
    ("fainting", ["child": 5, "check": 10]),
    ("opioid-overdose", ["check": 10]),
    ("cpr-adult", ["alone": 1, "depth-min": 5, "depth-max": 6, "rate-min": 100, "rate-max": 120, "rhythm": 110, "compressions": 30, "breaths": 2, "attempts": 2,
                    "check": 10, "breath": 1, "swap-min": 1, "swap-max": 2, "first-breaths": 5]),
    ("cpr-child", ["infant": 1, "alone": 1, "check": 10, "first-breaths": 5, "breath": 1, "depth-min": 5, "depth-max": 6, "rate-min": 100,
                    "rate-max": 120, "rhythm": 110, "compressions": 30, "breaths": 2, "trained-compressions": 15, "weight": 25, "age": 8, "infant-depth": 4, "child-depth": 5]),
    ("severe-bleeding", ["breathing": 10, "above-min": 5, "above-max": 7, "check": 10]),
    ("tourniquet", ["above-min": 5, "above-max": 7]),
    ("amputation", ["above-min": 5, "above-max": 7]),
    ("crush-injury", ["above-min": 5, "above-max": 7]),
    ("embedded-object", ["above-min": 5, "above-max": 7]),
    ("dislocation", ["return": 2]),
    ("face-injury", ["swelling": 3, "pinch": 15]),
    ("minor-wound", ["length": 5]),
    ("splinter", ["length": 5]),
    ("snake-bite", ["width-min": 10, "width-max": 15, "repeat": 5]),
    ("spider-scorpion", ["repeat": 5]),
    ("sunburn", ["cooling": 15, "core": 39]),
    ("wound-infection", ["tetanus": 10, "length": 5, "wash": 15]),
    ("sprain", ["cold": 20, "days-min": 2, "days-max": 3, "gap-min": 2, "gap-max": 3]),
    ("marine-sting", ["soak": 30, "warm": 45, "blue": 20]),
    ("insect-sting", ["infant": 1, "second": 5, "cold": 20]),
    ("choking", ["infant": 1, "blows": 5, "thrusts": 5]),
    ("choking-infant", ["infant": 1, "blows": 5, "thrusts": 5, "first-breaths": 5, "breaths": 2, "compressions": 30, "trained-compressions": 15, "breath": 1, "rate-min": 100, "rate-max": 120, "alone": 1, "infant-depth": 4, "depth-max": 6]),
    ("burns", ["line": 10, "cooling": 20, "window": 3, "child": 10, "rinse": 1, "adult": 49, "fever": 38, "healing": 2]),
    ("safer-water", ["boil": 1, "boil-high": 3, "altitude": 1981, "altitude-feet": 6500, "storage": 1, "strength-low": 5, "strength-high": 9, "volume": 1,
                     "drops": 2, "stand": 30, "stand-again": 15, "epa-low": 6, "epa-high": 8.25]),
    ("recovery-position", ["infant": 1, "turn": 30, "breaths": 5, "check": 10, "alone": 1]),
    ("stroke", ["window": 24]),
    ("allergic-reaction", ["second": 5]),
    ("asthma-attack", ["again": 10, "doctor": 2]),
    ("seizure", ["limit": 5, "breaths": 5, "child": 5, "check": 10]),
    ("low-blood-sugar", ["low": 4, "lowmg": 70, "again": 15, "glucagon": 10, "recheck": 10, "drive": 45]),
    ("poisoning", ["rinse": 1, "eye": 20]),
    ("head-injury", ["height": 1, "stairs": 5, "infant": 1, "watch": 24, "sport": 3, "review": 2]),
    ("electric-shock", ["line": 10, "cooling": 20]),
    ("broken-bone", ["cold": 20, "gap-min": 2, "gap-max": 3, "check": 15]),
    ("eye-injury", ["rinse": 20, "chemical": 1, "better": 24, "flush": 15, "glue": 15]),
    ("animal-bite", ["wash": 15, "above-min": 5, "above-max": 7, "tetanus": 10, "dirty": 5, "check": 10]),
    ("dehydration", ["child": 5, "water": 1, "sugar": 6, "salt": 0.5, "diarrhoea": 7, "vomiting": 2, "home": 2, "stop": 12, "aspirin": 16]),
    ("child-dehydration", ["child": 5, "infant": 12, "boil": 6, "stop": 12, "aspirin": 16, "diarrhoea": 7, "vomiting": 24, "dry": 12, "stay": 2, "awake": 8]),
    ("child-fever", ["check": 10, "fever": 38, "young": 3, "youngtemp": 38, "low": 3, "high": 6, "hightemp": 39, "long": 5, "aspirin": 16, "paracetamol": 2, "ibuprofen": 3, "weight": 5, "seizure": 5, "day": 24, "sleepy": 1, "child": 5, "dry": 12, "us": 6, "days": 3, "baby": 3, "kg": 4, "weeks": 37]),
    ("hot-car", ["check": 10]),
    ("infant-feeding", ["hands": 20, "sanitize": 5, "wait": 5, "premature": 2, "use": 2, "begin": 1, "alcohol": 60, "weeks": 37, "hot": 70, "boil": 1, "boil-high": 3,
                         "altitude": 1981, "altitude-feet": 6500, "chilled": 24, "off": 4, "cold": 4, "cold-f": 40, "warm": 2]),
    ("pet-injury", ["press": 3]),
    ("pet-livestock", ["feed": 72]),
    ("infant-sleep", ["room": 6]),
    ("child-coping", ["low": 2, "high": 4]),
    ("dementia-missing", ["search": 15]),
    ("older-weather", ["age": 65]),
    ("pet-breathing", ["assess": 15, "compressions": 30, "breaths": 2, "slow": 100, "fast": 120, "check": 2, "rescue": 10, "initial": 5, "duration": 1, "thrusts": 5, "blows": 5]),
    ("older-fall", ["move": 30, "window": 24]),
    ("febrile-seizure", ["check": 10, "seizure": 5, "day": 24, "sleepy": 1, "child": 5]),
    ("child-danger", ["child": 5, "cold": 36, "dry": 12, "young": 3, "youngtemp": 38, "low": 3, "high": 6, "hightemp": 39, "times": 2, "minutes": 10, "awake": 8, "vomiting": 24, "long": 5]),
    ("newborn-ill", ["cold": 36, "dry": 12, "fever": 38, "times": 2, "minutes": 10]),
    ("cup-feeding", ["alcohol": 60]),
    ("expressed-milk", ["travel": 24, "chilled": 24, "off": 4, "cold-f": 40, "cold": 4, "alcohol": 60]),
    ("fall-alone", ["move": 30]),
    ("home-fire", ["escape": 2]),
    ("wildfire-smoke", ["mask": 95, "child": 2, "merv": 13, "fan": 2012]),
    ("smoke-inhalation", ["weight": 25, "breath": 1, "rate-min": 100, "rate-max": 120, "depth-min": 5, "depth-max": 6,
                          "check": 10, "breaths": 5, "standard": 30, "trained": 15, "pair": 2, "early": 24, "late": 36]),
    ("battery-warning", ["cooling": 20]),
    ("battery-fire", ["cooling": 20]),
    ("wildfire-trapped", ["metres": 30, "distance": 100, "exits": 2]),
    ("home-fire-plan", ["battery": 9, "replace": 10]),
    ("power-line-down", ["line": 10, "line-feet": 33]),
    ("storage-fire", ["cooling": 20]),
    ("generator-safety", ["away": 6, "away-feet": 20]),
    ("generator-fuel", ["away-feet": 20]),
    ("food-supply", ["days": 3, "water": 3, "fridge": 4, "cold": 4]),
    ("food-plan", ["fridge": 4, "weeks": 2, "cold": 4]),
    ("dry-food", ["air": 30]),
    ("food-dates", ["cold": 4, "keep": 48, "thaw": 24, "rice": 24, "cool": 1]),
    ("fridge-without-power", ["fridge": 4, "cold": 4, "full": 48, "half": 24]),
    ("food-after-power-cut", ["fridge": 4, "cold": 4, "warm": 2, "heat": 1, "hot": 32]),
    ("thawed-food", ["cold": 4, "veg": 6]),
    ("cooking-temperatures", ["cut": 63, "rest": 3, "ground": 71, "temp": 74]),
    ("food-hygiene", ["hands": 20]),
    ("leftovers", ["cold": 4, "rice": 24, "keep": 48, "temp": 74, "warm": 2, "heat": 1, "hot": 32, "cool": 1]),
    ("travel-food", ["cold": 4, "warm": 2, "heat": 1, "hot": 32, "milk": 24, "thaw": 24, "warmed": 2]),
    ("food-allergies", ["again": 5, "older": 65, "young": 5]),
    ("kitchen-cleaning", ["low": 5, "high": 9, "bleach": 15, "water": 3.8]),
    ("food-after-flood", ["boil": 2, "dry": 1]),
    ("cook-without-power", ["fridge": 4, "away-feet": 20, "cold": 4, "away": 6, "warm": 2, "heat": 1, "hot": 32, "cold-f": 40, "hot-f": 90]),
    ("botulism", ["weeks": 4]),
    ("unsafe-cans", ["oil": 4, "honey": 1, "wash": 2]),
    ("food-poisoning", ["days": 3, "older": 65, "young": 5, "fever": 38.9, "infant": 3, "baby-fever": 38]),
    ("heater-water", ["boil": 1, "boil-high": 3, "altitude": 1981, "altitude-feet": 6500, "risk-age": 50]),
    ("water-temperature", ["cool-c-low": 10, "cool-c-high": 21, "cool-low": 50, "cool-high": 70]),
    ("water-supply", ["litres": 3, "days": 3, "months": 6, "weeks": 2]),
    ("water-containers", ["low": 5, "high": 9, "bleach": 1, "water": 1, "wait": 30]),
    ("hygiene-without-water", ["wash": 20, "alcohol": 60]),
    ("sewage-spill", ["wash": 20, "wall": 24, "dry": 24, "air": 30, "dry-low": 24, "dry-high": 48]),
    ("toilet-without-water", ["wash": 20, "alcohol": 60]),
    ("field-toilet", ["wash": 20, "distance": 200]),
    ("waste-storage", ["wash": 20]),
    ("emergency-laundry", ["wash": 20]),
    ("diaper-change", ["alcohol": 60, "wash": 20]),
    ("dishwashing", ["rinse": 66, "boil": 1, "boil-high": 3, "altitude": 1981, "altitude-feet": 6500]),
    ("flood-mould", ["mask": 95, "air": 30, "side": 3, "dry-low": 24, "dry-high": 48]),
    ("flooded-well", ["sample-low": 7, "sample-high": 10, "follow-low": 2, "follow-high": 4, "repeat-low": 3, "repeat-high": 4]),
    ("handwashing-station", ["wash": 20]),
    ("household-diarrhoea", ["wash": 20, "wait": 48]),
    ("menstrual-hygiene", ["change-low": 4, "change-high": 8, "alcohol": 60]),
    ("shelter-hygiene", ["wash": 20, "alcohol": 60]),
    ("earthquake-prepare", ["days": 3]),
    ("after-flood", ["air": 30, "low": 24, "high": 48, "distance": 20, "mask": 95]),
    ("after-earthquake", ["away": 6, "away-feet": 20, "cooking-feet": 20, "first": 2, "last": 3]),
    ("tsunami", ["offshore": 180]),
    ("volcanic-ash", ["mask": 95]),
    ("heat-exhaustion", ["rest": 30, "prolonged": 1, "cool": 15]),
    ("hot-weather", ["fan": 35, "hot-limit": 40, "us-limit": 90, "low": 2, "high": 3, "rest": 30, "prolonged": 1, "cool": 15]),
    ("car-in-snow", ["run": 10]),
    ("hypothermia", ["first-breaths": 5, "breath": 1, "weight": 25, "check": 10, "rate-min": 100, "rate-max": 120, "depth-min": 5, "depth-max": 6,
                         "infant-depth": 4, "child-depth": 5, "compressions": 30, "trained-compressions": 15, "breaths": 2]),
    ("extreme-cold", ["infant": 1, "away": 6, "away-feet": 20]),
    ("ice-storm", ["away": 6, "away-feet": 20]), ("after-storm", ["away": 6, "away-feet": 20]), ("heatstroke", ["cool": 15, "rest": 30]), ("frostbite", ["short": 15, "long": 30]),
    ("go-bag", ["days": 3]),
    ("evacuation-plan", ["reserve": 0.5]),
    ("chemical-release", ["eye": 20, "mist": 10, "mist-end": 15, "rinse": 1, "wash": 2, "wash-end": 3]),
    ("chemical-indoors", ["eye": 20, "mist": 10, "mist-end": 15, "rinse": 1, "wash": 2, "wash-end": 3]),
    ("chemical-exposure", ["eye": 20, "mist": 10, "mist-end": 15, "cleanup": 10, "rinse": 1, "wash": 2, "wash-end": 3]),
    ("evacuation-with-infant", ["fresh": 24, "alcohol": 60, "age": 2, "thawed": 24]),
    ("carbon-monoxide-prevention", ["cooking-feet": 20, "away": 6, "away-feet": 20]),
    ("light-and-heat-without-power", ["cooking-feet": 20, "candle-gap": 1, "clear": 3, "clear-metre": 1, "away": 6, "away-feet": 20]),
    ("medical-devices-without-power", ["away": 6, "away-feet": 20]),
    ("insulin-outage", ["hot": 37, "hot-f": 98.6, "set": 48, "weeks": 2]),
    ("power-cut", ["cooking-feet": 20, "away-feet": 20, "away": 6, "line": 10, "fridge": 4]),
    ("sudden-confusion", ["window": 24]),
    ("altitude-sickness", ["high": 2500, "start": 6, "start-end": 10, "wait": 1, "down": 300, "down-end": 1000, "rest": 3, "rest-end": 4, "sleep": 500, "sleep-from": 3000]),
    ("avalanche", ["slope": 30, "distance": 10, "strip": 40, "edge": 20, "depth": 1, "shallow": 1, "deep": 2]),
    ("forest-night", ["wait": 30]),
    ("camp-hygiene", ["cook": 74, "cook-f": 165, "cold": 4, "cold-f": 40]),
    ("camp-site", ["food": 100, "hang": 4, "bear-separation": 200]),
    ("campfire", ["flames": 3, "trees": 5, "size": 0.5]),
    ("camping-carbon-monoxide", ["tents": 6, "generator": 6, "away-feet": 20]),
    ("distress-signals", ["signals": 6, "minute": 1, "letters": 3, "uk-sms": 999, "flashes": 3]),
    ("lightning", ["wait": 30, "first-breaths": 5, "shore": 100]),
    ("lightning-strike", ["first-breaths": 5, "weight": 25, "check": 10, "depth-min": 5, "depth-max": 6, "rate-min": 100, "rate-max": 120,
                          "child-depth": 5, "infant-depth": 4, "compressions": 30, "breaths": 2, "trained-compressions": 15]),
    ("strong-wind", ["line": 10, "away-feet": 20]), ("weather-prepare", ["days": 3]),
    ("mercury-spill", ["air": 24]),
    ("nosebleed", ["hold": 10, "hold-end": 15, "child": 2, "care": 24]),
    ("radiation-emergency", ["stay": 24]),
    ("road-crash", ["alone": 1, "cooling": 20]),
    ("chemical-decontamination", ["rinse": 20, "hour": 1, "wash": 3]),
    ("vehicle-fire", ["distance": 100, "metres": 30, "line": 10]),
    ("fell-through-ice", ["breaths": 5, "check": 10, "alone": 1]),
    ("person-in-water", ["breaths": 5, "check": 10, "alone": 1]),
    ("water-seizure", ["breaths": 5, "check": 10]),
    ("diving-injury", ["breaths": 5, "check": 10]),
    ("submerged-person", ["breaths": 5]),
    ("river-rescue", ["breaths": 5, "check": 10]),
    ("drowning-symptoms", ["breaths": 5]),
    ("children-near-water", ["fence": 4]),
    ("marine-injury", ["check": 10, "alone": 1, "breath": 1, "breaths": 5, "heat": 45, "soak": 20]),
    ("after-drowning", ["breaths": 5, "breath": 1, "alone": 1, "check": 10, "rate-min": 100, "rate-max": 120,
                        "compressions": 30, "trained-compressions": 15, "cycle-breaths": 2]),
    ("river-crossing", ["angle": 45, "pole": 2, "adults": 3, "children": 2, "group": 5]),
    ("exposed-heat", ["prolonged": 1]),
    ("out-of-water", ["prolonged": 1]),
    ("bear-encounter", ["wash": 15]),
    ("wild-animals", ["wash": 15]),
    ("tick-bite", ["limit": 96, "late": 3, "early": 1, "early-end": 4, "wait": 5, "repeat": 5]),
    ("unexploded-device", ["phone": 100]),
    ("wildfire-near-home", ["mask": 95, "zone": 10, "exits": 2, "metres": 30, "distance": 100]),
    ("wildfire-preparation", ["inner": 1.5, "zone": 10, "kit": 3, "grass": 10]),
    ("after-fire", ["mask": 95]),
    ("clothes-on-fire", ["cooling": 20, "breaths": 5, "check": 10, "standard": 30, "trained": 15, "pair": 2]),
    ("cooking-fire", ["cooling": 20]),
    ("electrical-fire", ["cooling": 20]),
    ("wood-stove", ["clear": 1]),
    ("stove-season-preparation", ["clear": 1]),
    ("after-strangulation", ["drive": 24]),
    ("after-sexual-assault", ["early": 24, "hiv": 72, "contraception": 120, "course": 28, "trace": 12, "drive": 24, "vomit": 2]),
    ("spiked-drink", ["watch": 24, "trace": 12, "hiv": 72]),
    ("intimate-image-threats", ["minor": 18]), ("silent-help", ["call": 999, "prompt": 55]),
    ("violence-at-home-now", ["call": 999, "prompt": 55]),
] as [(String, [String: Double])])
func `guide quantities match the sources`(id: String, expected: [String: Double]) throws {
    let guide = try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id)
    #expect(guide.values.mapValues(\.amount) == expected)
}

@Test func `rendered text has values in the format of the guide language`() throws {
    let water = try GuideDocument.load(#require(GuideLibrary.bundledFiles["safer-water"]), id: "safer-water")
    let russian = Guide(water, .russian).steps.map(\.text).joined()
    let english = Guide(water, .english).steps.map(\.text).joined()
    #expect(russian.contains("8,25%") && russian.contains("1981 метра (6500 футов)"))
    #expect(english.contains("8.25%") && english.contains("1981 metres (6500 feet)"))
    #expect(!(russian + english).contains("{"))
}

@Test func `water and hygiene timers use the displayed duration in every language`() throws {
    let expected: [String: [TimeInterval]] = [
        "safer-water": [60, 180, 1800, 900],
        "water-containers": [30],
        "sewage-spill": [20],
        "emergency-laundry": [20],
        "diaper-change": [20],
        "field-toilet": [20],
        "toilet-without-water": [20],
        "waste-storage": [20],
        "handwashing-station": [20],
        "household-diarrhoea": [20],
        "hygiene-without-water": [20],
        "shelter-hygiene": [20],
        "infant-feeding": [300],
    ]
    let wash = GuideTopics.membership.filter { $0.value.contains(.wash) }
    let sectionIDs = WaterSection.allCases.filter { $0 != .situations }.flatMap(\.ids)
    #expect(sectionIDs.count == 30)
    #expect(Set(wash.keys) == Set(sectionIDs))
    for id in Array(wash.keys) + ["infant-feeding"] {
        let guide = try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id, bundled: true)
        for language in AppLanguage.allCases {
            let item = Guide(guide, language)
            #expect(item.language == language, "\(id)")
            let timers = item.steps.compactMap(\.timer)
            #expect(timers == (expected[id] ?? []), "\(id), \(language)")
            for step in guide.steps {
                if let key = step.timer {
                    let text = try #require(step.text[language.rawValue])
                    #expect(text.contains("{\(key)}"), "\(id), \(language)")
                }
            }
        }
    }
}

/// Returns the start of each click in frames.
private func clicks(_ samples: UnsafeBufferPointer<Float>, offset: Int, last: inout Int, gap: Int) -> [Int] {
    var found: [Int] = []
    for (index, sample) in samples.enumerated() where abs(sample) > 0.05 {
        if offset + index - last > gap { found.append(offset + index) }
        last = offset + index
    }
    return found
}

@Test func `the rhythm keeps its rate for two minutes of audio`() throws {
    let cpr = try GuideDocument.load(#require(GuideLibrary.bundledFiles["cpr-adult"]), id: "cpr-adult")
    let rate = try #require(Guide(cpr, .english).steps.compactMap(\.rhythm).first)
    #expect(rate == 110)
    let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
    let engine = AVAudioEngine()
    let player = AVAudioPlayerNode()
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
    engine.attach(player)
    engine.connect(player, to: engine.mainMixerNode, format: format)
    try engine.start()
    player.scheduleBuffer(try #require(RhythmSound.beat(rate: rate, format: format)), at: nil, options: .loops)
    player.play()
    let output = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
    let total = 120 * 48000
    var starts: [Int] = []
    var position = 0
    var last = -48000
    while position < total {
        #expect(try engine.renderOffline(AVAudioFrameCount(min(4096, total - position)), to: output) == .success)
        let data = try #require(output.floatChannelData)
        starts += clicks(UnsafeBufferPointer(start: data[0], count: Int(output.frameLength)), offset: position, last: &last, gap: 4800)
        position += Int(output.frameLength)
    }
    engine.stop()
    #expect(starts.count == 220)
    let measured = Double(starts.count - 1) * 60 * 48000 / Double(starts[starts.count - 1] - starts[0])
    #expect(abs(measured - 110) < 0.01)
    let gaps = zip(starts.dropFirst(), starts).map { $0 - $1 }
    #expect(gaps.allSatisfy { abs($0 - 26182) <= 2 })
}

@Test func `the visible beat has the same rate for two minutes`() {
    let start = Date(timeIntervalSinceReferenceDate: 1000)
    var beats = 0
    var previous = false
    for (index, date) in beatDates(from: start).enumerated() {
        let on = Rhythm.isBeat(date, from: start, rate: 110)
        #expect(on == index.isMultiple(of: 2))
        if on, !previous { beats += 1 }
        previous = on
    }
    #expect(beats == 220)
}

private func beatDates(from start: Date) -> [Date] {
    PeriodicTimelineSchedule(from: start, by: 30.0 / 110).entries(from: start, mode: .normal)
        .prefix { $0.timeIntervalSince(start) < 120 - 0.001 }
}

/// Runs only on request because it needs two minutes and an audio output:
/// `TEST_RUNNER_MEASURE_RHYTHM=1 xcodebuild ... -only-testing:LuchinaTests test`
@Test(.enabled(if: ProcessInfo.processInfo.environment["MEASURE_RHYTHM"] != nil))
@SoundActor func `the live rhythm keeps its rate for two minutes`() async throws {
    let sound = RhythmSound()
    let recorder = ClickRecorder()
    let start = CACurrentMediaTime() + 0.5
    try sound.play(rate: 110, start: start)
    recorder.install(on: sound.engine.mainMixerNode)
    #expect(AVAudioSession.sharedInstance().category == .playback)
    try await Task.sleep(for: .seconds(120.6))
    sound.engine.mainMixerNode.removeTap(onBus: 0)
    sound.stop()
    let times = recorder.times
    let first = try #require(times.first)
    let last = try #require(times.last)
    let measured = Double(times.count - 1) * 60 / (last - first)
    print("Live rhythm: \(times.count) beats, \(measured) per minute, first beat \(first - start) s after the visible beat")
    #expect((218 ... 221).contains(times.count))
    #expect(abs(measured - 110) < 0.1)
}

private final class ClickRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var found: [TimeInterval] = []
    private var last = -48000
    private var offset = 0
    var times: [TimeInterval] { lock.withLock { found } }

    nonisolated func install(on node: AVAudioNode) {
        node.installTap(onBus: 0, bufferSize: 4096, format: nil) { [self] buffer, time in
            guard let data = buffer.floatChannelData else { return }
            lock.withLock {
                let rate = buffer.format.sampleRate
                let samples = UnsafeBufferPointer(start: data[0], count: Int(buffer.frameLength))
                for start in clicks(samples, offset: offset, last: &last, gap: Int(rate / 10)) {
                    found.append(AVAudioTime.seconds(forHostTime: time.hostTime) + Double(start - offset) / rate)
                }
                offset += Int(buffer.frameLength)
            }
        }
    }
}

@Test @MainActor func `Auto-Lock returns only after the light and the rhythm stop`() {
    let rhythm = Rhythm(play: { _, _ in }, silence: {})
    let light = SignalLight(setLight: { _ in })
    light.start(.steady)
    rhythm.start(rate: 110)
    light.stop()
    #expect(UIApplication.shared.isIdleTimerDisabled)
    light.start(.steady)
    rhythm.stop()
    #expect(UIApplication.shared.isIdleTimerDisabled)
    light.stop()
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}

@Test @MainActor func `the plan stays covered until the lock`() {
    let session = Session()
    session.hide()
    #expect(session.hidden)
    session.lock()
    #expect(!session.hidden)
}

/// Replaces the audio hardware.
@SoundActor private final class RhythmSpeaker {
    var plays: [TimeInterval] = []
    var fails = false
    var silenced = 0
    var sounding = false
    nonisolated let gate = DispatchSemaphore(value: 0)
    /// The main actor reads this while the audio queue is blocked.
    nonisolated let slowStarts = Mutex(0)
    nonisolated init() {}

    func set(fails: Bool) { self.fails = fails }

    func play(_: Double, start: TimeInterval) throws {
        if fails { throw CocoaError(.featureUnsupported) }
        plays.append(start)
        sounding = true
    }

    func playSlowly(_ rate: Double, start: TimeInterval) throws {
        slowStarts.withLock { $0 += 1 }
        gate.wait()
        try play(rate, start: start)
    }

    func stop() {
        silenced += 1
        sounding = false
    }
}

@MainActor private func wait(_ condition: () -> Bool) async throws {
    for _ in 0 ..< 150 where !condition() { try await Task.sleep(for: .milliseconds(20)) }
    #expect(condition())
}

@Test(.timeLimit(.minutes(1))) @MainActor func `a guide without a voice stays silent and clears the message on stop`() async {
    let reader = GuideReader()
    // The language code zxx identifies content without a spoken language.
    await reader.read("Test", language: "zxx").value
    #expect(!reader.active)
    #expect(reader.voiceUnavailable)
    reader.stop()
    #expect(!reader.voiceUnavailable)
    let pending = reader.read("Test", language: "zxx")
    reader.stop()
    #expect(!reader.active && !reader.voiceUnavailable)
    await pending.value
    #expect(pending.isCancelled)
    #expect(!reader.active && !reader.voiceUnavailable)
}

@Test(.timeLimit(.minutes(1))) @MainActor func `a slow audio start never holds the visible beat`() async throws {
    let speaker = RhythmSpeaker()
    let rhythm = Rhythm(play: speaker.playSlowly, silence: speaker.stop)
    rhythm.start(rate: 110)
    #expect(rhythm.started != nil && !rhythm.isSilent)
    try await wait { speaker.slowStarts.withLock { $0 } == 1 }
    let begin = ContinuousClock.now
    rhythm.stop()
    rhythm.start(rate: 110)
    rhythm.stop()
    #expect(rhythm.started == nil && ContinuousClock.now - begin < .milliseconds(500))
    // Only the first start reached the audio before its stop.
    speaker.gate.signal()
    for _ in 0 ..< 100 where await speaker.silenced < 2 { try await Task.sleep(for: .milliseconds(20)) }
    #expect(await speaker.silenced == 2)
    #expect(await speaker.plays.count == 1)
    #expect(await !speaker.sounding)

    rhythm.start(rate: 110)
    try await wait { rhythm.isSilent }
    #expect(rhythm.started != nil)
    speaker.gate.signal()
    try await wait { !rhythm.isSilent }
    #expect(await speaker.sounding)
    rhythm.stop()
    #expect(await !speaker.sounding)
}

@Test @SoundActor func `the rhythm gives silent mode back to the guide speech`() throws {
    let sound = RhythmSound(), session = AVAudioSession.sharedInstance()
    try session.setCategory(.playback, options: .duckOthers)
    sound.stop()
    #expect(session.category == .soloAmbient && session.categoryOptions.isEmpty)
    let old = sound.engine
    sound.reset()
    #expect(sound.engine !== old)
}

@Test @MainActor func `new audio services get new audio objects before the sound returns`() async throws {
    let events = Mutex<[String]>([])
    let rhythm = Rhythm(play: { _, _ in events.withLock { $0.append("play") } }, silence: {}, reset: { events.withLock { $0.append("reset") } })
    rhythm.start(rate: 110)
    try await wait { events.withLock { $0 } == ["play"] }
    rhythm.renewSound()
    try await wait { events.withLock { $0.count } == 3 }
    #expect(events.withLock { $0 } == ["play", "reset", "play"] && rhythm.started != nil)
    rhythm.stop()
}

@Test @MainActor func `an audio interruption keeps the visible beat and the sound returns`() async throws {
    let speaker = RhythmSpeaker()
    let rhythm = Rhythm(play: speaker.play, silence: speaker.stop)
    rhythm.resumeSound()
    #expect(await speaker.plays.isEmpty)
    rhythm.start(rate: 110)
    let started = rhythm.started
    #expect(await speaker.sounding)
    #expect(started != nil && !rhythm.isSilent && UIApplication.shared.isIdleTimerDisabled)
    rhythm.loseSound()
    #expect(rhythm.isSilent && rhythm.started == started)
    rhythm.resumeSound()
    try await wait { !rhythm.isSilent }
    await speaker.set(fails: true)
    rhythm.resumeSound()
    try await wait { rhythm.isSilent }
    #expect(rhythm.started == started)
    await speaker.set(fails: false)
    rhythm.resumeSound()
    try await wait { !rhythm.isSilent }
    #expect(rhythm.started == started)
    // The sound joins the first beat again, so it stays with the visible beat.
    let plays = await speaker.plays
    #expect(plays.count == 3 && Set(plays).count == 1)
    rhythm.stop()
    #expect(await speaker.silenced == 1)
    #expect(rhythm.started == nil && !UIApplication.shared.isIdleTimerDisabled)
}

@Test(arguments: [AppLanguage.english, .russian])
func incidentChoicesFollowOnlyTheSelectedPath(_ language: AppLanguage) throws {
    let id = "power-line-down"
    let document = try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id)
    let guide = Guide(document, language)
    #expect(guide.steps[0].spoken.hasPrefix(guide.steps[0].text))
    var reader = OpenGuide(guide: guide)
    #expect(!reader.canAdvance)
    reader.advance(to: 6) // The second step of the vehicle path cannot bypass the choice.
    #expect(reader.step == 0)
    reader.advance(to: 5)
    #expect(!reader.canAdvance)
    #expect(reader.guide.steps[5].choices.compactMap(\.step) == [7, 6])
    reader.advance(to: 7)
    #expect(reader.step == 7 && reader.canAdvance)
    reader.goBack()
    #expect(reader.step == 5)
    reader.advance(to: 6)
    #expect(!reader.canAdvance)
    reader.advance(to: 7)
    #expect(reader.step == 6)
    reader.goBack()
    #expect(reader.step == 5)
    reader.goBack()
    #expect(reader.step == 0)
    reader.advance(to: 7)
    #expect(reader.step == 7 && reader.canAdvance)
    reader.goBack()
    #expect(reader.step == 0)
}

@Test func rejectMalformedGuidePaths() throws {
    let id = "power-line-down"
    var file = try object(id)
    var steps = try #require(file["steps"] as? [[String: Any]])
    var choices = try #require(steps[0]["choices"] as? [[String: Any]])
    for invalid in [0, 1, 6, steps.count + 1] {
        // Only this choice leads to the pedestrian path. Two choices lead to the emergency exit.
        choices[2]["step"] = invalid
        steps[0]["choices"] = choices
        file["steps"] = steps
        let data = try JSONSerialization.data(withJSONObject: file)
        #expect(throws: (any Error).self) { try GuideDocument.load(data, id: id) }
    }
}

@Test(arguments: [AppLanguage.english, .russian])
func warningComesBeforeEverySpokenInstruction(_ language: AppLanguage) throws {
    for id in ["sinking-car", "unexploded-device", "suspicious-item", "trapped-under-rubble", "gas-smell", "gas-cylinder", "hazardous-spill"] {
        let document = try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id)
        let guide = Guide(document, language)
        #expect(guide.callWarning == nil)
        let warning = try #require(guide.actionWarning)
        for (index, step) in guide.steps.enumerated() {
            let source = document.steps[index]
            let action = document.render(source.speech ?? source.text, language)
            let scope = index == 0 ? guide.scope.map { " " + $0 } ?? "" : ""
            #expect(step.spoken == warning + " " + action + scope)
        }
    }
}

@Suite struct WeatherGuideTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)

    @Test func groupsAndLinksUseOnlyVisibleGuides() throws {
        let ids = WeatherGuides.groups.flatMap(\.ids)
        #expect(ids.count == 27 && Set(ids).count == 27)
        #expect(Set(ids) == Set(WeatherGuides.related.keys))
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "001")
            let catalog = Guide.catalog(app, library: library)
            let visible = Set(catalog.map(\.id))
            #expect(Set(ids + WeatherGuides.related.values.flatMap { $0 }).isSubset(of: visible))
            let sections = WeatherGuides.sections(catalog, situation: nil)
            #expect(sections.map(\.group.id) == ["storm", "heat", "cold", "water", "visibility", "planning"])
            #expect(sections.flatMap(\.guides).map(\.id) == ids)
            for filter in WeatherGuides.Situation.allCases {
                let filtered = WeatherGuides.sections(catalog, situation: filter)
                #expect(Set(filtered.flatMap(\.guides).map(\.id)) == filter.ids)
                #expect(!filtered.contains { $0.guides.isEmpty })
            }
            let lightning = try #require(catalog.first { $0.id == "lightning" })
            let strike = try #require(catalog.first { $0.id == "lightning-strike" })
            #expect(WeatherGuides.links(from: lightning, step: 1, in: catalog).first?.id == strike.id)
            #expect(WeatherGuides.links(from: strike, step: 2, in: catalog).prefix(2).map(\.id) == ["cpr-adult", "cpr-child"])
            #expect(WeatherGuides.links(from: lightning, step: 1, in: [lightning]).isEmpty)
            #expect(WeatherGuides.sections([lightning], situation: .injured).isEmpty)
            #expect(WeatherGuides.sections([], situation: nil).isEmpty)
            let car = try #require(catalog.first { $0.id == "car-in-snow" })
            #expect(car.steps[0].shortcuts.map(\.step) == [4])
            #expect(car.steps[1].shortcuts.map(\.step) == [2, 7])
            let surge = try #require(catalog.first { $0.id == "storm-surge" })
            #expect(surge.steps[3].links == ["after-flood"])
            #expect(surge.steps[4].links == ["tsunami"])
            let flash = try #require(catalog.first { $0.id == "flash-flood" })
            #expect(flash.steps[2].links.isEmpty)
            #expect(flash.steps[3].links == ["flood-at-home"])
            #expect(lightning.steps[1].links.contains(strike.id))
            #expect(!lightning.related(at: 1, in: app, library: library).contains { $0.id == strike.id })
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func exactQueriesRespectLanguageAndAvailability(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let available = GuideSearch(app, library: library)
        let otherFiles = GuideLibrary.bundledFiles.filter { !WeatherGuides.ids.contains($0.key) }
        let limited = GuideSearch(app, library: GuideLibrary(files: otherFiles, withdrawals: GuideLibrary.bundledWithdrawals))
        let noCall = GuideSearch(AppLocale(language: language, region: "001"), library: GuideLibrary(files: [:], withdrawals: noWithdrawals))
        var tested = 0
        for id in WeatherGuides.ids {
            let guide = try #require(library.guides.first { $0.id == id })
            for alias in SearchTerms.bundled[id]?[language.rawValue]?.exact ?? [] {
                let query = "  \(alias.uppercased())? "
                #expect(available.find(query).first?.id == id, "\(query)")
                #expect(available.near(query).first?.guide.id == id)
                #expect(available.subjects(query).first?.subject.isCertain == true)
                #expect(limited.find(query).map(\.id) == (guide.urgency == .immediate ? ["emergency-call"] : []))
                #expect(noCall.find(query).isEmpty)
                tested += 1
            }
        }
        #expect(tested >= 16)
    }

    @Test func safetyPassagesStartWithPrerequisites() throws {
        let app = AppLocale(language: .russian, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        for id in ["frostbite", "car-in-snow", "car-in-flood", "heat-exhaustion", "heatstroke"] {
            let guide = try #require(catalog.first { $0.id == id })
            let passages = AnswerFinder.steps([guide], app)
            #expect(passages.count == guide.steps.count)
            for (index, source) in passages.enumerated() {
                var passage = source
                passage.isEnough = true
                let entry = passage.safeEntry
                #expect(entry.isEnough == (index == 0))
                #expect(entry.text == guide.steps.first?.text && !entry.isForModel)
                #expect(entry.target.id == SearchTarget.step(guide, 0).id)
            }
            let timers = guide.steps.compactMap(\.timer)
            #expect(timers == (id == "heat-exhaustion" ? [1800] : []))
        }
    }
}

@Suite struct FirstAidTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)

    @Test func jumpsRespectAgeVersionAndBackHistory() throws {
        let guide = try #require(library.guides.first { $0.id == "recovery-position" })
        var reader = OpenGuide(guide: Guide(guide, .russian), step: 2)
        let injury = try #require(reader.destinations(in: library, language: .russian).first)
        #expect(injury.index == 7)
        reader.follow(injury.guide, step: injury.index)
        #expect(reader.step == 7)
        reader.back()
        #expect(reader.step == 2)
        reader.step = 1
        let child = try #require(reader.destinations(in: library, language: .russian).first { $0.guide.id == "cpr-child" })
        reader.jumps[1] = 0
        reader.follow(child.guide, step: child.index)
        #expect(reader.jumps.isEmpty)
        #expect(reader.step == 4)
        reader.advance(to: 5)
        #expect(reader.step == 5)
        reader.back()
        #expect(reader.id == "cpr-child" && reader.step == 4)
        #expect(reader.spoken == reader.guide.steps[4].spoken)
        let start = OpenGuide(guide: child.guide, step: 0)
        let scope = try #require(start.guide.scope)
        #expect(start.spoken.hasPrefix(scope))
        reader.back()
        #expect(reader.id == "recovery-position" && reader.step == 1)
        #expect(reader.jumps == [1: 0])
        let unavailable = GuideLibrary(files: [:], withdrawals: noWithdrawals)
        #expect(reader.destinations(in: unavailable, language: .russian).isEmpty)
        reader.step = 2
        let stale = GuideLibrary(files: ["recovery-position": try JSONSerialization.data(withJSONObject:
            object("recovery-position").merging(["version": 3]) { _, new in new })], withdrawals: noWithdrawals)
        #expect(reader.destinations(in: stale, language: .russian).isEmpty)
    }

    @Test func firstAidLinksOpenTheCurrentSafetyInstructions() throws {
        let routes = [
            ("smoke-inhalation", 0, "carbon-monoxide", 0),
            ("recovery-position", 1, "cpr-child", 4),
            ("recovery-position", 1, "cpr-child", 14),
            ("recovery-position", 3, "cpr-child", 14),
            ("recovery-position", 9, "cpr-child", 14),
            ("recovery-position", 3, "cpr-child", 4),
            ("recovery-position", 3, "cpr-child", 6),
            ("recovery-position", 1, "cpr-adult", 3),
            ("recovery-position", 9, "cpr-adult", 3),
            ("recovery-position", 1, "cpr-child", 6),
            ("recovery-position", 9, "cpr-child", 6),
            ("cpr-child", 6, "cpr-child", 14),
            ("sudden-confusion", 0, "carbon-monoxide", 0),
            ("child-fever", 0, "cpr-child", 0),
            ("child-fever", 5, "recovery-position", 0),
            ("febrile-seizure", 2, "cpr-child", 0),
            ("febrile-seizure", 3, "recovery-position", 0),
            ("swallowed-battery-magnet", 0, "choking-infant", 0),
            ("swallowed-battery-magnet", 0, "choking", 0),
            ("seizure", 2, "seizure", 7),
            ("seizure", 5, "recovery-position", 0),
        ]
        for language in AppLanguage.allCases {
            for (source, step, target, index) in routes {
                let document = try #require(library.guides.first { $0.id == source })
                let reader = OpenGuide(guide: Guide(document, language), step: step)
                let links = reader.destinations(in: library, language: language)
                #expect(links.contains { $0.guide.id == target && $0.index == index && !$0.label.isEmpty })
                if source == "smoke-inhalation" && target == "carbon-monoxide" {
                    let link = try #require(links.first { $0.guide.id == target })
                    let condition: String = switch language {
                    case .english: "Only when safely outside"
                    case .russian: "Только если вы уже в безопасности снаружи"
                    case .german: "Nur wenn du sicher draußen bist"
                    case .french: "Seulement une fois en sécurité dehors"
                    case .spanish: "Solo cuando estés a salvo fuera"
                    case .italian: "Solo quando sei al sicuro all’esterno"
                    case .polish: "Tylko gdy jesteś już bezpiecznie na zewnątrz"
                    case .ukrainian: "Лише коли ви в безпеці надворі"
                    case .georgian: "მხოლოდ მაშინ, როცა უკვე გარეთ, უსაფრთხოდ ხართ"
                    case .romanian: "Numai dacă sunteți deja în siguranță afară"
                    case .portuguese: "Só quando estiver em segurança no exterior"
                    case .greek: "Μόνο όταν είστε έξω και ασφαλείς"
                    case .hungarian: "Csak ha már kint, biztonságban van"
                    case .czech: "Jen když už jste v bezpečí venku"
                    case .uzbek: "Faqat tashqarida, xavfsiz joyda bo‘lsangiz"
                    case .kazakh: "Сыртта, қауіпсіз жерде болсаңыз ғана"
                    case .lithuanian: "Tik kai jau saugiai esate lauke"
                    case .latvian: "Tikai tad, kad esat drošībā ārā"
                    case .estonian: "Ainult siis, kui oled ohutult õues"
                    case .swedish: "Endast när du är i säkerhet utomhus"
                    case .danish: "Kun når du er i sikkerhed udenfor"
                    case .finnish: "Vain, kun olet turvassa ulkona"
                    case .slovenian: "Samo ko ste varno zunaj"
                    case .armenian: "Միայն երբ արդեն անվտանգ դրսում եք"
                    case .azerbaijani: "Yalnız artıq çöldə, təhlükəsiz yerdəsinizsə"
                    case .kyrgyz: "Сыртта, коопсуз жерде болгондо гана"
                    case .tajik: "Танҳо вақте ки дар берун ва дар бехатарӣ ҳастед"
                    case .turkmen: "Diňe daşarda, howpsuz ýerde bolsaňyz"
                    }
                    #expect(link.label.hasPrefix(condition))
                }
            }
        }
    }

    @Test func rhythmStopsDuringAEDAnalysisAndBreathsAlone() throws {
        for (id, steps) in [("cpr-adult", [10]), ("cpr-child", [13, 15])] {
            let document = try #require(library.guides.first { $0.id == id })
            for step in steps { #expect(document.steps[step - 1].rhythm == nil) }
        }
    }

    @Test func initialBreathsAreNotRepeated() throws {
        let care = try #require(library.destination("after-drowning"))
        for (id, step) in [("person-in-water", 5), ("river-rescue", 2), ("fell-through-ice", 5)] {
            let document = try #require(library.destination(id))
            let source = Guide(document, .english)
            let action = try #require(source.steps.dropFirst(step).first)
            #expect(action.links.contains(care.id))
            #expect(!action.links.contains { $0.hasPrefix("cpr-") })
            #expect(!source.related(at: step, in: AppLocale(language: .english, region: "001"), library: library)
                .contains { $0.id.hasPrefix("cpr-") })
        }
        for (id, index, branch) in [("cpr-child", 6, 5), ("cpr-adult", 3, 4)] {
            var place = OpenGuide(guide: Guide(care, .english))
            place.advance(to: branch)
            #expect(place.step == branch)
            let links = try #require(care.steps[branch].continuations)
            let targets = links.compactMap { $0.destination(in: library, language: .english) }
            #expect(targets.map(\.id) == [id] && targets.map(\.step) == [index])
            var current = try #require(targets.first)
            #expect(!current.canGoBack)
            if id == "cpr-child" {
                let jump = try #require(current.destinations(in: library, language: .english).first)
                current.follow(jump.guide, step: jump.index)
                #expect(current.canGoBack)
                current.back()
                #expect(current.id == id && current.step == index && !current.canGoBack)
            }
        }
        for (id, step) in [("seizure", 8), ("hypothermia", 2)] {
            let document = try #require(library.guides.first { $0.id == id })
            let place = OpenGuide(guide: Guide(document, .english), step: step)
            let links = place.destinations(in: library, language: .english).map { OpenGuide(guide: $0.guide, step: $0.index) }
            let entries = place.guide.steps[step].entries.compactMap { $0.destination(in: library, language: .english) }
            for (id, index) in [("cpr-child", 6), ("cpr-adult", 3)] {
                let targets = (links + entries).filter { $0.guide.id == id }
                #expect(targets.map(\.step) == [index])
            }
            let related = place.guide.related(at: step, in: AppLocale(language: .english, region: "001"), library: library)
            #expect(!related.contains { $0.id == "cpr-adult" || $0.id == "cpr-child" })
        }
    }
}

@Suite struct FireGuideTests {
    private func load(_ id: String) throws -> GuideDocument {
        try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id, bundled: true)
    }

    @Test func everyRouteIsReachableAndHasASafeEnd() throws {
        #expect(GuideTopics.fireIDs.count == 18)
        for id in GuideTopics.fireIDs {
            let document = try load(id)
            #expect(document.format == 2 && document.medical, "\(id)")
            for language in AppLanguage.allCases {
                let guide = Guide(document, language)
                #expect(guide.language == language, "\(id)")
                let scope = try #require(guide.scope)
                #expect(OpenGuide(guide: guide).spoken.hasSuffix(" " + scope), "\(id)")
                var visited = Set<Int>()
                var queue = [OpenGuide(guide: guide)]
                while let position = queue.popLast() {
                    let origin = position.step
                    guard visited.insert(origin).inserted else { continue }
                    let step = guide.steps[origin]
                    if step.end || !step.choices.isEmpty { #expect(!position.canAdvance) }
                    var destinations = step.choices.compactMap(\.step)
                    if position.canAdvance { destinations.append(origin + 1) }
                    for target in destinations {
                        var place = position
                        place.advance(to: target)
                        #expect(place.step == target && target > origin)
                        queue.append(place)
                        place.goBack()
                        #expect(place == position)
                    }
                    for link in step.links + step.choices.compactMap(\.guide) {
                        let destination = try load(link)
                        #expect(destination.discreet != true && link != id)
                    }
                }
                #expect(visited.count == guide.steps.count, "\(id)")
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func aBlockedExitLeadsDirectlyToRescueBeforeAndAfterCheckingThePlan(_ language: AppLanguage) throws {
        let guide = Guide(try load("stairwell-smoke"), language)
        let start = OpenGuide(guide: guide)
        var plan = start
        plan.advance(to: 1)
        #expect(plan.step == 1)
        for origin in [start, plan] {
            var place = origin
            place.advance(to: 5)
            #expect(place.step == 5)
            #expect(!place.canAdvance)
            place.advance(to: 4)
            #expect(place.step == 5)
            place.goBack()
            #expect(place == origin)
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func shelterAndRelocationCanBothReachRescueOrSafety(_ language: AppLanguage) throws {
        let guide = Guide(try load("public-building-fire"), language)
        for instruction in [2, 3] {
            var place = OpenGuide(guide: guide)
            place.advance(to: instruction)
            try #require(place.step == instruction)
            for destination in [4, 5, 6] { // Wait inside, request rescue or report to the assembly point.
                place.advance(to: destination)
                #expect(place.step == destination)
                #expect(!place.canAdvance)
                if destination == 4 {
                    for next in [5, 6] {
                        place.advance(to: next)
                        #expect(place.step == next)
                        #expect(guide.steps[next].end)
                        place.goBack()
                        #expect(place.step == destination)
                    }
                }
                place.goBack()
                #expect(place.step == instruction)
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func cookingEndsOnTheSelectedEmergencyPath(_ language: AppLanguage) throws {
        let guide = Guide(try load("cook-without-power"), language)
        // Follow displayed step numbers. Neither an alarm nor a fire can lead back to cooking.
        for route in [[1, 11], [1, 10], [1, 9, 10], [1, 2, 3, 10], [1, 2, 3, 9, 10], [1, 2, 3, 4, 11],
                      [1, 2, 3, 4, 5, 6, 11], [1, 2, 3, 4, 5, 6, 7, 8]] {
            var place = OpenGuide(guide: guide)
            for number in route.dropFirst() {
                place.advance(to: number - 1)
                try #require(place.step == number - 1)
            }
            #expect(!place.canAdvance)
            for number in route.dropLast().reversed() {
                place.goBack()
                #expect(place.step == number - 1)
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func fireRoutesKeepRegionalTextAndHistory(_ language: AppLanguage) throws {
        let document = try load("wildfire-near-home")
        let general = Guide(document, language, region: "001")
        let local = Guide(document, language, region: "GE")
        #expect(local.steps[0].isRegional && !general.steps[0].isRegional)
        #expect(local.steps[0].text != general.steps[0].text)
        #expect(local.steps[0].choices.compactMap(\.step) == general.steps[0].choices.compactMap(\.step))
        let first = OpenGuide(guide: local)
        let scope = try #require(local.scope)
        #expect(first.spoken == local.steps[0].text + " " + scope)
        for target in local.steps[0].choices.compactMap(\.step) {
            var place = first
            place.advance(to: target)
            #expect(place.step == target)
            place.goBack()
            #expect(place == first)
        }
    }

    @Test func answersAlwaysStartBeforeTheFirstChoice() throws {
        let app = AppLocale(language: .english, region: "GE")
        let guide = try Guide(load("home-fire"), .english)
        let passages = AnswerFinder.steps([guide], app)
        #expect(passages.count == 1)
        let first = try #require(passages.first)
        guard case let .step(target, number) = first.target else {
            Issue.record("Missing guide destination")
            return
        }
        #expect(target.id == guide.id && number == 0)
    }

    @Test func aBranchCannotBecomeLinear() throws {
        var file = try object("home-fire")
        var steps = try #require(file["steps"] as? [[String: Any]])
        func rejected() throws {
            file["steps"] = steps
            let data = try JSONSerialization.data(withJSONObject: file)
            #expect(throws: (any Error).self) { try GuideDocument.load(data, id: "home-fire") }
        }
        file["format"] = 1
        try rejected()
        file["format"] = 2
        var choices = try #require(steps[0]["choices"] as? [[String: Any]])
        for bad in [0, 1, steps.count + 1] {
            choices[0]["step"] = bad
            steps[0]["choices"] = choices
            try rejected()
        }
        steps[0]["choices"] = []
        try rejected()
        steps[0]["choices"] = nil
        steps[0]["end"] = true
        try rejected()
    }
}
