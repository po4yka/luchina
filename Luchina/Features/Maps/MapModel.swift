import CoreLocation
import SwiftUI

/// The state of the map tab. It contains no part of the plan, and it stays after a lock.
@Observable @MainActor
final class MapModel {
    enum State { case loading, ready(SavedArea, glyphs: String?), failed }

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
        enum Action { case show(CLLocationCoordinate2D), zoom(Double) }
        let id = UUID()
        let action: Action
        static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    }

    private(set) var state = State.loading
    var origin = Origin.center { didSet { locationFailed = false } }
    var selected: Place?
    /// The middle of the visible map.
    var center: CLLocationCoordinate2D?
    @ObservationIgnored var zoom: Double?
    /// The map drew all its visible parts.
    var isDrawn = false
    var drawingFailed = false
    private(set) var command: Command?
    private(set) var isLocating = false
    private(set) var locationFailed = false
    @ObservationIgnored private var request = 0
    @ObservationIgnored private let settings: UserDefaults
    private static let areaKey = "mapArea"

    init(settings: UserDefaults = .standard) { self.settings = settings }

    var area: SavedArea? { if case let .ready(area, _) = state { area } else { nil } }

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
        let saved = settings.string(forKey: Self.areaKey)
        guard let package = packages.first(where: { $0.id == saved }) ?? packages.min(by: { $0.id < $1.id }) else { return reset(.loading) }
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

    private func reset(_ next: State) {
        state = next
        (origin, selected, center, zoom, command) = (.center, nil, nil, nil, nil)
        (isDrawn, drawingFailed, locationFailed) = (false, false, false)
    }

    func show(_ place: Place) {
        selected = place
        command = Command(action: .show(place.coordinate))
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
        case nil: await LocationField.read()
        case "denied": nil
        default: GeoPoint(latitude: 42.5063, longitude: 1.5218, accuracy: 12, date: .now)
        }
    }
}
