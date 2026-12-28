import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import SwiftUI
import Testing

private let water = StockItem(name: "Spring", group: .water, unit: .litre)
private let now = Date(timeIntervalSince1970: 1_800_000_000)

extension Household {
    /// Rates for the members, then the pets.
    func rates(_ values: [Double]) -> IndividualUse {
        IndividualUse(rates: zip(members.map(\.id) + pets.map(\.id), values).map { ConsumerRate(id: $0, value: $1) })
    }
}

@Test func `inventory transactions`() throws {
    var batch = Batch(item: water, place: "Shelf", expires: nil, amount: 0.3, date: now)
    try batch.withdraw(.use, amount: 0.1)
    #expect(batch.amount == 0.2)
    let saved = batch
    for invalid in [0.201, -1, .infinity, .nan, 0.0001, 0] {
        #expect(throws: VaultError.self) { try batch.withdraw(.use, amount: invalid) }
    }
    #expect(batch == saved)
    try batch.withdraw(.disposal, amount: 0.2)
    #expect(batch.amount == 0)
    #expect(batch.history.map(\.kind) == [.receipt, .use, .disposal])
    #expect(batch.valid)
}

@Test func `readiness and shopping`() throws {
    var plan = Household()
    plan.stocks[.water] = Stock(amount: 0, person: 2, expires: nil)
    #expect(plan.report(at: now).known.isEmpty)
    plan.inventory.batches = [
        Batch(item: water, place: "Kitchen", expires: ExpirationDay(now), amount: 40),
        Batch(item: water, place: "Car", expires: nil, amount: 0.5),
    ]
    let report = plan.report(at: now)
    #expect(report.minimum == nil)
    #expect(report.known.first?.days == 1)
    var row = try #require(plan.inventory.shopping(report).first)
    #expect(row.amount == 3.5)
    plan.inventory.purchases = [row]
    #expect(plan.inventory.shopping(report).count == 1)
    #expect(throws: VaultError.self) { try plan.inventory.receive(row.id, place: "", expires: nil) }
    row.bought = true
    plan.inventory.purchases = [row]
    try plan.inventory.receive(row.id, place: "Shelf", expires: nil)
    #expect(throws: VaultError.self) { try plan.inventory.receive(row.id, place: "", expires: nil) }
    #expect(plan.inventory.batches.count == 3)
    #expect(plan.inventory.shopping(plan.report(at: now)).isEmpty)
    #expect(plan.report(at: now).known.first?.days == 3)
    plan.inventory.target = 7
    #expect(plan.inventory.shopping(plan.report(at: now)).first?.amount == 8)
    plan.members.append(Member())
    plan.pets = [Pet()]
    #expect(plan.report(at: now).known.isEmpty)
    plan.inventory.individual[.water] = plan.rates([1, 1.5, 0.5])
    #expect(plan.report(at: now).known.first?.days == 2)
    plan.pets = []
    plan.members.append(Member())
    #expect(plan.report(at: now).known.isEmpty)
}

@Test func `legacy batches`() throws {
    let previous = Data(#"{"version":2,"plan":{"city":"Test","people":2,"pets":0,"contact":"","window":"","hours":6,"fallback":"","points":[],"history":[],"stocks":["water",{"amount":8,"person":1,"expires":[2099,8,20],"updated":0},"food",{"amount":0,"person":1,"updated":0}]}}"#.utf8)
    let plan = try JSONDecoder().decode(PlanSnapshot.self, from: previous).plan
    #expect(plan.inventory.batches.count == 2)
    #expect(plan.report(at: now).known.map(\.days) == [0, 4])
    let saved = try JSONEncoder().encode(PlanSnapshot(plan: plan))
    #expect(try JSONDecoder().decode(PlanSnapshot.self, from: saved).plan == plan)
    let missingData = String(decoding: previous, as: UTF8.self).replacingOccurrences(of: "version\":2", with: "version\":3")
    #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: Data(missingData.utf8)) }
}

@Test func `encrypted recovery`() throws {
    var plan = Household()
    plan.city = "Synthetic Test City"
    plan.inventory.batches.append(Batch(item: water, place: "Test shelf", expires: nil, amount: 10))
    let backup = try PlanBackup(plan)
    let another = try PlanBackup(plan)
    #expect(backup.file.range(of: Data(plan.city.utf8)) == nil)
    #expect(backup.file.range(of: Data(backup.recoveryCode.utf8)) == nil)
    #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan == plan)
    #expect(throws: (any Error).self) { try PlanBackup.open(backup.file, code: another.recoveryCode).plan }
    for index in [0, backup.file.count - 1] {
        var bytes = backup.file
        bytes[index] ^= 1
        #expect(throws: (any Error).self) { try PlanBackup.open(bytes, code: backup.recoveryCode).plan }
    }
    plan.inventory.batches.append(plan.inventory.batches[0])
    #expect(throws: (any Error).self) { try PlanBackup(plan) }
}

@Test @MainActor func `verified replacement is atomic`() async throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let store = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    let session = Session()
    let app = AppLocale(language: .english, region: "001")
    await session.unlock(app) { _ in store }
    #expect(session.update { $0.city = "Old plan" })
    let previous = try #require(session.household)
    #expect(!session.update { $0.inventory.target = 0 })
    #expect(session.household == previous)
    #expect(try store.read() == previous)
    var next = Household()
    next.inventory.target = 7
    let backup = try PlanBackup(next)
    #expect(session.update { $0 = try PlanBackup.open(backup.file, code: backup.recoveryCode).plan })
    #expect(try store.read() == next)
    session.lock()
    #expect(!session.update { $0 = previous })
    #expect(try store.read() == next)
}

@Test func `review dates`() throws {
    let date = try #require(Calendar.current.date(byAdding: .day, value: 10, to: now))
    var plan = Household()
    var batch = Batch(item: water, place: "Home", expires: ExpirationDay(date), amount: 1, date: now)
    let en = AppLocale(language: .english, region: "001")
    plan.inventory.batches = [batch]
    let reminder = try #require(InventoryReminders.nextExpiry(plan, after: now))
    #expect(ExpirationDay(reminder).inclusiveDays(from: now) == 5)
    #expect(batch.attention(at: reminder, interval: 30, app: en) == "Expires soon")
    let midnight = Calendar.current.startOfDay(for: reminder)
    #expect(batch.attention(at: midnight.addingTimeInterval(-1), interval: 30, app: en) == nil)
    #expect(batch.attention(at: midnight, interval: 30, app: en) == "Expires soon")
    plan.stocks[.medicine] = Stock(amount: 1, person: 0, expires: batch.expires, updated: now)
    #expect(plan.reviewCategories(at: midnight.addingTimeInterval(-1)).isEmpty)
    #expect(plan.reviewCategories(at: reminder) == [.medicine])
    #expect(batch.attention(at: date, interval: 30, app: en) == "Expires soon")
    #expect(batch.attention(at: date.addingTimeInterval(90000), interval: 30, app: en) == "Expired")
    batch.expires = nil
    #expect(batch.attention(at: date, interval: 7, app: en) == "Review overdue")
}

/// Draw with the processor. `ImageRenderer.uiImage` waits two seconds for the graphics chip and then has no pixels.
@MainActor private func snapshot(_ view: some View) -> Data? {
    var png: Data?
    ImageRenderer(content: view).render { size, draw in
        png = UIGraphicsImageRenderer(size: size).pngData { context in
            context.cgContext.translateBy(x: 0, y: size.height)
            context.cgContext.scaleBy(x: 1, y: -1)
            draw(context.cgContext)
        }
    }
    return png
}

@Test(arguments: AppLanguage.allCases)
@MainActor func `international inventory`(_ language: AppLanguage) throws {
    let app = AppLocale(language: language, region: "DE")
    #expect(app.quantity(1.125).stockNumber(app) == 1.125)
    #expect("0.0001".stockNumber(app) == nil)
    #expect(AppLanguage.guideLanguages.contains(app.guides.language))
    #expect(Bundle.main.url(forResource: language.rawValue, withExtension: "lproj") != nil)
    if language != .english { #expect(app.text("Shopping list") != "Shopping list") }
    var plan = Household()
    plan.inventory.batches = [Batch(item: water, place: "Test", expires: nil, amount: 0)]
    plan.stocks[.water] = Stock(amount: 0, person: 1, expires: nil)
    let report = plan.report(at: now)
    #expect(report.known.first?.days == 0)
    let view = SupplySummary(report: report, target: 3).environment(\.appLocale, app).dynamicTypeSize(.accessibility5)
    let host = UIHostingController(rootView: view)
    let narrow = host.sizeThatFits(in: CGSize(width: 288, height: 3000))
    #expect(narrow.width <= 288 && narrow.height > 100)
    let png = try #require(snapshot(view.frame(width: 288).padding().background(Color.white).environment(\.colorScheme, .light)))
    Attachment.record(png, named: "Supplies-\(language.rawValue).png")
    let dark = SupplySummary(report: report, target: 3)
        .environment(\.appLocale, app).dynamicTypeSize(.large)
        .frame(width: 288).padding().background(Color.black).environment(\.colorScheme, .dark)
    let darkImage = try #require(snapshot(dark))
    Attachment.record(darkImage, named: "Dark-\(language.rawValue).png")
}

@Test(arguments: [1, 2])
@MainActor func `legacy precision only normalizes on read`(_ version: Int) throws {
    let old = #"""
    {"city":"Test","people":1,"pets":1,"contact":"","window":"","hours":6,"fallback":"","points":[],"history":[],
    "stocks":["water",{"amount":1.0000001,"person":1.9999999,"pet":0.5000001,"updated":0},
    "cash",{"amount":20.0000001,"person":1.0000001,"pet":0,"updated":0,"currency":"EUR"}],
    "otherCash":{"GEL":{"amount":3.9999999,"person":1.0000001,"updated":0}}}
    """#
    let source = version == 1 ? old : #"{"version":2,"plan":\#(old)}"#
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let store = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    let payload = try #require(AES.GCM.seal(Data(source.utf8), using: store.key).combined)
    let row = EncryptedPlan(payload: payload)
    store.context.insert(row)
    try store.context.save()
    let plan = try store.read()
    #expect(row.payload == payload)
    #expect(!store.context.hasChanges)
    #expect(plan.inventory.batches.first?.amount == 1)
    #expect(plan.stocks[.water]?.person == 2)
    #expect(plan.stocks[.water]?.pet == 0.5)
    #expect(plan.cash(in: "EUR")?.amount == 20)
    #expect(plan.cash(in: "GEL")?.amount == 4)
    try store.write(plan)
    #expect(try Vault(context: ModelContext(container), key: store.key).read() == plan)
    let tinyRate = source.replacingOccurrences(of: "1.9999999", with: "0.0000001")
    let review = try JSONDecoder().decode(PlanSnapshot.self, from: Data(tinyRate.utf8)).plan
    #expect(review.stocks[.water]?.legacyRateNeedsReview == true)
    #expect(!review.report(at: now).known.contains { $0.resource == .water })
    #expect(try PlanBackup(review).file.count > 0)
    let invalid = source.replacingOccurrences(of: "1.0000001", with: "1.0000003")
    #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: Data(invalid.utf8)) }
    var current = plan
    current.stocks[.cash]?.amount = 1.0000001
    #expect(!current.valid)
    #expect("1.0000001".stockNumber(AppLocale(language: .english, region: "001")) == nil)
}

@Test func `rate review survives reverting counts and reopening`() throws {
    var plan = Household()
    plan.members.append(Member())
    plan.pets = [Pet()]
    plan.inventory.batches = [Batch(item: water, place: "", expires: nil, amount: 10)]
    plan.stocks[.water] = Stock(amount: 0, person: 1, expires: nil)
    let confirmed = plan.rates([1, 3, 1])
    plan.inventory.individual[.water] = confirmed
    #expect(plan.report(at: now).known.first?.days == 2)
    let second = plan.members.removeLast()
    plan.members.append(second)
    let bytes = try JSONEncoder().encode(PlanSnapshot(plan: plan))
    plan = try JSONDecoder().decode(PlanSnapshot.self, from: bytes).plan
    #expect(plan.report(at: now).known.isEmpty)
    #expect(plan.inventory.individual[.water]?.rates == confirmed.rates)
    plan.inventory.individual[.water] = confirmed
    #expect(plan.report(at: now).known.first?.days == 2)
    let pet = plan.pets.removeLast()
    plan.pets.append(pet)
    #expect(plan.report(at: now).known.isEmpty)
}

@Test func `linked purchases only cover their own quantity`() throws {
    var plan = Household()
    plan.stocks[.water] = Stock(amount: 0, person: 2, expires: nil)
    plan.inventory.batches = [Batch(item: water, place: "", expires: nil, amount: 0)]
    var priced = try #require(plan.inventory.shopping(plan.report(at: now)).first)
    priced.cost = 5
    priced.currency = "EUR"
    plan.inventory.purchases = [priced, Purchase(item: water, amount: 1)]
    plan.inventory.target = 7
    let rows = plan.inventory.shopping(plan.report(at: now))
    #expect(rows.map(\.amount) == [6, 1, 8])
    #expect(rows.first == priced)
    var extra = try #require(rows.last)
    extra.bought = true
    plan.inventory.purchases.append(extra)
    #expect(plan.valid)
    #expect(plan.inventory.suggestions(plan.report(at: now)).isEmpty)
    try plan.inventory.receive(extra.id, place: "", expires: nil)
    #expect(plan.inventory.suggestions(plan.report(at: now)).isEmpty)
    plan.inventory.purchases[0].amount = 5.999
    #expect(plan.inventory.suggestions(plan.report(at: now)).first?.amount == 0.001)
    plan.inventory.target = 1
    #expect(plan.inventory.shopping(plan.report(at: now)) == plan.inventory.purchases)
}

@Test(arguments: ["EG", "IR", "BD", "DE", "US"])
func `independent format region round trips decimal digits`(_ region: String) {
    var app = AppLocale(language: .english, region: "001")
    app.formatRegion = region
    for value in [0, 1.125, 12345.678, 1_000_000_000] {
        #expect(app.quantity(value).stockNumber(app) == value)
    }
    #expect("١٢".stockNumber(app) == 12)
    #expect("۱۲".stockNumber(app) == 12)
    #expect("١٬٠٠٠".stockNumber(app) == nil)
    #expect("²".stockNumber(app) == nil)
}

@Test(arguments: ["Europe/Berlin", "America/New_York", "Pacific/Auckland"])
func `warning date includes expiry across local midnight`(_ identifier: String) throws {
    let zone = try #require(TimeZone(identifier: identifier))
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let expiry = try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 30, hour: 12)))
    let day = ExpirationDay(expiry, zone: zone)
    let warning = try #require(day.warningDate(in: zone))
    let midnight = calendar.startOfDay(for: warning)
    #expect(day.inclusiveDays(from: midnight.addingTimeInterval(-1), zone: zone) == 8)
    #expect(day.inclusiveDays(from: midnight, zone: zone) == 7)
    var plan = Household()
    plan.inventory.batches = [Batch(item: water, place: "", expires: day, amount: 1)]
    #expect(InventoryReminders.nextExpiry(plan, after: midnight, zone: zone) == warning)
    #expect(day.inclusiveDays(from: warning, zone: zone) == 7)
    #expect(InventoryReminders.nextExpiry(plan, after: warning, zone: zone) == expiry)
    #expect(InventoryReminders.nextExpiry(plan, after: expiry, zone: zone) == nil)
}

@Test @MainActor func `file restore rolls back a rejected save and reopens on a new installation`() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "plan.luchina")
    var original = Household()
    original.city = "Source"
    original.inventory.batches = [Batch(item: water, place: "Shelf", expires: nil, amount: 7)]
    let backup = try PlanBackup(original)
    try backup.file.write(to: file, options: .atomic)
    let verified = try await PlanBackup.read(file, code: backup.recoveryCode).plan
    #expect(verified == original)

    let key = SymmetricKey(size: .bits256)
    func open(_ name: String, writable: Bool = true) throws -> Vault {
        let config = ModelConfiguration(url: folder.appending(path: name), allowsSave: writable, cloudKitDatabase: .none)
        let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return Vault(context: context, key: key)
    }

    var previous = Household()
    previous.city = "Destination"
    try open("old.store").write(previous)
    let denied = try open("old.store", writable: false)
    let row = try #require(denied.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
    let payload = row.payload
    let session = Session()
    let app = AppLocale(language: .english, region: "001")
    await session.unlock(app) { _ in denied }
    #expect(session.household == previous)
    #expect(verified.valid)
    #expect(!session.update { $0 = verified })
    #expect(session.error != nil)
    #expect(!denied.context.hasChanges)
    #expect(row.payload == payload)
    #expect(session.household == previous)
    session.lock()
    #expect(try open("old.store").read() == previous)
    await session.unlock(app) { _ in try open("new.store") }
    #expect(session.household?.members.count == 1 && session.household?.city.isEmpty == true)
    #expect(session.update { $0 = verified })
    session.lock()
    #expect(try open("new.store").read() == original)
}
