import CryptoKit
import Foundation
@testable import Luchina
import PDFKit
import SwiftData
import Testing

@Suite struct CommunicationTests {
    private let app = AppLocale(language: .english, region: "001")
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let note = ContactEntry(person: "Recipient-A", channel: "SMS", body: "Private draft A")
    private let slot = RadioSlot(window: ContactWindow(zone: "UTC", method: "Test channel"), backup: "Call B")

    @Test(arguments: AppLanguage.allCases)
    func composeAndFindLibrary(_ language: AppLanguage) throws {
        let local = app.with(language)
        var draft = ShortUpdate(sender: "Sender", time: now, needs: "Water", next: now, language: language)
        #expect(!draft.valid)
        draft.status = .help
        #expect(!draft.valid)
        draft.next = now.addingTimeInterval(3600)
        #expect(draft.valid)
        let text = draft.message(app)
        for word in ["Sender", "Water", StatusKind.help.title(local), local.timestamp(now), local.timestamp(now.addingTimeInterval(3600))] {
            #expect(text.contains(word))
        }
        #expect(text.components(separatedBy: "UTC").count == 3)
        let id = "shared-offline-library"
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let query = try #require(SearchTerms.bundled[id]?[language.rawValue]?.exact?.first)
        #expect(GuideSearch(local, library: library).find(query).first?.id == id)
        let catalog = Guide.catalog(local, library: library)
        let shared = try #require(catalog.first { $0.id == id })
        #expect(shared.language == language && shared.steps.count == 6)
        for index in shared.steps.indices {
            #expect(!shared.spokenStep(index).trimmed.isEmpty)
        }
        let missing = GuideLibrary(files: GuideLibrary.bundledFiles.filter { $0.key != id }, withdrawals: GuideLibrary.bundledWithdrawals)
        for parent in ["offline-library", "local-network"] {
            let guide = try #require(catalog.first { $0.id == parent })
            #expect(guide.related(at: 0, in: local, library: library).contains { $0.id == id })
            #expect(!guide.related(at: 0, in: local, library: missing).contains { $0.id == id })
        }
    }

    @Test func individualDraftsSurviveInterruptionAndDoNotClaimDelivery() throws {
        let other = note.retry()
        var book = CommunicationBook(log: [note, other])
        try book.begin(note, at: now)
        #expect(book.log[0].state == .review)
        #expect(throws: VaultError.self) { try book.begin(note, at: now) }
        let restored = try JSONDecoder().decode(CommunicationBook.self, from: JSONEncoder().encode(book))
        #expect(restored.valid && restored.log[0].state == .review)
        try book.finish(note.id, result: .cancelled)
        #expect(book.log == [note, other])
        try book.begin(note, at: now)
        try book.finish(note.id, result: .submitted)
        #expect(book.log[0].state == .waiting && book.log[0].attempt == now)
        #expect(book.log[0].replyDate == nil && book.log[1] == other)
        #expect(throws: VaultError.self) { try book.finish(note.id, result: .cancelled) }
        try book.begin(other, at: now)
        try book.finish(other.id, result: .failed)
        let retry = book.log[1].retry()
        #expect(book.log[1].state == .failed && retry.id != other.id && retry.state == .queued && retry.attempt == nil)
        #expect(retry.body == other.body && retry.person == other.person)
        book.log[0].state = .replied
        #expect(!book.valid)
        book.log[0].replyDate = now
        book.log[0].reply = "Confirmed"
        #expect(book.valid)
        book.log.append(other)
        #expect(!book.valid)
    }

    @Test func cancellationsAndSchedule() throws {
        var alert = AlertEntry(source: "Authority", area: "Area A", date: now, body: "Notice")
        #expect(alert.valid)
        alert.cancelled = now.addingTimeInterval(-60)
        #expect(!alert.valid)
        alert.cancellationSource = "Notice B"
        #expect(!alert.valid)
        alert.cancelled = now.addingTimeInterval(60)
        #expect(alert.valid)
        var later = RadioSlot(window: ContactWindow(hour: 22, zone: "UTC", method: "Main B"), backup: "Alt B")
        var book = CommunicationBook(alerts: [alert], sessions: [later, slot])
        let date = try Date("2026-12-31T20:10:00Z", strategy: .iso8601)
        #expect(book.upcoming(at: date).first == slot)
        #expect(book.upcoming(at: date.addingTimeInterval(20 * 60)).first == later)
        later.window.zone = "Unavailable"
        book.sessions = [later, slot]
        #expect(book.valid && book.upcoming(at: date).last == later)
        book.sessions[0].backup = " "
        #expect(!book.valid)
    }

    @MainActor @Test func onlySelectedFieldsReachPaper() throws {
        var plan = Household()
        plan.contacts = [TrustedContact(name: "Taylor", phone: "123"), TrustedContact(name: "Excluded", phone: "456")]
        plan.communication = CommunicationBook(log: [note], alerts: [AlertEntry(source: "Agency", area: "Zone", body: "Private alert")], sessions: [slot])
        var selection = PaperSelection(plan, app: app, communication: true)
        #expect(selection.contacts.isEmpty && selection.windows.isEmpty && selection.members.isEmpty && selection.radioSlots.isEmpty)
        selection.contacts.insert(plan.contacts[0].id)
        selection.messageRules = "Repeat twice"
        selection.radioSlots.insert(slot.id)
        for format in PaperFormat.allCases {
            let card = PaperPlan(plan: plan, selection: selection, format: format, app: app)
            let pdf = try #require(PDFDocument(data: card.pdf()))
            let text = try #require(pdf.string).split(whereSeparator: \.isWhitespace).joined(separator: " ")
            for line in ["Taylor", "123", "Test channel", "Call B", "Repeat twice"] { #expect(text.contains(line)) }
            for line in ["Excluded", "Private", "Recipient-A"] { #expect(!text.contains(line)) }
        }
        let full = PaperPlan(plan: plan, selection: PaperSelection(plan, app: app), format: .a4, app: app)
        #expect(!full.blocks.flatMap(\.lines).contains { $0.contains("Test channel") })
    }

    @Test func sourceLimitsAndIndependentWorksheets() throws {
        var plan = Household()
        plan.outagePlan = StoredPowerPlan(capacity: "750")
        var kit = StoredPowerPlan(capacity: "200", charge: "100", reserve: "20", rated: "100", surge: "150", lower: "75", upper: "90")
        kit.appliances = [.init(name: "Router", watts: "5", start: "6", hours: "24"), .init(name: "Radio", watts: "10", start: "10", hours: "12")]
        plan.communication.power = kit
        #expect(plan.outagePlan?.capacity == "750")
        let estimate = try #require(plan.communication.power?.estimate(in: app.locale))
        #expect(estimate.whPerDay == 240 && estimate.shortestHours == 12)
        kit.surge = "9"
        kit.rated = "8"
        let overload = try #require(kit.estimate(in: app.locale))
        #expect(overload.shortestHours == nil)
        kit.charge = ""
        #expect(kit.estimate(in: app.locale) == nil)
    }

    @MainActor @Test func privateRecordsStayOnDeviceAndRejectInvalidUpdates() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
        let vault = Vault(context: ModelContext(store), key: SymmetricKey(size: .bits256))
        let session = Session()
        let original = Household()
        try vault.write(original)
        await session.unlock(app) { _ in vault }
        #expect(PlanSnapshot(plan: original).version == 8)
        #expect(session.changeBook { $0.log.append(note) })
        let plan = try vault.read()
        #expect(plan.history.isEmpty && plan.communication.log == [note])
        #expect(plan.revision == original.revision)
        let snapshot = PlanSnapshot(plan: plan)
        #expect(snapshot.version == 9)
        let data = try JSONEncoder().encode(snapshot)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["version"] = 8
        let damaged = try JSONSerialization.data(withJSONObject: object)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: damaged) }
        let backup = try PlanBackup(plan)
        let opened = try PlanBackup.open(backup.file, code: backup.recoveryCode)
        #expect(opened.plan.privateBook == nil)
        #expect(!session.changeBook { $0.log.append(note) })
        #expect(try vault.read() == plan)
        let row = try #require(vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        let last = row.payload
        #expect(!session.update(reserve: PlanBackup.limit) { $0.communication.log[0].body = "New draft" })
        #expect(row.payload == last && session.household == plan)
        session.hide()
        #expect(!session.changeBook { $0.log = [] })
        session.lock()
        #expect(!session.changeBook { $0.log = [] })
        await session.unlock(app) { _ in vault }
        #expect(session.household == plan)
        #expect(session.restore(opened))
        #expect(session.household?.privateBook == nil)
        #expect(try vault.read().privateBook == nil)
    }
}
