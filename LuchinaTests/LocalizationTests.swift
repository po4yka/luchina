import Foundation
@testable import Luchina
import SwiftUI
import Testing

@Test func `language and region round trip independently`() {
    #expect(AppLanguage.suggested(from: ["fr-FR", "ru-KZ"]) == .french)
    #expect(AppLanguage.suggested(from: ["ka-GE"]) == .georgian)
    #expect(AppLanguage.suggested(from: ["ja-JP"]) == .english)
    for id in ["en-GE", "ru-US", "ru-RU", "en-001", "en-FR"] {
        #expect(AppLocale(identifier: id)?.identifier == id)
    }
    for id in ["", "ru", "en-", "en-US-X", "xx-US", "ru-zz", "en-999"] {
        #expect(AppLocale(identifier: id) == nil)
    }
}

@Test func `language controls status and cards`() {
    let english = AppLocale(language: .english, region: "RU")
    let russian = AppLocale(language: .russian, region: "RU")
    let event = CheckIn(kind: .help, place: "Central Park", created: .now)
    #expect(event.text(english).hasPrefix("I need help · Central Park"))
    #expect(event.text(russian).hasPrefix("Нужна помощь · Central Park"))
    #expect(Guide.catalog(english).first?.sources.first?.url.host == "16.mchs.gov.ru")
    #expect(Guide.catalog(russian).first?.sources.first?.url.host == "16.mchs.gov.ru")
    let files = GuideLibrary.bundledFiles.filter { GuideLibrary.appGuides.contains($0.key) }
    let limited = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
    for (app, query) in [(english, "fire"), (russian, "пожар")] {
        let fallback = Guide.matching(query, in: app, library: limited)
        #expect(fallback.first?.id == SearchTerms.call)
        #expect(fallback.first?.sources.first?.url.host == "16.mchs.gov.ru")
    }
    #expect(russian.text("Steps — \(Int(3))") == "Шагов — 3")
    #expect(russian.text("Call \(String(112))") == "Позвонить 112")
    #expect(english.language.voice != russian.language.voice)
}

@Test func `general regions do not inherit emergency contacts`() {
    for language in AppLanguage.allCases {
        for region in ["001", "US", "JP"] {
            let app = AppLocale(language: language, region: region)
            #expect(app.resources.contacts.isEmpty)
            #expect(Guide.catalog(app).count == GuideLibrary.bundled.guides.count)
            #expect(Guide.matching("112", in: app).isEmpty)
            #expect(app.resources.probeHosts == ["www.who.int", "www.apple.com"])
        }
        let georgia = AppLocale(language: language, region: "GE")
        #expect(georgia.resources.contacts.first?.number == "112")
        #expect(georgia.resources.probeHosts.first == "www.tsu.ge")
        #expect(Guide.catalog(georgia).first?.sources.first?.url.host == "112.gov.ge")
        #expect(Guide.catalog(georgia).first?.steps.first?.text == georgia.resources.instructions?[language.rawValue]?.first)
        #expect(georgia.resources.instructions?[language.rawValue]?.contains { $0.contains("112") } == true)
        let russia = AppLocale(language: language, region: "RU")
        #expect(Guide.catalog(russia).first?.steps.first?.text == russia.resources.instructions?[language.rawValue]?.first)
        #expect(russia.resources.instructions?[language.rawValue]?.contains { $0.contains("112") } == true)
        #expect(russia.resources.contacts.first?.number == "112")
        #expect(russia.resources.probeHosts.first == "www.msu.ru")
    }
}

@Test func `cash keeps its unit across region changes`() throws {
    let uk = AppLocale(language: .russian, region: "GB")
    let georgia = AppLocale(language: .english, region: "GE")
    let general = AppLocale(language: .english, region: AppLocale.worldwide)
    #expect(Category.cash.unit(uk, existing: nil) == "GBP")
    #expect(Category.cash.unit(georgia, existing: nil) == "GEL")
    #expect(Category.cash.unit(general, existing: nil) == "currency units")
    let old = try JSONDecoder().decode(Stock.self, from: Data(#"{"amount":10,"person":2,"updated":0}"#.utf8))
    #expect(Category.cash.unit(uk, existing: old) == "GEL")
    let new = Stock(amount: 10, person: 2, expires: nil, currency: "USD")
    let saved = try JSONEncoder().encode(new)
    #expect(try Category.cash.unit(georgia, existing: JSONDecoder().decode(Stock.self, from: saved)) == "USD")
}

@Test @MainActor func `mode title wraps under a single line menu at accessibility sizes`() {
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "AU")
        let title = Mode.normal.title(app)
        let label = ModeTitle(title: title)
            .lineLimit(1)
            .dynamicTypeSize(.accessibility3)
        let host = UIHostingController(rootView: label)
        let wide = host.sizeThatFits(in: CGSize(width: 800, height: 600))
        // A short title fits in 220 points, for example in Azerbaijani.
        let width = min(220, wide.width - 20)
        let narrow = host.sizeThatFits(in: CGSize(width: width, height: 600))
        #expect(narrow.width <= width)
        #expect(narrow.height > wide.height, "Expected a second line for \(title)")
    }
}

@MainActor private func scrollView(in view: UIView) -> UIScrollView? {
    if let scroll = view as? UIScrollView { return scroll }
    for child in view.subviews {
        if let scroll = scrollView(in: child) { return scroll }
    }
    return nil
}

@Test @MainActor func guideControlsStayBelowInstructions() throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }

    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "GE")
        let guide = try #require(Guide.catalog(app).first)
        let screen = GuideView(guide: guide)
            .environment(\.appLocale, app)
            .environment(\.locale, app.currentLocale)
            .dynamicTypeSize(.accessibility3)
        let host = UIHostingController(rootView: screen)
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        host.view.layoutIfNeeded()

        let list = try #require(scrollView(in: host.view))
        let viewport = list.convert(list.bounds, to: host.view)
        #expect(viewport.height > 0)
        // The entire 44-point tap target must be outside the scrolling text.
        #expect(viewport.maxY <= host.view.bounds.maxY - 44, "Guide controls overlap the list in \(language)")
    }
}

@Test @MainActor func editorKeepsUrgentAccessOutsideTheForm() throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "001")
        let screen = Editor(title: app.text("Add medicine"), draft: "", save: { true }) {
            EntryField(title: app.text("Trade name"), prompt: app.text("Required"), text: .constant(""))
        }
        .environment(Session())
        .environment(\.appLocale, app)
        .environment(\.locale, app.currentLocale)
        .dynamicTypeSize(.accessibility3)
        let host = UIHostingController(rootView: screen)
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        host.view.layoutIfNeeded()
        let list = try #require(scrollView(in: host.view))
        let viewport = list.convert(list.bounds, to: host.view)
        #expect(viewport.height > 0)
        #expect(viewport.maxY <= host.view.safeAreaLayoutGuide.layoutFrame.maxY - 44, "Editor overlaps urgent access in \(language)")
    }
}

@Test @MainActor func expiredStockDoesNotLeaveAnEmptyRow() throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }

    func listHeight(_ plan: Household, _ app: AppLocale) throws -> CGFloat {
        let screen = StocksView(plan: plan)
            .environment(\.appLocale, app)
            .environment(\.locale, app.currentLocale)
            .dynamicTypeSize(.large)
            .frame(width: 390, height: 844)
        let host = UIHostingController(rootView: screen)
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        host.view.layoutIfNeeded()
        let list = try #require(scrollView(in: host.view))
        return list.contentSize.height
    }

    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "GE")
        var plan = Household()
        plan.stocks[.food] = Stock(amount: 0, person: 3)
        let food = StockItem(name: "", group: .food, unit: .serving)
        plan.inventory.batches = [Batch(item: food, place: "", expires: nil, amount: 23)]
        let regular = try listHeight(plan, app)
        plan.inventory.batches[0].expires = ExpirationDay(Date(timeIntervalSince1970: 0))
        let expired = try listHeight(plan, app)
        // The date can wrap, but the warning must not add a full extra row.
        #expect(regular > 0)
        #expect(expired > 0)
        #expect(expired < regular + 44, "Excess space below expired food in \(language)")
    }
}

@Test func stockEntryHintsMatchAllowedPrecision() {
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "GE")
        let (wholeDays, decimals) = switch language {
        case .english: ("whole days", "decimal places")
        case .russian: ("целых днях", "знаков после запятой")
        case .german: ("ganze Tage", "Nachkommastellen")
        case .french: ("entier de jours", "décimales")
        case .spanish: ("días completos", "decimales")
        case .italian: ("giorni interi", "decimali")
        case .polish: ("pełnych dni", "miejsc po przecinku")
        case .ukrainian: ("цілих днях", "десяткових знаків")
        case .georgian: ("სრული დღეებით", "ათწილადი")
        case .romanian: ("zile întregi", "zecimale")
        case .portuguese: ("dias completos", "casas decimais")
        case .greek: ("ολόκληρες ημέρες", "δεκαδικά ψηφία")
        case .hungarian: ("Egész napokat", "tizedesjegy")
        case .czech: ("celé dny", "desetinná místa")
        case .uzbek: ("butun sonda", "uchtagacha raqam")
        case .kazakh: ("Бүтін күн санын", "Үтірден кейін ең көбі үш таңба")
        case .lithuanian: ("sveikąjį dienų skaičių", "skaitmenis po kablelio")
        case .latvian: ("veselas dienas", "zīmes aiz komata")
        case .estonian: ("täispäevad", "kohta pärast koma")
        case .swedish: ("hela dagar", "decimaler")
        case .danish: ("hele dage", "decimaler")
        case .finnish: ("kokonaiset päivät", "desimaalia")
        case .slovenian: ("cele dni", "decimalna mesta")
        case .armenian: ("ամբողջ թվով", "ստորակետից հետո")
        case .azerbaijani: ("Günlərin sayını tam ədədlə", "ən çoxu üç rəqəm")
        case .kyrgyz: ("Күндөрдү бүтүн сан менен", "Үтүрдөн кийин эң көбү үч белги")
        case .tajik: ("Рӯзҳои пурраро", "рақам пас аз вергул")
        case .turkmen: ("Bitin günleri", "üç sifr")
        }
        for kind in Category.allCases {
            let hint = kind.stockEntryHint(app)
            #expect(hint.contains(wholeDays) == (kind == .medicine))
            #expect(hint.contains(decimals) == (kind != .medicine))
        }
    }
}
