import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let water = KnownProduct(code: SyntheticLabel.code, item: StockItem(name: "Test water", group: .water, unit: .litre), amount: 1.5)

struct SupplyScannerTests {
    @Test func `a barcode keeps a name and a quantity and no date`() throws {
        var inventory = Inventory()
        #expect(inventory.product(water.code) == nil)
        inventory.remember(water)
        #expect(inventory.product(water.code) == water && inventory.valid)
        var changed = water
        changed.amount = 6
        inventory.remember(changed)
        #expect(inventory.products == [changed])
        let saved = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(changed)) as? [String: Any])
        #expect(Set(saved.keys) == ["code", "item", "amount"])
        inventory.forget(water.code)
        #expect(inventory == Inventory())
    }

    @Test func `a plan without barcodes opens and a damaged memory does not`() throws {
        var plan = Household()
        func object() throws -> [String: Any] { try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(PlanSnapshot(plan: plan))) as? [String: Any]) }
        let old = try object()
        let oldInventory = try #require((old["plan"] as? [String: Any])?["inventory"] as? [String: Any])
        #expect(oldInventory["products"] == nil)
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONSerialization.data(withJSONObject: old)).plan == plan)

        plan.inventory.remember(water)
        var new = try object()
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONSerialization.data(withJSONObject: new)).plan == plan)
        var body = try #require(new["plan"] as? [String: Any])
        var inventory = try #require(body["inventory"] as? [String: Any])
        let row = try #require((inventory["products"] as? [[String: Any]])?.first)
        for damaged in [[row, row], [row.merging(["code": "123"]) { $1 }], [row.merging(["amount": 0]) { $1 }], [row.merging(["amount": -1]) { $1 }]] {
            inventory["products"] = damaged
            body["inventory"] = inventory
            new["plan"] = body
            let data = try JSONSerialization.data(withJSONObject: new)
            #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: data) }
        }
    }

    @Test @MainActor func `the encrypted plan and a backup keep the barcode`() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)), key: SymmetricKey(size: .bits256))
        var plan = Household()
        plan.inventory.remember(water)
        try store.write(plan)
        #expect(try store.read().inventory.product(water.code) == water)
        let row = try #require(try store.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        #expect(row.payload.range(of: Data(water.code.utf8)) == nil)
        let backup = try PlanBackup(plan)
        #expect(backup.file.range(of: Data(water.code.utf8)) == nil)
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan == plan)
    }

    @Test @MainActor func `the scanner reads a synthetic label on the device`() async throws {
        let photo = try await LabelRecognition.prepare(SyntheticLabel.jpeg(["Test water", "1.5 L", "MFG 01.02.2026", "EXP 03/04/2027"]))
        let scanner = SupplyScanner()
        try await scanner.finish(LabelRecognition.read(photo))
        #expect(scanner.state == .found)
        #expect(scanner.code == SyntheticLabel.code)
        #expect(scanner.label.names.first == "Test water")
        #expect(scanner.label.quantities.map(\.amount) == [1.5])
        #expect(scanner.label.dates.map(\.meaning) == [.production, .expiry])
        #expect(scanner.label.dates.last?.readings.count == 2)
        // The medicine import uses the same text and codes.
        let candidates = try await LabelRecognition.candidates(photo)
        #expect(candidates.contains { $0.isCode && $0.value == SyntheticLabel.code })
        #expect(candidates.contains { !$0.isCode && $0.value == "Test water" })
    }

    @Test(arguments: [(["Вода питьевая", "Годен до 03.04.2027"], "Вода"), (["Wasser", "Mindestens haltbar bis 03.04.2027"], "Wasser"), (["Woda źródlana", "Najlepiej spożyć przed 03.04.2027"], "Woda"),
                      (["Вода джерельна", "Вжити до 03.04.2027"], "Вода")])
    @MainActor func `the device reads an expiration date in other languages`(_ lines: [String], _ name: String) async throws {
        let photo = try await LabelRecognition.prepare(SyntheticLabel.jpeg(lines, code: nil))
        let label = try await SupplyLabel(LabelRecognition.read(photo).lines)
        #expect(label.names.first?.hasPrefix(name) == true)
        let day = try #require(ExpirationDay(year: 2027, month: 4, day: 3))
        #expect(label.dates.first?.clear == true && label.dates.first?.readings == [day])
    }

    @Test @MainActor func `empty failed and repeated scans keep clear states`() {
        let scanner = SupplyScanner()
        #expect(scanner.state == .idle)
        scanner.finish(LabelReading())
        #expect(scanner.state == .empty)
        scanner.finish(LabelReading(codes: ["https://example.com"]))
        #expect(scanner.state == .codeOnly && scanner.code == nil)
        scanner.finish(nil)
        #expect(scanner.state == .failed)
        scanner.finish(LabelReading(codes: [SyntheticLabel.code, "https://example.com"], lines: [LabelLine(text: "Front")]))
        scanner.finish(LabelReading(codes: [SyntheticLabel.code], lines: [LabelLine(text: "EXP 03.04.2027")]))
        #expect(scanner.code == SyntheticLabel.code && scanner.texts == ["Front", "EXP 03.04.2027"])
        // Two products in one form have no common name.
        scanner.finish(LabelReading(codes: ["96385074"]))
        #expect(scanner.code == nil && scanner.codes.count == 2)
        scanner.reset()
        #expect(scanner.state == .idle && scanner.codes.isEmpty && scanner.label.dates.isEmpty)
    }

    @Test @MainActor func `the form names a language that the device cannot read`() async {
        let scanner = SupplyScanner()
        await scanner.checkLanguages(AppLocale(language: .georgian, region: AppLocale.worldwide))
        #expect(scanner.unreadable.count == 1)
        await scanner.checkLanguages(AppLocale(language: .english, region: "GE"))
        #expect(scanner.unreadable == ["Georgian"])
        let others: Set<AppLanguage> = [.georgian, .greek, .hungarian, .uzbek, .kazakh, .lithuanian, .latvian, .estonian, .slovenian,
                                        .armenian, .azerbaijani, .kyrgyz, .tajik, .turkmen]
        for language in AppLanguage.allCases {
            await scanner.checkLanguages(AppLocale(language: language, region: AppLocale.worldwide))
            #expect(scanner.unreadable.count == (others.contains(language) ? 1 : 0), "\(language)")
        }
    }

    @Test func `every scanner text exists in every language`() throws {
        for language in AppLanguage.allCases where language != .english {
            let app = AppLocale(language: language, region: AppLocale.worldwide)
            for text in ["Saved barcodes", "Replace the current value?", "When does this package expire?", "Use as the name"] {
                #expect(app.text(String.LocalizationValue(text), table: "SupplyScan") != text)
            }
            #expect(app.text("On the label: \("1,5 L")", table: "SupplyScan").contains("1,5 L"))
        }
    }
}
