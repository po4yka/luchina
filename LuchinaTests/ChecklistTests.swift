import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import Luchina

@MainActor struct ChecklistTests {
    private let english = AppLocale(language: .english, region: "GE")

    private func vault() throws -> Vault {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
        return Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    }

    private func list(_ id: String) throws -> Checklist { try #require(ChecklistCatalog.current().first { $0.id == id }) }

    @Test func `the build has the six lists with text in English and Russian`() {
        let lists = ChecklistCatalog.current()
        #expect(lists.map(\.id) == ["leaving-home", "power-cut", "storm", "emergency-bag", "home-safety", "family-communication"])
        #expect(lists.filter(\.isPublic).map(\.id) == [ChecklistCatalog.leavingHome])
        for language in [AppLanguage.english, .russian] {
            #expect(lists.allSatisfy { list in
                ([list.title, list.note.text] + list.groups.map(\.title) + list.items.map(\.text)).allSatisfy { $0[language.rawValue]?.isEmpty == false }
            })
        }
    }

    @Test func `a withdrawn guide removes its items and a list without its note`() throws {
        let bag = try list("emergency-bag"), home = try list("home-safety")
        #expect(bag.supported(by: []) == nil)
        let all = Set(home.guideIDs)
        #expect(home.supported(by: all.subtracting(["carbon-monoxide-prevention"])) == nil)
        let leaving = try list(ChecklistCatalog.leavingHome)
        let reduced = try #require(leaving.supported(by: Set(leaving.guideIDs).subtracting(["go-bag"])))
        #expect(!reduced.items.contains { $0.id == "medicines" } && reduced.items.contains { $0.id == "people" })
    }

    @Test func `only the list for now shows marks with a locked plan`() throws {
        let leaving = try ChecklistState(list: list(ChecklistCatalog.leavingHome), plan: nil, publicMarks: ["people": .done, "removed-item": .done])
        #expect(leaving.canMark && leaving.remaining == leaving.list.items.count - 1)
        let bag = try ChecklistState(list: list("emergency-bag"), plan: nil, publicMarks: ["water": .done])
        #expect(!bag.canMark && bag.remaining == nil && !bag.hasMarks)
        #expect(!english.detail(bag).contains("Items left"))
    }

    @Test func `marks and own items count and do not change the supplies`() throws {
        var plan = Household()
        let before = plan
        plan[checklist: "emergency-bag"].marks = ["water": .done, "baby": .skipped]
        plan[checklist: "emergency-bag"].own = [OwnChecklistItem(text: "Toy")]
        let state = try ChecklistState(list: list("emergency-bag"), plan: plan, publicMarks: [:])
        #expect(state.remaining == state.list.items.count - 1)
        #expect(plan.stocks == before.stocks && plan.inventory == before.inventory && Agreement(plan).matches(Agreement(before)))
        plan[checklist: "emergency-bag"].checked = .now
        plan[checklist: "emergency-bag"].clearMarks()
        let record = plan[checklist: "emergency-bag"]
        #expect(record.marks.isEmpty && record.own.map(\.text) == ["Toy"] && record.own[0].mark == nil && record.checked != nil)
    }

    @Test func `reading a list creates no record and wrong records are invalid`() {
        var plan = Household()
        _ = plan[checklist: "home-safety"]
        #expect(plan.checklists == nil && plan.valid)
        plan.checklists = [ChecklistRecord(id: "a"), ChecklistRecord(id: "a")]
        #expect(!plan.valid)
        plan.checklists = [ChecklistRecord(id: "a", own: [OwnChecklistItem(text: "  ")])]
        #expect(!plan.valid)
        plan.checklists = [ChecklistRecord(id: "a", own: [OwnChecklistItem(text: String(repeating: "x", count: 201))])]
        #expect(!plan.valid)
    }

    @Test func `only a plan with checklists uses version 10`() throws {
        func text(_ plan: Household) throws -> String { String(decoding: try JSONEncoder().encode(PlanSnapshot(plan: plan)), as: UTF8.self) }
        func open(_ text: String) throws -> Household { try JSONDecoder().decode(PlanSnapshot.self, from: Data(text.utf8)).plan }
        var plan = Household()
        plan.city = "Test"
        let old = try text(plan)
        #expect(old.contains(#""version":8"#))
        #expect(try open(old) == plan)
        #expect(throws: (any Error).self) { try open(old.replacingOccurrences(of: #""version":8"#, with: #""version":10"#)) }
        plan[checklist: "home-safety"].marks = ["exits": .done]
        for book in [nil, CommunicationBook()] {
            plan.privateBook = book
            let saved = try text(plan)
            #expect(saved.contains(#""version":10"#))
            #expect(try open(saved) == plan)
            // An older app does not know the checklists, so it must not get them in an older envelope.
            for version in [7, 8, 9] {
                #expect(throws: (any Error).self) { try open(saved.replacingOccurrences(of: #""version":10"#, with: #""version":\#(version)"#)) }
            }
        }
        let backup = try PlanBackup(plan)
        let restored = try PlanBackup.open(backup.file, code: backup.recoveryCode).plan
        #expect(restored.checklists == plan.checklists && restored.privateBook == nil)
    }

    @Test func `marks stay after a lock and a failed save keeps the old marks`() async throws {
        let store = try vault()
        let session = Session()
        await session.unlock(english) { _ in store }
        #expect(session.update { $0[checklist: "home-safety"].marks["exits"] = .done })
        #expect(!session.update { $0[checklist: "home-safety"].own.append(OwnChecklistItem(text: "")) })
        #expect(session.household?[checklist: "home-safety"].own.isEmpty == true)
        session.lock()
        #expect(session.household == nil)
        await session.unlock(english) { _ in store }
        #expect(session.household?[checklist: "home-safety"].marks == ["exits": .done])
    }

    @Test func `the public file has only item IDs and a mark does not replace a damaged file`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ChecklistStore(folder: folder)
        try store.set(.done, item: "bag", in: "leaving-home")
        #expect(ChecklistStore(folder: folder).marks == ["leaving-home": ["bag": .done]])
        let file = folder.appending(path: "Data.json")
        #expect(String(decoding: try Data(contentsOf: file), as: UTF8.self) == #"{"leaving-home":{"bag":"done"}}"#)
        let damaged = Data("no".utf8)
        try damaged.write(to: file)
        let second = ChecklistStore(folder: folder)
        #expect(second.damaged && second.marks.isEmpty)
        #expect(throws: (any Error).self) { try second.set(.done, item: "bag", in: "leaving-home") }
        #expect(try Data(contentsOf: file) == damaged)
        try second.clear("leaving-home")
        #expect(!second.damaged)
        try second.set(.skipped, item: "bag", in: "leaving-home")
        #expect(ChecklistStore(folder: folder).marks == ["leaving-home": ["bag": .skipped]])
    }

    @Test func `a check becomes due after its own interval or the interval of the supplies`() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let checked = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 14, minute: 35)))
        var plan = Household()
        plan.inventory.reviewDays = 30
        #expect(plan.nextCheck("home-safety", in: zone) == nil && InventoryReminders.nextExpiry(plan, after: checked, zone: zone) == nil)
        plan[checklist: "home-safety"].checked = checked
        #expect(plan.nextCheck("home-safety", in: zone) == calendar.date(from: DateComponents(year: 2026, month: 3, day: 31, hour: 9)))
        plan[checklist: "emergency-bag"].checked = checked
        plan[checklist: "emergency-bag"].interval = 1
        let first = try #require(plan.nextCheck("emergency-bag", in: zone))
        #expect(first == calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 9)))
        #expect(InventoryReminders.nextExpiry(plan, after: checked, zone: zone, lists: []) == nil)
        // One reminder uses the nearest date. After it, the next list has its turn.
        #expect(InventoryReminders.nextExpiry(plan, after: checked, zone: zone) == first)
        #expect(InventoryReminders.nextExpiry(plan, after: first, zone: zone) == plan.nextCheck("home-safety", in: zone))
    }

    @Test func `only saved checks are due and the readiness line follows them`() throws {
        let now = Date.now, day = 86400.0
        func line(_ plan: Household?) -> ReadinessLine { ReadinessFacts(plan: plan).lines(english, at: now).first { $0.id == .checklists }! }
        var plan = Household()
        plan.inventory.reviewDays = 30
        #expect(line(nil).state == .unknown && line(plan).state == .info)
        plan[checklist: "home-safety"].marks = ["exits": .done]
        #expect(line(plan).state == .info)
        plan[checklist: "home-safety"].checked = now - 10 * day
        #expect(line(plan).state == .good && plan.dueChecks(ChecklistCatalog.current(), at: now).isEmpty)
        plan[checklist: "home-safety"].checked = now - 32 * day
        #expect(line(plan).state == .attention && plan.dueChecks(ChecklistCatalog.current(), at: now).map(\.id) == ["home-safety"])
        plan[checklist: "home-safety"].interval = 90
        #expect(line(plan).state == .good)
        // The clock was wrong, so the age of the check is not known.
        plan[checklist: "home-safety"].checked = now + 10 * day
        let state = try ChecklistState(list: list("home-safety"), plan: plan, publicMarks: [:])
        #expect(line(plan).state == .attention && english.detail(state).contains("Time to check again"))
    }

    @Test func `the shopping list gets only new things from items without a mark`() throws {
        var plan = Household()
        func missing() throws -> [String] {
            try ChecklistState(list: list("emergency-bag"), plan: plan, publicMarks: [:]).missing(english.checklist).map(\.name)
        }
        let all = try missing()
        #expect(all.contains("Whistle") && all.contains("Nappies") && Set(all).count == all.count)
        plan[checklist: "emergency-bag"].marks = ["baby": .skipped, "first-aid": .done]
        #expect(try !missing().contains("Nappies") && !missing().contains("First aid kit"))
        let whistle = StockItem(name: "Whistle", group: .equipment, unit: .piece)
        plan.inventory.purchases = [Purchase(item: whistle, amount: 1)]
        #expect(plan.valid)
        #expect(try !missing().contains("Whistle"))
        let russian = AppLocale(language: .russian, region: "GE")
        let translated = try ChecklistState(list: list("emergency-bag"), plan: plan, publicMarks: [:]).missing(russian.checklist).map(\.name)
        #expect(translated.contains("Мыло") && !translated.contains("Свисток"))
        plan.inventory.purchases = []
        plan.inventory.batches = [Batch(item: whistle, place: "Home", expires: nil, amount: 1, date: .now)]
        #expect(try !missing().contains("Whistle"))
        for item in ChecklistCatalog.current().flatMap(\.items).flatMap({ $0.buy ?? [] }) {
            #expect(Purchase(item: StockItem(name: english.checklist(item.text), group: item.group, unit: .piece), amount: 1).valid)
        }
    }

    @Test func `only a plan with an interval uses version 11`() throws {
        var plan = Household()
        plan[checklist: "storm"].interval = 90
        let saved = String(decoding: try JSONEncoder().encode(PlanSnapshot(plan: plan)), as: UTF8.self)
        #expect(saved.contains(#""version":11"#))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: Data(saved.utf8)).plan == plan)
        for version in [9, 10] {
            let relabeled = saved.replacingOccurrences(of: #""version":11"#, with: #""version":\#(version)"#)
            #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: Data(relabeled.utf8)) }
        }
        let backup = try PlanBackup(plan)
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan.checklists == plan.checklists)
        plan[checklist: "storm"].interval = 0
        #expect(!plan.valid)
    }
}
