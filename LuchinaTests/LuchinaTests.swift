import CryptoKit
import Foundation
import LocalAuthentication
@testable import Luchina
import SwiftData
import Testing

@Test func `household recalculates with pets and expiration`() throws {
    var plan = Household()
    let now = Date.now
    plan.stocks[.water] = Stock(amount: 18, person: 2, pet: nil, expires: nil)
    #expect(plan.report(at: now).minimum == nil)
    #expect(plan.report(at: now).known.first?.days == 9)
    plan.members.append(Member())
    plan.pets = [Pet()]
    #expect(plan.report(at: now).known.isEmpty)
    plan.stocks[.water]?.pet = 1
    #expect(plan.report(at: now).known.first?.days == 3)
    plan.stocks[.water]?.expires = ExpirationDay(now)
    #expect(plan.report(at: now).known.first?.days == 1)
    let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: now))
    #expect(plan.report(at: tomorrow).known.first?.days == 0)
}

@Test func `card search is local and does not invent instructions`() {
    let app = AppLocale(language: .russian, region: "GE")
    #expect(Guide.matching("ПОЖАР!", in: app).first?.sources.first?.url.host == "112.gov.ge")
    #expect(Guide.matching("семья связь", in: app).count == 1)
    #expect(Guide.matching("дозировка", in: app).isEmpty)
    #expect(Guide.matching("", in: app).count == Guide.catalog(app).count)
}

@Test func `localized numbers`() {
    #expect("41,75".number(in: Locale(identifier: "de-DE")) == 41.75)
    #expect("-0.25".number(in: Locale(identifier: "en-US")) == -0.25)
    #expect("nan".number(in: Locale(identifier: "en-US")) == nil)
    #expect("infinity".number(in: Locale(identifier: "en-US")) == nil)
    #expect("2,0.0".number(in: Locale(identifier: "en-US")) == nil)
}

@Test @MainActor func `encrypted snapshot survives reopen and rejects damage`() throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let key = SymmetricKey(size: .bits256)
    let store = Vault(context: ModelContext(container), key: key)
    var plan = try store.read()
    plan.city = "Тбилиси"
    plan.points = [MeetingPoint(name: "Ворота парка")]
    try store.write(plan)
    plan.history.append(CheckIn(kind: .help, place: "Дома", created: Date(timeIntervalSince1970: 42)))
    try store.write(plan)
    let fresh = Vault(context: ModelContext(container), key: key)
    #expect(try fresh.read() == plan)
    let records = try fresh.context.fetch(FetchDescriptor<EncryptedPlan>())
    #expect(records.count == 1)
    let row = try #require(records.first)
    #expect(row.payload.range(of: Data(plan.city.utf8)) == nil)
    let wrongKey = Vault(context: fresh.context, key: SymmetricKey(size: .bits256))
    #expect(throws: (any Error).self) { try wrongKey.read() }
    row.payload[0] ^= 1
    #expect(throws: (any Error).self) { try fresh.read() }
}

@Test @MainActor func `canceling unlock leaves the session locked without a shared error`() async {
    let app = AppLocale(language: .russian, region: "GE")
    let session = Session()
    for code in [LAError.Code.userCancel, .systemCancel, .appCancel] {
        await session.unlock(app) { _ in throw LAError(code) }
        #expect(session.household == nil)
        #expect(!session.opening)
        #expect(session.error == nil)
    }
}

@Test @MainActor func `a canceled retry clears the prior failure and permits another unlock`() async throws {
    let app = AppLocale(language: .english, region: "AU")
    let session = Session()
    await session.unlock(app) { _ in throw LAError(.authenticationFailed) }
    #expect(session.error != nil)
    #expect(session.household == nil)

    await session.unlock(app) { _ in throw CancellationError() }
    #expect(session.error == nil)
    #expect(!session.opening)
    #expect(session.household == nil)

    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let store = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    var plan = Household()
    plan.city = "Sydney"
    try store.write(plan)
    await session.unlock(app) { _ in store }
    #expect(session.household == plan)
    #expect(session.error == nil)
}
