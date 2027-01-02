import CoreLocation
import Foundation
import PDFKit
@testable import Luchina
import SQLite3
import SwiftUI
import Testing
import UIKit
import UniformTypeIdentifiers

@MainActor @Suite struct TravelNoticeTests {
    private func pdf(count: Int = 2) throws -> DocumentPDF {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 600, height: 700))
        return try DocumentPDF(renderer.pdfData { context in
            for index in 0 ..< count {
                context.beginPage()
                for (x, text) in [(30, "Platform \(index + 1)"), (290, "15:30"), (440, "12 GEL")] {
                    (text as NSString).draw(at: CGPoint(x: x, y: 40), withAttributes: [.font: UIFont.systemFont(ofSize: 20)])
                }
                ("Tbilisi" as NSString).draw(at: CGPoint(x: 30, y: 180), withAttributes: [.font: UIFont.systemFont(ofSize: 20)])
            }
        })
    }

    @Test func tableRowsAndPageReferences() async throws {
        let input = try pdf()
        let reading = try await input.readNotices(package: nil) { _ in }
        #expect(reading.pages.count == 2)
        #expect(reading.valid(for: 2))
        #expect(!reading.valid(for: 1))
        #expect(reading.matches(1, "Platform 2"))
        #expect(!reading.matches(0, "Platform 2"))
        let row = try #require(reading.pages[1].blocks.first)
        #expect(row.text.contains("Platform 2") && row.text.contains("15:30") && row.text.contains("12 GEL"))
        #expect(!row.text.contains("Tbilisi"))
        #expect(reading.blocks[reading.range(1).lowerBound] == row)
        let facts = TravelFact.extract(reading.pages[1].blocks)
        #expect(facts.contains { $0.kind == .amount && $0.block == 0 && $0.source == row.text })
        #expect(facts.contains { $0.kind == .place && $0.block == 1 })
        let image = try await input.image(1)
        #expect(image.height == NoticeRecognition.maxPixels)
    }

    @Test func smallPagesFillThePreviewAtEveryRotation() async throws {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 320, height: 180))
        let data = renderer.pdfData { context in
            context.beginPage()
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 80, height: 45))
        }
        let document = try #require(PDFDocument(data: data))
        let page = try #require(document.page(at: 0))
        for rotation in [0, 90, 180, 270] {
            page.rotation = rotation
            let source = try #require(document.dataRepresentation())
            let image = try await DocumentPDF(source).image(0)
            let pixels = try #require(image.dataProvider?.data)
            let bytes = try #require(CFDataGetBytePtr(pixels))
            for (index, point) in [(1, 1), (7, 1), (7, 7), (1, 7)].enumerated() {
                let offset = image.height * point.1 / 8 * image.bytesPerRow + image.width * point.0 / 8 * 4
                #expect((bytes[offset] < 128) == (rotation == index * 90))
            }
        }
    }

    @Test func georgianSourceNotTranslation() {
        let source = ["მატარებელი თბილისიდან 15:30 საათზე", "ბაქანი 12 · გასასვლელი B7 · 18,50 ₾",
                      "არ შეხვიდეთ შენობაში", "ბოლო ვადა 14 იანვარი 2027", "შოთა რუსთაველის გამზირი 12", "ტელეფონი: +995 555 12 34 56",
                      "სახელი: ნინო", "რეისი A123"]
        let facts = TravelFact.extract(source.map { NoticeBlock(lines: [$0], isUncertain: true) })
        for fact in facts {
            #expect(fact.uncertain)
            #expect(fact.source == source[fact.block])
            #expect(fact.source.contains(fact.value))
        }
        #expect(facts.contains { $0.query == "თბილისი" && $0.block == 0 && $0.value == "თბილისიდან" })
        #expect(facts.contains { $0.kind == .time && $0.value == "15:30" })
        #expect(facts.contains { $0.kind == .date && $0.block == 3 })
        #expect(facts.contains { $0.kind == .address && $0.value == source[4] })
        #expect(facts.contains { $0.kind == .phone && $0.block == 5 })
        #expect(facts.contains { $0.kind == .name && $0.block == 6 })
        #expect(facts.contains { $0.kind == .amount && $0.value == "18,50 ₾" })
        #expect(facts.contains { $0.kind == .restriction && $0.block == 2 })
        #expect(facts.contains { $0.kind == .deadline && $0.block == 3 })
        #expect(facts.filter { $0.kind == .transport }.map(\.value) == ["ბაქანი 12", "გასასვლელი B7", "რეისი A123"])
    }

    @Test func repeatedCaptionsKeepSeparateLinks() {
        let block = NoticeBlock(lines: ["Do not enter. Gate B3 before 17:05."])
        let facts = TravelFact.extract([block, block])
        #expect(facts.filter { $0.kind == .transport }.map(\.block) == [0, 1])
        #expect(facts.filter { $0.kind == .restriction }.map(\.block) == [0, 1])
    }

    @Test func exactTownSurvivesTheDistanceLimit() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".sqlite")
        defer { try? FileManager.default.removeItem(at: url) }
        var db: OpaquePointer?
        try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
        let sql = """
        PRAGMA application_id = 0x4C554348;
        PRAGMA user_version = 1;
        CREATE TABLE facts(date TEXT, streets INTEGER, houses INTEGER, positions BLOB);
        INSERT INTO facts VALUES ('2026-12-27', 301, 0, CAST(zeroblob(2400) || x'40420F0040420F00' AS BLOB));
        CREATE TABLE towns (id INTEGER PRIMARY KEY, name TEXT, names TEXT);
        CREATE TABLE streets (id INTEGER PRIMARY KEY, place INTEGER, name TEXT, names TEXT, town INTEGER, code TEXT, count INTEGER, houses BLOB);
        CREATE VIRTUAL TABLE words USING fts5(text);
        WITH RECURSIVE numbers(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM numbers WHERE i < 300)
        INSERT INTO streets SELECT i, 0, 'Street', NULL, NULL, NULL, 0, NULL FROM numbers;
        INSERT INTO streets VALUES (301, 1, 'თბილისი', NULL, NULL, NULL, 0, NULL);
        INSERT INTO words SELECT 'თბილისი' FROM streets ORDER BY id;
        """
        let result = sqlite3_exec(db, sql, nil, nil, nil)
        sqlite3_close(db)
        try #require(result == SQLITE_OK)
        let index = try AddressIndex(url)
        #expect(try index.settlementNames() == ["თბილისი"])
        let words = TravelFact.extract([NoticeBlock(lines: ["ხაშურიდან"])], settlements: ["ხაშური"])
        #expect(words.first?.query == "ხაშური" && words.first?.source == "ხაშურიდან")
        let hits = try index.find(GeorgianNames.query("Тифлис"), from: .init(latitude: 0, longitude: 0))
        #expect(hits.first?.street.name == "თბილისი")
    }

    @Test func noticeToolsFitEachLanguageAtLargeSize() throws {
        func list(_ view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            return view.subviews.lazy.compactMap { list($0) }.first
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        for (index, language) in (AppLanguage.allCases + [.russian]).enumerated() {
            let locale = AppLocale(language: language, region: index == AppLanguage.allCases.count ? "AM" : "GE")
            let view = NavigationStack { NoticeView() }
                .environment(Session()).environment(\.appLocale, locale).environment(\.locale, locale.currentLocale)
                .dynamicTypeSize(.accessibility5)
            let host = UIHostingController(rootView: view)
            window.rootViewController = host
            window.isHidden = false
            window.layoutIfNeeded()
            host.view.layoutIfNeeded()
            let scroll = try #require(list(host.view))
            #expect(scroll.contentSize.height > 0 && scroll.bounds.width > 0 && scroll.contentSize.width <= scroll.bounds.width + 1, "\(language)")
        }
    }

    @Test func aliasesAndSeveralMatches() throws {
        let json = """
        {"format":1,"date":"2026-12-27","places":[
        {"id":"a","kind":"transport","name":"თბილისი","lat":41,"lon":44,"aliases":["Old depot"]},
        {"id":"b","kind":"transport","name":"თბილისი","lat":42,"lon":44}]}
        """
        let places = try PlaceIndex(Data(json.utf8))
        let start = CLLocationCoordinate2D(latitude: 41.1, longitude: 44.1)
        for query in ["Тифлис", "Tbilisi", "თბილისი"] {
            #expect(places.find(nil, query, from: start).map(\.id) == ["a", "b"])
        }
        #expect(places.find(nil, "Old depot", from: start).map(\.id) == ["a"])
        #expect(GeorgianNames.latin("შოთა რუსთაველის გამზირი 12") == "shota rustavelis gamziri 12")
    }

    @Test func privateSearchBackupAndInvalidRecords() async throws {
        var plan = Household()
        let pdf = try pdf()
        var document = FamilyDocument(pdf)
        document.name = "Ticket"
        var reading = try await pdf.readNotices(package: nil) { _ in }
        reading.target = "ru"
        reading.translations = reading.blocks.map { _ in "Вокзал" }
        document.reading = reading
        plan.documents = [document]
        let favorite = FavoritePlace(areaID: "map.georgia", local: "თბილისი", translated: "Тбилиси", latitude: 41.7, longitude: 44.8)
        plan.favoritePlaces = [favorite]
        #expect(PlanSnapshot(plan: plan).version == 13)
        #expect(PlanRecord.find("Вокзал", in: plan, AppLocale(language: .russian, region: "GE")).contains { $0.target == .document(document.id) })
        let backup = try PlanBackup(plan, files: [document.id: document.seal(pdf.data)])
        #expect(backup.file.range(of: Data("Вокзал".utf8)) == nil)
        #expect(backup.file.range(of: Data(favorite.local.utf8)) == nil)
        let restored = try PlanBackup.open(backup.file, code: backup.recoveryCode)
        #expect(restored.plan == plan)
        plan.favoritePlaces = [favorite, favorite]
        #expect(!plan.valid)
        plan.favoritePlaces = nil
        plan.documents?[0].reading?.translations = []
        #expect(!plan.valid)
    }

    @Test func incomingFilesAreBoundedAndExpire() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "test.pdf")
        let source = try pdf()
        try source.data.write(to: url)
        let inbox = NoticeInbox(folder: folder.appending(path: "inbox"))
        #expect(throws: (any Error).self) { try inbox.receive(url, as: .plainText) }
        for _ in 0 ..< 5 { try inbox.receive(url, as: .pdf) }
        #expect(throws: (any Error).self) { try inbox.receive(url, as: .pdf) }
        let files = try inbox.pending()
        #expect(files.count == 5 && !files.contains(url))
        #expect(try await DocumentPDF.incoming(files[0]) == source)
        #expect(try inbox.pending(at: .now + 90_000).isEmpty)
        #expect(try Data(contentsOf: url) == source.data)
        let oversized = try pdf(count: 21)
        await #expect(throws: DocumentPDF.ReadingError.pageLimit) { try await oversized.readNotices(package: nil) { _ in } }
    }
}
