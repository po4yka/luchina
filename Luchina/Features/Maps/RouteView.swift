import CoreLocation
import SwiftUI

/// The end of a route.
struct Destination: Equatable {
    /// `nil` for a point that the user selected on the map.
    let name: String?
    let coordinate: CLLocationCoordinate2D
    /// A meeting point is a part of the plan, so the map must forget it after a lock.
    var isPrivate = false
    /// A guidance to a meeting point continues on a locked iPhone. To each other private place, such as the position of a person, it ends with the lock.
    var isMeetingPoint = false

    static func == (a: Self, b: Self) -> Bool {
        a.name == b.name && a.isPrivate == b.isPrivate && a.coordinate.latitude == b.coordinate.latitude && a.coordinate.longitude == b.coordinate.longitude
    }
}

/// Opens the screen of a route, or tells that the map has no data for routes.
struct RouteLink: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let destination: Destination
    let title: String
    let close: () -> Void

    var body: some View {
        if area.routes != nil {
            NavigationLink { RouteView(model: model, area: area, destination: destination, close: close) } label: {
                Label(title, systemImage: "arrow.triangle.turn.up.right.diamond.fill")
            }
        } else {
            Text(area.routesRefused ? app.text("The app gives no routes on this map. Its road data does not confirm the side of the traffic in this country. Look for a newer version of the map.", table: "Navigation")
                : app.text("This map has no data for routes.", table: "Maps")).foregroundStyle(.secondary).accessibilityIdentifier("route.unavailable")
        }
    }
}

struct RouteView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Bindable var model: MapModel
    var navigator = Navigator.shared
    let area: SavedArea
    let destination: Destination
    let close: () -> Void

    /// The name and the position of a meeting point are a part of the plan.
    private var isLocked: Bool { destination.isPrivate && (session.household == nil || session.hidden) }

    var body: some View {
        List {
            Section {
                Picker(app.text("Type of route", table: "Maps"), selection: $model.mode) {
                    Text(app.text("On foot", table: "Maps")).tag(RouteMode.walking)
                    Text(app.text("By car", table: "Maps")).tag(RouteMode.driving)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("route.mode")
                result
            }
            OriginSection(model: model, isRoute: true)
            if case let .found(route) = model.route { StepsSection(route: route, area: area) }
        }
        .navigationTitle(isLocked ? "" : destination.name ?? app.text("The point that you selected", table: "Maps"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .overlay { if isLocked { PrivacyCover() } }
        // The list of places can also open this screen, so it closes itself after a lock.
        // A hidden plan only needs the cover: the guide for CPR can be open above this screen.
        .onChange(of: destination.isPrivate && session.household == nil, initial: true) { _, locked in
            if locked { close() } else { model.go(to: destination) }
        }
    }

    @ViewBuilder private var result: some View {
        switch model.route {
        case .none, .finding:
            ProgressView(app.text("Finding a route…", table: "Maps"))
        case let .found(route):
            VStack(alignment: .leading, spacing: 4) {
                Text(app.distance(route.meters)).font(.title2.bold())
                Text(app.text("About \(app.duration(route.seconds)) without stops", table: "Maps")).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("route.found")
            if route.startGap >= 50 { gap(app.text("The start is \(app.distance(route.startGap)) from the nearest road in the data.", table: "Maps")) }
            if route.endGap >= 50 { gap(app.text("The route ends \(app.distance(route.endGap)) before the place.", table: "Maps")) }
            DetailLabel(title: app.text("Check the way yourself", table: "Maps"),
                        detail: app.text("The app does not know about closed roads, damage or danger. Follow the signs and the officials on site.", table: "Maps"),
                        symbol: "exclamationmark.triangle.fill", color: .orange)
                .accessibilityIdentifier("route.warning")
            if model.mode == .walking {
                Label(app.text("The way can follow a main road without a sidewalk.", table: "Maps"), systemImage: "figure.walk").accessibilityIdentifier("route.walking")
                // The other screen has no privacy cover, so it does not get the distance to a meeting point.
                if !destination.isPrivate {
                    NavigationLink { DepartureView(routeMeters: route.meters + route.startGap + route.endGap) } label: {
                        Label(app.text("Departure time for a walk", table: "Departure"), systemImage: "figure.walk.departure")
                    }.accessibilityIdentifier("route.departure")
                }
            }
            if model.mode == .driving {
                Label(app.text("Do not operate the iPhone while you drive.", table: "Navigation"), systemImage: "car.fill").accessibilityIdentifier("route.driving")
            }
            Label(app.text("The guidance and the voice continue while the iPhone is locked, until you end them. This uses much battery power.", table: "Navigation"), systemImage: "battery.50percent").font(.footnote).foregroundStyle(.secondary).accessibilityIdentifier("route.battery")
            Button(app.text("Start the guidance", table: "Navigation"), systemImage: "location.north.line.fill") {
                navigator.follow(route, from: model.origin, to: destination, by: model.mode, in: area, app)
                model.showRoute()
                model.follows = true
                close()
            }
            .accessibilityIdentifier("route.start")
            Button(app.text("Show on the map", table: "Maps"), systemImage: "map") {
                model.showRoute()
                close()
            }
            .accessibilityIdentifier("route.show")
        case let .failed(error):
            DetailLabel(title: app.text("No route", table: "Maps"), detail: text(error), symbol: "xmark.circle.fill", color: .orange)
                .accessibilityIdentifier("route.failed")
        }
    }

    private func gap(_ text: String) -> some View { Label(text, systemImage: "figure.walk").accessibilityIdentifier("route.gap") }

    private func text(_ error: RouteError) -> String {
        switch error {
        case .outside: app.text("The start or the end is outside this map. Download a larger map, or select another point.", table: "Maps")
        case .noRoad: app.text("The data has no road or path near the start or the end.", table: "Maps")
        case .noRoute: app.text("The roads on this map do not connect the two points. A way can exist outside the saved area.", table: "Maps")
        case .tooFar: app.text("The distance is too long for this type of route.", table: "Maps")
        case .samePoint: app.text("The start and the end are the same point. Select another start.", table: "Maps")
        case .failed: app.text("The data for routes cannot be read. Remove this map and download it again.", table: "Maps")
        }
    }
}

struct StepsSection: View {
    @Environment(\.appLocale) private var app
    let route: Route
    let area: SavedArea
    var next: Int?

    var body: some View {
        Section {
            ForEach(route.steps) { step in
                Label {
                    VStack(alignment: .leading) {
                        Text(app.title(step.turn)).fontWeight(step.id == next ? .bold : .regular)
                        if !step.streets.isEmpty { Text(verbatim: step.streets.joined(separator: ", ")).foregroundStyle(.secondary) }
                    }
                    if step.meters >= 1 {
                        Spacer()
                        Text(app.distance(step.meters)).monospacedDigit().foregroundStyle(.secondary)
                    }
                } icon: { Image(systemName: step.turn.symbol(route.side)) }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(step.id == next ? .isSelected : [])
            }
        } header: {
            Text(app.text("Steps", table: "Maps"))
        } footer: {
            Text(area.manifest.attribution + " · " + app.text("Data of \(app.day(area.manifest.published))", table: "Maps"))
        }
    }
}

extension Route.Turn {
    static let all: [Self] = [.start, .straight, .slightRight, .right, .sharpRight, .uTurn, .sharpLeft, .left, .slightLeft, .roundabout(exit: 2), .ferry, .stairs, .end]

    func symbol(_ side: TrafficSide) -> String {
        switch self {
        case .start: "circle.fill"
        case .straight: "arrow.up"
        case .slightRight: "arrow.up.right"
        case .right: "arrow.turn.up.right"
        case .sharpRight: "arrow.down.right"
        case .uTurn: "arrow.uturn.down"
        case .sharpLeft: "arrow.down.left"
        case .left: "arrow.turn.up.left"
        case .slightLeft: "arrow.up.left"
        case .roundabout: side == .left ? "arrow.trianglehead.clockwise" : "arrow.trianglehead.counterclockwise"
        case .ferry: "ferry.fill"
        case .stairs: "figure.stairs"
        case .end: "flag.checkered"
        }
    }
}

extension AppLocale {
    func duration(_ seconds: Double) -> String {
        Duration.seconds(max(60, (seconds / 60).rounded() * 60)).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
    }
}
