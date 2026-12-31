import CoreImage.CIFilterBuiltins
import CryptoKit
import Foundation
import ImageIO
@testable import Luchina
import SwiftData
import Testing
import UIKit
import UserNotifications

private let sampleDate = Date(timeIntervalSince1970: 1_800_000_000)
private let english = AppLocale(language: .english, region: "001")

@Test func `a medicine is a private manual record independent of days`() throws {
    var plan = Household()
    var item = Medicine(name: "Label A")
    item.code = "0000456"
    item.owner = "Person One"
    item.package = "Box"
    item.manufacturer = "Sample"
    item.instructions = "Original note"
    item.schedule = "My own schedule"
    item.place = "Shelf"
    item.storage = "My storage note"
    item.quantity = 0
    item.unit = "boxes"
    item.threshold = 0.125
    item.expires = ExpirationDay(sampleDate)
    plan.medicines = [item]
    #expect(plan.valid)
    #expect(item.matches("00004"))
    #expect(item.matches("person one"))
    #expect(!item.matches("Absent"))
    #expect(plan.report(at: sampleDate).known.isEmpty)
    plan.stocks[.medicine] = Stock(amount: 12, person: 0)
    #expect(plan.report(at: sampleDate).known.first?.days == 12)
    let backup = try PlanBackup(plan)
    #expect(backup.file.range(of: Data(item.owner.utf8)) == nil)
    #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan == plan)
    plan.medicines.append(item)
    #expect(!plan.valid)
    #expect(throws: VaultError.self) { try PlanBackup(plan) }
    #expect(!Medicine(name: "  ").valid)
    for invalid in [-1.0, 0.0001, .infinity, .nan] {
        #expect(!Medicine(name: "Test", quantity: invalid).valid)
        #expect(!Medicine(name: "Test", threshold: invalid).valid)
    }
}

@Test func `each proposed field needs confirmation and generic edits invalidate it`() {
    var item = Medicine(name: "Original")
    let code = LabelCandidate(value: "000123", isCode: true)
    let line = LabelCandidate(value: "Sample", isCode: false)
    #expect(code.fields == [.code])
    code.confirm(.name, in: &item)
    #expect(item.name == "Original")
    #expect(item.code.isEmpty)
    code.confirm(.code, in: &item)
    #expect(item.code == "000123")
    #expect(item.genericName.isEmpty)
    line.confirm(.genericName, in: &item)
    #expect(!item.valid)
    item.genericConfirmed = true
    #expect(item.valid)
    item.genericName = "Edited"
    #expect(!item.valid)
    line.confirm(.instructions, in: &item)
    LabelCandidate(value: "Line 2", isCode: false).confirm(.instructions, in: &item)
    #expect(item.instructions == "Sample\nLine 2")
    #expect(item.schedule.isEmpty)
    #expect(item.expires == nil && item.quantity == nil && item.threshold == nil)
}

@Test func `medicine reminders distinguish unknown empty low and expired`() throws {
    var plan = Household()
    var item = Medicine(name: "Test")
    item.threshold = 1.5
    plan.medicines = [item]
    #expect(!item.needsRefill)
    #expect(InventoryReminders.medicineRequests(plan, outage: false, app: english).map(\.identifier).isEmpty)
    #expect(InventoryReminders.medicineRequests(plan, outage: true, app: english).map(\.identifier) == [InventoryReminders.storageID])
    item.quantity = 1.501
    #expect(!item.needsRefill)
    item.quantity = 1.5
    let expiry = try #require(Calendar.current.date(byAdding: .day, value: 10, to: sampleDate))
    item.expires = ExpirationDay(expiry)
    plan.medicines = [item]
    #expect(InventoryReminders.medicineRequests(plan, outage: true, app: english).map(\.identifier) == [InventoryReminders.refillID, InventoryReminders.storageID])
    let reminder = try #require(InventoryReminders.nextExpiry(plan, after: sampleDate))
    #expect(item.warnings(at: reminder, app: english) == ["Replenish stock", "Expires soon"])
    #expect(item.warnings(at: expiry.addingTimeInterval(90000), app: english).contains("Expired"))
    item.quantity = 0
    item.threshold = nil
    plan.medicines = [item]
    #expect(InventoryReminders.medicineRequests(plan, outage: true, app: english).map(\.identifier) == [InventoryReminders.refillID])
    #expect(InventoryReminders.nextExpiry(plan, after: sampleDate) == nil)
    plan.medicines.removeAll()
    #expect(InventoryReminders.medicineRequests(plan, outage: true, app: english).map(\.identifier).isEmpty)
}

@Test func `medicine notification triggers contain no private fields`() throws {
    var plan = Household()
    plan.medicines = [Medicine(name: "Private", owner: "Owner", schedule: "Private time", quantity: 1, threshold: 2)]
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "001")
        let requests = InventoryReminders.medicineRequests(plan, outage: true, app: app)
        let refill = try #require(requests.first { $0.identifier == InventoryReminders.refillID }?.trigger as? UNCalendarNotificationTrigger)
        #expect(refill.repeats && refill.dateComponents.hour == 9 && refill.dateComponents.minute == 0)
        let check = try #require(requests.first { $0.identifier == InventoryReminders.storageID }?.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(!check.repeats && check.timeInterval == 3600)
        for request in requests {
            let content = request.content
            #expect(content.title.isEmpty && content.subtitle.isEmpty && content.userInfo.isEmpty && content.attachments.isEmpty)
            #expect(content.body == app.text("Time to review your plan."))
        }
    }
}

@Test @MainActor func `version three plans and exports open without a cabinet or a write`() throws {
    let old = legacyPlan(version: 3, fields: #""inventoryData":{"target":14,"reviewDays":30,"batches":[],"purchases":[],"individual":[]}"#)
    let malformed = legacyPlan(version: 4, fields: #""inventoryData":{"target":14,"reviewDays":30,"batches":[],"purchases":[],"individual":[]}"#)
    #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: malformed) }
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let store = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)),
                          key: SymmetricKey(size: .bits256))
    let payload = try #require(AES.GCM.seal(old, using: store.key).combined)
    let row = EncryptedPlan(payload: payload)
    store.context.insert(row)
    try store.context.save()
    var plan = try store.read()
    #expect(plan.city == "Test" && plan.inventory.target == 14 && plan.medicines.isEmpty)
    #expect(row.payload == payload)
    #expect(!store.context.hasChanges)
    let header = Data("Luchina.backup.1\n".utf8)
    let exportKey = SymmetricKey(size: .bits256)
    let box = try #require(AES.GCM.seal(old, using: exportKey, authenticating: header).combined)
    let code = exportKey.withUnsafeBytes { Data($0).base64EncodedString() }
    #expect(try PlanBackup.open(header + box, code: code).plan.inventory == plan.inventory)
    plan.medicines = [Medicine(name: "New")]
    try store.write(plan)
    #expect(try store.read() == plan)
    let newBytes = try AES.GCM.open(AES.GCM.SealedBox(combined: row.payload), using: store.key)
    #expect(try JSONDecoder().decode(PlanSnapshot.self, from: newBytes).version == 8)
    let saved = row.payload
    plan.medicines[0].instructions = String(repeating: "X", count: PlanBackup.limit)
    #expect(throws: VaultError.tooLarge) { try store.write(plan) }
    #expect(row.payload == saved)
}

@MainActor private func labelImage() throws -> Data {
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data("00012345".utf8)
    let output = try #require(filter.outputImage)
    let code = try #require(CIContext().createCGImage(output, from: output.extent))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    return UIGraphicsImageRenderer(size: CGSize(width: 1500, height: 1000), format: format).pngData { renderer in
        UIColor.white.setFill()
        renderer.fill(CGRect(x: 0, y: 0, width: 1500, height: 1000))
        ("SAMPLE LABEL" as NSString).draw(at: CGPoint(x: 120, y: 60), withAttributes: [
            .font: UIFont.systemFont(ofSize: 122), .foregroundColor: UIColor.black,
        ])
        renderer.cgContext.interpolationQuality = .none
        UIImage(cgImage: code).draw(in: CGRect(x: 450, y: 320, width: 546, height: 546))
    }
}

@Test @MainActor func `local recognition reads a printed label and code without saving either`() async throws {
    let photo = try await LabelRecognition.prepare(labelImage())
    let results = try await LabelRecognition.candidates(photo)
    #expect(results.contains { $0.isCode && $0.value == "00012345" })
    #expect(results.contains { !$0.isCode && $0.value.uppercased().contains("SAMPLE") })
    #expect(Set(results).count == results.count)
}

@Test @MainActor func `photo validation and encrypted recovery`() async throws {
    let photo = try await LabelRecognition.prepare(labelImage())
    #expect(photo.valid)
    #expect(throws: VaultError.self) { try LabelPhoto(jpeg: Data([1, 2])) }
    #expect(throws: VaultError.self) { try LabelPhoto(jpeg: Data(repeating: 0, count: LabelPhoto.limit + 1)) }
    var plan = Household()
    var item = Medicine(name: "Test")
    item.photos = [photo]
    plan.medicines = [item]
    let backup = try PlanBackup(plan)
    #expect(backup.file.range(of: photo.jpeg) == nil)
    #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan == plan)
    // A saved photo opens without a check of all pixels, but its type and size are still checked.
    #expect(LabelRecognition.validImage(photo.jpeg, isStored: true))
    #expect(!LabelRecognition.validImage(Data([1, 2]), isStored: true))
    #expect(try !LabelRecognition.validImage(labelImage(), isStored: true))
    #expect(await LabelRecognition.image(photo.jpeg, size: 200).map { max($0.width, $0.height) } == 200)
    item.photos.append(photo)
    #expect(!item.valid)
    let bad = try JSONSerialization.data(withJSONObject: ["id": UUID().uuidString, "jpeg": "AAAB"])
    #expect(throws: (any Error).self) { try JSONDecoder().decode(LabelPhoto.self, from: bad) }
}
