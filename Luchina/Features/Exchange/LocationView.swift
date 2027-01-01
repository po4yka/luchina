import CoreLocation
import SwiftUI

/// The result of one reading after a tap.
enum LocationReading: Equatable {
    case found(GeoPoint)
    /// The user or a restriction refused the access.
    case denied
    case unavailable
}

/// Selects the position to keep from the updates of one reading.
struct LocationChoice {
    /// The system can give a saved position first. An older one is not the position now.
    static let ageLimit: TimeInterval = 60
    /// The reading ends at once with this accuracy in metres.
    let goal: Double
    private(set) var best: GeoPoint?

    init(goal: Double) { self.goal = goal }

    /// True if the reading can end.
    mutating func add(_ point: GeoPoint, at date: Date = .now) -> Bool {
        guard point.valid, date.timeIntervalSince(point.date) < Self.ageLimit else { return false }
        if best.map({ point.accuracy <= $0.accuracy }) ?? true { best = point }
        return point.accuracy <= goal
    }
}

/// Reads one position after the user taps a button. Nothing is read in the background.
enum LocationReader {
    /// `goal` is an accuracy in metres. Without it, the first fresh position ends the reading.
    static func read(goal: Double = .infinity) async -> LocationReading {
        switch SensorSimulation.mode {
        case nil: break
        case "denied": return .denied
        default: return .found(GeoPoint(latitude: 42.5063, longitude: 1.5218, accuracy: 12, date: .now))
        }
        let permission = CLServiceSession(authorization: .whenInUse)
        defer { permission.invalidate() }
        let choice = Choice(goal: goal)
        return await withTaskGroup(of: LocationReading?.self) { group in
            group.addTask {
                var iterator = CLLocationUpdate.liveUpdates().makeAsyncIterator()
                while let update = try? await iterator.next() {
                    if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted { return .denied }
                    guard let place = update.location, place.horizontalAccuracy >= 0 else { continue }
                    let point = GeoPoint(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude,
                                         accuracy: place.horizontalAccuracy.rounded(.up), date: place.timestamp)
                    // Without precise location, a later update is not better.
                    if await choice.add(point) || update.accuracyLimited, let best = await choice.best { return .found(best) }
                }
                return .unavailable
            }
            group.addTask {
                // A weak signal gives a poor position. Wait for a better one, but not long.
                try? await Task.sleep(for: .seconds(10))
                if let best = await choice.best { return .found(best) }
                try? await Task.sleep(for: .seconds(20))
                return await choice.best.map(LocationReading.found) ?? .unavailable
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first ?? .unavailable
        }
    }

    private actor Choice {
        private var value: LocationChoice
        var best: GeoPoint? { value.best }
        init(goal: Double) { value = LocationChoice(goal: goal) }
        func add(_ point: GeoPoint) -> Bool { value.add(point) }
    }
}

extension GeoPoint {
    /// From this accuracy in metres, the interface warns about a large error.
    static let poorAccuracy = 100.0
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
    var isPoor: Bool { accuracy >= Self.poorAccuracy }

    /// No direction if the error of the two positions is larger than the distance.
    func way(to other: GeoPoint) -> (meters: Double, sector: Int?) {
        let meters = coordinate.meters(to: other.coordinate)
        return (meters, meters > accuracy + other.accuracy ? coordinate.sector(to: other.coordinate) : nil)
    }
}

/// The coordinates with their accuracy, time and age. An old position never looks like the current one.
struct LocationRows: View {
    @Environment(\.appLocale) private var app
    let location: GeoPoint
    /// When the position was known. A wrong clock cannot make it newer than the receipt.
    let time: Date
    /// The sender can read the position again.
    var isDraft = false

    var body: some View {
        LabeledContent(app.text("Location", table: "Exchange")) { Text(verbatim: location.text).textSelection(.enabled) }
            .accessibilityIdentifier("location.coordinates")
        LabeledContent(app.text("Position accuracy", table: "Compass"), value: app.text("±\(app.decimal(location.accuracy)) m", table: "Compass"))
            .accessibilityIdentifier("location.accuracy")
        TimelineView(.everyMinute) { tick in
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent(app.text("Time of the position", table: "Compass"),
                               value: app.timestamp(time) + " · " + app.text("\(app.age(of: time, at: tick.date)) ago", table: "Family"))
                if isDraft, tick.date.timeIntervalSince(time) >= 300 {
                    Label(app.text("This position is old. Read it again if you moved.", table: "Location"), systemImage: "clock")
                }
            }
        }.accessibilityIdentifier("location.time")
        if location.isPoor {
            Label(app.text("This position is approximate. The real point can be outside this radius.", table: "Location"), systemImage: "exclamationmark.triangle")
                .accessibilityIdentifier("location.poor")
        }
    }
}

/// Explains why there is no position.
struct LocationProblem: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    let reading: LocationReading?

    var body: some View {
        switch reading {
        case .denied:
            Text(app.text("Location access is off. You can enter a place as text, or turn on the access in the iPhone settings.", table: "Location"))
                .accessibilityIdentifier("location.denied")
            Button(app.text("Open iPhone settings", table: "Exchange")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .unavailable:
            Text(app.text("The location is not available. You can enter a place as text.", table: "Exchange")).accessibilityIdentifier("location.unavailable")
        case .found, nil: EmptyView()
        }
    }
}

/// Adds one position to one status.
struct LocationField: View {
    @Environment(\.appLocale) private var app
    @Binding var location: GeoPoint?
    @State private var reading = false
    @State private var result: LocationReading?

    var body: some View {
        Section {
            if let location {
                LocationRows(location: location, time: location.date, isDraft: true)
                Button(app.text("Read the location again", table: "Location"), systemImage: "location") { reading = true }
                    .disabled(reading).accessibilityIdentifier("status.location.again")
                Button(app.text("Remove the location", table: "Exchange"), systemImage: "location.slash", role: .destructive) {
                    (self.location, reading) = (nil, false)
                }.accessibilityIdentifier("status.location.remove")
            } else {
                Button(app.text("Add my location", table: "Exchange"), systemImage: "location") { reading = true }
                    .disabled(reading).accessibilityIdentifier("status.location")
            }
            if reading { ProgressView() } else { LocationProblem(reading: result) }
        } footer: {
            Text(app.text("Optional. The app reads the location once and saves it with this status.", table: "Exchange"))
        }
        .task(id: reading) {
            guard reading else { return }
            let value = await LocationReader.read(goal: 50)
            guard !Task.isCancelled else { return }
            if case let .found(point) = value { location = point }
            (result, reading) = (value, false)
        }
    }
}

/// The position in a saved report, and the ways to find it.
struct ReportLocation: View {
    @Environment(\.appLocale) private var app
    @Environment(\.showOnMap) private var showOnMap
    let location: GeoPoint
    let time: Date
    let name: String
    /// Kept only while the report is open.
    @State private var mine: LocationReading?
    @State private var reading = false

    var body: some View {
        Section {
            LocationRows(location: location, time: time)
            if let showOnMap {
                if PackageStore.shared.savedMaps.isEmpty {
                    DetailLabel(title: app.text("Show on the map", table: "Maps"), detail: app.text("No saved map", table: "Maps"), symbol: "map", color: .secondary)
                        .accessibilityIdentifier("location.noMap")
                } else {
                    Button(app.text("Show on the map", table: "Maps"), systemImage: "map") {
                        // The name has the time, so the map does not show an old position as the current one.
                        showOnMap(Destination(name: name + " · " + app.timestamp(time), coordinate: location.coordinate, isPrivate: true))
                    }.accessibilityIdentifier("location.map")
                }
            }
            if case let .found(start) = mine {
                let way = start.way(to: location)
                LabeledContent(app.text("Distance", table: "Maps"),
                               value: [app.distance(way.meters), way.sector.map(app.direction)].compactMap(\.self).joined(separator: " · "))
                    .accessibilityIdentifier("location.distance")
                if way.sector == nil {
                    Text(app.text("The distance is smaller than the error of the two positions, so the app shows no direction.", table: "Location"))
                }
                Text(MapModel.Origin.device(start).text(app)).foregroundStyle(.secondary)
                Text(app.text("Distances are in a straight line. The way on foot or by car is longer.", table: "Maps")).foregroundStyle(.secondary)
            }
            Button(app.text("Measure the distance from my position", table: "Location"), systemImage: "ruler") { reading = true }
                .disabled(reading).accessibilityIdentifier("location.measure")
            if reading { ProgressView() } else { LocationProblem(reading: mine) }
        } footer: {
            Text(app.text("The person was at this position at the time shown. The app does not know where the person is now or if the person is safe.", table: "Location"))
        }
        .task(id: reading) {
            guard reading else { return }
            let value = await LocationReader.read(goal: 50)
            guard !Task.isCancelled else { return }
            (mine, reading) = (value, false)
        }
    }
}

extension EnvironmentValues {
    /// Opens the Map tab with one private position. Without a value, a report has no button for the map.
    @Entry var showOnMap: ((Destination) -> Void)?
}
