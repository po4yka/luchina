import CoreLocation
import SwiftUI

extension Tool {
    static let sky = Tool(
        id: "sky",
        symbol: "sun.horizon",
        title: { $0.text("Sun, Moon and stars", table: "Sky") },
        detail: { $0.text("Daylight, Moon phase, planets and north for a place", table: "Sky") },
        screen: { AnyView(SkyView()) }
    )
}

struct SkyPlace: Equatable {
    let latitude: Double
    let longitude: Double
    /// False for coordinates that the user entered.
    let isHere: Bool

    init?(latitude: Double?, longitude: Double?, isHere: Bool = false) {
        guard let latitude, let longitude, abs(latitude) <= 90, abs(longitude) <= 180 else { return nil }
        self.latitude = latitude
        self.longitude = longitude
        self.isHere = isHere
    }

    /// The local time follows the Sun within a few hours in every time zone.
    func suggestsAnotherZone(_ zone: TimeZone, at date: Date) -> Bool {
        let hours = Double(zone.secondsFromGMT(for: date)) / 3600 - longitude / 15
        return abs(hours - 24 * (hours / 24).rounded()) > 3.5
    }

    /// The local day has 23 or 25 hours when the clock changes.
    func sun(at date: Date, zone: TimeZone) -> SunDay? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let day = calendar.dateInterval(of: .day, for: date) else { return nil }
        return sunDay(latitude: latitude, longitude: longitude, start: day.start.timeIntervalSince1970,
                      end: day.end.timeIntervalSince1970, now: date.timeIntervalSince1970)
    }
}

enum MoonName: Int, CaseIterable {
    case new, waxingCrescent, firstQuarter, waxingGibbous, full, waningGibbous, lastQuarter, waningCrescent

    /// A principal phase has its name for about half a day before and after the exact time.
    init(angle: Double) {
        let quarter = (angle / 90).rounded()
        let index = abs(angle - quarter * 90) <= 6 ? Int(quarter) * 2 : Int(angle / 90) * 2 + 1
        self = Self.allCases[index % 8]
    }

    var symbol: String {
        switch self {
        case .new: "moonphase.new.moon"
        case .waxingCrescent: "moonphase.waxing.crescent"
        case .firstQuarter: "moonphase.first.quarter"
        case .waxingGibbous: "moonphase.waxing.gibbous"
        case .full: "moonphase.full.moon"
        case .waningGibbous: "moonphase.waning.gibbous"
        case .lastQuarter: "moonphase.last.quarter"
        case .waningCrescent: "moonphase.waning.crescent"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .new: app.text("New moon", table: "Sky")
        case .waxingCrescent: app.text("Waxing crescent", table: "Sky")
        case .firstQuarter: app.text("First quarter", table: "Sky")
        case .waxingGibbous: app.text("Waxing gibbous", table: "Sky")
        case .full: app.text("Full moon", table: "Sky")
        case .waningGibbous: app.text("Waning gibbous", table: "Sky")
        case .lastQuarter: app.text("Last quarter", table: "Sky")
        case .waningCrescent: app.text("Waning crescent", table: "Sky")
        }
    }
}

struct SkyView: View {
    @Environment(\.appLocale) private var app
    @State private var sensor = CompassSensor()
    @State private var entersPlace = false
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var zoneName: String?
    @State private var usesNow = true
    @State private var selected = Date.now

    /// The core accepts the years 1900 to 2099. One day at each end is free for the limits of the local day.
    private static let dates = Date(timeIntervalSince1970: -2_208_902_400) ... Date(timeIntervalSince1970: 4_102_358_400)

    private var zone: TimeZone { zoneName.flatMap(TimeZone.init(identifier:)) ?? .current }

    private var place: SkyPlace? {
        entersPlace
            ? SkyPlace(latitude: latitude.number(in: app.locale), longitude: longitude.number(in: app.locale))
            : SkyPlace(latitude: sensor.location?.coordinate.latitude, longitude: sensor.location?.coordinate.longitude, isHere: true)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let date = usesNow ? context.date : selected
            Form {
                placeSection(date)
                timeSection
                if let place {
                    if let sun = place.sun(at: date, zone: zone) { sunSection(sun, date) }
                    if let moon = moonDay(time: date.timeIntervalSince1970) { moonSection(moon, south: place.latitude < 0) }
                    Section {
                        NavigationLink {
                            StarsView(place: place, zone: zone, selected: usesNow ? nil : selected)
                        } label: {
                            DetailLabel(title: app.text("Stars, planets and north", table: "Sky"),
                                        detail: app.text("Opens with a red display in the dark", table: "Sky"), symbol: "sparkles")
                        }.accessibilityIdentifier("sky.stars")
                    }
                }
                Section {
                    NavigationLink(app.text("Sources and licenses", table: "Sky")) { SkySources() }
                }
            }
        }
        .navigationTitle(app.text("Sun, Moon and stars", table: "Sky"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible(start: sensor.start, stop: sensor.stop)
    }

    private func placeSection(_ date: Date) -> some View {
        Section {
            Toggle(app.text("Enter coordinates", table: "Sky"), isOn: $entersPlace).accessibilityIdentifier("sky.manual")
            if entersPlace {
                // The decimal pad has no minus sign.
                EntryField(title: app.text("Latitude"), prompt: app.decimal(41.7, fraction: 1 ... 1), text: $latitude,
                           keyboard: .numbersAndPunctuation, fieldID: "sky.latitude")
                EntryField(title: app.text("Longitude"), prompt: app.decimal(44.8, fraction: 1 ... 1), text: $longitude,
                           keyboard: .numbersAndPunctuation, fieldID: "sky.longitude")
                if place == nil {
                    Text(app.text("Enter degrees from −90 to 90 for the latitude and from −180 to 180 for the longitude. South and west are negative.", table: "Sky"))
                        .accessibilityIdentifier("sky.invalid")
                }
            } else if let place {
                LabeledContent(app.text("Latitude"), value: app.decimal(place.latitude, fraction: 2 ... 2) + "°")
                LabeledContent(app.text("Longitude"), value: app.decimal(place.longitude, fraction: 2 ... 2) + "°")
            } else if sensor.isDenied {
                Text(app.text("Location access is off. Enter the coordinates or allow access in the iPhone settings.", table: "Sky"))
                    .accessibilityIdentifier("sky.denied")
            } else {
                Label(app.text("Looking for your position. You can enter the coordinates instead.", table: "Sky"), systemImage: "location.magnifyingglass")
            }
            NavigationLink {
                ZonePicker(app: app, title: app.text("Time zone of the place", table: "Sky"), selection: $zoneName)
            } label: {
                LabeledContent(app.text("Time zone of the place", table: "Sky"), value: zone.identifier)
            }.accessibilityIdentifier("sky.zone")
            if let place, place.suggestsAnotherZone(zone, at: date) {
                Label(app.text("This time zone does not agree with the longitude. Select the time zone of the place, or the local times are wrong.", table: "Sky"),
                      systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("sky.zoneWarning")
            }
        } header: {
            Text(app.text("Place", table: "Sky"))
        } footer: {
            Text(app.text("The app does not save or send the place.", table: "Sky"))
        }
    }

    private var timeSection: some View {
        Section {
            Toggle(app.text("Use the time now", table: "Sky"), isOn: $usesNow).accessibilityIdentifier("sky.now")
            if !usesNow {
                DatePicker(app.text("Date and time", table: "Sky"), selection: $selected, in: Self.dates)
                    .environment(\.timeZone, zone)
                    .environment(\.locale, app.locale)
            }
        }
    }

    private func sunSection(_ sun: SunDay, _ date: Date) -> some View {
        Section {
            switch sun.daylight {
            case .polarDay:
                Label(app.text("Polar day. The Sun does not set on this day.", table: "Sky"), systemImage: "sun.max")
                    .accessibilityIdentifier("sky.polarDay")
            case .polarNight:
                Label(app.text("Polar night. The Sun does not rise on this day.", table: "Sky"), systemImage: "moon.stars")
                    .accessibilityIdentifier("sky.polarNight")
            case .changes:
                if sun.rises.isEmpty { Text(app.text("No sunrise on this day", table: "Sky")) }
                if sun.sets.isEmpty { Text(app.text("No sunset on this day", table: "Sky")) }
                let events = (sun.rises.map { ($0, true) } + sun.sets.map { ($0, false) }).sorted { $0.0 < $1.0 }
                ForEach(events, id: \.0) { time, rises in
                    LabeledContent(rises ? app.text("Sunrise", table: "Sky") : app.text("Sunset", table: "Sky"), value: clock(time, date))
                }
            }
            let next = sun.isUp ? sun.nextSet : sun.nextRise
            let seconds = next - date.timeIntervalSince1970
            if sun.isUp, seconds < 86400 {
                LabeledContent(app.text("Remaining daylight", table: "Sky"), value: duration(seconds))
                    .accessibilityIdentifier("sky.remaining")
            } else if !sun.isUp {
                LabeledContent(app.text("Now"), value: app.text("The Sun is below the horizon", table: "Sky"))
            }
            if sun.daylight != .changes || !sun.isUp || seconds >= 86400 {
                LabeledContent(sun.isUp ? app.text("Next sunset", table: "Sky") : app.text("Next sunrise", table: "Sky"), value: clock(next, date))
            }
        } header: {
            Text(app.text("Sun", table: "Sky"))
        } footer: {
            Text(app.text("The times are for a flat horizon. Mountains, buildings and clouds make the daylight shorter.", table: "Sky"))
        }
    }

    private func moonSection(_ moon: MoonDay, south: Bool) -> some View {
        Section(app.text("Moon", table: "Sky")) {
            let name = MoonName(angle: moon.angle)
            Label {
                Text(name.title(app))
            } icon: {
                // South of the equator, the other side of the disc is lit.
                Image(systemName: name.symbol).rotationEffect(.degrees(south ? 180 : 0))
            }.accessibilityIdentifier("sky.moon")
            LabeledContent(app.text("Lit part", table: "Sky"),
                           value: moon.lit.formatted(.percent.precision(.fractionLength(0)).locale(app.locale)))
            LabeledContent(app.text("Next full moon", table: "Sky"), value: clock(moon.nextFull, nil))
            LabeledContent(app.text("Next new moon", table: "Sky"), value: clock(moon.nextNew, nil))
        }
    }

    /// The time in the zone of the place. It includes the date if the date is not the day of `reference`.
    private func clock(_ time: Double, _ reference: Date?) -> String {
        Self.clock(Date(timeIntervalSince1970: time), reference, zone, app.locale)
    }

    nonisolated static func clock(_ time: Date, _ reference: Date?, _ zone: TimeZone, _ locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let sameDay = reference.map { calendar.isDate(time, inSameDayAs: $0) } ?? false
        var style = Date.FormatStyle.dateTime.hour().minute().locale(locale)
        if !sameDay { style = style.day().month().year() }
        style.timeZone = zone
        return time.formatted(style)
    }

    private func duration(_ seconds: Double) -> String {
        // A shorter value is safer than a longer value.
        Duration.seconds((seconds / 60).rounded(.down) * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, zeroValueUnits: .show(length: 1)).locale(app.locale))
    }
}

private struct SkySources: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        Form {
            Section(app.text("Calculations", table: "Sky")) {
                Text(verbatim: "Astronomy Engine 2.1.19")
                if let url = Bundle.main.url(forResource: "AstronomyEngine-LICENSE", withExtension: "txt"),
                   let license = try? String(contentsOf: url, encoding: .utf8) {
                    Text(verbatim: license).font(.footnote).textSelection(.enabled)
                }
            }
            Section(app.text("Star positions and names", table: "Sky")) {
                Text(verbatim: "Wikidata, CC0 1.0")
            }
        }
        .navigationTitle(app.text("Sources and licenses", table: "Sky"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
