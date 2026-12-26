import CoreLocation
import Foundation

// `docs/MAPS.md` describes the files of a map package. `scripts/build-map.py` makes them.

enum PlaceKind: String, CaseIterable, Codable, Sendable {
    case hospital, clinic, pharmacy, water, police, fire, fuel, shop, transport
}

/// A place from OpenStreetMap. The data cannot show if it is open, or if water is safe.
struct Place: Decodable, Identifiable, Equatable, Sendable {
    enum Water: String, Decodable, Sendable { case tap, spring, well }

    let id: String
    let kind: PlaceKind
    let lat: Double
    let lon: Double
    /// The position is the middle of an outline and not the entrance.
    var area: Bool?
    var name: String?
    var names: [String: String]?
    var address: String?
    var water: Water?
    var notForDrinking: Bool?

    var coordinate: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }

    func name(_ language: AppLanguage) -> String? { [names?[language.rawValue], name].compactMap(\.self).first { !$0.isEmpty } }

    fileprivate var isValid: Bool {
        (-90 ... 90).contains(lat) && (-180 ... 180).contains(lon) && !id.isEmpty && (names?.count ?? 0) <= 50
            && ([id, name, address].compactMap(\.self) + (names.map { Array($0.values) } ?? [])).allSatisfy { $0.utf8.count <= 1000 }
    }

    /// The text to compare with a search. It has no case and no accents.
    fileprivate var searchText: String {
        ([name, address].compactMap(\.self) + (names.map { Array($0.values) } ?? [])).joined(separator: "\n").foldedForSearch
    }
}

extension String {
    var foldedForSearch: String { folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil) }
}

extension CLLocationCoordinate2D {
    func meters(to other: Self) -> Double {
        CLLocation(latitude: latitude, longitude: longitude).distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }

    /// The direction to the other point: 0 is north, 1 is northeast and 7 is northwest.
    func sector(to other: Self) -> Int {
        let (a, b) = (latitude * .pi / 180, other.latitude * .pi / 180)
        let turn = (other.longitude - longitude) * .pi / 180
        let angle = atan2(sin(turn) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(turn)) * 180 / .pi
        return (Int((angle / 45).rounded()) + 8) % 8
    }
}

/// The places of one area with their search text.
struct PlaceIndex: Sendable {
    struct Hit: Identifiable, Equatable, Sendable {
        let place: Place
        let meters: Double
        var id: String { place.id }
    }

    static let sizeLimit = 64 << 20
    /// The map and the search read all places at the same time.
    static let countLimit = 100_000
    static let empty = PlaceIndex(date: nil, places: [], texts: [])

    /// The date of the OpenStreetMap data.
    let date: String?
    let places: [Place]
    private let texts: [String]

    private init(date: String?, places: [Place], texts: [String]) {
        (self.date, self.places, self.texts) = (date, places, texts)
    }

    init(_ data: Data) throws {
        /// A later version of the format can add a kind. The app then ignores only these places.
        struct Entry: Decodable {
            let place: Place?
            init(from decoder: any Decoder) { place = (try? Place(from: decoder)).flatMap { $0.isValid ? $0 : nil } }
        }
        struct File: Decodable {
            let format: Int
            let date: String
            let places: [Entry]
        }
        let file = try JSONDecoder().decode(File.self, from: data)
        guard file.format == 1, file.places.count <= Self.countLimit, PackageManifest.isDate(file.date) else { throw PackageError.invalid }
        let places = file.places.compactMap(\.place)
        guard Set(places.map(\.id)).count == places.count else { throw PackageError.invalid }
        self.init(date: file.date, places: places, texts: places.map(\.searchText))
    }

    // shortcut: a scan of all places, replace it with a spatial index before you increase `countLimit`.
    /// The nearest places first. All words of the search must be in the text of the place or in the title of its kind.
    func find(_ kind: PlaceKind? = nil, _ search: String = "", titles: [PlaceKind: String] = [:], from origin: CLLocationCoordinate2D, limit: Int = 100) -> [Hit] {
        let words = search.foldedForSearch.split(whereSeparator: \.isWhitespace)
        let titles = titles.mapValues(\.foldedForSearch)
        let hits = places.indices.compactMap { index -> Hit? in
            let place = places[index]
            guard kind == nil || place.kind == kind,
                  words.allSatisfy({ texts[index].contains($0) || titles[place.kind]?.contains($0) == true }) else { return nil }
            return Hit(place: place, meters: origin.meters(to: place.coordinate))
        }
        return Array(hits.sorted { $0.meters < $1.meters }.prefix(limit))
    }

    func nearest(from origin: CLLocationCoordinate2D) -> [PlaceKind: Hit] {
        places.reduce(into: [:]) { result, place in
            let hit = Hit(place: place, meters: origin.meters(to: place.coordinate))
            // Water that is not for drinking comes only after all other water.
            func order(_ hit: Hit) -> (Int, Double) { (hit.place.notForDrinking == true ? 1 : 0, hit.meters) }
            if let other = result[place.kind], order(other) <= order(hit) { return }
            result[place.kind] = hit
        }
    }
}

/// The part of the PMTiles header that the map needs. https://github.com/protomaps/PMTiles/blob/main/spec/v3/spec.md
struct TileHeader: Equatable, Sendable {
    let zooms: ClosedRange<Int>
    let west: Double, south: Double, east: Double, north: Double

    /// - Parameter size: the size of the complete file.
    init(_ data: Data, size: Int) throws(PackageError) {
        let bytes = [UInt8](data.prefix(127))
        // Version 3, compressed with gzip, with vector tiles.
        guard bytes.count == 127, bytes.starts(with: Array("PMTiles".utf8)), bytes[7] == 3, bytes[97] == 2, bytes[98] == 2, bytes[99] == 1,
              bytes[100] <= bytes[101], bytes[101] <= 22 else { throw .invalid }
        // The root directory, the metadata, the leaf directories and the tiles must be in the file.
        for start in stride(from: 8, to: 72, by: 16) {
            func number(_ start: Int) -> UInt64 { (0 ..< 8).reduce(0) { $0 | UInt64(bytes[start + $1]) << (8 * $1) } }
            let (end, isTooLarge) = number(start).addingReportingOverflow(number(start + 8))
            guard !isTooLarge, end <= UInt64(size) else { throw .invalid }
        }
        func degrees(_ start: Int) -> Double {
            Double(Int32(bitPattern: (0 ..< 4).reduce(0) { $0 | UInt32(bytes[start + $1]) << (8 * $1) })) / 1e7
        }
        zooms = Int(bytes[100]) ... Int(bytes[101])
        (west, south, east, north) = (degrees(102), degrees(106), degrees(110), degrees(114))
        guard -180 <= west, west < east, east <= 180, -90 <= south, south < north, north <= 90 else { throw .invalid }
    }

    var center: CLLocationCoordinate2D { .init(latitude: (south + north) / 2, longitude: (west + east) / 2) }

    /// The zoom level that shows the complete area in a view. The world has a width of 512 points at level 0.
    func zoomToFit(width: Double, height: Double) -> Double {
        func y(_ latitude: Double) -> Double { asinh(tan(max(-85, min(85, latitude)) * .pi / 180)) / (2 * .pi) }
        let zoom = log2(min(width / 512 / ((east - west) / 360), height / 512 / max(1e-9, y(north) - y(south))))
        return max(Double(zooms.lowerBound), min(zoom, 19))
    }

    func contains(_ point: CLLocationCoordinate2D) -> Bool {
        (west ... east).contains(point.longitude) && (south ... north).contains(point.latitude)
    }
}

/// An installed map package that the app can open.
struct SavedArea: Identifiable, Sendable {
    static let tilesPath = "map.pmtiles"
    static let placesPath = "places.json"
    static let routesPath = "routes.tar"

    let manifest: PackageManifest
    let tiles: URL
    let header: TileHeader
    let places: PlaceIndex
    /// The map opens without the list of places if this file is damaged.
    let placesFailed: Bool
    /// The road tiles of Valhalla. A map can have none.
    let routes: URL?

    var id: String { "\(manifest.id)/\(manifest.version)" }

    init(_ package: InstalledPackage) throws {
        guard package.manifest.type == .map, let tiles = package.url(Self.tilesPath) else { throw PackageError.invalid }
        let file = try FileHandle(forReadingFrom: tiles)
        defer { try? file.close() }
        let start = try file.read(upToCount: 127) ?? Data()
        header = try TileHeader(start, size: Int(file.seekToEnd()))
        manifest = package.manifest
        self.tiles = tiles
        routes = package.url(Self.routesPath)
        if let url = package.url(Self.placesPath) {
            let entry = package.manifest.files.first { $0.path == Self.placesPath }
            let index = (entry?.size ?? 0) <= PlaceIndex.sizeLimit ? try? PlaceIndex(Data(contentsOf: url)) : nil
            places = index ?? .empty
            placesFailed = index == nil
        } else {
            (places, placesFailed) = (.empty, false)
        }
    }
}
