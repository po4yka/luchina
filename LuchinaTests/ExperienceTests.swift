import Foundation
@testable import Luchina
import Testing

private let app = AppLocale(language: .english, region: "GE")
private let day = 86400.0

@Test func `each mode shows the priorities of the specification`() {
    #expect(Mode.normal.priorities == [.readiness, .expiring, .updates])
    #expect(Mode.preparing.priorities == [.nextDay, .battery, .downloads, .cash, .confirmation])
    #expect(Mode.offline.priorities == [.channels, .exchange, .family, .contacts, .points])
    #expect(Mode.blackout.priorities == [.battery, .water, .food, .medicines, .guides])
    #expect(Mode.evacuating.priorities == [.gathering, .people, .route, .documents, .things, .guides])
}

@Test func `a locked plan leaves only public priorities`() {
    let open = Set(Mode.allCases.flatMap(\.priorities).filter { !$0.isPrivate })
    #expect(open == [.readiness, .updates, .battery, .downloads, .channels, .guides])
}

@Test func `only two failed sites give a suggestion and more serious modes get none`() {
    #expect(Mode.normal.suggestsOffline(local: false, foreign: false))
    #expect(Mode.preparing.suggestsOffline(local: false, foreign: false))
    for (local, foreign) in [(nil, nil), (true, false), (false, true), (false, nil), (nil, false), (true, true)] as [(Bool?, Bool?)] {
        #expect(!Mode.normal.suggestsOffline(local: local, foreign: foreign))
    }
    for mode in [Mode.offline, .blackout, .evacuating] { #expect(!mode.suggestsOffline(local: false, foreign: false)) }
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
    #expect(state(now - 29 * day) == .good)
    #expect(state(now - 31 * day) == .attention)
    // The clock was wrong, so the age has no meaning.
    #expect(state(now + day) == .unknown)
    plan.revision.date = now - day
    #expect(state(now - 2 * day) == .attention)
    #expect(state(now) == .good)
    // A locked plan can have a later change, so the file is not "in order".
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
    #expect(value.state == .info && value.detail == "Compass\nGuides without a complete review — 3")
    #expect(line(.unavailable, ReadinessFacts()).state == .good)
    #expect(line(.maps, ReadinessFacts()).state == .info)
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

@Test func `a call list has only other people with a usable number`() {
    var plan = Household()
    plan.members[0].phone = "+995 555 000 000"
    plan.contacts = [TrustedContact(name: "Sample", phone: "+995 (555) 00-00-01"), TrustedContact(name: "No number"), TrustedContact(phone: "ext;*#")]
    let targets = plan.callable(app)
    #expect(targets.map(\.name) == ["Sample"])
    #expect(targets.first?.url?.absoluteString == "tel:+995555000001")
    func link(_ phone: String) -> String? { CallTarget(id: UUID(), name: "", phone: phone).url?.absoluteString }
    // An extension and a second number are not a part of the first number.
    #expect(link("0322 000 001,15") == "tel:0322000001")
    #expect(link("0322 000 001 ext. 15") == "tel:0322000001")
    #expect(link("+995 555 000 001 +995 555 000 002") == "tel:+995555000001")
    #expect(link("0322000001 0322000002") == nil)
}

@MainActor @Test func `the tour has only functions of this build`() {
    let steps = TourStep.available
    #expect(steps.first == .urgent)
    #expect(steps.contains(.places) == (PackageStore.shared.trust.canDownload || !PackageStore.shared.savedMaps.isEmpty))
}
