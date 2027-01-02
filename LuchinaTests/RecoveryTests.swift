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

private func page(_ text: String = "SYNTHETIC") -> Data {
    UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400)).pdfData { context in
        context.beginPage()
        (text as NSString).draw(at: CGPoint(x: 20, y: 20), withAttributes: nil)
    }
}

private func document(_ name: String, _ pdf: DocumentPDF) -> FamilyDocument {
    var value = FamilyDocument(pdf, at: start)
    value.name = name
    return value
}

@MainActor private func open(_ plan: Household) async throws -> Session {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
    let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    try vault.write(plan)
    let session = Session()
    await session.unlock(english) { _ in vault }
    return session
}

@MainActor private func add(_ name: String, to session: Session) throws -> FamilyDocument {
    let pdf = try DocumentPDF(page(name))
    let item = document(name, pdf)
    #expect(try session.update(files: [item.id: item.seal(pdf.data)]) { $0.documents = ($0.documents ?? []) + [item] })
    return item
}

@MainActor private func trust(_ host: Session, _ guest: Session, as member: UUID) throws {
    var (first, second) = try (#require(host.household), #require(guest.household))
    if second.me == nil { second.setOwner(second.members[0].id) }
    try first.prepareExchange()
    let invitation = try Invitation(from: first, guest: member, app: english, at: start)
    let shown = try invitation.signed(#require(first.exchange).keys)
    let read = try #require(try Invitation.read(shown, at: start))
    try second.trust(read.card, member: read.host, knowsMeAs: read.guest, at: start)
    let answer = try InvitationAnswer(to: read, from: second, app: english).signed(#require(second.exchange).keys)
    let accepted = try #require(try InvitationAnswer.read(answer, for: invitation, at: start))
    try first.trust(accepted.card, member: invitation.guest, knowsMeAs: invitation.host, at: start)
    #expect(host.update { $0 = first } && guest.update { $0 = second })
}

@MainActor private final class Family {
    let ann: Session
    let ben: Session
    let sender: CopyExchange
    let helper: CopyExchange
    let code = RecoveryCode(at: start)
    var annDevice: UUID { ann.household!.thisDevice }
    var benDevice: UUID { ben.household!.thisDevice }

    init(accepts: Bool = true) async throws {
        var plan = Household()
        plan.members[0].name = "Ann"
        plan.city = "Synthetic city"
        plan.setOwner(plan.members[0].id)
        var member = Member()
        member.name = "Ben"
        plan.members.append(member)
        ann = try await open(plan)
        var shared = Household()
        shared.members = plan.members
        shared.setOwner(member.id)
        ben = try await open(shared)
        sender = CopyExchange(session: ann)
        helper = CopyExchange(session: ben)
        try trust(ann, ben, as: member.id)
        let (code, device) = (code, annDevice)
        #expect(ann.update { $0.changeRecovery { $0.code = code } })
        if accepts { #expect(ben.update { $0.changeRecovery { $0.accepts = [device] } }) }
    }

    func send(documents: Bool = true, at date: Date = start) async throws {
        try await sender.prepare(for: benDevice, documents: documents, app: english, at: date)
        try move(sender, annDevice, to: helper, benDevice, at: date)
    }

    var kept: KeptCopy? { ben.household?.recovery?.kept.first }

    func newIPhone() async throws -> (Session, CopyExchange) {
        let new = try await open(Household())
        let (lost, member) = (annDevice, ann.household!.me!)
        #expect(ben.update { $0.removePeer(lost) })
        try trust(ben, new, as: member)
        return (new, CopyExchange(session: new))
    }

    func giveBack(to new: Session, _ exchange: CopyExchange) throws {
        try helper.giveBack(#require(kept), to: new.household!.thisDevice)
        try move(helper, benDevice, to: exchange, new.household!.thisDevice)
    }
}

@MainActor private func move(_ from: CopyExchange, _ sender: UUID, to: CopyExchange, _ receiver: UUID, at date: Date = start, limit: Int = .max,
                             change: (Data) -> Data = { $0 }) throws {
    var packet = from.offer(for: receiver)?.packet
    var count = 0
    while let sent = packet, count < limit {
        count += 1
        guard let answer = try to.answer(change(sent), from: sender, at: date) else { return }
        packet = try from.answer(answer, from: receiver, at: date)
    }
}

@Suite @MainActor struct FamilyRecoveryTests {
    @Test func `the person gets the plan and the documents back after the loss of the iPhone`() async throws {
        let family = try await Family()
        let item = try add("Synthetic passport", to: family.ann)
        try await family.send()
        #expect(family.sender.states[family.benDevice] == .stored && family.ann.household?.recovery?.helpers.map(\.person) == ["Ben"])
        let lost = family.annDevice
        let (new, exchange) = try await family.newIPhone()
        exchange.waitsForMine = true
        try family.giveBack(to: new, exchange)
        let copy = try #require(new.household?.recovery?.kept.first)
        #expect(copy.mine && copy.person == "Ann" && copy.created == start)
        let content = try PlanBackup.open(new.file(copy.id), code: family.code.text.lowercased())
        #expect(content.created == start)
        #expect(new.restore(content))
        let plan = try #require(new.household)
        #expect(plan.city == "Synthetic city" && plan.members == family.ann.household?.members && plan.me == family.ann.household?.me)
        #expect(plan.devices.first { $0.id == lost }?.replaced != nil && plan.thisDevice != lost)
        #expect(try item.open(new.file(item.id)) == item.open(family.ann.file(item.id)))
        #expect(plan.recovery?.kept.isEmpty == true && fails(try new.file(copy.id)))
        #expect(plan.recovery?.helpers.map(\.person) == ["Ben"] && plan.recovery?.helpers.first?.created == start)
        #expect(plan.devices.allSatisfy { device in device.successor.map { next in plan.devices.contains { $0.id == next } } ?? true })
        #expect(plan.recovery?.code?.opensSameCopies(as: family.code) == true && plan.exchange?.active.map(\.person) == ["Ben"])
    }

    @Test func `a stolen family iPhone does not open the plan`() async throws {
        let family = try await Family()
        try await family.send()
        let file = try family.ben.file(#require(family.kept).id)
        for value in ["Synthetic city", "Ann", "Ben", "members"] { #expect(file.range(of: Data(value.utf8)) == nil) }
        let known = try JSONEncoder().encode(PlanSnapshot(plan: #require(family.ben.household)))
        let code = family.code.key.withUnsafeBytes { Data($0) }
        #expect(known.range(of: Data(code.base64EncodedString().utf8)) == nil)
        #expect(String(decoding: known, as: UTF8.self).contains(family.code.text) == false)
        #expect(family.ben.household?.recovery?.code == nil)
        #expect(fails(try PlanBackup.open(file, code: RecoveryCode().text)))
        #expect(fails(try PlanBackup.open(file, code: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0).base64EncodedString() })))
    }

    @Test func `a removed family iPhone gets no new copy and cannot send one`() async throws {
        let family = try await Family()
        try await family.send()
        let device = family.benDevice
        #expect(family.ann.update { $0.removePeer(device) })
        await #expect(throws: (any Error).self) { try await family.sender.prepare(for: device, documents: true, app: english) }
        try family.helper.giveBack(#require(family.kept), to: family.annDevice)
        #expect(family.helper.returns(of: family.kept!.id) == [.waiting])
        let offer = try #require(family.helper.offer(for: family.annDevice))
        family.sender.waitsForMine = true
        #expect(throws: ExchangeError.removedDevice) { try family.sender.answer(offer.packet, from: device) }
        #expect(family.ann.household?.recovery?.helpers.map(\.id) == [device])
    }

    @Test func `a new trust does not send a copy that waited before the removal`() async throws {
        let family = try await Family()
        try await family.sender.prepare(for: family.benDevice, documents: true, app: english, at: start)
        let device = family.benDevice
        #expect(family.ann.update { plan in
            plan.removePeer(device)
            plan.exchange?.peers[0].removed = nil
            plan.exchange?.peers[0].trusted = start.addingTimeInterval(60)
        })
        #expect(family.sender.offer(for: device) == nil && family.sender.states.isEmpty)
    }

    @Test func `the copy stays after the removal of the lost iPhone`() async throws {
        let family = try await Family()
        try await family.send()
        let (saved, lost) = (try #require(family.kept), family.annDevice)
        #expect(family.ben.update { $0.removePeer(lost) })
        #expect(family.kept == saved && (try? family.ben.file(saved.id)) != nil)
    }

    @Test func `an old copy is refused and shows its date`() async throws {
        let family = try await Family()
        try await family.send()
        #expect(family.ann.update { $0.city = "Later city" })
        try await family.send(at: start.addingTimeInterval(3600))
        let newest = try #require(family.kept)
        #expect(newest.created == start.addingTimeInterval(3600) && family.ben.household?.files.count == 1)
        try await family.send(at: start.addingTimeInterval(60))
        #expect(family.sender.states[family.benDevice] == .refused(.older) && family.kept == newest)
        let content = try PlanBackup.open(family.ben.file(newest.id), code: family.code.text)
        #expect(content.plan.city == "Later city" && content.created == newest.created)
        try await family.sender.prepare(for: family.benDevice, documents: true, app: english, at: start.addingTimeInterval(864_000))
        try move(family.sender, family.annDevice, to: family.helper, family.benDevice, at: start)
        #expect(family.kept == newest)
    }

    @Test func `the copy of another person does not open and changes nothing`() async throws {
        let (family, other) = try await (Family(), Family())
        try await other.send()
        try await family.send()
        let (new, exchange) = try await family.newIPhone()
        let before = new.household
        exchange.waitsForMine = true
        let file = try other.ben.file(#require(other.kept).id)
        #expect(fails(try PlanBackup.open(file, code: family.code.text)))
        #expect(new.household == before)
        try family.giveBack(to: new, exchange)
        let right = try #require(new.household?.recovery?.kept.first)
        var plan = Household()
        plan.members.append(Member())
        plan.setOwner(plan.members[0].id)
        let third = try await open(plan)
        try trust(third, new, as: plan.members[1].id)
        let second = CopyExchange(session: third)
        let wrong = KeptCopy(id: UUID(), copy: UUID(), device: UUID(), person: "Cid", created: start.addingTimeInterval(60), received: start, size: file.count,
                             digest: Data(SHA256.hash(data: file)), mine: false)
        #expect(third.update(files: [wrong.id: file]) { $0.changeRecovery { $0.kept = [wrong] } })
        try second.giveBack(wrong, to: new.household!.thisDevice)
        try move(second, third.household!.thisDevice, to: exchange, new.household!.thisDevice)
        #expect(new.household?.recovery?.kept.map(\.person) == ["Ann", "Cid"] && (try? new.file(right.id)) != nil)
        try other.helper.giveBack(#require(other.kept), to: other.annDevice)
        let offer = try #require(other.helper.offer(for: other.annDevice))
        #expect(throws: ExchangeError.unknownDevice) { try exchange.answer(offer.packet, from: other.benDevice) }
        #expect(throws: ExchangeError.self) { try exchange.answer(offer.packet, from: family.benDevice) }
        #expect(new.household?.city == before?.city && new.household?.members == before?.members)
    }

    @Test func `nobody gets a copy that the user did not ask for`() async throws {
        let family = try await Family(accepts: false)
        try await family.send()
        #expect(family.sender.states[family.benDevice] == .refused(.notWanted) && family.kept == nil)
        #expect(family.ann.household?.recovery?.helpers.isEmpty == true)
        let device = family.annDevice
        #expect(family.ben.update { $0.changeRecovery { $0.accepts = [device] } })
        try await family.send()
        let (new, exchange) = try await family.newIPhone()
        let before = new.household
        try family.giveBack(to: new, exchange)
        #expect(family.helper.states[new.household!.thisDevice] == .refused(.notWanted) && new.household == before)
    }

    @Test func `a damaged copy does not replace the earlier copy`() async throws {
        let family = try await Family()
        try await family.send()
        let earlier = try #require(family.kept)
        try await family.sender.prepare(for: family.benDevice, documents: true, app: english, at: start.addingTimeInterval(60))
        try move(family.sender, family.annDevice, to: family.helper, family.benDevice) { packet in
            guard packet.starts(with: Data("LUC2".utf8)) else { return packet }
            var changed = packet
            changed[changed.count - 1] ^= 1
            return changed
        }
        #expect(family.sender.states[family.benDevice] == .refused(.damaged) && family.kept == earlier)
        #expect(family.ann.household?.recovery?.helpers.map(\.created) == [start])
        try await family.sender.prepare(for: family.benDevice, documents: true, app: english, at: start.addingTimeInterval(60))
        #expect(throws: ExchangeError.self) {
            try move(family.sender, family.annDevice, to: family.helper, family.benDevice) { Data($0.dropLast()) + [$0.last! ^ 1] }
        }
        let file = try family.ben.file(earlier.id)
        for index in [0, 18, 30, file.count / 2, file.count - 1] {
            var changed = file
            changed[index] ^= 1
            #expect(fails(try PlanBackup.open(changed, code: family.code.text)))
        }
        #expect(fails(try PlanBackup.open(file.dropLast(), code: family.code.text)) && fails(try PlanBackup.open(file + [0], code: family.code.text)))
    }

    @Test func `an interrupted transfer continues and an unfinished one keeps the plan`() async throws {
        let family = try await Family()
        #expect(family.ann.update { $0.windowNote = String(repeating: "Synthetic ", count: 20000) })
        try await family.sender.prepare(for: family.benDevice, documents: true, app: english, at: start)
        try move(family.sender, family.annDevice, to: family.helper, family.benDevice, limit: 3)
        let part = try #require(family.helper.arriving[family.annDevice])
        #expect(part > 0.3 && part < 1 && family.kept == nil)
        family.helper.pause()
        family.sender.pause()
        #expect(family.helper.arriving.isEmpty && family.sender.states[family.benDevice] == .waiting)
        var parts = 0
        try move(family.sender, family.annDevice, to: family.helper, family.benDevice) { parts += $0.starts(with: Data("LUC2".utf8)) ? 1 : 0; return $0 }
        #expect(parts == 2 && family.kept != nil)
        let (new, exchange) = try await family.newIPhone()
        exchange.waitsForMine = true
        #expect(new.update { $0.city = "New city" })
        let before = new.household
        try family.helper.giveBack(#require(family.kept), to: new.household!.thisDevice)
        try move(family.helper, family.benDevice, to: exchange, new.household!.thisDevice, limit: 2)
        exchange.reset()
        #expect(new.household == before && exchange.arriving.isEmpty)
    }

    @Test func `a failed recovery keeps the plan and its documents`() async throws {
        let family = try await Family()
        _ = try add("Synthetic policy", to: family.ann)
        try await family.send()
        let content = try PlanBackup.open(family.ben.file(#require(family.kept).id), code: family.code.text)
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let key = SymmetricKey(size: .bits256)
        func store(writable: Bool) throws -> Vault {
            let config = ModelConfiguration(url: folder.appending(path: "plan.store"), allowsSave: writable, cloudKitDatabase: .none)
            return try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)), key: key)
        }
        let first = Session()
        await first.unlock(english) { _ in try store(writable: true) }
        let own = try add("Own document", to: first)
        let before = first.household
        first.lock()
        let session = Session()
        await session.unlock(english) { _ in try store(writable: false) }
        #expect(!session.restore(content) && session.household == before)
        session.lock()
        let after = try store(writable: true)
        #expect(try after.read() == before && own.open(after.file(own.id)).isEmpty == false)
        let short = PlanBackup.Content(plan: content.plan, files: [:], created: content.created, code: content.code,
                                         fileFormat: content.fileFormat, planFormat: content.planFormat)
        await first.unlock(english) { _ in try store(writable: true) }
        #expect(!first.restore(short) && first.household == before)
    }

    @Test func `the recovered plan ends the trust when the helper is not a member`() async throws {
        let family = try await Family()
        try await family.send()
        let content = try PlanBackup.open(family.ben.file(#require(family.kept).id), code: family.code.text)
        let (stranger, _) = try await Family().newIPhone()
        let plan = try content.plan.recovered(over: #require(stranger.household), code: family.code)
        #expect(plan.valid && plan.exchange?.active.isEmpty == true && plan.me == family.ann.household?.me)
    }

    @Test func `a copy goes over the encrypted connection`() async throws {
        let family = try await Family()
        _ = try add("Synthetic passport", to: family.ann)
        #expect(family.ann.update { $0.windowNote = String(repeating: "Synthetic ", count: 6000) })
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        let (a, b) = (Nearby(session: family.ann) { [left] }, Nearby(session: family.ben) { [right] })
        try await a.copies.prepare(for: family.benDevice, documents: true, app: english)
        a.start()
        b.start()
        let end = ContinuousClock.now + .seconds(20)
        left.budget = 400
        while left.budget > 0, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        #expect(family.kept == nil)
        left.budget = .max
        while a.copies.states[family.benDevice] != .stored, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        #expect(a.copies.states[family.benDevice] == .stored && family.kept?.person == "Ann")
        for value in ["LUC1", "LUC2", "Luchina.backup"] { #expect(left.traffic.range(of: Data(value.utf8)) == nil) }
        family.ann.lock()
        a.stop()
        b.stop()
        #expect(a.copies.states.isEmpty)
    }

    @Test(arguments: [true, false]) func `two connections to one iPhone carry one copy`(_ endsFirst: Bool) async throws {
        let family = try await Family()
        #expect(family.ann.update { $0.windowNote = String(repeating: "Synthetic ", count: 15000) })
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        right.other = left
        let (a, b) = (Nearby(session: family.ann) { [left] }, Nearby(session: family.ben) { [right] })
        defer { a.stop(); b.stop() }
        try await a.copies.prepare(for: family.benDevice, documents: true, app: english)
        a.start()
        b.start()
        let end = ContinuousClock.now + .seconds(40)
        while b.copies.arriving[family.annDevice] ?? 0 == 0, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(5)) }
        #expect(left.links.count == 2 && right.links.count == 2 && family.kept == nil)
        (endsFirst ? left : right).links.forEach { $0.close() }
        while a.copies.states[family.benDevice] != .stored, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        #expect(a.copies.states[family.benDevice] == .stored && b.copies.arriving.isEmpty)
        #expect(left.links.count == 2 && right.links.count == 2)
        #expect(family.ben.household?.recovery?.kept.count == 1 && family.ben.household?.files.count == 1)
        #expect(try PlanBackup.open(family.ben.file(#require(family.kept).id), code: family.code.text).plan.windowNote == family.ann.household?.windowNote)
    }

    @Test func `a new trust needs a new decision to keep copies`() async throws {
        let family = try await Family()
        let device = family.annDevice
        #expect(family.ben.update { $0.removePeer(device) })
        #expect(family.ben.household?.recovery?.accepts.isEmpty == true)
        #expect(family.ben.update { plan in
            plan.exchange?.peers[0].removed = nil
            plan.exchange?.peers[0].trusted = start.addingTimeInterval(60)
        })
        try await family.send()
        #expect(family.sender.states[family.benDevice] == .refused(.notWanted) && family.kept == nil)
    }

    @Test(arguments: [0, 2]) func `a deleted copy does not go back`(_ packets: Int) async throws {
        let family = try await Family()
        #expect(family.ann.update { $0.windowNote = String(repeating: "Synthetic ", count: 20000) })
        try await family.send()
        let (new, exchange) = try await family.newIPhone()
        exchange.waitsForMine = true
        let device = new.household!.thisDevice
        let copy = try #require(family.kept)
        try family.helper.giveBack(copy, to: device)
        let offer = try #require(family.helper.offer(for: device)?.packet)
        var request = try #require(try exchange.answer(offer, from: family.benDevice, at: start))
        if packets > 0 {
            let part = try #require(try family.helper.answer(request, from: device, at: start))
            request = try #require(try exchange.answer(part, from: family.benDevice, at: start))
        }
        #expect(family.ben.update { $0.changeRecovery { $0.kept = [] } })
        #expect(try family.helper.answer(request, from: device, at: start) == nil)
        #expect(family.helper.offer(for: device) == nil && family.helper.states.isEmpty && family.helper.returning.isEmpty)
        #expect(new.household?.recovery?.kept.isEmpty != false)
    }

    @Test func `a copy has the belongings only if the user selects them`() async throws {
        let family = try await Family()
        #expect(family.ann.update { $0.changeBelongings { record in
            record.things = [Belonging()]
            record.things[0].name = "Synthetic lamp"
        } })
        for selected in [false, true] {
            let date = start.addingTimeInterval(selected ? 60 : 0)
            try await family.sender.prepare(for: family.benDevice, documents: true, belongings: selected, app: english, at: date)
            try move(family.sender, family.annDevice, to: family.helper, family.benDevice, at: date)
            let content = try PlanBackup.open(family.ben.file(#require(family.kept).id), code: family.code.text)
            #expect((content.plan.belongings != nil) == selected)
            #expect(family.ann.household?.recovery?.helpers.first?.belongings == selected)
        }
    }

    @Test func `the code on paper is easy to enter and strict`() throws {
        let code = RecoveryCode(at: start)
        #expect(code.text.count == 39 && code.text != RecoveryCode().text)
        for text in [code.text, code.text.lowercased(), code.text.replacing(" ", with: "-"), " " + code.text.replacing(" ", with: "") + "\n"] {
            #expect(RecoveryCode(text)?.opensSameCopies(as: code) == true)
        }
        for text in ["", String(code.text.dropLast()), code.text + "0", String(code.text.dropLast()) + "G", String(repeating: "+1", count: 16)] {
            #expect(RecoveryCode(text) == nil, "\(text)")
        }
    }

    @Test func `the key of a backup survives paper and the clipboard`() async throws {
        let family = try await Family()
        let plan = try #require(family.ann.household)
        let backup = try await PlanBackup(plan, files: family.ann.files(of: plan), at: start)
        let key = backup.recoveryCode
        #expect(key.count == 39 && key.allSatisfy { $0 == " " || ("0" ... "9").contains($0) || ("A" ... "F").contains($0) })
        for text in [key, key.lowercased(), key.replacing(" ", with: ""), key.replacing(" ", with: "-"), "\n" + key.replacing(" ", with: "\n") + " "] {
            let content = try PlanBackup.open(backup.file, code: text)
            #expect(content.plan == plan.backupContents && content.code == nil)
        }
        let wrong = (key.first == "0" ? "1" : "0") + String(key.dropFirst())
        for text in ["", wrong, String(key.dropLast()), key + "0", RecoveryCode().text] {
            #expect(fails(try PlanBackup.open(backup.file, code: text)))
        }
        let board = UIPasteboard.withUniqueName()
        defer { UIPasteboard.remove(withName: board.name) }
        board.setPrivate(key)
        #expect(board.string == key)
        board.setPrivate(key, at: .now.addingTimeInterval(-601))
        #expect(board.string == nil)
    }

    @Test func `the restore of a backup keeps the family code of this iPhone`() async throws {
        let family = try await Family()
        let plan = try #require(family.ann.household)
        let backup = try await PlanBackup(plan, files: family.ann.files(of: plan), at: start)
        #expect(try family.ann.restore(PlanBackup.open(backup.file, code: backup.recoveryCode)))
        #expect(family.ann.household?.recovery?.code?.opensSameCopies(as: family.code) == true)
    }

    @Test(arguments: [UInt8(0), 251, 255]) func `an earlier key opens its backup without the last sign or with breaks`(_ byte: UInt8) throws {
        let plan = Household()
        let bytes = Data(repeating: byte, count: 32)
        let snapshot = try JSONEncoder().encode(PlanSnapshot(plan: plan, created: start))
        let header = Data("Luchina.backup.2\n".utf8) + withUnsafeBytes(of: UInt32(snapshot.count + 28).bigEndian) { Data($0) }
        let box = try #require(AES.GCM.seal(snapshot, using: SymmetricKey(data: bytes), authenticating: header).combined)
        let key = bytes.base64EncodedString()
        let first = String(key.prefix(30)), rest = String(key.dropFirst(30)), short = String(key.dropLast())
        for text in [key, short, first + "\n" + rest, first + "-\n" + rest, first + "\u{2010}" + rest, first + " " + String(rest.dropLast()) + "\r\n"] {
            #expect(try PlanBackup.open(header + box, code: text).plan == plan)
        }
        let wrong = (key.first == "B" ? "C" : "B") + String(key.dropFirst())
        for text in ["", wrong, String(short.dropLast()), short + "A", String(short.dropLast(2)) + "!!"] {
            #expect(fails(try PlanBackup.open(header + box, code: text)))
        }
    }

    @Test func `a backup or a copy has no recovery data`() async throws {
        let family = try await Family()
        try await family.send()
        let backup = try PlanBackup(#require(family.ben.household))
        let opened = try PlanBackup.open(backup.file, code: backup.recoveryCode).plan
        #expect(opened.recovery == nil && opened.exchange == nil)
        #expect(family.ben.restore(PlanBackup.Content(plan: opened, files: [:], created: nil, fileFormat: 2, planFormat: 8)))
        #expect(family.kept != nil && family.ben.household?.recovery?.accepts.isEmpty == true)
    }
}

private func fails<T>(_ value: @autoclosure () throws -> T) -> Bool { (try? value()) == nil }

@Suite @MainActor struct DocumentTests {
    @Test func backupTracksTheWholeSnapshot() async throws {
        let session = try await open(Household())
        func save() throws {
            #expect(session.recordBackup(session.backupRevision, at: start))
            let current = try #require(session.household)
            let data = try JSONEncoder().encode(PlanSnapshot(plan: current))
            #expect(try JSONDecoder().decode(PlanSnapshot.self, from: data).plan.lastBackup == .init(date: start))
        }
        try save()
        let revision = session.backupRevision
        let water = StockItem(name: "Spring", group: .water, unit: .litre)
        #expect(session.update { $0.inventory.batches.append(Batch(item: water, place: "Shelf", expires: nil, amount: 5)) })
        #expect(session.household?.lastBackup?.changed == true)
        #expect(session.recordBackup(revision, at: start - 3600))
        #expect(session.household?.lastBackup?.changed == true)
        try save()
        #expect(session.update { $0.medicines.append(Medicine(name: "Label A")) })
        #expect(session.household?.lastBackup?.changed == true)
        try save()
        let item = try add("Policy", to: session)
        #expect(session.household?.lastBackup?.changed == true)
        try save()
        let plan = try #require(session.household)
        let backup = try PlanBackup(plan, files: await session.files(of: plan))
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan.lastBackup == nil)
        #expect(try session.update(files: [item.id: session.file(item.id)]) { _ in })
        #expect(session.household?.lastBackup?.changed == true)
        try save()
        #expect(session.update { $0.documents?.removeAll() })
        #expect(session.household?.lastBackup?.changed == true)
        session.lock()
        #expect(!session.recordBackup(revision, at: start))
    }

    @Test func `each document has its own key and its own row`() async throws {
        let session = try await open(Household())
        let (first, second) = try (add("One", to: session), add("Two", to: session))
        let files = try await session.files(of: #require(session.household))
        #expect(files.count == 2 && files[first.id]?.range(of: Data("%PDF".utf8)) == nil)
        #expect(fails(try first.open(files[second.id]!)))
        #expect(PDFDocument(data: try first.open(files[first.id]!))?.string?.contains("One") == true)
        #expect(session.update { $0.documents?.removeFirst() })
        #expect(fails(try session.file(first.id)) && (try? session.file(second.id)) != nil)
        let saved = session.household
        let lone = try document("Lone", DocumentPDF(page()))
        #expect(!session.update { $0.documents?.append(lone) } && !session.update(files: [UUID(): Data([1])]) { $0.city = "Lost" })
        #expect(session.household == saved)
    }

    @Test func `the limits apply`() async throws {
        #expect(throws: DocumentPDF.Problem.tooLarge) { try DocumentPDF(Data(count: FamilyDocument.sizeLimit + 1)) }
        #expect(throws: DocumentPDF.Problem.unreadable) { try DocumentPDF(Data("text".utf8)) }
        let secret = NSMutableData()
        UIGraphicsBeginPDFContextToData(secret, .zero, [kCGPDFContextUserPassword as String: "synthetic", kCGPDFContextOwnerPassword as String: "owner"])
        UIGraphicsBeginPDFPage()
        UIGraphicsEndPDFContext()
        #expect(throws: DocumentPDF.Problem.protected) { try DocumentPDF(secret as Data) }
        var plan = Household()
        plan.documents = try [document(" ", DocumentPDF(page()))]
        #expect(!plan.valid)
        let pdf = try DocumentPDF(page())
        plan.documents = (0 ... FamilyDocument.countLimit).map { document("Item \($0)", pdf) }
        #expect(!plan.valid)
        plan.documents?.removeLast()
        #expect(plan.valid)
    }

    @Test func `a photo becomes a PDF without its place`() async throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 60)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 60)) }
        let photo = NSMutableData()
        let output = try #require(CGImageDestinationCreateWithData(photo, "public.jpeg" as CFString, 1, nil))
        let place: [CFString: Any] = [kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 41.7, kCGImagePropertyGPSLatitudeRef: "N"],
                                      kCGImagePropertyExifDictionary: [kCGImagePropertyExifUserComment: "Synthetic comment"]]
        try CGImageDestinationAddImage(output, #require(image.cgImage), place as CFDictionary)
        #expect(CGImageDestinationFinalize(output))
        #expect((photo as Data).range(of: Data("Exif".utf8)) != nil)
        let pdf = try await DocumentPDF.images([photo as Data, photo as Data])
        #expect(pdf.pages == 2 && pdf.data.range(of: Data("Synthetic comment".utf8)) == nil && pdf.data.range(of: Data("GPS".utf8)) == nil)
        await #expect(throws: DocumentPDF.Problem.unreadable) { try await DocumentPDF.images([Data("text".utf8)]) }
    }

    @Test func `a backup has all documents and refuses a changed file`() async throws {
        let session = try await open(Household())
        let item = try add("Policy", to: session)
        let plan = try #require(session.household)
        let stored = try await session.files(of: #require(session.household))
        let backup = try PlanBackup(plan, files: stored, at: start)
        #expect(fails(try PlanBackup(plan)))
        let content = try PlanBackup.open(backup.file, code: backup.recoveryCode)
        #expect(try content.plan == plan && content.files == stored && content.created == start)
        for file in [backup.file.dropLast(), backup.file + [0], backup.file.dropLast(item.sealedSize)] {
            #expect(fails(try PlanBackup.open(Data(file), code: backup.recoveryCode)))
        }
        var changed = backup.file
        changed[changed.count - 40] ^= 1
        #expect(fails(try PlanBackup.open(changed, code: backup.recoveryCode)))
        let target = try await open(Household())
        #expect(target.restore(content) && target.household?.documents == plan.documents)
        #expect(try item.open(target.file(item.id)) == item.open(session.file(item.id)))
    }

    @Test func `a shared copy has a safe name and goes away`() async throws {
        let session = try await open(Household())
        let items = try [add("../A/B:C", to: session), add("Policy", to: session), add("policy", to: session)]
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let urls = try writeSharedFiles(items, in: folder) { try session.file($0) }
        #expect(urls.map(\.lastPathComponent) == ["-A-B-C.pdf", "Policy.pdf", "policy-2.pdf"])
        #expect(urls.allSatisfy { $0.deletingLastPathComponent().path() == folder.path() && PDFDocument(url: $0) != nil })
        removeSharedFiles(in: folder)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path()).isEmpty)
    }

    @Test func `a renewal date gives a reminder before and on the day`() throws {
        let zone = try #require(TimeZone(identifier: "UTC"))
        var plan = Household()
        var item = try document("Passport", DocumentPDF(page()))
        item.renewal = ExpirationDay(start)
        plan.documents = [item]
        let day = try #require(item.renewal?.date(in: zone))
        let early = day.addingTimeInterval(-60 * 86400)
        #expect(InventoryReminders.nextExpiry(plan, after: early.addingTimeInterval(-86400), zone: zone) == early)
        #expect(InventoryReminders.nextExpiry(plan, after: early, zone: zone) == day)
        #expect(InventoryReminders.nextExpiry(plan, after: day, zone: zone) == nil)
        #expect(!item.needsRenewal(at: early.addingTimeInterval(-3 * 86400)) && item.needsRenewal(at: day.addingTimeInterval(3 * 86400)))
    }
}

@Suite @MainActor struct PlanMigrationTests {
    private func snapshot(_ version: Int, _ plan: Household) throws -> Data {
        let bytes = try JSONEncoder().encode(PlanSnapshot(plan: plan))
        var fields = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        fields["version"] = version
        return try JSONSerialization.data(withJSONObject: fields)
    }

    @Test func `version 5 opens without a loss and cannot have the new parts`() throws {
        var plan = Household()
        plan.city = "Synthetic city"
        plan.setOwner(plan.members[0].id)
        let old = try snapshot(5, plan)
        #expect(!String(decoding: old, as: UTF8.self).contains("documents") && !String(decoding: old, as: UTF8.self).contains("recovery"))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: old).plan == plan)
        plan.recovery = FamilyRecovery(code: RecoveryCode())
        #expect(fails(try JSONDecoder().decode(PlanSnapshot.self, from: snapshot(5, plan))))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: snapshot(6, plan)).plan == plan)
    }

    @Test func `a store from version 5 opens with the new table and accepts a document`() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let key = SymmetricKey(size: .bits256)
        let config = ModelConfiguration(url: folder.appending(path: "Plan.store"), cloudKitDatabase: .none)
        var plan = Household()
        plan.city = "Synthetic city"
        do {
            let context = try ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config))
            try context.insert(EncryptedPlan(payload: #require(AES.GCM.seal(snapshot(5, plan), using: key).combined)))
            try context.save()
        }
        func vault() throws -> Vault {
            try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)), key: key)
        }
        let session = Session()
        await session.unlock(english) { _ in try vault() }
        #expect(session.household == plan)
        let item = try add("Policy", to: session)
        session.lock()
        #expect(try vault().read().documents == [item] && item.open(vault().file(item.id)).isEmpty == false)
    }

    @Test func `a backup file of the first format with version 5 opens`() throws {
        var plan = Household()
        plan.city = "Synthetic city"
        let header = Data("Luchina.backup.1\n".utf8)
        let key = SymmetricKey(size: .bits256)
        let box = try #require(AES.GCM.seal(snapshot(5, plan), using: key, authenticating: header).combined)
        let content = try PlanBackup.open(header + box, code: key.withUnsafeBytes { Data($0).base64EncodedString() })
        #expect(content.plan == plan && content.created == nil && content.files.isEmpty)
    }
}

@Suite @MainActor struct MedicalCardTests {
    @Test func `the card is off by default and deletes its data`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = MedicalCardStore(folder: folder)
        store.load()
        #expect(store.card == nil && !store.damaged && !FileManager.default.fileExists(atPath: folder.path()))
        var card = MedicalCard()
        card[.allergies] = "Synthetic allergy"
        card[.blood] = "  "
        #expect(card.filled == [.allergies])
        try store.save(card)
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let later = MedicalCardStore(folder: folder)
        later.load()
        #expect(later.card == card)
        try later.delete()
        #expect(later.card == nil && !FileManager.default.fileExists(atPath: folder.path()))
    }

    @Test func `a damaged card is not shown and not replaced`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "Card.json")
        try Data("text".utf8).write(to: file)
        let store = MedicalCardStore(folder: folder)
        store.load()
        #expect(store.card == nil && store.damaged && (try? Data(contentsOf: file)) == Data("text".utf8))
        try store.delete()
        #expect(!store.damaged)
    }

    @Test func `an unreadable card is not shown as off and can be deleted`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = MedicalCardStore(folder: folder)
        var card = MedicalCard()
        card[.blood] = "Synthetic"
        try store.save(card)
        let file = folder.appending(path: "Card.json").path()
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file)
        store.load()
        #expect(store.card == nil && store.damaged)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file)
        store.load()
        #expect(store.card == card && !store.damaged)
        try store.delete()
        #expect(!FileManager.default.fileExists(atPath: folder.path()))
    }

    @Test func `the text has a limit`() {
        var card = MedicalCard()
        card[.other] = String(repeating: "X", count: MedicalCard.limit + 10)
        #expect(card[.other].count == MedicalCard.limit)
    }
}

@Suite @MainActor struct PaperCodeTests {
    @Test(arguments: PaperFormat.allCases) func `the code has only the selected contacts and points`(_ format: PaperFormat) throws {
        var plan = Household()
        plan.contacts = [TrustedContact(name: "Aunt", phone: "0555 0101"), TrustedContact(name: "Private friend", phone: "0555 0999")]
        plan.points = [MeetingPoint(name: "Gate", latitude: 41.7, longitude: 44.8, updated: start)]
        plan.windowNote = "Hidden note"
        var selection = PaperSelection(plan, app: english)
        #expect(!selection.code && !selection.coordinates)
        #expect(PaperPlan(plan: plan, selection: selection, format: format, app: english).codeText == nil)
        selection.code = true
        selection.contacts = [plan.contacts[0].id]
        let paper = PaperPlan(plan: plan, selection: selection, format: format, app: english)
        let text = try #require(paper.codeText)
        #expect(text.contains("Aunt") && text.contains("0555 0101") && text.contains("Gate"))
        for value in ["Private friend", "Hidden", "41.7"] { #expect(!text.contains(value)) }
        let document = try #require(PDFDocument(data: paper.pdf()))
        let messages = try (0 ..< document.pageCount).flatMap { index -> [String] in
            let image = try #require(document.page(at: index)).thumbnail(of: CGSize(width: 1800, height: 2600), for: .mediaBox)
            let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil)
            return try (detector?.features(in: #require(CIImage(image: image))) ?? []).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
        }
        #expect(messages == [text])
        plan.contacts = (0 ..< 90).map { TrustedContact(name: "Контакт \($0)", phone: "0555 \(1000 + $0)") }
        selection.contacts = Set(plan.contacts.map(\.id))
        let long = try #require(PaperPlan(plan: plan, selection: selection, format: format, app: english).codeText)
        #expect(long.utf8.count <= PaperPlan.codeLimit && !PaperPlan(plan: plan, selection: selection, format: format, app: english).codeIsComplete)
    }
}
