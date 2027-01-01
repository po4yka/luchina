import CoreLocation
import SwiftUI

/// The state of the map tab. It contains no part of the plan, and it stays after a lock.
@Observable @MainActor
final class MapModel {
    enum State { case loading, ready(SavedArea, glyphs: String?), failed }

    enum RouteState { case none, finding, found(Route), failed(RouteError) }

    /// A change of a value starts a new search.
    struct RouteQuery: Equatable {
        let area: String
        let destination: Destination
        let origin: Origin
        let mode: RouteMode
    }

    /// The point that the distances start from.
    enum Origin: Equatable {
        case center
        case point(CLLocationCoordinate2D)
        case device(GeoPoint)

        static func == (a: Self, b: Self) -> Bool {
            switch (a, b) {
            case (.center, .center): true
            case let (.point(a), .point(b)): a.latitude == b.latitude && a.longitude == b.longitude
            case let (.device(a), .device(b)): a == b
            default: false
            }
        }
    }

    struct Command: Equatable {
        enum Action { case show(CLLocationCoordinate2D), follow(CLLocationCoordinate2D), zoom(Double), fit([CLLocationCoordinate2D]), area }
        let id = UUID()
        let action: Action
        static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    }

    /// A screen that another tab asks the map to open.
    enum Opening: Equatable { case places(PlaceKind), route(Destination), point(Destination) }

    private(set) var state = State.loading
    var opening: Opening? { didSet { if opening != nil { openings += 1 } } }
    /// A new value removes the screens above the map, because the map finds a route only while it is visible.
    private(set) var openings = 0
    var origin = Origin.center { didSet { locationFailed = false } }
    var selected: Place? { didSet { if selected != nil { address = nil } } }
    /// An address that the user wants to see.
    private(set) var address: CLLocationCoordinate2D?
    /// The map moves with the live position until the user moves the map.
    var follows = false
    /// The middle of the visible map.
    var center: CLLocationCoordinate2D?
    @ObservationIgnored var zoom: Double?
    /// The map drew all its visible parts.
    var isDrawn = false
    var drawingFailed = false
    private(set) var command: Command?
    private(set) var destination: Destination?
    /// One position from a family status. It stays when the user selects another map.
    private(set) var marked: Destination?
    var mode = RouteMode.walking
    private(set) var route = RouteState.none
    private(set) var isLocating = false
    private(set) var locationFailed = false
    /// The map showed the meeting points or a private route, so its position can tell where they are. This stays after the user removes the route.
    @ObservationIgnored private var showedPrivate = false
    /// The map showed a family position. A start from the middle of the map can be exactly this position, also after the mark is removed.
    @ObservationIgnored private var showedMark = false
    /// After a lock, the start stays only for the public route.
    @ObservationIgnored private var keepsStart = false
    @ObservationIgnored private var request = 0
    @ObservationIgnored private let settings: UserDefaults
    private static let areaKey = "mapArea"
    private static let imagesKey = "mapImages"
    private var savedImages: [SavedImages] = []
    var showsImages: Bool {
        didSet {
            settings.set(showsImages, forKey: Self.imagesKey)
            // The map draws again and reports a new failure.
            drawingFailed = false
        }
    }

    init(settings: UserDefaults = .standard) {
        self.settings = settings
        showsImages = settings.bool(forKey: Self.imagesKey)
    }

    var area: SavedArea? { if case let .ready(area, _) = state { area } else { nil } }

    /// The images of this area, also if the map does not show them. A package of the same country wins, then the one that covers most of the area, and then the latest date.
    /// The box of a large country can cover a neighbor where the archive has no images.
    var areaImages: SavedImages? {
        guard let area else { return nil }
        let regions = Set(area.manifest.regions ?? [])
        func rank(_ images: SavedImages) -> (Int, Double, String, String) {
            (regions.isDisjoint(with: images.manifest.regions ?? []) ? 0 : 1, images.header.overlap(area.header), images.manifest.published, images.manifest.id)
        }
        return savedImages.filter { $0.header.overlap(area.header) > 0 }.max { rank($0) < rank($1) }
    }

    var images: SavedImages? { showsImages ? areaImages : nil }

    /// Opens the packages with images. A damaged package has no effect on the map.
    func openImages(_ packages: [InstalledPackage]) async {
        let found = await Task.detached(priority: .userInitiated) {
            packages.compactMap { try? SavedImages($0) }
        }.value
        guard !Task.isCancelled else { return }
        let earlier = images
        savedImages = found
        if images != earlier { drawingFailed = false }
    }

    var start: CLLocationCoordinate2D {
        switch origin {
        case .center: center ?? area?.header.center ?? .init()
        case let .point(point): point
        case let .device(point): .init(latitude: point.latitude, longitude: point.longitude)
        }
    }

    var isOutside: Bool {
        guard case .device = origin, let area else { return false }
        return !area.header.contains(start)
    }

    /// Opens the area that the user selected last, or the first one.
    func open(_ packages: [InstalledPackage], select id: String? = nil) async {
        // Only the last request can change the map.
        request += 1
        let request = request
        if let id { settings.set(id, forKey: Self.areaKey) }
        guard let package = selected(in: packages) else { return reset(.loading) }
        guard area?.manifest != package.manifest else { return }
        let result = await Task.detached(priority: .userInitiated) { () -> State in
            guard let area = try? SavedArea(package) else { return .failed }
            // The map and the places also work without text.
            return .ready(area, glyphs: try? MapGlyphs.prepare())
        }.value
        guard !Task.isCancelled, request == self.request else { return }
        if area?.manifest.id == package.id {
            (state, isDrawn, drawingFailed) = (result, false, false)
        } else {
            reset(result)
        }
    }

    /// The map that opens next.
    func selected(in packages: [InstalledPackage]) -> InstalledPackage? {
        let saved = settings.string(forKey: Self.areaKey)
        return packages.first { $0.id == saved } ?? packages.min { $0.id < $1.id }
    }

    private func reset(_ next: State) {
        state = next
        if area == nil { opening = nil }
        removeRoute()
        // The engine keeps the file of the old map open.
        Task { await RouteEngine.shared.close() }
        (origin, selected, address, center, zoom, command) = (.center, nil, nil, nil, nil, nil)
        (isDrawn, drawingFailed, locationFailed, showedPrivate) = (false, false, false, false)
        showedMark = false
        if let marked { mark(marked) }
    }

    func mark(_ destination: Destination) {
        // The live position must not move the map away from the mark.
        (marked, follows) = (destination, false)
        if destination.isPrivate { (showedPrivate, showedMark) = (true, true) }
        guard area?.header.contains(destination.coordinate) == true else { return }
        // A new map view starts at this position. A visible one needs the command.
        (center, zoom, command) = (destination.coordinate, 15.5, Command(action: .show(destination.coordinate)))
    }

    func removeMark() { marked = nil }

    var isMarkOutside: Bool {
        guard let area, let marked else { return false }
        return !area.header.contains(marked.coordinate)
    }

    func show(_ place: Place) {
        selected = place
        follows = false
        command = Command(action: .show(place.coordinate))
    }

    func show(_ point: CLLocationCoordinate2D) {
        (selected, address, follows) = (nil, point, false)
        command = Command(action: .show(point))
    }

    /// Shows a line of the plan. After a lock, the map goes back to the complete area.
    func showPrivate(_ line: [CLLocationCoordinate2D]) {
        (showedPrivate, follows) = (true, false)
        command = Command(action: .fit(line))
    }

    func follow(_ point: CLLocationCoordinate2D) {
        guard follows, area?.header.contains(point) == true else { return }
        command = Command(action: .follow(point))
    }

    /// The start stays at the same point when the user moves the map later.
    func go(to destination: Destination) {
        // A route to the selected point needs another start.
        if case let .point(point) = origin, point.meters(to: destination.coordinate) < 1 { origin = .center }
        if origin == .center { origin = .point(start) }
        self.destination = destination
    }

    /// The user can move the map to a meeting point or a track without a route.
    func showPrivatePins() { showedPrivate = true }

    /// A lock can occur while the map is not visible.
    func forgetPrivateRoute() {
        switch opening {
        case let .route(destination), let .point(destination): if destination.isPrivate { opening = nil }
        case .places, nil: break
        }
        if marked?.isPrivate == true { marked = nil }
        if showedMark, case .point = origin {
            removeRoute()
            origin = .center
        }
        showedMark = false
        if destination?.isPrivate == true { removeRoute() }
        guard showedPrivate else { return }
        (showedPrivate, follows) = (false, false)
        // The position of the map, and a start from its middle, tell where the meeting point is. A public route keeps its start.
        if destination == nil, case .point = origin { origin = .center }
        keepsStart = destination != nil
        (center, zoom, command) = (nil, nil, Command(action: .area))
    }

    /// The quick close leaves no place, address or route on the map, also no public one. Each open panel of the map closes.
    func forgetAll() {
        keepsStart = false
        removeRoute()
        (opening, selected, address, marked, center, zoom) = (nil, nil, nil, nil, nil, nil)
        (origin, showedPrivate, showedMark, follows, locationFailed) = (.center, false, false, false, false)
        command = Command(action: .area)
        openings += 1
    }

    func removeRoute() {
        (destination, route) = (nil, .none)
        if keepsStart, case .point = origin { origin = .center }
        keepsStart = false
    }

    var routeQuery: RouteQuery? {
        guard let area, let destination else { return nil }
        return RouteQuery(area: area.id, destination: destination, origin: origin, mode: mode)
    }

    func findRoute() async {
        guard let query = routeQuery, let area, let tiles = area.routes else { return }
        guard area.header.contains(start), area.header.contains(query.destination.coordinate) else { return route = .failed(.outside) }
        route = .finding
        let result: RouteState
        do {
            result = try await .found(RouteEngine.shared.route(in: tiles, from: start, to: query.destination.coordinate, by: mode))
        } catch {
            result = .failed(error)
        }
        // The answer is for an earlier question.
        if query == routeQuery { route = result }
    }

    func showRoute() {
        guard case let .found(route) = route else { return }
        if destination?.isPrivate == true { showedPrivate = true }
        command = Command(action: .fit(route.line))
    }

    func zoom(by steps: Double) { command = Command(action: .zoom(steps)) }

    /// Reads the position once after a tap.
    func locate() async {
        guard !isLocating else { return }
        isLocating = true
        defer { isLocating = false }
        let before = origin
        let point = await Self.position()
        // The user selected another point during the search.
        guard origin == before else { return }
        locationFailed = point == nil
        guard let point else { return }
        origin = .device(point)
        if !isOutside { command = Command(action: .show(start)) }
    }

    private static func position() async -> GeoPoint? {
        switch SensorSimulation.mode {
        case nil: if case let .found(point) = await LocationReader.read() { point } else { nil }
        case "denied": nil
        default: GeoPoint(latitude: 42.5063, longitude: 1.5218, accuracy: 12, date: .now)
        }
    }
}
