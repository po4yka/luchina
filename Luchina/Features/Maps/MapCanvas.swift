import MapLibre
import SwiftUI
import Synchronization

/// Refuses each request of the map library. The map reads only files, so a request is an error in the style or in the library.
final class ClosedMapNetwork: URLProtocol {
    static let refused = Mutex(0)

    /// The library copies this configuration when it creates its session, so call this function before the first map.
    @MainActor static func install() { _ = installed }

    @MainActor private static let installed: Void = {
        let setup = URLSessionConfiguration.ephemeral
        setup.protocolClasses = [ClosedMapNetwork.self]
        MLNNetworkConfiguration.sharedManager.sessionConfiguration = setup
    }()

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.refused.withLock { $0 += 1 }
        client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
    }

    override func stopLoading() {}
}

/// A named meeting point of the unlocked plan.
struct MapPin: Equatable {
    let name: String
    let coordinate: CLLocationCoordinate2D

    static func == (a: Self, b: Self) -> Bool {
        a.name == b.name && a.coordinate.latitude == b.coordinate.latitude && a.coordinate.longitude == b.coordinate.longitude
    }

    /// The plan shows its points only while it is unlocked.
    @MainActor static func visible(in session: Session) -> [MapPin] {
        session.hidden ? [] : session.household?.points.compactMap(MapPin.init) ?? []
    }

    init(name: String, coordinate: CLLocationCoordinate2D) { (self.name, self.coordinate) = (name, coordinate) }

    init?(_ point: MeetingPoint) {
        guard let latitude = point.latitude, let longitude = point.longitude,
              (-90 ... 90).contains(latitude), (-180 ... 180).contains(longitude) else { return nil }
        name = point.name
        coordinate = .init(latitude: latitude, longitude: longitude)
    }
}

/// Gives the library the places of one tile at a time. All places of a large country at once need 1 GB of memory.
nonisolated final class PlaceTiles: NSObject, MLNComputedShapeSourceDataSource, Sendable {
    private let places: PlaceIndex
    private let language: AppLanguage

    init(places: PlaceIndex, language: AppLanguage) { (self.places, self.language) = (places, language) }

    func featuresInTileAt(x: UInt, y: UInt, zoomLevel: UInt) -> [any MLNShape & MLNFeature] {
        places.places(tileX: Int(x), y: Int(y), zoom: Int(zoomLevel)).map { Self.feature($0, language) }
    }

    static func feature(_ place: Place, _ language: AppLanguage) -> MLNPointFeature {
        let point = MLNPointFeature()
        point.coordinate = place.coordinate
        point.attributes = ["id": place.id, "kind": place.kind.rawValue, "name": place.name(language) ?? "", "rank": place.kind.rank]
        return point
    }
}

struct MapCanvas: UIViewRepresentable {
    @Environment(\.appLocale) private var app
    @Environment(\.colorScheme) private var scheme
    let area: SavedArea
    let glyphs: String?
    let model: MapModel
    let pins: [MapPin]
    let destination: Destination?
    let line: [CLLocationCoordinate2D]
    /// The live position during a guidance or a recording.
    var live: Fix?
    /// The parts of a track.
    var track: [[CLLocationCoordinate2D]] = []
    let onSelect: (Place) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MLNMapView {
        ClosedMapNetwork.install()
        // Without a style, the library asks its server for the default one.
        let map = MLNMapView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), styleJSON: context.coordinator.style(self))
        map.logoView.isHidden = true
        // The screen always shows the attribution as text. The button of the library opens web pages.
        map.attributionButton.isHidden = true
        map.showsScale = true
        map.allowsTilting = false
        let header = area.header
        map.minimumZoomLevel = Double(min(header.zooms.lowerBound, 19))
        map.maximumZoomLevel = 19
        // The view has no size yet, so the library cannot fit the area.
        map.setCenter(model.center ?? header.center, zoomLevel: model.zoom ?? header.zoomToFit(width: 320, height: 480), animated: false)
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap))
        for other in map.gestureRecognizers ?? [] where (other as? UITapGestureRecognizer)?.numberOfTapsRequired == 2 { tap.require(toFail: other) }
        map.addGestureRecognizer(tap)
        map.addGestureRecognizer(UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.hold)))
        // Each camera change above calls the delegate, which would store the start of the library as the last position.
        map.delegate = context.coordinator
        // The library can read the style before it has a delegate.
        if let style = map.style { context.coordinator.mapView(map, didFinishLoading: style) }
        return map
    }

    func updateUIView(_ map: MLNMapView, context: Context) { context.coordinator.update(map, self) }

    @MainActor
    final class Coordinator: NSObject, @MainActor MLNMapViewDelegate {
        private struct Look: Equatable {
            let area: String
            let images: URL?
            let language: AppLanguage
            let isDark: Bool
        }

        private var view: MapCanvas
        private var look: Look
        private var command: MapModel.Command?
        /// The source of the library has only a weak reference.
        private var placeTiles: PlaceTiles?
        private var shown: (pins: [MapPin], origin: MapModel.Origin, selected: Place?, destination: Destination?, line: [CLLocationCoordinate2D],
                            marked: CLLocationCoordinate2D?, live: Fix?, track: [[CLLocationCoordinate2D]])?

        init(_ view: MapCanvas) {
            self.view = view
            look = Self.look(view)
            command = view.model.command
        }

        private static func look(_ view: MapCanvas) -> Look {
            Look(area: view.area.id, images: view.model.images?.tiles, language: view.app.language, isDark: view.scheme == .dark)
        }

        func style(_ view: MapCanvas) -> String {
            do {
                return try MapStyle.json(tiles: view.area.tiles, glyphs: view.glyphs, images: view.model.images?.tiles,
                                         language: view.app.language, isDark: view.scheme == .dark)
            } catch {
                Task { view.model.drawingFailed = true }
                return #"{"version":8,"sources":{},"layers":[]}"#
            }
        }

        func update(_ map: MLNMapView, _ next: MapCanvas) {
            view = next
            let nextLook = Self.look(next)
            if nextLook != look {
                look = nextLook
                shown = nil
                map.styleJSON = style(next)
            } else if let style = map.style {
                drawPlan(style)
            }
            if let command = next.model.command, command != self.command {
                self.command = command
                switch command.action {
                case let .show(point): map.setCenter(point, zoomLevel: max(map.zoomLevel, 15.5), animated: !UIAccessibility.isReduceMotionEnabled)
                case let .follow(point): map.setCenter(point, zoomLevel: max(map.zoomLevel, 14), animated: !UIAccessibility.isReduceMotionEnabled)
                case let .fit(line):
                    map.setVisibleCoordinates(line, count: UInt(line.count), edgePadding: .init(top: 60, left: 40, bottom: 60, right: 80), animated: !UIAccessibility.isReduceMotionEnabled)
                case .area:
                    // An animation would show the earlier position.
                    let header = next.area.header
                    map.setCenter(header.center, zoomLevel: header.zoomToFit(width: map.bounds.width, height: map.bounds.height), animated: false)
                case let .zoom(steps): map.setZoomLevel(map.zoomLevel + steps, animated: !UIAccessibility.isReduceMotionEnabled)
                }
            }
        }

        // MARK: Drawing

        func mapView(_ map: MLNMapView, didFinishLoading style: MLNStyle) {
            for kind in PlaceKind.allCases { style.setImage(Self.icon(kind.symbol, kind.color), forName: kind.rawValue) }
            style.setImage(Self.icon("flag.fill", .systemBlue), forName: "meeting-point")
            style.setImage(Self.icon("house.fill", .systemBlue), forName: "address")
            style.setImage(Self.icon("flag.checkered", .black), forName: "route-end")
            // This function can run twice for one style, and the library stops the app if a source is there already.
            if style.source(withIdentifier: "places") == nil {
                let tiles = PlaceTiles(places: view.area.places, language: view.app.language)
                placeTiles = tiles
                style.addSource(MLNComputedShapeSource(identifier: "places", dataSource: tiles, options: [.maximumZoomLevel: PlaceIndex.fullZoom]))
            }
            shown = nil
            drawPlan(style)
        }

        private func drawPlan(_ style: MLNStyle) {
            func set(_ name: String, _ shapes: [MLNShape]) {
                (style.source(withIdentifier: name) as? MLNShapeSource)?.shape = MLNShapeCollectionFeature(shapes: shapes.compactMap { $0 as? MLNShape & MLNFeature })
            }
            let model = view.model
            if shown?.pins != view.pins {
                set("points", view.pins.map { pin in
                    let point = MLNPointFeature()
                    point.coordinate = pin.coordinate
                    point.attributes = ["name": pin.name]
                    return point
                })
            }
            if shown == nil || shown?.origin != model.origin { set("origin", Self.shapes(model.origin)) }
            if shown == nil || shown?.selected != model.selected || !Self.same(shown?.marked, model.address) {
                let address = model.address.map { marked in
                    let point = MLNPointFeature()
                    point.coordinate = marked
                    point.attributes = ["kind": "address"]
                    return point
                }
                set("selected", model.selected.map { [PlaceTiles.feature($0, view.app.language)] } ?? address.map { [$0] } ?? [])
            }
            if shown == nil || shown?.live != view.live { set("live", view.live.map { Self.shapes(.device($0.point)) } ?? []) }
            if shown == nil || !Self.same(shown?.track ?? [], view.track) { set("track", Self.shapes(view.track)) }
            if shown == nil || shown?.destination != view.destination || !Self.same(shown?.line ?? [], view.line) {
                var line = view.line
                let end = view.destination.map { destination in
                    let point = MLNPointFeature()
                    point.coordinate = destination.coordinate
                    return point
                }
                set("route", (line.count > 1 ? [MLNPolylineFeature(coordinates: &line, count: UInt(line.count))] : []) + (end.map { [$0] } ?? []))
            }
            shown = (view.pins, model.origin, model.selected, view.destination, view.line, model.address, view.live, view.track)
        }

        private static func same(_ a: CLLocationCoordinate2D?, _ b: CLLocationCoordinate2D?) -> Bool { a?.latitude == b?.latitude && a?.longitude == b?.longitude }

        private static func same(_ a: [CLLocationCoordinate2D], _ b: [CLLocationCoordinate2D]) -> Bool { a.elementsEqual(b) { same($0, $1) } }

        private static func same(_ a: [[CLLocationCoordinate2D]], _ b: [[CLLocationCoordinate2D]]) -> Bool { a.elementsEqual(b) { same($0, $1) } }

        /// The recorded parts are solid lines. A straight dashed line connects them.
        private static func shapes(_ track: [[CLLocationCoordinate2D]]) -> [MLNShape] {
            let parts = track.filter { !$0.isEmpty }
            let gaps = zip(parts, parts.dropFirst()).map { [$0[$0.count - 1], $1[0]] }
            return (parts.filter { $0.count > 1 }.map { ($0, false) } + gaps.map { ($0, true) }).map { line, isGap in
                var line = line
                let shape = MLNPolylineFeature(coordinates: &line, count: UInt(line.count))
                shape.attributes = ["gap": isGap]
                return shape
            }
        }

        private static func shapes(_ origin: MapModel.Origin) -> [MLNShape] {
            let point = MLNPointFeature()
            switch origin {
            case .center: return []
            case let .point(place):
                point.coordinate = place
                return [point]
            case let .device(place):
                point.coordinate = .init(latitude: place.latitude, longitude: place.longitude)
                // One degree of latitude has about 111 km.
                let height = place.accuracy / 111_320
                let width = height / max(0.01, cos(place.latitude * .pi / 180))
                var ring = (0 ... 48).map { step -> CLLocationCoordinate2D in
                    let angle = Double(step % 48) / 48 * 2 * .pi
                    return .init(latitude: max(-90, min(90, place.latitude + sin(angle) * height)), longitude: place.longitude + cos(angle) * width)
                }
                return [MLNPolygonFeature(coordinates: &ring, count: UInt(ring.count)), point]
            }
        }

        private static func icon(_ symbol: String, _ color: UIColor) -> UIImage {
            UIGraphicsImageRenderer(size: CGSize(width: 30, height: 30)).image { context in
                UIColor.white.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 30, height: 30))
                color.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: 2, y: 2, width: 26, height: 26))
                let setup = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
                guard let image = UIImage(systemName: symbol, withConfiguration: setup)?.withTintColor(.white, renderingMode: .alwaysOriginal) else { return }
                image.draw(at: CGPoint(x: 15 - image.size.width / 2, y: 15 - image.size.height / 2))
            }
        }

        func mapViewDidFinishRenderingMap(_ map: MLNMapView, fullyRendered: Bool) {
            if fullyRendered, isCurrent, !view.model.isDrawn { view.model.isDrawn = true }
        }

        func mapViewDidFailLoadingMap(_ map: MLNMapView, withError error: any Error) { if isCurrent { view.model.drawingFailed = true } }

        /// The view of an earlier area can still send events.
        private var isCurrent: Bool { view.area.id == view.model.area?.id }

        // MARK: Actions

        /// The user moved the map, so the live position does not pull it back.
        func mapView(_ map: MLNMapView, regionWillChangeWith reason: MLNCameraChangeReason, animated: Bool) {
            if isCurrent, reason.contains(.gesturePan) { view.model.follows = false }
        }

        func mapView(_ map: MLNMapView, regionDidChangeAnimated animated: Bool) {
            guard isCurrent else { return }
            view.model.center = map.centerCoordinate
            view.model.zoom = map.zoomLevel
        }

        @objc func tap(_ gesture: UITapGestureRecognizer) {
            guard let map = gesture.view as? MLNMapView else { return }
            let point = gesture.location(in: map)
            let target = map.convert(point, toCoordinateFrom: map)
            let found = map.visibleFeatures(in: CGRect(x: point.x - 22, y: point.y - 22, width: 44, height: 44), styleLayerIdentifiers: ["places", "selected-icon"])
                .min { $0.coordinate.meters(to: target) < $1.coordinate.meters(to: target) }
            guard let id = found?.attribute(forKey: "id") as? String, let place = view.area.places.places.first(where: { $0.id == id }) else {
                view.model.selected = nil
                return
            }
            view.model.selected = place
            view.onSelect(place)
        }

        @objc func hold(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began, let map = gesture.view as? MLNMapView else { return }
            view.model.origin = .point(map.convert(gesture.location(in: map), toCoordinateFrom: map))
        }
    }
}
