import SwiftUI

extension Tool {
    static let departure = Tool(
        id: "departure",
        symbol: "figure.walk.departure",
        title: { $0.text("Departure time for a walk", table: "Departure") },
        detail: { $0.text("Time on the way and the latest start before dark", table: "Departure") },
        screen: { AnyView(DepartureView()) }
    )
}

extension Departure {
    /// Returns nil if it is too late or if the daylight is too short.
    func liveTimer(_ app: AppLocale, zone: TimeZone, now: Date) -> LiveTimerAttributes.ContentState? {
        guard state == .inTime else { return nil }
        var notes = [app.text("In danger, leave at once.", table: "LiveTimer")]
        if time.excludesHeight { notes.insert(app.text("The time for the ascent and the descent is not included.", table: "LiveTimer"), at: 0) }
        let end = Date(timeIntervalSince1970: latest)
        // The lock screen has no other sign that the time belongs to another place.
        let isAway = zone.secondsFromGMT(for: end) != TimeZone.current.secondsFromGMT(for: end)
        let place = isAway ? (zone.localizedName(for: .shortGeneric, locale: app.locale) ?? zone.identifier) : nil
        let label = app.text("Latest departure", table: "Departure") + (place.map { " (\($0))" } ?? "")
        return .init(start: now, end: .init(label: label, date: end),
                     later: turnaround.map { .init(label: app.text("Turn back at the latest", table: "Departure"), date: Date(timeIntervalSince1970: $0)) },
                     title: app.text("Departure time for a walk", table: "Departure"), passed: app.text("The latest departure has passed", table: "LiveTimer"),
                     note: notes.joined(separator: " "), locale: app.locale.identifier, zone: zone)
    }
}

/// The entries for a walk. The distance and the heights are in the units of the region.
struct WalkEntry {
    /// Kilometres per hour. The sources give 2 to 5. A person with an injury or a small child can be slower.
    static let paces: [Double] = [5, 4, 3, 2, 1]

    var distance = ""
    var ascent = ""
    var descent = ""
    var pace: Double?
    var returns = false
    /// Minutes
    var breaks = 60
    var reserve = 60

    static func distanceUnit(_ locale: Locale) -> MeasureUnit { locale.measurementSystem == .metric ? .kilometre : .mile }
    /// British maps have distances of roads in miles and heights in metres.
    static func heightUnit(_ locale: Locale) -> MeasureUnit { locale.measurementSystem == .us ? .foot : .metre }

    /// Rounds up, because a longer way is safer than a shorter way.
    static func distance(meters: Double, _ app: AppLocale) -> String {
        guard let value = convert(value: meters, from: .metre, to: distanceUnit(app.locale)) else { return "" }
        return app.decimal((value * 100).rounded(.up) / 100, fraction: 0 ... 2)
    }

    var isIncomplete: Bool { distance.isBlank || pace == nil }

    /// `nil` for an incomplete or invalid entry. An empty height is unknown and not zero.
    func walk(_ locale: Locale) -> Walk? {
        guard let pace, let distance = distance.number(in: locale),
              let kilometres = convert(value: distance, from: Self.distanceUnit(locale), to: .kilometre),
              let ascent = height(ascent, locale), let descent = height(descent, locale) else { return nil }
        let walk = Walk(kilometres: kilometres, ascent: ascent, descent: descent, pace: pace,
                        breaks: Double(breaks), reserve: Double(reserve), returns: returns)
        return walkTime(walk: walk) == nil ? nil : walk
    }

    /// The outer `nil` is an invalid entry.
    private func height(_ text: String, _ locale: Locale) -> Double?? {
        if text.isBlank { return .some(nil) }
        guard let value = text.number(in: locale), let metres = convert(value: value, from: Self.heightUnit(locale), to: .metre) else { return nil }
        return metres
    }
}

private extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}

extension SkyPlace {
    func daylight(on date: Date, zone: TimeZone) -> DaylightWindow? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let day = calendar.dateInterval(of: .day, for: date) else { return nil }
        return daylightWindow(latitude: latitude, longitude: longitude, start: day.start.timeIntervalSince1970, end: day.end.timeIntervalSince1970)
    }
}

extension Date {
    /// The same date and time on the clock of another zone. The user enters a time on the clock and not an instant.
    func sameClock(from old: TimeZone, to new: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = old
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: self)
        calendar.timeZone = new
        return calendar.date(from: parts) ?? self
    }
}

extension WalkTime {
    /// The Norwegian Trekking Association recommends 1 hour of breaks for each 5 hours of walking.
    func needsLongerBreaks(than minutes: Int) -> Bool { longest - Double(minutes * 60) > Double(minutes * 60 * 5) }

    /// The range opens to both sides, so a rounded value never makes it narrower.
    func text(_ app: AppLocale) -> String {
        let style = Duration.UnitsFormatStyle.units(allowed: [.hours, .minutes], width: .abbreviated).locale(app.locale)
        let low = max(60, (shortest / 300).rounded(.down) * 300), high = (longest / 300).rounded(.up) * 300
        return Duration.seconds(low).formatted(style) + " – " + Duration.seconds(high).formatted(style)
    }
}

struct DepartureView: View {
    private enum Limit: CaseIterable { case sunsetHere, sunsetAtCoordinates, time }

    private static let dates = Date.now.addingTimeInterval(-86400) ... Date(timeIntervalSince1970: 4_102_358_400)

    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var sensor = CompassSensor()
    @State private var entry = WalkEntry()
    @State private var limit: Limit?
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var zoneName: String?
    @State private var date = Date.now
    /// `nil` until the user enters a time, so the present time is never an entered time.
    @State private var deadline: Date?
    @State private var routeDistance: String?
    @State private var timer = LiveTimer(.departure)
    /// The distance of a route on the map, in metres.
    var routeMeters: Double?

    private var zone: TimeZone { zoneName.flatMap(TimeZone.init(identifier:)) ?? .current }

    private var place: SkyPlace? {
        switch limit {
        case .sunsetHere: SkyPlace(latitude: sensor.location?.coordinate.latitude, longitude: sensor.location?.coordinate.longitude, isHere: true)
        case .sunsetAtCoordinates: SkyPlace(latitude: latitude.number(in: app.locale), longitude: longitude.number(in: app.locale))
        case .time, nil: nil
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Form {
                Section {
                    Label(app.text("If you are in danger or officials tell you to evacuate, leave now. Do not wait for a time from this calculator.", table: "Departure"),
                          systemImage: "exclamationmark.triangle.fill")
                        .accessibilityIdentifier("departure.warning")
                    guideLink("leave-now")
                    guideLink("evacuation")
                }
                walkSection
                limitSection
                timeSection
                if let walk = entry.walk(app.locale), let limit { resultSection(walk, limit, now: context.date) }
                LiveTimerSection(timer: timer, state: timerState(now: context.date), hasResult: hasResult)
                Section {
                    NavigationLink(app.text("Method and sources", table: "Departure")) { DepartureSources() }
                        .accessibilityIdentifier("departure.sources")
                }
            }
        }
        .navigationTitle(app.text("Departure time for a walk", table: "Departure"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        // The screen asks for the location only after the user selects it.
        .runsWhileVisible(start: { if limit == .sunsetHere { sensor.start() } }, stop: sensor.stop)
        .onChange(of: phase, initial: true) { timer.refresh() }
        .onChange(of: limit) { if limit == .sunsetHere { sensor.start() } else { sensor.stop() } }
        .onChange(of: zoneName) { old, _ in
            let oldZone = old.flatMap(TimeZone.init(identifier:)) ?? .current
            date = clamped(date.sameClock(from: oldZone, to: zone))
            deadline = deadline.map { clamped($0.sameClock(from: oldZone, to: zone)) }
        }
        .onAppear {
            // The screen also appears again after a picker closes.
            guard let routeMeters, routeDistance == nil else { return }
            let text = WalkEntry.distance(meters: routeMeters, app)
            routeDistance = text
            entry.distance = text
        }
    }

    private var hasResult: Bool {
        guard entry.walk(app.locale) != nil, let limit else { return false }
        return limit == .time ? deadline != nil : place?.daylight(on: date, zone: zone) != nil
    }

    /// The latest departure for the lock screen. The entries are not saved, so an empty form does not change a timer.
    private func timerState(now: Date) -> LiveTimer.State? {
        guard let walk = entry.walk(app.locale), let limit else { return nil }
        let result: Departure?
        if limit == .time {
            result = deadline.flatMap { Luchina.departure(walk: walk, deadline: $0.timeIntervalSince1970, light: nil, now: now.timeIntervalSince1970) }
        } else if case let .light(from, until) = place?.daylight(on: date, zone: zone) {
            result = Luchina.departure(walk: walk, deadline: until, light: from, now: now.timeIntervalSince1970)
        } else {
            result = nil
        }
        return result?.liveTimer(app, zone: zone, now: now)
    }

    // MARK: Entries

    private var walkSection: some View {
        Section {
            EntryField(title: distanceTitle, prompt: "8", text: $entry.distance, keyboard: .decimalPad, fieldID: "departure.distance")
            if let routeDistance, routeDistance == entry.distance {
                Text(app.text("The distance comes from the route on the map, with the gaps at its start and end. The route does not give the ascent.", table: "Departure"))
                    .font(.footnote).foregroundStyle(.secondary).accessibilityIdentifier("departure.route")
            }
            EntryField(title: ascentTitle, prompt: app.text("Unknown"), text: $entry.ascent, keyboard: .decimalPad, fieldID: "departure.ascent")
            EntryField(title: descentTitle, prompt: app.text("Unknown"), text: $entry.descent, keyboard: .decimalPad, fieldID: "departure.descent")
            Toggle(app.text("Go back the same way", table: "Departure"), isOn: $entry.returns).accessibilityIdentifier("departure.returns")
            Picker(app.text("Pace of the slowest person", table: "Departure"), selection: $entry.pace) {
                Text(app.text("Not selected", table: "Departure")).tag(Double?.none)
                ForEach(WalkEntry.paces, id: \.self) { Text(paceTitle($0)).tag(Double?.some($0)) }
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("departure.pace")
            Stepper(value: $entry.breaks, in: 0 ... 720, step: 15) {
                LabeledContent(app.text("Breaks in total", table: "Departure"), value: minutes(entry.breaks))
            }.accessibilityIdentifier("departure.breaks")
            Stepper(value: $entry.reserve, in: 0 ... 720, step: 15) {
                LabeledContent(app.text("Time reserve", table: "Departure"), value: minutes(entry.reserve))
            }.accessibilityIdentifier("departure.reserve")
        } header: {
            Text(app.text("Walk", table: "Departure"))
        } footer: {
            Text(app.text("Enter the distance and the heights for the way there only. Leave a height empty if you do not know it. Enter 0 only if there is none.", table: "Departure"))
        }
    }

    private var limitSection: some View {
        Section {
            Picker(app.text("Arrive before", table: "Departure"), selection: $limit) {
                Text(app.text("Not selected", table: "Departure")).tag(Limit?.none)
                ForEach(Limit.allCases, id: \.self) { Text(title($0)).tag(Limit?.some($0)) }
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("departure.limit")
            if let limit {
                DatePicker(limit == .time ? app.text("Date and time", table: "Sky") : app.text("Date", table: "Departure"),
                           selection: limit == .time ? Binding(get: { deadline ?? date }, set: { deadline = $0 }) : $date, in: Self.dates,
                           displayedComponents: limit == .time ? [.date, .hourAndMinute] : .date)
                    .environment(\.timeZone, zone)
                    .environment(\.locale, app.locale)
                    .accessibilityIdentifier("departure.date")
                if limit == .time, deadline == nil {
                    Text(app.text("Set the date and the time.", table: "Departure")).accessibilityIdentifier("departure.noDeadline")
                }
                placeRows(limit)
                NavigationLink {
                    ZonePicker(app: app, title: app.text("Time zone of the place", table: "Sky"), selection: $zoneName)
                } label: {
                    LabeledContent(app.text("Time zone of the place", table: "Sky"), value: zone.identifier)
                }.accessibilityIdentifier("departure.zone")
                if let place, place.suggestsAnotherZone(zone, at: date) {
                    Label(app.text("This time zone does not agree with the longitude. Select the time zone of the place, or the local times are wrong.", table: "Sky"),
                          systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("departure.zoneWarning")
                }
            }
        } footer: {
            if limit == .time {
                Text(app.text("The app does not check if it is dark at this time.", table: "Departure"))
            } else if limit != nil {
                Text(app.text("The app does not save or send the place.", table: "Sky"))
            }
        }
    }

    @ViewBuilder private func placeRows(_ limit: Limit) -> some View {
        switch limit {
        case .sunsetAtCoordinates:
            // The decimal pad has no minus sign.
            EntryField(title: app.text("Latitude"), prompt: app.decimal(41.7, fraction: 1 ... 1), text: $latitude,
                       keyboard: .numbersAndPunctuation, fieldID: "departure.latitude")
            EntryField(title: app.text("Longitude"), prompt: app.decimal(44.8, fraction: 1 ... 1), text: $longitude,
                       keyboard: .numbersAndPunctuation, fieldID: "departure.longitude")
            if place == nil {
                Text(app.text("Enter degrees from −90 to 90 for the latitude and from −180 to 180 for the longitude. South and west are negative.", table: "Sky"))
                    .accessibilityIdentifier("departure.invalidPlace")
            }
        case .sunsetHere:
            if let place {
                LabeledContent(app.text("Latitude"), value: app.decimal(place.latitude, fraction: 2 ... 2) + "°")
                LabeledContent(app.text("Longitude"), value: app.decimal(place.longitude, fraction: 2 ... 2) + "°")
            } else if sensor.isDenied {
                Text(app.text("Location access is off. Enter the coordinates or allow access in the iPhone settings.", table: "Sky"))
                    .accessibilityIdentifier("departure.denied")
            } else {
                Label(app.text("Looking for your position. You can enter the coordinates instead.", table: "Sky"), systemImage: "location.magnifyingglass")
            }
        case .time: EmptyView()
        }
    }

    // MARK: Results

    private var timeSection: some View {
        Section {
            if entry.isIncomplete {
                Text(app.text("Enter the distance and select the pace.", table: "Departure")).accessibilityIdentifier("departure.incomplete")
            } else if let walk = entry.walk(app.locale), let time = walkTime(walk: walk) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(app.text("Estimated time with breaks", table: "Departure")).foregroundStyle(.secondary)
                    Text(time.text(app)).font(.title2.bold())
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("departure.time")
                if time.needsLongerBreaks(than: entry.breaks) {
                    Text(app.text("The breaks are short for this walk. Plan at least 1 hour of breaks for each 5 hours of walking.", table: "Departure"))
                        .accessibilityIdentifier("departure.shortBreaks")
                }
                if time.excludesHeight {
                    unknownHeight.accessibilityIdentifier("departure.excludesHeight")
                }
            } else {
                Text(app.text("Check the numbers. The distance must be more than 0 and not more than \(limitText(100, .kilometre)). A height can be from 0 to \(limitText(10000, .metre)).", table: "Departure"))
                    .accessibilityIdentifier("departure.invalid")
            }
        } footer: {
            Text(app.text("This is an estimate and not a safety guarantee. Rough ground, snow, ice, bad weather, a heavy load, children, fatigue and injuries increase the time.", table: "Departure"))
        }
    }

    @ViewBuilder private func resultSection(_ walk: Walk, _ limit: Limit, now: Date) -> some View {
        if limit == .time {
            if let deadline { departureSection(walk, deadline: deadline.timeIntervalSince1970, light: nil, now: now) }
        } else if let place {
            switch place.daylight(on: date, zone: zone) {
            case let .light(from, until): departureSection(walk, deadline: until, light: from, now: now)
            case .noSunset:
                Section {
                    Label(app.text("The Sun does not set within 24 hours after it is up on this day, so darkness gives no limit. For “Arrive before”, select a time that you enter.", table: "Departure"),
                          systemImage: "sun.max")
                        .accessibilityIdentifier("departure.polarDay")
                }
            case .noSunrise:
                Section {
                    Label(app.text("Polar night. The Sun does not rise on this day.", table: "Sky"), systemImage: "moon.stars")
                        .accessibilityIdentifier("departure.polarNight")
                    Text(app.text("There is no daylight for this walk.", table: "Departure"))
                    guideLink("forest-night")
                    guideLink("hiking-kit")
                }
            case nil: EmptyView()
            }
        }
    }

    @ViewBuilder private func departureSection(_ walk: Walk, deadline: Double, light: Double?, now: Date) -> some View {
        if let result = Luchina.departure(walk: walk, deadline: deadline, light: light, now: now.timeIntervalSince1970) {
            Section {
                switch result.state {
                case .inTime: EmptyView()
                case .past:
                    shortage(app.text("It is too late to arrive in time. If you can choose, take a shorter walk or go on another day.", table: "Departure"))
                        .accessibilityIdentifier("departure.past")
                case .longerThanDaylight:
                    shortage(app.text("The walk with the breaks and the reserve is longer than the daylight on this day. If you can choose, take a shorter walk.", table: "Departure"))
                        .accessibilityIdentifier("departure.tooLong")
                }
                if let light {
                    // The daylight starts with the day if the Sun is already up at midnight.
                    if !isMidnight(light) { LabeledContent(app.text("Sunrise", table: "Sky"), value: clock(light, now)) }
                    LabeledContent(app.text("Sunset", table: "Sky"), value: clock(deadline, now))
                } else {
                    LabeledContent(app.text("Arrive before", table: "Departure"), value: clock(deadline, now))
                }
                if result.time.excludesHeight { unknownHeight.accessibilityIdentifier("departure.resultExcludesHeight") }
                if result.state != .longerThanDaylight {
                    row(app.text("Latest departure", table: "Departure"), clock(result.latest, now)).accessibilityIdentifier("departure.latest")
                    if let turnaround = result.turnaround {
                        row(app.text("Turn back at the latest", table: "Departure"), clock(turnaround, now)).accessibilityIdentifier("departure.turnaround")
                        Text(app.text("Turn back at this time even if you are not at the destination. Half of the breaks are for the way back.", table: "Departure"))
                    }
                }
                if result.state != .inTime {
                    guideLink("forest-night")
                    guideLink("hiking-kit")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if light != nil {
                        Text(app.text("The times use the longest estimate and your reserve. Leave earlier if there is daylight.", table: "Departure"))
                    } else {
                        Text(app.text("The times use the longest estimate and your reserve. Leave earlier if you can.", table: "Departure"))
                    }
                    if light != nil {
                        Text(app.text("The times are for a flat horizon. Mountains, buildings and clouds make the daylight shorter.", table: "Sky"))
                    }
                }
            }
        }
    }

    private var unknownHeight: some View {
        Label(app.text("The ascent or the descent is unknown, and the result does not include it. In hills, the walk takes longer and you must leave earlier.", table: "Departure"),
              systemImage: "exclamationmark.triangle.fill")
    }

    private func shortage(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.octagon.fill").font(.headline)
    }

    /// A date and a time are too long for one line with large text.
    private func row(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            Text(value).font(.title2.bold())
        }.accessibilityElement(children: .combine)
    }

    @ViewBuilder private func guideLink(_ id: String) -> some View {
        let _ = PackageStore.shared.guideRevision
        if let guide = Guide.catalog(app).first(where: { $0.id == id }) {
            NavigationLink { GuideView(guide: guide) } label: { Label(guide.title, systemImage: guide.icon) }
                .accessibilityIdentifier("departure.guide.\(id)")
        }
    }

    // MARK: Text

    private var distanceTitle: String {
        WalkEntry.distanceUnit(app.locale) == .mile ? app.text("Distance in miles", table: "Departure") : app.text("Distance in kilometres", table: "Departure")
    }

    private var ascentTitle: String {
        WalkEntry.heightUnit(app.locale) == .foot ? app.text("Total ascent in feet", table: "Departure") : app.text("Total ascent in metres", table: "Departure")
    }

    private var descentTitle: String {
        WalkEntry.heightUnit(app.locale) == .foot ? app.text("Total descent in feet", table: "Departure") : app.text("Total descent in metres", table: "Departure")
    }

    private func title(_ limit: Limit) -> String {
        switch limit {
        case .sunsetHere: app.text("Sunset at my position", table: "Departure")
        case .sunsetAtCoordinates: app.text("Sunset at coordinates", table: "Departure")
        case .time: app.text("A time that I enter", table: "Departure")
        }
    }

    private func paceTitle(_ pace: Double) -> String {
        let speed = Measurement(value: pace, unit: UnitSpeed.kilometersPerHour)
        let isMile = WalkEntry.distanceUnit(app.locale) == .mile
        let text = (isMile ? speed.converted(to: .milesPerHour) : speed)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0 ... 1))).locale(app.locale))
        return switch pace {
        case 5: app.text("\(text) – fast, on a wide and easy path", table: "Departure")
        case 4: app.text("\(text) – usual, on a good path", table: "Departure")
        case 3: app.text("\(text) – slow", table: "Departure")
        case 2: app.text("\(text) – on a rough path", table: "Departure")
        default: app.text("\(text) – very slow or without a path", table: "Departure")
        }
    }

    private func limitText(_ value: Double, _ unit: MeasureUnit) -> String {
        let target = unit == .metre ? WalkEntry.heightUnit(app.locale) : WalkEntry.distanceUnit(app.locale)
        let number = app.decimal((convert(value: value, from: unit, to: target) ?? value).rounded(.down))
        return switch target {
        case .mile: number + " " + UnitLength.miles.symbol
        case .foot: number + " " + UnitLength.feet.symbol
        case .kilometre: Measurement(value: value, unit: UnitLength.kilometers).formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(app.locale))
        default: Measurement(value: value, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(app.locale))
        }
    }

    private func minutes(_ value: Int) -> String {
        Duration.seconds(value * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, zeroValueUnits: .hide).locale(app.locale))
    }

    private func clamped(_ date: Date) -> Date { min(max(date, Self.dates.lowerBound), Self.dates.upperBound) }

    private func isMidnight(_ time: Double) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let date = Date(timeIntervalSince1970: time)
        return calendar.startOfDay(for: date) == date
    }

    /// The time in the zone of the place, with the date if it is not today.
    private func clock(_ time: Double, _ now: Date) -> String {
        SkyView.clock(Date(timeIntervalSince1970: time), now, zone, app.locale)
    }
}

private struct DepartureSources: View {
    @Environment(\.appLocale) private var app

    private static let sources = [
        ("Planning and following a route – Mountaineering Scotland", "https://www.mountaineering.scot/safety-and-skills/essential-skills/navigation/planning-and-following-a-route"),
        ("Navigation in the outdoors, 2023 – New Zealand Mountain Safety Council", "https://www.mountainsafety.org.nz/assets/230419.MSC.One-pager-infosheets-navigation.pdf"),
        ("Calculate walking time on a mountain hike – Norwegian Trekking Association", "https://www.dnt.no/en/Trips/Tips-and-tricks/articles/calculate-walking-time-on-a-mountain-hike/"),
        ("Hike Smart – US National Park Service", "https://www.nps.gov/articles/hiking-safety.htm"),
    ]

    var body: some View {
        Form {
            Section(app.text("Shortest time", table: "Departure")) {
                Text(app.text("The distance at the selected pace, and 1 minute for each 10 m of ascent. This is the rule of Mountaineering Scotland, a form of Naismith’s rule.", table: "Departure"))
            }
            Section(app.text("Longest time", table: "Departure")) {
                Text(app.text("20 minutes for each 100 m of ascent and 15 minutes for each 100 m of descent. These values are from the New Zealand Mountain Safety Council.", table: "Departure"))
                Text(app.text("The distance takes one third more time than at the selected pace. This margin is a choice of this app and not a value from a source.", table: "Departure"))
            }
            Section(app.text("Breaks and return", table: "Departure")) {
                Text(app.text("The Norwegian Trekking Association recommends at least 1 hour of breaks for each 5 hours of walking. It doubles the time for children under 10.", table: "Departure"))
                Text(app.text("The US National Park Service tells groups to walk at the pace of the slowest person, set a time to turn back and keep to it.", table: "Departure"))
            }
            Section(app.text("Sources", table: "Departure")) {
                ForEach(Self.sources, id: \.1) { title, link in
                    if let url = URL(string: link) { Link(title, destination: url) }
                }
            }
        }
        .navigationTitle(app.text("Method and sources", table: "Departure"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
