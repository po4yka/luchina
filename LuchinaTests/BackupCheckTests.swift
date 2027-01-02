import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import SwiftUI
import Testing
import UIKit

private let english = AppLocale(language: .english, region: "001")
private let start = Date(timeIntervalSince1970: 1_800_000_000)

@MainActor private final class Plan {
    let context: ModelContext
    let key = SymmetricKey(size: .bits256)
    let session = Session()
    let settings: UserDefaults
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let suite = UUID().uuidString

    init() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        context = try ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config))
        settings = try #require(UserDefaults(suiteName: suite))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var plan = Household()
        plan.members[0].name = "Synthetic Ann"
        plan.points = [MeetingPoint(name: "Synthetic square", updated: start)]
        try Vault(context: context, key: key).write(plan)
        await unlock()
        try addDocument("Synthetic passport")
    }

    isolated deinit {
        settings.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: folder)
    }

    func unlock() async { await session.unlock(english) { _ in Vault(context: self.context, key: self.key) } }

    func addDocument(_ name: String) throws {
        let pdf = try DocumentPDF(UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400)).pdfData { $0.beginPage() })
        var item = FamilyDocument(pdf, at: start)
        item.name = name
        #expect(try session.update(files: [item.id: item.seal(pdf.data)]) { $0.documents = ($0.documents ?? []) + [item] })
    }

    func bytes() throws -> [Data] {
        let store = ModelContext(context.container)
        return try store.fetch(FetchDescriptor<EncryptedPlan>()).map(\.payload) +
            store.fetch(FetchDescriptor<StoredFile>(sortBy: [SortDescriptor(\.id)])).flatMap { [$0.id.data, $0.payload] }
    }

    func export() async throws -> (url: URL, backup: PlanBackup) {
        let plan = try #require(session.household)
        let backup = try await PlanBackup(plan, files: session.files(of: plan), at: start)
        return try (write(backup.file), backup)
    }

    func write(_ data: Data) throws -> URL {
        let url = folder.appending(path: UUID().uuidString)
        try data.write(to: url)
        return url
    }

    func check(_ url: URL, _ code: String, at date: Date = start) async throws -> CheckedBackup? {
        try await session.check(url, code: code, at: date, in: settings)
    }

    var last: BackupCheck? { BackupCheck.last(in: settings) }
}

@Suite @MainActor struct BackupCheckTests {
    @Test func `a check verifies the file and changes no byte of the plan`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        BackupCheck.saved(backup.identity, at: start, in: plan.settings)
        let (before, household) = try (plan.bytes(), plan.session.household)
        #expect(before.count == 3)
        let checked = try #require(await plan.check(url, backup.recoveryCode))
        #expect(checked.created == start && checked.fileFormat == 2 && checked.planFormat == 8 && checked.plan.documents?.count == 1)
        #expect(plan.last == BackupCheck(date: start, isNewest: true))
        #expect(try plan.bytes() == before && plan.session.household == household)
        #expect(try #require(household).differences(from: checked.plan).allSatisfy(\.isSame))
    }

    @Test func `a wrong key and a damaged file record nothing and change nothing`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        let before = try plan.bytes()
        var damaged = backup.file
        damaged[damaged.count - 1] ^= 1
        let other = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0).base64EncodedString() }
        let attempts = try [(url, other), (url, "synthetic"), (plan.write(damaged), backup.recoveryCode),
                            (plan.write(backup.file.dropLast()), backup.recoveryCode), (plan.folder.appending(path: "missing"), backup.recoveryCode)]
        for (file, code) in attempts {
            await #expect(throws: (any Error).self) { try await plan.check(file, code) }
        }
        #expect(plan.last == nil)
        #expect(try plan.bytes() == before)
    }

    @Test func `a cancelled check records nothing`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        let before = try plan.bytes()
        let task = Task { try await plan.check(url, backup.recoveryCode) }
        task.cancel()
        #expect(try await task.value == nil)
        #expect(plan.last == nil)
        #expect(try plan.bytes() == before)
    }

    @Test func `a lock during a check hides the result also after the next unlock`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        let before = try plan.bytes()
        let task = Task { try await plan.check(url, backup.recoveryCode) }
        await Task.yield()
        plan.session.lock()
        await plan.unlock()
        #expect(plan.session.household != nil)
        #expect(try await task.value == nil)
        #expect(plan.last == nil)
        #expect(try plan.bytes() == before)
        plan.session.lock()
        #expect(try await plan.check(url, backup.recoveryCode) == nil)
        #expect(plan.last == nil)
    }

    @Test func `a check of another file does not count for the newest backup`() async throws {
        let plan = try await Plan()
        let old = try await plan.export()
        BackupCheck.saved(old.backup.identity, at: start, in: plan.settings)
        _ = try await plan.check(old.url, old.backup.recoveryCode)
        #expect(plan.last?.isNewest == true)
        let new = try await plan.export()
        BackupCheck.saved(new.backup.identity, at: start + 10, in: plan.settings)
        #expect(plan.last == BackupCheck(date: start, isNewest: false))
        _ = try await plan.check(old.url, old.backup.recoveryCode, at: start + 20)
        #expect(plan.last == BackupCheck(date: start + 20, isNewest: false))
        _ = try await plan.check(new.url, new.backup.recoveryCode, at: start + 30)
        _ = try await plan.check(old.url, old.backup.recoveryCode, at: start + 40)
        #expect(plan.last == BackupCheck(date: start + 30, isNewest: true))
        BackupCheck.saved(nil, at: start + 50, in: plan.settings)
        #expect(plan.last?.isNewest == false && PublicSettings.date(PublicSettings.backupDate, in: plan.settings) == nil)
    }

    @Test func `the preferences keep only a date and a digest of the encrypted file`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        BackupCheck.saved(backup.identity, at: start, in: plan.settings)
        _ = try await plan.check(url, backup.recoveryCode)
        let value = try #require(plan.settings.dictionary(forKey: PublicSettings.backupCheck))
        #expect(Set(value.keys) == ["date", "identity"] && value["date"] as? Date == start)
        #expect(value["identity"] as? Data == Data(SHA256.hash(data: backup.file)))
    }

    @Test func `the comparison finds each kind of difference`() async throws {
        let plan = try await Plan()
        let (url, backup) = try await plan.export()
        let copy = try #require(await plan.check(url, backup.recoveryCode)).plan
        #expect(plan.session.update { value in
            value.points[0].name = "Synthetic park"
            value.points[0].updated = start + 60
            value.members[0].name = "Synthetic Ben"
            value.pets = [Pet(name: "Synthetic cat")]
            value.documents = nil
            value.windowNote = "Synthetic note"
            value.stocks[.water] = Stock(amount: 0, person: 3)
        })
        try plan.addDocument("Synthetic policy")
        let found = try Dictionary(uniqueKeysWithValues: #require(plan.session.household).differences(from: copy).map { ($0.id, $0) })
        #expect(found[.points]?.older == 1 && found[.points]?.different == 0)
        #expect(found[.members]?.different == 1)
        #expect(found[.pets]?.onlyHere == 1)
        #expect(found[.documents]?.onlyHere == 1 && found[.documents]?.onlyInCopy == 1)
        #expect(found[.supplies]?.onlyHere == 1)
        #expect(found[.other]?.isSame == false)
        #expect(found[.medicines] == nil)
        let reverse = try copy.differences(from: #require(plan.session.household)).first { $0.id == .points }
        #expect(reverse?.older == 0 && reverse?.different == 1)
    }

    @Test func `no field of the plan is outside the comparison`() throws {
        let plan = Household()
        func isChanged(_ edit: (inout Household) -> Void) -> Bool {
            var next = plan
            edit(&next)
            return next.differences(from: plan).contains { !$0.isSame }
        }
        #expect(isChanged { $0.city = "Synthetic city" })
        #expect(isChanged { $0.groups = [FamilyGroup(name: "Synthetic")] })
        #expect(isChanged { $0.freshHours = 7 })
        #expect(isChanged { $0.inventory.target += 1 })
        #expect(isChanged { $0.home = HomePlan() })
        #expect(isChanged { $0.favoritePlaces = [] })
        #expect(isChanged { $0.otherCash = ["USD": Stock(amount: 1, person: 1, currency: "USD")] })
        #expect(!isChanged { $0.privateBook = CommunicationBook() })
        #expect(!isChanged { $0.lastBackup = .init(date: start) })
        #expect(!isChanged { $0 = $0.restored(over: $0, at: start) })
    }

    @Test func `the readiness line separates a checked file from another one`() {
        func detail(_ backup: Date?, _ check: BackupCheck?, plan: Household? = nil) -> String {
            ReadinessFacts(plan: plan, backup: backup, check: check).lines(english, at: start).first { $0.id == .backup }?.detail ?? ""
        }
        #expect(detail(start, .init(date: start, isNewest: true)).contains("File and key checked"))
        #expect(detail(start, nil).contains("has not been checked"))
        let other = detail(start, .init(date: start, isNewest: false), plan: Household())
        #expect(other.contains("has not been checked") && other.contains("Another file was checked"))
        #expect(!detail(start, .init(date: start + 60, isNewest: true)).contains("File and key checked"))
        #expect(!detail(nil, nil).contains("checked"))
    }

    @Test func `the result has text in each language and no private value`() async throws {
        let plan = try await Plan()
        let household = try #require(plan.session.household)
        var copy = household
        copy.points[0].name = "Synthetic harbor"
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "001")
            let text = household.differences(from: copy).map { $0.id.title(app) + $0.detail(app) }.joined()
            #expect(!text.isEmpty && !text.contains("Synthetic"), "\(language)")
        }
    }
}
