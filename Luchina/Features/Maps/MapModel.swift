import CoreLocation
import SwiftUI

@Observable @MainActor
final class MapModel {
    enum State { case loading, ready(SavedArea, glyphs: String?), failed }

    enum RouteState { case none, finding, found(Route), failed(RouteError) }

    struct RouteQuery: Equatable {
        let area: String
        let destination: Destination
        let origin: Origin
        let mode: RouteMode
    }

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

    enum Opening: Equatable { case places(PlaceKind), route(Destination), point(Destination) }

    private(set) var state = State.loading
    var opening: Opening? { didSet { if opening != nil { openings += 1 } } }
    private(set) var openings = 0
    var origin = Origin.center { didSet { locationFailed = false } }
    var selected: Place? { didSet { if selected != nil { address = nil } } }
    private(set) var address: CLLocationCoordinate2D?
    var follows = false
    var center: CLLocationCoordinate2D?
    @ObservationIgnored var zoom: Double?
    var isDrawn = false
    var drawingFailed = false
    private(set) var command: Command?
    private(set) var destination: Destination?
    private(set) var marked: Destination?
    var mode = RouteMode.walking
    private(set) var route = RouteState.none
    private(set) var isLocating = false
    private(set) var locationFailed = false
    @ObservationIgnored private var showedPrivate = false
    @ObservationIgnored private var showedMark = false
    @ObservationIgnored private var keepsStart = false
    @ObservationIgnored private var request = 0
    @ObservationIgnored private let settings: UserDefaults
    private static let areaKey = "mapArea"
    private static let imagesKey = "mapImages"
    private var savedImages: [SavedImages] = []
    var showsImages: Bool {
        didSet {
            settings.set(showsImages, forKey: Self.imagesKey)
            drawingFailed = false
        }
    }

    init(settings: UserDefaults = .standard) {
        self.settings = settings
        showsImages = settings.bool(forKey: Self.imagesKey)
    }

    var area: SavedArea? { if case let .ready(area, _) = state { area } else { nil } }

    var areaImages: SavedImages? {
        guard let area else { return nil }
        let regions = Set(area.manifest.regions ?? [])
        func rank(_ images: SavedImages) -> (Int, Double, String, String) {
            (regions.isDisjoint(with: images.manifest.regions ?? []) ? 0 : 1, images.header.overlap(area.header), images.manifest.published, images.manifest.id)
        }
        return savedImages.filter { $0.header.overlap(area.header) > 0 }.max { rank($0) < rank($1) }
    }

    var images: SavedImages? { showsImages ? areaImages : nil }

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

    func open(_ packages: [InstalledPackage], select id: String? = nil, preferred: String? = nil) async {
        request += 1
        let request = request
        if let id { settings.set(id, forKey: Self.areaKey) }
        guard let package = packages.first(where: { $0.id == preferred }) ?? selected(in: packages) else { return reset(.loading) }
        guard area?.manifest != package.manifest else { return }
        let result = await Task.detached(priority: .userInitiated) { () -> State in
            guard let area = try? SavedArea(package) else { return .failed }
            return .ready(area, glyphs: try? MapGlyphs.prepare())
        }.value
        guard !Task.isCancelled, request == self.request else { return }
        if area?.manifest.id == package.id {
            (state, isDrawn, drawingFailed) = (result, false, false)
        } else {
            reset(result)
        }
    }

    func selected(in packages: [InstalledPackage]) -> InstalledPackage? {
        let saved = settings.string(forKey: Self.areaKey)
        return packages.first { $0.id == saved } ?? packages.min { $0.id < $1.id }
    }

    private func reset(_ next: State) {
        state = next
        if area == nil { opening = nil }
        removeRoute()
        Task { await RouteEngine.shared.close() }
        (origin, selected, address, center, zoom, command) = (.center, nil, nil, nil, nil, nil)
        (isDrawn, drawingFailed, locationFailed, showedPrivate) = (false, false, false, false)
        showedMark = false
        if let marked { mark(marked) }
    }

    func mark(_ destination: Destination) {
        (marked, follows) = (destination, false)
        if destination.isPrivate { (showedPrivate, showedMark) = (true, true) }
        guard area?.header.contains(destination.coordinate) == true else { return }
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

    func showPrivate(_ line: [CLLocationCoordinate2D]) {
        (showedPrivate, follows) = (true, false)
        command = Command(action: .fit(line))
    }

    func follow(_ point: CLLocationCoordinate2D) {
        guard follows, area?.header.contains(point) == true else { return }
        command = Command(action: .follow(point))
    }

    func go(to destination: Destination) {
        if case let .point(point) = origin, point.meters(to: destination.coordinate) < 1 { origin = .center }
        if origin == .center { origin = .point(start) }
        self.destination = destination
    }

    func showPrivatePins() { showedPrivate = true }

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
        if destination == nil, case .point = origin { origin = .center }
        keepsStart = destination != nil
        (center, zoom, command) = (nil, nil, Command(action: .area))
    }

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
        if query == routeQuery { route = result }
    }

    func showRoute() {
        guard case let .found(route) = route else { return }
        if destination?.isPrivate == true { showedPrivate = true }
        command = Command(action: .fit(route.line))
    }

    func zoom(by steps: Double) { command = Command(action: .zoom(steps)) }

    func locate() async {
        guard !isLocating else { return }
        isLocating = true
        defer { isLocating = false }
        let before = origin
        let point = await Self.position()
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
