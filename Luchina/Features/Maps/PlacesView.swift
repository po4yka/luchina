import CoreLocation
import SwiftUI

struct PlacesView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let model: MapModel
    let area: SavedArea
    let close: () -> Void
    @State private var search = ""

    var body: some View {
        List {
            if area.placesFailed {
                DetailLabel(title: app.text("The list of places cannot be opened", table: "Maps"),
                            detail: app.text("Remove this map and download it again.", table: "Maps"), symbol: "exclamationmark.triangle.fill", color: .orange)
            }
            if search.isEmpty || !area.placesFailed { OriginSection(model: model) }
            if area.placesFailed {
                // An empty list would say that the area has no such places.
            } else if search.isEmpty {
                if case let .point(point) = model.origin {
                    RouteLink(model: model, area: area, destination: Destination(name: nil, coordinate: point),
                              title: app.text("Route to the selected point", table: "Maps"), close: close)
                        .accessibilityIdentifier("places.route")
                }
                let pins = MapPin.visible(in: session)
                if !pins.isEmpty {
                    Section(app.text("Meeting points")) {
                        ForEach(pins.indices, id: \.self) { index in
                            RouteLink(model: model, area: area, destination: Destination(name: pins[index].name, coordinate: pins[index].coordinate, isPrivate: true, isMeetingPoint: true),
                                      title: pins[index].name, close: close)
                        }
                    }
                }
                KindRows(model: model, area: area, close: close)
            } else {
                HitRows(model: model, area: area, kind: nil, search: search, close: close)
            }
            if !search.allSatisfy(\.isWhitespace) { AddressRows(model: model, area: area, search: search, close: close) }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: area.addresses == nil ? app.text("Name, street or type", table: "Maps") : app.text("Address, name or type", table: "Navigation"))
        .navigationTitle(app.text("Places", table: "Maps"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

struct PlaceList: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let kind: PlaceKind
    let close: () -> Void

    var body: some View {
        List {
            if kind == .water { WaterWarning() }
            if kind == .hospital { HospitalNote() }
            OriginSection(model: model)
            HitRows(model: model, area: area, kind: kind, search: "", close: close)
        }
        .navigationTitle(kind.title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

/// The nearest place of each kind.
private struct KindRows: View {
    private struct Query: Equatable {
        let area: String
        let latitude: Double
        let longitude: Double
    }

    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let close: () -> Void
    @State private var nearest: [PlaceKind: PlaceIndex.Hit]?

    var body: some View {
        let start = model.start
        Section {
            if let nearest {
                ForEach(PlaceKind.allCases, id: \.self) { kind in
                    if let hit = nearest[kind] {
                        NavigationLink { PlaceList(model: model, area: area, kind: kind, close: close) } label: {
                            DetailLabel(title: kind.title(app), detail: app.text("Nearest: \(app.distance(hit.meters))", table: "Maps") + (hit.place.notForDrinking == true ? " · " + app.text("Not for drinking", table: "Maps") : ""),
                                        symbol: kind.symbol, color: Color(uiColor: kind.color))
                        }
                        .accessibilityIdentifier("places.\(kind.rawValue)")
                    } else {
                        DetailLabel(title: kind.title(app), detail: app.text("None in the data of this map", table: "Maps"), symbol: kind.symbol, color: .secondary)
                    }
                }
            } else {
                ProgressView()
            }
        } footer: { DataNote(area: area) }
        .task(id: Query(area: area.id, latitude: start.latitude, longitude: start.longitude)) {
            let places = area.places
            let found = await Task.detached(priority: .userInitiated) { places.nearest(from: start) }.value
            if !Task.isCancelled { nearest = found }
        }
    }
}

private struct HitRows: View {
    private struct Query: Equatable {
        let area: String
        let search: String
        let latitude: Double
        let longitude: Double
    }

    private nonisolated static let limit = 100
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let kind: PlaceKind?
    let search: String
    let close: () -> Void
    /// The distances and the directions belong to the same start.
    @State private var found: (hits: [PlaceIndex.Hit], start: CLLocationCoordinate2D)?

    var body: some View {
        let start = model.start
        Section {
            if let (hits, start) = found {
                if kind == nil, hits.contains(where: { $0.place.kind == .water }) { WaterWarning() }
                if hits.isEmpty {
                    Text(app.text("Nothing found in the data of this map.", table: "Maps")).foregroundStyle(.secondary).accessibilityIdentifier("places.none")
                }
                ForEach(hits) { hit in
                    NavigationLink { PlaceView(model: model, area: area, place: hit.place, close: close) } label: {
                        DetailLabel(title: hit.place.title(app), detail: detail(hit, start), symbol: hit.place.kind.symbol, color: Color(uiColor: hit.place.kind.color))
                    }
                    .accessibilityIdentifier("place.\(hit.id)")
                }
            } else {
                ProgressView()
            }
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                if found?.hits.count == Self.limit { Text(app.text("The list shows only the nearest places.", table: "Maps")) }
                DataNote(area: area)
            }
        }
        .task(id: Query(area: area.id, search: search, latitude: start.latitude, longitude: start.longitude)) {
            let titles = Dictionary(uniqueKeysWithValues: PlaceKind.allCases.map { ($0, $0.title(app) + " " + $0.single(app)) })
            let (places, kind, search) = (area.places, kind, search)
            let hits = await Task.detached(priority: .userInitiated) { places.find(kind, search, titles: titles, from: start, limit: Self.limit) }.value
            if !Task.isCancelled { found = (hits, start) }
        }
    }

    private func detail(_ hit: PlaceIndex.Hit, _ start: CLLocationCoordinate2D) -> String {
        [app.distance(hit.meters), app.direction(start.sector(to: hit.place.coordinate)),
         kind == nil && hit.place.name(app.language) != nil ? hit.place.kind.single(app) : nil,
         hit.place.notForDrinking == true ? app.text("Not for drinking", table: "Maps") : nil, hit.place.address].compactMap(\.self).joined(separator: " · ")
    }
}

extension MapModel.Origin {
    @MainActor func text(_ app: AppLocale) -> String {
        switch self {
        case .center: app.text("The center of the visible map", table: "Maps")
        case .point: app.text("The point that you selected", table: "Maps")
        case let .device(point):
            app.text("Your position at \(app.timestamp(point.date)), accuracy ±\(app.decimal(point.accuracy)) m", table: "Maps")
        }
    }
}

/// Shows and changes the point that the distances start from.
struct OriginSection: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    var isRoute = false

    var body: some View {
        Section {
            Text(model.origin.text(app)).accessibilityIdentifier("places.origin")
            if model.isOutside {
                Label(app.text("Your position is outside this map.", table: "Maps"), systemImage: "exclamationmark.triangle.fill")
            }
            Button(app.text("Use my position", table: "Maps"), systemImage: "location.fill") { Task { await model.locate() } }
                .disabled(model.isLocating).accessibilityIdentifier("places.locate")
            if model.isLocating { ProgressView() }
            if model.locationFailed {
                Text(app.text("Your position is not available. Touch and hold the map to select a point.", table: "Maps")).foregroundStyle(.secondary)
                    .accessibilityIdentifier("places.denied")
            }
            if model.origin != .center {
                Button(app.text("Use the center of the map", table: "Maps"), systemImage: "scope") {
                    // The start of a route stays at its point.
                    model.origin = .center
                    if isRoute { model.origin = .point(model.start) }
                }
            }
        } header: {
            Text(isRoute ? app.text("Route from", table: "Maps") : app.text("Distances from", table: "Maps"))
        } footer: {
            if !isRoute {
                Text(app.text("Distances are in a straight line. The way on foot or by car is longer.", table: "Maps") + " " + app.text("A nearer place can be outside this map.", table: "Maps"))
            }
        }
    }
}

private struct WaterWarning: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        DetailLabel(title: app.text("The map does not know if water is safe", table: "Maps"),
                    detail: app.text("A tap, a well or a spring can be dry or polluted. Treat the water before you drink it, unless officials confirm that it is safe.", table: "Maps"),
                    symbol: "exclamationmark.triangle.fill", color: .orange)
            .accessibilityIdentifier("places.water.warning")
    }
}

private struct HospitalNote: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        DetailLabel(title: app.text("The map does not know what a hospital can treat", table: "Maps"),
                    detail: app.text("Volunteers select the type. A small clinic can be marked as a hospital, and some hospitals do not accept emergencies.", table: "Maps"),
                    symbol: "exclamationmark.triangle.fill", color: .orange)
            .accessibilityIdentifier("places.hospital.note")
    }
}

private struct DataNote: View {
    @Environment(\.appLocale) private var app
    let area: SavedArea
    var body: some View {
        Text((area.places.date.map { app.text("Data of \(app.day($0))", table: "Maps") + ". " } ?? "")
            + app.text("The data does not show if a place is open or still exists.", table: "Maps") + " " + area.manifest.attribution)
            .accessibilityIdentifier("places.note")
    }
}

struct PlaceView: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let place: Place
    let close: () -> Void

    var body: some View {
        List {
            if place.kind == .hospital { HospitalNote() }
            if place.kind == .water {
                if place.notForDrinking == true {
                    DetailLabel(title: app.text("Not for drinking", table: "Maps"), detail: app.text("The data marks this water as not for drinking.", table: "Maps"),
                                symbol: "drop.triangle.fill", color: .red)
                }
                WaterWarning()
            }
            Section {
                LabeledContent(app.text("Type", table: "Packages"), value: type)
                LabeledContent(app.text("Distance", table: "Maps"),
                               value: app.distance(model.start.meters(to: place.coordinate)) + " · " + app.direction(model.start.sector(to: place.coordinate)))
                if let address = place.address { LabeledContent(app.text("Address", table: "Maps"), value: address) }
                LabeledContent(app.text("Coordinates", table: "Maps")) {
                    Text(verbatim: String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), place.lat, place.lon)).textSelection(.enabled)
                }
            } footer: {
                if place.area == true { Text(app.text("The position is the middle of the building or site. The entrance can be on another side.", table: "Maps")) }
            }
            OriginSection(model: model)
            Section {
                RouteLink(model: model, area: area, destination: Destination(name: place.title(app), coordinate: place.coordinate),
                          title: app.text("Route to this place", table: "Maps"), close: close)
                    .accessibilityIdentifier("place.route")
                Button(app.text("Show on the map", table: "Maps"), systemImage: "map") {
                    model.show(place)
                    close()
                }.accessibilityIdentifier("place.show")
                Button(app.text("Measure distances from here", table: "Maps"), systemImage: "ruler") { model.origin = .point(place.coordinate) }
            } footer: { DataNote(area: area) }
        }
        .navigationTitle(place.title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private var type: String {
        switch place.water {
        case .well: app.text("Well", table: "Maps")
        case .spring: app.text("Spring", table: "Maps")
        case .tap, nil: place.kind.single(app)
        }
    }
}

extension Place {
    func title(_ app: AppLocale) -> String { name(app.language) ?? kind.single(app) }
}
