import CoreLocation
import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let start = Date(timeIntervalSince1970: 1_800_000_000)
private let english = AppLocale(language: .english, region: "001")

/// All positions in these tests are synthetic.
private func point(_ latitude: Double = 42.5063, _ longitude: Double = 1.5218, accuracy: Double = 12, at date: Date = start) -> GeoPoint {
    GeoPoint(latitude: latitude, longitude: longitude, accuracy: accuracy, date: date)
}

private func plan(_ name: String) -> Household {
    var plan = Household()
    plan.members[0].name = name
    plan.setOwner(plan.members[0].id)
    return plan
}

/// Ann shares her location. Ben trusts Ann.
private func family() throws -> (ann: Household, ben: Household) {
    var (ann, ben) = (plan("Ann"), plan("Ben"))
    func add(_ other: Household, to plan: inout Household) -> UUID {
        var member = Member()
        member.name = other.members[0].name
        plan.members.append(member)
        return member.id
    }
    let (there, here) = (add(ben, to: &ann), add(ann, to: &ben))
    try ann.prepareExchange()
    try ben.prepareExchange()
    try ann.trust(DeviceCard(device: ben.thisDevice, keys: ben.exchange!.keys.open, person: "Ben"), member: there, knowsMeAs: here, at: start)
    try ben.trust(DeviceCard(device: ann.thisDevice, keys: ann.exchange!.keys.open, person: "Ann"), member: here, knowsMeAs: there, at: start)
    ann.members[0].sharesLocation = true
    return (ann, ben)
}

private extension Household {
    mutating func addStatus(_ location: GeoPoint?) -> UUID {
        var entry = CheckIn(kind: .moving, place: "Gate", created: start, member: me, author: me, device: thisDevice)
        entry.location = location
        history.append(entry)
        return entry.id
    }
}

@Suite struct LocationSharingTests {
    @Test func `the sender decides for each status`() throws {
        var (ann, ben) = try family()
        let (first, second) = (ann.addStatus(point()), ann.addStatus(point()))
        try ann.sendReport(first, to: ben.thisDevice, at: start)
        try ann.sendReport(second, to: ben.thisDevice, withLocation: false, at: start)
        _ = try ben.openBundle(ann.bundle(for: ben.thisDevice), at: start)
        #expect(ben.history.map(\.location) == [point(), nil])
        // The saved status of the sender does not change.
        #expect(ann.history.map(\.location) == [point(), point()])
    }

    @Test func `a withdrawn consent stops saved and waiting locations`() throws {
        var (ann, ben) = try family()
        let (first, second) = (ann.addStatus(point()), ann.addStatus(point()))
        try ann.sendReport(first, to: ben.thisDevice, at: start)
        ann.members[0].sharesLocation = false
        ann.stopSharedLocations(at: start)
        try ann.sendReport(second, to: ben.thisDevice, at: start)
        #expect(!ann.canSendLocation(of: ann.history[0]))
        _ = try ben.openBundle(ann.bundle(for: ben.thisDevice), at: start)
        #expect(ben.history.map(\.location) == [nil, nil] && ben.history.map(\.place) == ["Gate", "Gate"])
        // The status itself still gets its receipt.
        _ = try ann.openBundle(ben.bundle(for: ann.thisDevice), at: start)
        #expect(ann.exchange?.outgoing.allSatisfy { $0.state == .received } == true)
    }

    @Test func `a new consent does not change the waiting statuses`() throws {
        var (ann, ben) = try family()
        let id = ann.addStatus(point())
        try ann.sendReport(id, to: ben.thisDevice, at: start)
        let old = ann
        ann.members[1].sharesLocation = true
        ann.stopSharedLocations(at: start)
        #expect(ann.exchange == old.exchange)
    }

    @Test func `the delivered status stays one record after a withdrawal`() throws {
        var (ann, ben) = try family()
        let id = ann.addStatus(point())
        try ann.sendReport(id, to: ben.thisDevice, at: start)
        _ = try ben.openBundle(ann.bundle(for: ben.thisDevice), at: start)
        ann.members[0].sharesLocation = false
        ann.stopSharedLocations(at: start)
        _ = try ben.openBundle(ann.bundle(for: ben.thisDevice), at: start)
        #expect(ben.history.map(\.location) == [point()])
    }

    @Test func `a report about another person has no location`() throws {
        var (ann, _) = try family()
        var report = CheckIn(kind: .safe, place: "", created: start, member: ann.members[1].id, author: ann.me, device: ann.thisDevice, source: .call)
        report.location = point()
        ann.history.append(report)
        #expect(!ann.canSendLocation(of: report))
    }

    @Test func `the text has the accuracy, and the time of an older position`() {
        var report = CheckIn(kind: .safe, place: "Gate", created: start)
        report.location = point()
        let text = report.text(english)
        #expect(text.contains("42.50630, 1.52180 (±12 m)"))
        report.location = point(at: start.addingTimeInterval(-7200))
        #expect(report.text(english).contains("(±12 m, " + english.timestamp(start.addingTimeInterval(-7200)) + ")"))
        #expect(!report.text(english, withLocation: false).contains("42.5"))
        #expect(!report.textDetails(english, at: start).contains("42.5"))
    }

    @Test func `a fast clock cannot make a position newer than its receipt`() {
        var report = CheckIn(kind: .safe, place: "", created: start, received: start)
        report.location = point(at: start.addingTimeInterval(3600))
        #expect(report.locationTime == start)
        report.location = point(at: start.addingTimeInterval(-3600))
        #expect(report.locationTime == start.addingTimeInterval(-3600))
    }

    @Test @MainActor func `the encrypted plan and a backup keep the location`() async throws {
        var (ann, _) = try family()
        _ = ann.addStatus(point())
        let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
        try vault.write(ann)
        #expect(try vault.read().history[0].location == point())
        let row = try #require(try vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        #expect(row.payload.range(of: Data("42.5063".utf8)) == nil)
        let backup = try await PlanBackup.make(ann, files: [:])
        #expect(backup.file.range(of: Data("42.5063".utf8)) == nil)
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan.history[0].location == point())
    }
}

@Suite struct LocationReadingTests {
    @Test func `only a fresh and valid position is used`() {
        var choice = LocationChoice(goal: 50)
        #expect(!choice.add(point(accuracy: 5, at: start.addingTimeInterval(-60)), at: start) && choice.best == nil)
        #expect(!choice.add(point(95, accuracy: 5), at: start) && choice.best == nil)
        #expect(!choice.add(point(accuracy: 900), at: start) && choice.best?.isPoor == true)
        #expect(!choice.add(point(accuracy: 2000), at: start) && choice.best?.accuracy == 900)
        #expect(choice.add(point(accuracy: 50), at: start) && choice.best?.isPoor == false)
    }

    @Test func `a distance inside the error has no direction`() {
        let far = point().way(to: point(42.5963))
        #expect((9900 ... 10100).contains(far.meters) && far.sector == 0)
        #expect(point().way(to: point(42.5964, accuracy: 20_000)).sector == nil)
        #expect(point().way(to: point()).sector == nil)
    }
}

@Suite @MainActor struct LocationMapTests {
    @Test func `a lock removes the family position from the map`() {
        let map = MapModel()
        let place = Destination(name: "Ann", coordinate: point().coordinate, isPrivate: true)
        map.opening = .point(place)
        map.forgetPrivateRoute()
        #expect(map.opening == nil)
        map.mark(place)
        map.center = place.coordinate
        #expect(map.marked == place && map.destination == nil)
        map.forgetPrivateRoute()
        #expect(map.marked == nil && map.center == nil)
    }

    @Test func `a lock removes a public route that starts at the family position`() {
        let map = MapModel()
        let place = Destination(name: "Ann", coordinate: point().coordinate, isPrivate: true)
        map.mark(place)
        map.center = place.coordinate
        map.go(to: Destination(name: "Hospital", coordinate: .init(latitude: 42.6, longitude: 1.6)))
        map.removeMark()
        #expect(map.origin == .point(place.coordinate))
        map.forgetPrivateRoute()
        #expect(map.destination == nil && map.origin == .center && map.center == nil)
    }
}
