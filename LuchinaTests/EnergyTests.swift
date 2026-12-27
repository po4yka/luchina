import Foundation
@testable import Luchina
import Testing

@MainActor @Suite final class EnergyTests {
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private var level: EnergyStore.Level? = .init(percent: 90, onBattery: true)
    private var lowPower = false
    private var stops = 0

    deinit { try? FileManager.default.removeItem(at: folder) }

    private func store() -> EnergyStore {
        EnergyStore(file: LocalFile(folder: folder), read: { [unowned self] in level }, isLowPower: { [unowned self] in MainActor.assumeIsolated { lowPower } },
                    stopOptionalWork: { [unowned self] in stops += 1 })
    }

    private func reading(_ hours: Double, _ percent: Int) -> EnergyRecord.Reading {
        .init(time: start.addingTimeInterval(hours * 3600), percent: percent, onBattery: true)
    }

    @Test func `the record has limits and no reading from the future`() {
        var record = EnergyRecord()
        record.add(reading(0, 100))
        record.add(reading(6, 90))
        // The clock went back.
        record.add(reading(3, 80))
        #expect(record.readings.map(\.percent) == [100, 80])
        record.add(reading(8 * 24, 70))
        #expect(record.readings.map(\.percent) == [70])
        for minute in 0 ..< 600 { record.add(reading(8 * 24 + Double(minute) / 60, 60)) }
        #expect(record.readings.count == EnergyRecord.readingLimit)
    }

    @Test func `readings without a sufficient drop give no time`() throws {
        var record = EnergyRecord()
        record.add(reading(0, 90))
        #expect(record.estimate(at: start) == nil)
        record.add(reading(4, 50))
        let estimate = try #require(record.estimate(at: start.addingTimeInterval(4 * 3600)))
        #expect(estimate.shortestMinutes < 300 && 300 < estimate.longestMinutes)
        #expect(record.estimate(at: start.addingTimeInterval(20 * 3600)) == nil)
    }

    @Test func `external batteries count only with the capacity of this iPhone`() throws {
        var record = EnergyRecord()
        record.banks = [PowerBank(capacity: Capacity(amount: 10000), percent: 100)]
        #expect(record.external == nil)
        #expect(record.budget(percent: 60, at: start)?.percent == 20)
        record.phone = Capacity(amount: 18.5, unit: .wattHours)
        // 37 Wh, of which 50 to 75 percent reach a battery of 18.5 Wh.
        #expect(record.external == PercentRange(low: 100, high: 150))
        #expect(record.budget(percent: 60, at: start)?.percent == 53)
    }

    @Test func `the record remains after a restart, outside backups`() throws {
        let first = store()
        #expect(first.level?.percent == 90)
        #expect(first.update { $0.days = 5 })
        level = .init(percent: 80, onBattery: true)
        let second = store()
        #expect(second.record.days == 5)
        #expect(second.record.readings.map(\.percent) == [90, 80])
        #expect(second.record.readings.map(\.resumed) == [true, true])
        // The start time of the system is the same for both.
        let starts = second.record.readings.map(\.started)
        #expect(starts[0] > 0 && abs(starts[0] - starts[1]) <= 1)
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(second.delete())
        #expect(!FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)))
        #expect(second.record == EnergyRecord())
    }

    @Test func `a time in the background is a gap in the chart`() {
        let store = store()
        let now = Date.now
        store.becomeActive(at: now.addingTimeInterval(100))
        store.enterBackground(at: now.addingTimeInterval(200))
        // iOS reports a level before it suspends the app.
        level = .init(percent: 85, onBattery: true)
        store.capture(at: now.addingTimeInterval(201))
        #expect(store.level?.percent == 85)
        level = .init(percent: 60, onBattery: true)
        store.becomeActive(at: now.addingTimeInterval(20000))
        #expect(store.record.lines.map { $0.readings.map(\.percent) } == [[90, 90, 90], [60]])
    }

    @Test func `a device without a battery level records nothing`() {
        level = nil
        let store = store()
        #expect(store.level == nil)
        #expect(store.record.readings.isEmpty)
    }

    @Test func `a damaged file stays until the user deletes it`() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "Data.json")
        let damage = Data("{damaged".utf8)
        try damage.write(to: file)
        let store = store()
        #expect(store.damaged)
        #expect(store.level?.percent == 90)
        #expect(!store.update { $0.days = 9 })
        store.capture()
        #expect(try Data(contentsOf: file) == damage)
        #expect(store.delete())
        #expect(!store.damaged)
        #expect(store.update { $0.days = 9 })
    }

    @Test func `low power mode stops optional work once`() {
        let store = store()
        store.checkPower()
        #expect(stops == 0)
        lowPower = true
        store.checkPower()
        store.checkPower()
        #expect(store.lowPower)
        #expect(stops == 1)
        lowPower = false
        store.checkPower()
        #expect(!store.lowPower)
    }
}
