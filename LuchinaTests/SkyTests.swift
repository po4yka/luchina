import Foundation
@testable import Luchina
import SwiftUI
import Testing

private let berlin = SkyPlace(latitude: 52.52, longitude: 13.405)!
private let berlinZone = TimeZone(identifier: "Europe/Berlin")!

private func date(_ text: String) -> Date { try! Date(text, strategy: .iso8601) }

/// The table of the U.S. Naval Observatory for 29 March 2026 has sunrise at 05:48 and sunset at 18:35 in UTC+1.
@Test func `the times use the clock of the place on a day when the clock changes`() throws {
    let sun = try #require(berlin.sun(at: date("2026-03-29T10:00:00Z"), zone: berlinZone))
    let locale = Locale(identifier: "de-DE")
    let day = date("2026-03-29T10:00:00Z")
    #expect(sun.rises.map { SkyView.clock(Date(timeIntervalSince1970: $0), day, berlinZone, locale) } == ["06:48"])
    #expect(sun.sets.map { SkyView.clock(Date(timeIntervalSince1970: $0), day, berlinZone, locale) } == ["19:35"])
    #expect(sun.isUp)
    // The day has 23 hours. Its last hour belongs to the same day, and the next hour does not.
    let last = try #require(berlin.sun(at: date("2026-03-29T21:30:00Z"), zone: berlinZone))
    let next = try #require(berlin.sun(at: date("2026-03-29T22:30:00Z"), zone: berlinZone))
    #expect(last.rises == sun.rises && next.rises != sun.rises)
}

@Test func `polar day and polar night are states without times`() throws {
    let tromso = try #require(SkyPlace(latitude: 69.6492, longitude: 18.9553))
    let zone = try #require(TimeZone(identifier: "Europe/Oslo"))
    let summer = try #require(tromso.sun(at: date("2026-06-21T10:00:00Z"), zone: zone))
    #expect(summer.daylight == .polarDay && summer.rises.isEmpty && summer.sets.isEmpty && summer.isUp)
    let winter = try #require(tromso.sun(at: date("2026-12-21T10:00:00Z"), zone: zone))
    #expect(winter.daylight == .polarNight && winter.rises.isEmpty && winter.sets.isEmpty && !winter.isUp)
}

@Test func `a place needs valid coordinates and a suitable time zone`() throws {
    #expect(SkyPlace(latitude: nil, longitude: 1) == nil)
    #expect(SkyPlace(latitude: 90.1, longitude: 1) == nil)
    #expect(SkyPlace(latitude: 1, longitude: -180.1) == nil)
    let now = date("2026-06-21T10:00:00Z")
    #expect(!berlin.suggestsAnotherZone(berlinZone, at: now))
    #expect(try berlin.suggestsAnotherZone(#require(TimeZone(identifier: "Asia/Tokyo")), at: now))
    // Kiribati is west of the 180° line and has UTC+14. The west of China is about three hours behind its clock.
    #expect(try !#require(SkyPlace(latitude: 1.87, longitude: -157.4)).suggestsAnotherZone(#require(TimeZone(identifier: "Pacific/Kiritimati")), at: now))
    #expect(try !#require(SkyPlace(latitude: 39.47, longitude: 75.99)).suggestsAnotherZone(#require(TimeZone(identifier: "Asia/Shanghai")), at: now))
}

@Test func `the Moon has a principal phase only near its exact time`() {
    let names: [(Double, MoonName)] = [(0, .new), (5, .new), (355, .new), (7, .waxingCrescent), (90, .firstQuarter), (100, .waxingGibbous),
                                       (180, .full), (200, .waningGibbous), (270, .lastQuarter), (300, .waningCrescent), (353, .waningCrescent)]
    for (angle, name) in names { #expect(MoonName(angle: angle) == name, "\(angle)") }
}

@Test func `the chart keeps left and right`() throws {
    let middle = try #require(SkyChart.point(azimuth: 0, altitude: 0, facing: 0))
    #expect(middle == CGPoint(x: 0.5, y: 1))
    // East is on the right when the user looks north, also across 0°.
    #expect(try #require(SkyChart.point(azimuth: 30, altitude: 10, facing: 350)).x > 0.5)
    #expect(try #require(SkyChart.point(azimuth: 330, altitude: 10, facing: 10)).x < 0.5)
    #expect(SkyChart.point(azimuth: 180, altitude: 10, facing: 0) == nil)
    #expect(SkyChart.point(azimuth: 180, altitude: 89, facing: 0) == nil)
}

@Test func `the chart follows only an accurate direction from true north`() throws {
    func compass(_ trueHeading: Double, _ accuracy: Double, here: Bool = true) -> StarsView.Compass {
        .init(Bearing(trueHeading: trueHeading, magneticHeading: 100, accuracy: accuracy), isHereAndNow: here)
    }
    #expect(compass(110, 8) == .follows(110))
    #expect(compass(110, 35) == .inaccurate)
    #expect(compass(-1, 8) == .magnetic)
    #expect(compass(110, -1) == .missing)
    #expect(compass(110, 8, here: false) == .elsewhere)
}

@Test func `every object and figure has a name in the catalogs`() throws {
    var names: Set<String> = []
    for hour in stride(from: 0, to: 24 * 366, by: 5) {
        for latitude in [-80.0, 80] {
            names.formUnion(try #require(sky(latitude: latitude, longitude: 0, time: 1_767_225_600 + Double(hour) * 3600)).objects.map(\.name))
        }
    }
    #expect(names.count == 75)
    #expect(Set(SkyChart.figures.joined()).isSubset(of: names))
    let russian = AppLocale(language: .russian, region: "RU")
    for name in names {
        let title = russian.text(String.LocalizationValue(name), table: "Stars")
        #expect(title != name && !title.isEmpty, "\(name)")
    }
    #expect(Bundle.main.url(forResource: "AstronomyEngine-LICENSE", withExtension: "txt") != nil)
}
