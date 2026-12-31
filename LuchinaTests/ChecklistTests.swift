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

    @Test func `the build has the four lists with text in English and Russian`() {
        let lists = ChecklistCatalog.current()
        #expect(lists.map(\.id) == ["leaving-home", "emergency-bag", "home-safety", "family-communication"])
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
}
