import CoreLocation
import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let app = AppLocale(language: .english, region: "GE")
private let day = 86400.0

@Test func `each mode shows the priorities of the specification`() {
    #expect(Mode.normal.priorities == [.readiness, .expiring, .updates])
    #expect(Mode.preparing.priorities == [.threats, .nextDay, .battery, .downloads, .cash, .confirmation])
    #expect(Mode.offline.priorities == [.channels, .guides, .exchange, .family, .contacts, .points])
    #expect(Mode.blackout.priorities == [.battery, .water, .food, .medicines, .guides])
    #expect(Mode.evacuating.priorities == [.guides, .gathering, .people, .route, .documents, .things])
}

@Test func `a locked plan leaves only public priorities`() {
    let open = Set(Mode.allCases.flatMap(\.priorities).filter { !$0.isPrivate })
    #expect(open == [.readiness, .updates, .battery, .downloads, .channels, .guides, .things, .threats])
}

@Test func `only a check without an answer gives a suggestion and more serious modes get none`() {
    for result in [Connectivity.noPath, .noneRespond, .namesFail] {
        #expect(Mode.normal.suggestsOffline(result) && Mode.preparing.suggestsOffline(result))
        for mode in [Mode.offline, .blackout, .evacuating] { #expect(!mode.suggestsOffline(result)) }
    }
    #expect(!Mode.normal.suggestsOffline(nil))
    #expect(!Mode.normal.suggestsOffline(diagnose(path: .available, signIn: .expected, sites: [.responded, .responded])))
}

@Test func `the saved mode has a stable name`() {
    #expect(Mode.allCases.map(\.rawValue) == ["normal", "preparing", "offline", "blackout", "evacuating"])
}

@Test func `an outage links only to guides that exist in the source`() {
    let files = Set(GuideLibrary.bundledFiles.keys)
    #expect(Mode.blackout.guides.allSatisfy(files.contains))
}

@MainActor @Test func `water and hospital need a map with places`() throws {
    #expect(!Shortcut.water.isAvailable(package: nil, area: nil))
    #expect(!Shortcut.hospital.isAvailable(package: nil, area: nil))
    let folder = URL(filePath: "/nonexistent")
    let empty = try InstalledPackage(manifest: manifest(files: ["map.pmtiles"]), folder: folder)
    #expect(!Shortcut.water.isAvailable(package: empty, area: nil))
    let full = try InstalledPackage(manifest: manifest(files: ["map.pmtiles", "places.json"]), folder: folder)
    #expect(Shortcut.water.isAvailable(package: full, area: nil))
    #expect(Shortcut.phrases.isAvailable(package: nil, area: nil) == !Phrasebook.bundled.available.isEmpty)
}

private func manifest(files: [String]) throws -> PackageManifest {
    let list = files.map { ["path": $0, "size": 1, "sha256": String(repeating: "0", count: 64)] as [String: Any] }
    let data = try JSONSerialization.data(withJSONObject: [
        "format": 1, "id": "sample", "type": "map", "version": 1, "minimumApp": "0.1.0", "name": ["en": "Sample"], "published": "2026-12-01",
        "license": "Test", "attribution": "Test", "source": "https://example.org", "size": files.count, "files": list,
    ])
    return try JSONDecoder().decode(PackageManifest.self, from: data)
}

@MainActor private func line(_ kind: ReadinessLine.Kind, _ facts: ReadinessFacts, at date: Date = .now) -> ReadinessLine {
    facts.lines(app, at: date).first { $0.id == kind }!
}

@MainActor @Test func `values that the app did not read are unknown`() {
    let facts = ReadinessFacts(phraseLanguages: ["en"])
    for kind in [ReadinessLine.Kind.supplies, .guideVoice, .phraseVoices, .storage, .backup, .exchange] {
        #expect(line(kind, facts).state == .unknown, "\(kind)")
    }
    #expect(facts.lines(app, at: .now).count == ReadinessLine.Kind.allCases.count)
}

@MainActor @Test func `the age of the backup follows the review interval and the plan`() {
    let now = Date.now
    var plan = Household()
    plan.inventory.reviewDays = 30
    func state(_ backup: Date?) -> ReadinessLine.State { line(.backup, ReadinessFacts(plan: plan, backup: backup), at: now).state }
    #expect(state(now) == .unknown)
    plan.lastBackup = .init(date: now - 29 * day)
    #expect(state(now - 29 * day) == .good)
    #expect(state(now) == .unknown)
    plan.lastBackup = .init(date: now - 31 * day)
    #expect(state(now - 31 * day) == .attention)
    plan.lastBackup = .init(date: now + day)
    #expect(state(now + day) == .unknown)
    plan.lastBackup = .init(date: now - 2 * day)
    plan.revision.date = now - day
    #expect(state(now - 2 * day) == .attention)
    plan.lastBackup = .init(date: now)
    #expect(state(now) == .good)
    plan.lastBackup?.changed = true
    #expect(state(now) == .attention)
    #expect(line(.backup, ReadinessFacts(backup: now), at: now).state == .unknown)
}

@Test func `an entered category without an estimate is not empty`() {
    var plan = Household()
    #expect(plan.missingEstimate(.water, app) == "Not set")
    plan.stocks[.water] = Stock(amount: 5, person: 1)
    #expect(plan.missingEstimate(.water, app) == "Add batch")
}

@MainActor @Test func `a lock forgets the private route that the map did not open`() {
    let map = MapModel()
    map.opening = .places(.water)
    map.forgetPrivateRoute()
    #expect(map.opening == .places(.water))
    map.opening = .route(Destination(name: "Sample", coordinate: .init(latitude: 42.5, longitude: 1.5), isPrivate: true))
    map.forgetPrivateRoute()
    #expect(map.opening == nil)
}

@MainActor @Test func `a lock forgets the position of a map with meeting points`() {
    let map = MapModel(), point = CLLocationCoordinate2D(latitude: 42.5, longitude: 1.5)
    func look() { (map.center, map.zoom, map.origin) = (point, 17, .point(point)) }
    look()
    map.forgetPrivateRoute()
    #expect(map.center != nil && map.zoom == 17 && map.origin == .point(point))
    map.showPrivatePins()
    map.forgetPrivateRoute()
    #expect(map.center == nil && map.zoom == nil && map.origin == .center && map.command != nil)
    look()
    map.go(to: Destination(name: "Hospital", coordinate: .init(latitude: 42.6, longitude: 1.6)))
    map.showPrivatePins()
    map.forgetPrivateRoute()
    #expect(map.center == nil && map.origin == .point(point) && map.destination != nil)
    map.removeRoute()
    #expect(map.origin == .center)
}

@MainActor @Test func `storage compares the selected size with the free space`() {
    #expect(line(.storage, ReadinessFacts(freeSpace: 1_000_000_000)).state == .good)
    #expect(line(.storage, ReadinessFacts(freeSpace: 100_000_000)).state == .attention)
    #expect(line(.storage, ReadinessFacts(freeSpace: 1_000_000_000, level: .personal)).state == .attention)
    #expect(line(.storage, ReadinessFacts(freeSpace: 1_000_000_000, installedSize: 4_500_000_000, level: .personal)).state == .good)
}

@MainActor @Test func `voices use the language of the guides`() {
    #expect(line(.guideVoice, ReadinessFacts(voices: ["en"])).state == .good)
    #expect(line(.guideVoice, ReadinessFacts(voices: ["ru"])).state == .attention)
    let some = line(.phraseVoices, ReadinessFacts(voices: ["en"], phraseLanguages: ["en", "ka"]))
    #expect(some.state == .info && some.detail == "Voices for 1 of 2 languages")
}

@MainActor @Test func `missing functions are named`() {
    let value = line(.unavailable, ReadinessFacts(hiddenGuides: 3, missing: ["Compass"]))
    #expect(value.state == .info && value.detail == "Compass\nWithdrawn guides — 3")
    #expect(line(.unavailable, ReadinessFacts()).state == .good)
    #expect(line(.maps, ReadinessFacts()).state == .info)
    #expect(line(.rehearsal, ReadinessFacts(plan: Household(), rehearsal: .now - 2000 * day)).state == .attention)
    #expect(line(.maps, ReadinessFacts(canDownload: true)).state == .attention)
}

@Test func `preparation does not guess the state of a locked plan`() {
    for step in PreparationStep.allCases {
        let expected: Bool? = [.size, .rehearsal].contains(step) ? false : nil
        #expect(step.isDone(plan: nil, level: nil, rehearsal: nil) == expected, "\(step)")
    }
    var plan = Household()
    #expect(PreparationStep.contact.isDone(plan: plan, level: nil, rehearsal: nil) == false)
    plan.contacts = [TrustedContact(name: "Sample")]
    #expect(PreparationStep.contact.isDone(plan: plan, level: nil, rehearsal: nil) == false)
    plan.contacts[0].anotherRegion = true
    #expect(PreparationStep.contact.isDone(plan: plan, level: nil, rehearsal: nil) == true)
}

@Test func `a rehearsal needs each step and no connection`() {
    let all = Set(RehearsalStep.steps(hasMap: false).map(\.rawValue))
    #expect(!all.contains("map"))
    #expect(RehearsalStep.canFinish(all, hasMap: false, offline: true))
    #expect(!RehearsalStep.canFinish(all, hasMap: true, offline: true))
    #expect(!RehearsalStep.canFinish(all, hasMap: false, offline: false))
    #expect(!RehearsalStep.canFinish(all, hasMap: false, offline: nil))
    #expect(!RehearsalStep.canFinish(all.subtracting(["plan"]), hasMap: false, offline: true))
}

@Test func `a call list has only other people with a phone number`() {
    var plan = Household()
    plan.members[0].phone = "+995 555 000 000"
    plan.contacts = [TrustedContact(name: "Sample", phone: "+995 (555) 00-00-01"), TrustedContact(name: "No number"), TrustedContact(name: "Unclear", phone: "ext;*#")]
    let targets = plan.callable(app)
    #expect(targets.map(\.name) == ["Sample", "Unclear"])
    #expect(targets.map { $0.url?.absoluteString } == ["tel:+995555000001", nil])
}

@Test(arguments: [
    ("+995 555 000 001", "+995555000001"), ("0322 000 001", "0322000001"), ("8 (495) 000-00-01", "84950000001"), ("00 995 555 000 001", "00995555000001"),
    ("\u{202A}+995\u{A0}555\u{A0}000\u{A0}001\u{202C}", "+995555000001"), ("\u{200E}+995 555 000 001", "+995555000001"),
    ("0322 000 001,15", "0322000001"), ("0322 000 001 ext. 15", "0322000001"), ("0322 000 001 доб. 15", "0322000001"), ("0322000001; 0322000002", "0322000001"),
])
func `a clear number gives a call link`(text: String, number: String) {
    #expect(CallTarget(id: UUID(), name: "", phone: text).url?.absoluteString == "tel:" + number)
}

@Test(arguments: [
    "1-800-FLOWERS", "555 1234 / 555 5678", "030/1234567", "555 1234 or 555 5678", "555 1234\n555 5678", "555 1234 555 5678", "0322000001 0322000002",
    "+995 555 000 001 +995 555 000 002", "+44 (0)20 7946 0018", "*100#", "#31#0322000001", "0322000001*2", "030, 1234567", "+", "12", "٠٣٢٢٠٠٠٠٠١", "+0322000001",
])
func `a number that is not clear gives no call link`(text: String) {
    #expect(CallTarget(id: UUID(), name: "", phone: text).url == nil)
}

@MainActor @Test func `a lock waits until the urgent guides close`() async throws {
    let session = Session()
    session.hide()
    session.urgent = true
    session.leaveGuide()
    #expect(session.hidden)
    session.urgent = false
    #expect(!session.hidden)
    session.hide()
    session.urgent = true
    session.lock()
    #expect(!session.hidden && !session.urgent)
}

@MainActor @Test func `an unlock has no effect after the urgent guides open`() async throws {
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    let session = Session()
    await session.unlock(app) { _ in session.urgent = true; return vault }
    #expect(session.household == nil && !session.opening)
    session.urgent = false
    await session.unlock(app) { _ in vault }
    #expect(session.household != nil)
}

@MainActor @Test func `the tour has only functions of this build`() {
    let steps = TourStep.available
    #expect(steps.first == .urgent)
    #expect(steps.contains(.places) == (PackageStore.shared.trust.canDownload || !PackageStore.shared.savedMaps.isEmpty))
}
