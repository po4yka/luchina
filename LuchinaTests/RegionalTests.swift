import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let eu = "AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE".components(separatedBy: " ")
private let others = "AM AZ BY GE KZ KG MD RU TJ TM UA UZ".components(separatedBy: " ")

/// All languages in all countries take many minutes, so CI runs this suite in a separate part.
@Suite struct RegionalCoverageTests {
    @Test(arguments: AppLanguage.allCases, eu + others + ["001"])
    func `regional coverage`(language: AppLanguage, country: String) throws {
        let catalog = try #require(RegionalCatalog.bundled)
        #expect(Set(catalog.countries.keys) == Set(eu + others + ["001"]))
        let app = AppLocale(language: language, region: country)
        #expect(AppLocale(identifier: app.identifier) == app)
        let profile = app.resources
        let cards = Guide.catalog(app)
        if country == "001" {
            #expect(profile.contacts.isEmpty)
            #expect(app.currency == nil)
            #expect(cards.count == GuideLibrary.bundled.guides.count)
            return
        }
        #expect(app.currency != nil)
        #expect(cards.count == GuideLibrary.bundled.guides.count + 1)
        #expect(cards.first?.sources.first?.url == profile.emergencySource)
        #expect(cards.first?.steps.map(\.text) == profile.instructions?[app.guides.language.rawValue])
        #expect(catalog.countries[country] == (eu.contains(country) ? "eu" : country))
        if eu.contains(country) {
            #expect(profile.emergencySource?.host == "digital-strategy.ec.europa.eu")
        }
        let numbers = profile.contacts.map(\.number)
        switch country {
        case "TM": #expect(numbers == ["001", "002", "003"])
        case "BY": #expect(numbers == ["101", "102", "103"])
        case "KZ": #expect(numbers == ["112", "101", "102", "103"])
        default: #expect(numbers == ["112"])
        }
        // The countries of the European Union have one profile, so the search is the same.
        if country == eu[0] || !eu.contains(country) {
            let search = GuideSearch(app, library: .bundled)
            for number in numbers {
                #expect(search.find(number).first?.sources.first?.url == profile.emergencySource)
            }
        }
    }
}

@Test func `independent travel preferences`() throws {
    var app = try #require(AppLocale(identifier: "ru-GE"))
    #expect(app.homeRegion == "GE")
    app.region = "PL"
    app.guideLanguage = .english
    app.formatRegion = "DE"
    app.travelRegions = ["DE", "PL"]
    app.homeTimeZone = "Asia/Tbilisi"
    #expect(AppLocale(identifier: app.identifier) == app)
    #expect(app.homeRegion == "GE")
    #expect(app.currency == "PLN")
    #expect(app.locale.decimalSeparator == ",")
    #expect(app.homeTimestamp(.now)?.contains("Asia/Tbilisi") == true)
    #expect(app.text("Settings") == "Настройки")
    #expect(Guide.catalog(app).first?.title == "Emergency call · Poland")
    app.region = "JP"
    #expect(app.resources.contacts.isEmpty)
    #expect(Guide.matching("112", in: app).isEmpty)
    app.homeTimeZone = "Invalid/Location"
    #expect(AppLocale(identifier: app.identifier) == nil)
    #expect(AppLocale(identifier: "v2:{}") == nil)
}

@Test func `invalid catalog cannot provide call targets`() throws {
    let url = try #require(Bundle.main.url(forResource: "Regions", withExtension: "json"))
    let source = try String(contentsOf: url, encoding: .utf8)
    for (old, new) in [("\"112\"", "\"112#\""), ("https://", "http://"), ("\"DE\": \"eu\"", "\"DE\": \"missing\"")] {
        let invalid = source.replacingOccurrences(of: old, with: new)
        #expect(throws: (any Error).self) { try RegionalCatalog.load(Data(invalid.utf8)) }
    }
}

private func catalog(helplines: String?) throws -> RegionalCatalog {
    let instructions = #"{"en": ["Call 112."], "ru": ["Звоните 112."]}"#
    let extra = helplines.map { #", "helplines": \#($0)"# } ?? ""
    return try RegionalCatalog.load(Data(#"""
    {"version": 1, "checked": "2026-12-27", "countries": {"001": "world", "XA": "XA"}, "profiles": {
      "world": {"contacts": []},
      "XA": {"contacts": [{"service": "emergency", "number": "112"}], "emergencySource": "https://example.org",
             "instructions": \#(instructions)\#(extra)}
    }}
    """#.utf8))
}

private let line = #"{"number": "116 000", "audience": ["missingChild"], "guides": ["synthetic"], "source": "https://example.org/line", "checked": "2026-12-27", "hours": "08:00–20:00", "languages": ["en", "ru"]}"#

@Test func `helplines belong to their guides and stay apart from emergency contacts`() throws {
    let resources = try catalog(helplines: "[\(line)]").resources(for: "XA")
    let found = try #require(resources.helplines(for: "synthetic").first)
    #expect(found.digits == "116000")
    #expect(found.spoken == "1 1 6 0 0 0")
    #expect(found.audience == [.missingChild])
    #expect(found.source.absoluteString == "https://example.org/line")
    #expect(found.checked == "2026-12-27")
    let details = found.details(AppLocale(language: .english, region: "GE"))
    #expect(details == "Missing children and their families\nOpen every day, 08:00–20:00\nLanguages: English, Russian")
    #expect(resources.helplines(for: "other").isEmpty)
    #expect(resources.contacts.map(\.number) == ["112"])
    #expect(try catalog(helplines: "[\(line)]").helplineGuides == ["synthetic"])
    let without = try catalog(helplines: nil)
    #expect(without.helplineGuides.isEmpty)
    #expect(without.resources(for: "XA").helplines(for: "synthetic").isEmpty)
    #expect(without.resources(for: "001").helplines(for: "synthetic").isEmpty)
}

@Test func `a country of a shared profile never shows the number of another country`() throws {
    let bundled = try #require(RegionalCatalog.bundled)
    func numbers(_ country: String) -> [String] { bundled.resources(for: country).helplines(for: "danger-at-home").map(\.number) }
    #expect(numbers("ES") == ["016"])
    #expect(numbers("PL") == ["800 120 002"])
    #expect(numbers("BE") == ["0800 30 030", "1712"])
    #expect(numbers("BG") == ["0800 18 676", "+359 2 981 76 86"])
    #expect(bundled.resources(for: "BG").helplines(for: "danger-at-home").map(\.free) == [true, nil])
    #expect(numbers("RU") == ["8 800 7000 600", "8 800 2000 122"])
    #expect(numbers("BY").isEmpty)
    for country in eu {
        let resources = bundled.resources(for: country)
        #expect(resources.helplines(for: "missing-child").map(\.digits) == ["116000"])
        #expect(resources.helplines?.allSatisfy { $0.countries?.contains(country) ?? true } == true)
    }
    let weekdays = try #require(bundled.resources(for: "BE").helplines?.first { $0.number == "1712" })
    #expect(weekdays.details(AppLocale(language: .english, region: "BE")) == "People who face violence\nOpen Monday to Friday, 09:00–18:00\nLanguages: Dutch")
    let russia = try #require(bundled.resources(for: "RU").helplines(for: "danger-at-home").first)
    #expect(russia.details(AppLocale(language: .english, region: "RU")) == "Women and girls who face violence\nNon-governmental organization, not a state service: Центр ресурсной помощи\nFree call\nOpen 24 hours a day")
    let armenia = try #require(bundled.resources(for: "AM").helplines(for: "danger-at-home").first)
    #expect(armenia.details(AppLocale(language: .english, region: "AM")) == "People who face domestic violence and need shelter\nNon-governmental organization, not a state service: Women’s Support Center\nOpen 24 hours a day")
    let other = line.replacingOccurrences(of: #""audience""#, with: #""countries": ["XB"], "audience""#)
    #expect(throws: (any Error).self) { try catalog(helplines: "[\(other)]") }
}

@Test(arguments: [
    ("116 000", "112"), ("116 000", "116#000"), ("116 000", "+116 000"), ("116 000", "11"), ("missingChild", "unknown"),
    (#"["missingChild"]"#, "[]"), (#"["synthetic"]"#, "[]"), ("https:", "http:"), ("2026-12-27", "soon"),
    ("08:00–20:00", "daytime"), (#"["en", "ru"]"#, "[]"),
])
func `invalid helplines reject the catalog`(old: String, new: String) {
    #expect(throws: (any Error).self) { try catalog(helplines: "[\(line.replacingOccurrences(of: old, with: new))]") }
    #expect(throws: (any Error).self) { try catalog(helplines: "[\(line), \(line)]") }
}

@Test func `bundled helplines never become emergency contacts`() throws {
    let bundled = try #require(RegionalCatalog.bundled)
    #expect(Set(bundled.profiles.filter { $0.value.helplines != nil }.keys) == ["eu", "GE", "RU", "AM", "AZ", "KZ", "KG", "UZ", "UA", "MD"])
    for (code, profile) in bundled.profiles {
        let app = AppLocale(language: .english, region: code == "eu" ? "DE" : code == "world" ? "001" : code)
        for line in profile.helplines ?? [] {
            #expect(!profile.contacts.contains { $0.number == line.digits })
            // The emergency call guide must not offer the number.
            #expect(Guide.catalog(app).first?.steps.contains { $0.text.contains(line.number) } == false)
        }
    }
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "GE")
        #expect(app.resources.helplines(for: "danger-at-home").first?.details(app).isEmpty == false)
        #expect(app.resources.helplines(for: "missing-child").isEmpty)
        #expect(AppLocale(language: language, region: "PL").resources.helplines(for: "missing-child").map(\.digits) == ["116000"])
    }
}

@Test func `international input`() {
    let en = Locale(identifier: "en-US")
    let de = Locale(identifier: "de-DE")
    #expect("1,000".number(in: en) == nil)
    #expect("1,000".number(in: de) == 1)
    #expect("2.500".number(in: de) == nil)
    #expect("0,125".number(in: de) == 0.125)
    #expect("-8.45".number(in: en) == -8.45)
    #expect("1,2.3".number(in: de) == nil)
    #expect("1e3".number(in: en) == nil)
    #expect("+44 (7700) 900-123".internationalPhone == "+447700900123")
    for invalid in ["112", "+012", "+1234567890123456", "+123*4"] {
        #expect(invalid.internationalPhone == nil)
    }
}

@Test func `expiration keeps the printed date`() throws {
    let east = try #require(TimeZone(identifier: "Asia/Tbilisi"))
    let west = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let instant = try Date("2026-03-28T22:30:00Z", strategy: .iso8601)
    let day = ExpirationDay(instant, zone: east)
    #expect(day.day == 29)
    #expect(day.inclusiveDays(from: instant, zone: east) == 1)
    #expect(day.inclusiveDays(from: instant, zone: west) == 2)
    let persisted = try JSONEncoder().encode(day)
    let restored = try JSONDecoder().decode(ExpirationDay.self, from: persisted)
    let local = try #require(restored.date(in: west))
    #expect(ExpirationDay(local, zone: west) == day)
    #expect(throws: (any Error).self) {
        try JSONDecoder().decode(ExpirationDay.self, from: Data("[2026,2,30]".utf8))
    }
}

@Test func `multiple cash balances remain separate`() throws {
    var plan = Household()
    let old = Stock(amount: 15, person: 3, expires: nil)
    plan.stocks[.cash] = old
    let euro = Stock(amount: 100, person: 10, expires: nil, currency: "EUR")
    plan.selectCash(euro)
    #expect(plan.report(at: .now).known.first?.days == 10)
    #expect(plan.cash(in: "GEL") == old)
    let saved = try JSONEncoder().encode(PlanSnapshot(plan: plan))
    plan = try JSONDecoder().decode(PlanSnapshot.self, from: saved).plan
    var gel = try #require(plan.cash(in: "GEL"))
    gel.currency = "GEL"
    plan.selectCash(gel)
    #expect(plan.report(at: .now).known.first?.days == 5)
    #expect(plan.cash(in: "EUR") == euro)
}

@Test @MainActor func `legacy encrypted snapshot migrates only on save`() throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let context = ModelContext(container)
    let key = SymmetricKey(size: .bits256)
    let store = Vault(context: context, key: key)
    let legacy = Data(#"{"city":"Test","people":1,"pets":0,"contact":"","window":"","hours":6,"fallback":"","points":[],"history":[],"stocks":["cash",{"amount":7,"person":1,"expires":0,"updated":0}]}"#.utf8)
    let payload = try #require(AES.GCM.seal(legacy, using: key).combined)
    let row = EncryptedPlan(payload: payload)
    context.insert(row)
    try context.save()
    let plan = try store.read()
    #expect(row.payload == payload)
    #expect(plan.cash(in: "GEL")?.expires == ExpirationDay(Date(timeIntervalSinceReferenceDate: 0)))
    try store.write(plan)
    let opened = try AES.GCM.open(AES.GCM.SealedBox(combined: row.payload), using: key)
    #expect(try JSONDecoder().decode(PlanSnapshot.self, from: opened).version == 8)
    #expect(try store.read() == plan)
    let unknown = try #require(AES.GCM.seal(Data(#"{"version":999}"#.utf8), using: key).combined)
    row.payload = unknown
    try context.save()
    #expect(throws: (any Error).self) { try store.read() }
    #expect(row.payload == unknown)
}

@Test func `text services use the selected country and keep the right audience`() throws {
    let catalog = try #require(RegionalCatalog.bundled)
    let services = try #require(catalog.nonVoice)
    #expect(Set(services.keys) == ["GE", "FR", "DE", "ES", "IT"])
    #expect(Set(services.filter { $0.value.kind == .emergency }.keys) == ["FR", "GE"])
    for language in AppLanguage.allCases {
        for country in catalog.countries.keys {
            let app = AppLocale(language: language, region: country)
            if let service = services[country] {
                #expect(service.text[app.guides.language.rawValue]?.isEmpty == false)
            }
            for id in GuideTopics.routes.keys {
                #expect(app.resources.helplines(for: id).allSatisfy { line in
                    !line.audience.contains(.missingChild) && (line.countries?.contains(country) ?? true)
                })
            }
        }
    }
    #expect(catalog.resources(for: "RU").helplines(for: "unsafe-at-home-child").map(\.digits) == ["88002000122"])
    #expect(catalog.resources(for: "GE").helplines(for: "after-strangulation").map(\.digits) == ["116006"])
    #expect(catalog.resources(for: "001").helplines(for: "cannot-call-safely").isEmpty)
}
