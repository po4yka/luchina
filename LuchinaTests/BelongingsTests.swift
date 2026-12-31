import CryptoKit
import Foundation
import ImageIO
@testable import Luchina
import PDFKit
import SwiftData
import Testing
import UIKit

private let english = AppLocale(language: .english, region: "001")
private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func fails<T>(_ value: @autoclosure () throws -> T) -> Bool { (try? value()) == nil }

/// A synthetic photo with a place, a comment and a date.
private func photo(_ color: UIColor = .red, date: String? = "2026:03:04 05:06:07", size: CGSize = CGSize(width: 300, height: 200)) throws -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let image = UIGraphicsImageRenderer(size: size, format: format).image { color.setFill(); $0.fill(CGRect(origin: .zero, size: size)) }
    let data = NSMutableData()
    let output = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil))
    var exif: [CFString: Any] = [kCGImagePropertyExifUserComment: "Synthetic comment"]
    if let date {
        exif[kCGImagePropertyExifDateTimeOriginal] = date
        exif[kCGImagePropertyExifOffsetTimeOriginal] = "+04:00"
    }
    let fields: [CFString: Any] = [kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 41.7, kCGImagePropertyGPSLatitudeRef: "N"],
                                   kCGImagePropertyExifDictionary: exif]
    try CGImageDestinationAddImage(output, #require(image.cgImage), fields as CFDictionary)
    #expect(CGImageDestinationFinalize(output))
    return data as Data
}

@MainActor private func vault(at folder: URL? = nil, key: SymmetricKey = SymmetricKey(size: .bits256)) throws -> Vault {
    let config = folder.map { ModelConfiguration(url: $0.appending(path: "Plan.store"), cloudKitDatabase: .none) }
        ?? ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)), key: key)
}

@MainActor private func open(_ plan: Household = Household()) async throws -> Session {
    let store = try vault()
    try store.write(plan)
    let session = Session()
    await session.unlock(english) { _ in store }
    return session
}

private func thing(_ name: String, _ amount: Decimal? = nil, _ currency: String = "EUR") -> Belonging {
    var thing = Belonging()
    thing.name = name
    thing.price = amount.map { Belonging.Price(amount: $0, currency: currency) }
    return thing
}

/// Saves a thing with one photo of each given role.
@MainActor @discardableResult private func add(_ name: String, _ roles: [BelongingPhoto.Role] = [.before], to session: Session) async throws -> Belonging {
    var item = thing(name)
    var draft = PhotoDraft([])
    for role in roles { try await draft.add(PreparedPhoto.make(photo()), role: role, saved: session.household?.belongings ?? BelongingsRecord(), at: start) }
    item.photos = draft.photos
    #expect(try session.update(files: draft.sealed()) { $0.changeBelongings { $0.save(item) } })
    return item
}

@Suite @MainActor struct BelongingsTests {
    @Test func `a photo loses its place and keeps its date`() async throws {
        let original = try photo()
        #expect(original.range(of: Data("Synthetic comment".utf8)) != nil)
        let small = try await PreparedPhoto.make(original)
        let source = try #require(CGImageSourceCreateWithData(small.jpeg as CFData, nil))
        let fields = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(fields[kCGImagePropertyGPSDictionary] == nil && small.jpeg.range(of: Data("Synthetic comment".utf8)) == nil)
        #expect(small.taken == ISO8601DateFormatter().date(from: "2026-03-04T05:06:07+04:00"))
        #expect(try await PreparedPhoto.make(photo(date: nil)).taken == nil)
        #expect(try await PreparedPhoto.make(photo(), taken: start).taken == start)
        // A date after today is a wrong clock.
        let future = PreparedPhoto(jpeg: small.jpeg, taken: start.addingTimeInterval(3 * 86400))
        #expect(BelongingPhoto(future, role: .before, at: start).taken == nil)
        await #expect(throws: (any Error).self) { try await PreparedPhoto.make(Data("text".utf8)) }
    }

    @Test func `a large photo gets smaller`() async throws {
        let small = try await PreparedPhoto.make(photo(size: CGSize(width: 5000, height: 3000)))
        let image = try #require(UIImage(data: small.jpeg))
        #expect(max(image.size.width, image.size.height) <= CGFloat(BelongingPhoto.maxPixels) && small.jpeg.count <= BelongingPhoto.sizeLimit)
    }

    @Test func `photos are sealed rows outside the plan`() async throws {
        let session = try await open()
        let first = try await add("Lamp", to: session)
        let second = try await add("Radio", to: session)
        let sealed = try session.file(first.photos[0].id)
        #expect(try UIImage(data: sealed) == nil && UIImage(data: first.photos[0].open(sealed)) != nil)
        #expect(fails(try second.photos[0].open(sealed)))
        let snapshot = try JSONEncoder().encode(PlanSnapshot(plan: #require(session.household)))
        #expect(snapshot.count < 10000)
        // Without its record, a photo has no row.
        #expect(session.update { $0.changeBelongings { $0.things.removeFirst() } })
        #expect(fails(try session.file(first.photos[0].id)) && !fails(try session.file(second.photos[0].id)))
        // A record without its file is not saved.
        let saved = session.household
        let lone = try await BelongingPhoto(PreparedPhoto.make(photo()), role: .before)
        #expect(!session.update { $0.changeBelongings { $0.things[0].photos.append(lone) } } && session.household == saved)
    }

    @Test func `the limits apply before a photo is added`() async throws {
        let prepared = try await PreparedPhoto.make(photo())
        var draft = PhotoDraft([])
        for _ in 0 ..< BelongingPhoto.groupLimit { try draft.add(prepared, role: .before, saved: BelongingsRecord()) }
        #expect(throws: BelongingPhoto.Problem.tooMany) { try draft.add(prepared, role: .before, saved: BelongingsRecord()) }
        try draft.add(prepared, role: .after, saved: BelongingsRecord())
        var record = BelongingsRecord()
        record.things = [thing("Many")]
        record.things[0].photos = (0 ..< BelongingPhoto.countLimit).map { _ in BelongingPhoto(prepared, role: .before) }
        #expect(record.valid)
        var other = PhotoDraft([])
        #expect(throws: BelongingPhoto.Problem.noSpace) { try other.add(prepared, role: .before, saved: record) }
        record.things[0].photos.append(BelongingPhoto(prepared, role: .before))
        #expect(!record.valid)
        let large = PreparedPhoto(jpeg: Data(count: BelongingPhoto.sizeLimit), taken: nil)
        record.things[0].photos = (0 ... BelongingPhoto.totalLimit / BelongingPhoto.sizeLimit).map { _ in BelongingPhoto(large, role: .before) }
        #expect(record.things[0].photos.count <= BelongingPhoto.countLimit && !record.valid)
    }

    @Test func `only the name is necessary`() {
        var record = BelongingsRecord()
        record.things = [thing(" ")]
        #expect(!record.valid)
        record.things = [thing("Lamp")]
        #expect(record.valid)
        record.things[0].room = UUID()
        #expect(!record.valid)
        record.rooms = [RecordedRoom()]
        record.rooms[0].name = "Kitchen"
        record.things[0].room = record.rooms[0].id
        #expect(record.valid)
        record.removeRoom(record.rooms[0].id)
        #expect(record.valid && record.things.count == 1 && record.things[0].room == nil)
    }

    @Test func `a sum has one currency and a missing price is not zero`() {
        let totals = BelongingTotals([thing("A", 10.1), thing("B", 0.2), thing("C", 5, "GEL"), thing("D"), thing("E", 0, "USD"), thing("F")])
        #expect(totals.sums == [.init(amount: Decimal(string: "10.3")!, currency: "EUR"), .init(amount: 5, currency: "GEL"), .init(amount: 0, currency: "USD")])
        #expect(totals.unpriced == 2)
        #expect(BelongingTotals([thing("D")]) == BelongingTotals([thing("X")]) && BelongingTotals([thing("D")]).sums.isEmpty)
    }

    @Test func `a price uses the selected format`() throws {
        let german = AppLocale(language: .german, region: "DE")
        #expect("1299,99".price(german, currency: "EUR")?.amount == Decimal(string: "1299.99"))
        for text in ["", "abc", "-1", "1,2345"] { #expect(text.price(german, currency: "EUR") == nil, "\(text)") }
        var record = BelongingsRecord()
        record.things = [thing("Lamp", Decimal(string: "1299.99"))]
        #expect(try JSONDecoder().decode(BelongingsRecord.self, from: JSONEncoder().encode(record)) == record)
        #expect(english.price(.init(amount: Decimal(string: "1299.99")!, currency: "USD")).hasSuffix(" USD"))
    }

    @Test func `a serial number is a suggestion from the label`() {
        func text(_ values: String...) -> [LabelCandidate] { values.map { LabelCandidate(value: $0, isCode: false) } }
        #expect(SerialNumber.suggestions(text("Model WM-2000X", "S/N: AB12-3456")).first == "AB12-3456")
        #expect(SerialNumber.suggestions(text("Серийный номер", "77412345", "220 V")).first == "77412345")
        #expect(SerialNumber.suggestions(text("Seriennummer: X9Y8Z7")).first == "X9Y8Z7")
        #expect(SerialNumber.suggestions(text("Snow machine", "Made in Synthetic")).isEmpty)
        #expect(SerialNumber.suggestions([LabelCandidate(value: "https://example.com/1234567?x=1", isCode: true)]).isEmpty)
    }

    @Test func `the end of a comparison keeps the record from before the event`() async throws {
        let session = try await open()
        let item = try await add("Lamp", [.before, .after, .receipt], to: session)
        #expect(session.update { $0.changeBelongings { record in
            record.event = RecordedEvent(name: "Synthetic flood", day: ExpirationDay(start))
            record.things[0].condition = .damaged
            record.things[0].damage = "Synthetic crack"
        } })
        #expect(session.update { $0.changeBelongings { $0.removeComparison() } })
        let record = try #require(session.household?.belongings)
        #expect(record.event == nil && record.things[0].condition == .unknown && record.things[0].damage.isEmpty)
        #expect(record.things[0].photos.map(\.role) == [.before, .receipt])
        #expect(fails(try session.file(item.photos[1].id)) && !fails(try session.file(item.photos[0].id)))
    }

    // MARK: Migration and copies

    @Test func `a store from version 7 opens and accepts a record`() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let key = SymmetricKey(size: .bits256)
        var plan = Household()
        plan.city = "Synthetic city"
        func snapshot(_ plan: Household) throws -> Data {
            var fields = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(PlanSnapshot(plan: plan))) as? [String: Any])
            fields["version"] = 7
            return try JSONSerialization.data(withJSONObject: fields)
        }
        let old = try snapshot(plan)
        #expect(!String(decoding: old, as: UTF8.self).contains("belongings"))
        do {
            let store = try vault(at: folder, key: key)
            try store.context.insert(EncryptedPlan(payload: #require(AES.GCM.seal(old, using: key).combined)))
            try store.context.save()
        }
        let session = Session()
        await session.unlock(english) { _ in try vault(at: folder, key: key) }
        #expect(session.household == plan)
        let item = try await add("Lamp", to: session)
        session.lock()
        let reopened = try vault(at: folder, key: key)
        #expect(try reopened.read().belongings?.things == [item] && item.photos[0].open(reopened.file(item.photos[0].id)).isEmpty == false)
        // Version 7 cannot have the record.
        plan.belongings = BelongingsRecord()
        #expect(fails(try JSONDecoder().decode(PlanSnapshot.self, from: snapshot(plan))))
        // A wrong key changes nothing.
        let wrong = Session()
        await wrong.unlock(english) { _ in try vault(at: folder) }
        #expect(wrong.household == nil && wrong.error != nil && !wrong.update { $0.city = "Lost" })
        #expect(try vault(at: folder, key: key).read().belongings?.things == [item])
    }

    @Test func `a backup has all photos and a restore replaces the record`() async throws {
        let session = try await open()
        let item = try await add("Lamp", [.before, .receipt], to: session)
        let plan = try #require(session.household)
        #expect(fails(try PlanBackup(plan)))
        let stored = try await session.files(of: plan)
        let backup = try PlanBackup(plan, files: stored, at: start)
        let content = try PlanBackup.open(backup.file, code: backup.recoveryCode)
        #expect(try content.plan == plan && content.files == stored)
        for file in [backup.file.dropLast(), backup.file.dropLast(item.photos[1].sealedSize)] {
            #expect(fails(try PlanBackup.open(Data(file), code: backup.recoveryCode)))
        }
        var changed = backup.file
        changed[changed.count - 40] ^= 1
        #expect(fails(try PlanBackup.open(changed, code: backup.recoveryCode)))
        let target = try await open()
        let replaced = try await add("Old radio", to: target)
        #expect(target.restore(content) && target.household?.belongings == plan.belongings)
        #expect(try item.photos[0].open(target.file(item.photos[0].id)) == item.photos[0].open(session.file(item.photos[0].id)))
        #expect(fails(try target.file(replaced.photos[0].id)))
    }

    // MARK: Report

    @Test func `the PDF has only the selected content`() async throws {
        let session = try await open()
        try await add("Lamp", [.before, .after, .receipt], to: session)
        try await add("Secret ring", to: session)
        #expect(session.update { $0.changeBelongings { record in
            record.things[0].serial = "SYN-1"
            record.things[0].price = .init(amount: 20, currency: "EUR")
            record.things[0].note = "Synthetic note"
            record.event = RecordedEvent(name: "Synthetic flood", day: ExpirationDay(start))
            record.things[0].condition = .damaged
        } })
        let record = try #require(session.household?.belongings)
        var selection = ReportSelection(record, app: english)
        #expect(!selection.receipts && !selection.notes && selection.comparison)
        selection.things = [record.things[0].id]
        func text(_ selection: ReportSelection) async throws -> (String, BelongingsReport) {
            let report = BelongingsReport(record: record, selection: selection, app: english, date: start)
            let data = try await report.pdf { try $0.open(session.file($0.id)) }
            return try (#require(PDFDocument(data: data)?.string), report)
        }
        let (full, report) = try await text(selection)
        // PDFKit can read the narrow space before AM or PM as a regular space.
        let created = "Created " + english.timestamp(start)
        #expect(full.components(separatedBy: .newlines).contains { line in
            line.replacingOccurrences(of: "\u{202F}", with: " ") == created.replacingOccurrences(of: "\u{202F}", with: " ")
        })
        for value in ["Lamp", "SYN-1", "20 EUR", "Damaged", "Synthetic flood", "Before", "After", "Taken"] { #expect(full.contains(value), "\(value)") }
        for value in ["Secret ring", "Synthetic note", "Receipt"] { #expect(!full.contains(value), "\(value)") }
        #expect(report.photoCount == 2)
        (selection.serials, selection.prices, selection.comparison, selection.photos) = (false, false, false, false)
        let (short, bare) = try await text(selection)
        #expect(short.contains("Lamp") && bare.photoCount == 0)
        for value in ["SYN-1", "EUR", "Damaged", "Synthetic flood"] { #expect(!short.contains(value), "\(value)") }
        // A missing photo stops the export.
        let broken = BelongingsReport(record: record, selection: ReportSelection(record, app: english), app: english)
        await #expect(throws: (any Error).self) { try await broken.pdf { _ in throw VaultError.corrupted } }
    }

    @Test func `a scanned room gets a record and a plan in the PDF`() async throws {
        let session = try await open()
        let rooms = ScannedRoom.samples
        #expect(session.update { $0.recordRooms(rooms) { $0.title(english) } })
        let plan = try #require(session.household)
        let record = try #require(plan.belongings)
        #expect(record.rooms.map(\.plan) == rooms.map(\.id) && record.valid)
        #expect(rooms.allSatisfy { plan.home?.place(of: $0.id) != nil })
        var selection = ReportSelection(record, app: english)
        let full = try await BelongingsReport(record: record, plans: plan.rooms ?? [], selection: selection, app: english).pdf { _ in Data() }
        #expect(PDFDocument(data: full)?.string?.contains("Plan of the room from above") == true)
        selection.plans = false
        let short = try await BelongingsReport(record: record, plans: plan.rooms ?? [], selection: selection, app: english).pdf { _ in Data() }
        #expect(PDFDocument(data: short)?.string?.contains("Area") == false)
        // The record stays if the user removes the room from the home.
        #expect(session.update { $0.removeRoom(rooms[0].id) })
        #expect(session.household?.belongings?.rooms.count == rooms.count && session.household?.belongings?.rooms[0].plan == nil)
    }

    @Test func `a long record continues on the next page`() async throws {
        var record = BelongingsRecord()
        record.things = (0 ..< 80).map { thing("Synthetic thing \($0)") }
        record.things[0].note = String(repeating: "line\n", count: 300)
        var selection = ReportSelection(record, app: english)
        selection.notes = true
        let data = try await BelongingsReport(record: record, selection: selection, app: english).pdf { _ in Data() }
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount > 4 && document.string?.contains("Synthetic thing 79") == true)
        #expect(document.string?.contains("Things without a price: 80") == true)
    }

    @Test func `the report exists in each language`() {
        var record = BelongingsRecord()
        record.things = [thing("Lamp")]
        var titles: Set<String> = []
        for language in AppLanguage.allCases {
            var selection = ReportSelection(record, app: english)
            selection.language = language
            titles.insert(BelongingsReport(record: record, selection: selection, app: english).title)
        }
        #expect(titles.count == AppLanguage.allCases.count)
    }
}
