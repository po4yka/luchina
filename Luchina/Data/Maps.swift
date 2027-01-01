import CoreLocation
import Foundation

// `docs/MAPS.md` describes the files of a map package. `scripts/build-map.py` makes them.

enum PlaceKind: String, CaseIterable, Codable, Sendable {
    case hospital, clinic, pharmacy, water, police, fire, fuel, shop, transport

    /// The map shows the lowest number if there is no space for all places.
    var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }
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
    /// The keyboard writes another apostrophe than the map data, and "ł" is a letter and not an accent.
    var foldedForSearch: String {
        func same(_ letter: Unicode.Scalar) -> Unicode.Scalar? {
            switch letter {
            case "\u{2018}", "\u{2019}", "\u{2BC}", "`", "\u{B4}": "'"
            case "ł": "l"
            default: nil
            }
        }
        let text = folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        guard text.unicodeScalars.contains(where: { same($0) != nil }) else { return text }
        return String(String.UnicodeScalarView(text.unicodeScalars.map { same($0) ?? $0 }))
    }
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
        /// Water that is not for drinking comes only after all other places.
        fileprivate var order: (Int, Double) { (place.notForDrinking == true ? 1 : 0, meters) }
    }

    static let sizeLimit = 64 << 20
    /// The search reads all places, and 180,000 places need 160 MB of memory. `scripts/build-map.py` has the same limit.
    static let countLimit = 250_000
    /// From this zoom level, a tile has all its places.
    static let fullZoom = 14
    /// The size of a cell is one tile of this zoom level.
    private static let cellZoom = 10
    static let empty = PlaceIndex(date: nil, places: [], texts: [])

    /// The date of the OpenStreetMap data.
    let date: String?
    let places: [Place]
    private let texts: [[UInt8]]
    /// The places in each tile of `cellZoom`.
    private let cells: [Tile: [Int]]

    private struct Tile: Hashable {
        let x, y: Int

        init(x: Int, y: Int) { (self.x, self.y) = (x, y) }

        /// The tile of the Web Mercator grid with this number of tiles on each side.
        init(_ place: Place, side: Int) {
            let x = (place.lon + 180) / 360
            let y = (1 - asinh(tan(max(-85, min(85, place.lat)) * .pi / 180)) / .pi) / 2
            self.init(x: min(side - 1, Int(x * Double(side))), y: min(side - 1, Int(y * Double(side))))
        }
    }

    private init(date: String?, places: [Place], texts: [[UInt8]]) {
        (self.date, self.places, self.texts) = (date, places, texts)
        cells = Dictionary(grouping: places.indices) { Tile(places[$0], side: 1 << Self.cellZoom) }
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
        self.init(date: file.date, places: places, texts: places.map { Array($0.searchText.utf8) })
    }

    /// The places for one tile of the map. Below `fullZoom`, places that would cover each other give only the most important one.
    func places(tileX x: Int, y: Int, zoom: Int) -> [Place] {
        let tile = Tile(x: x, y: y)
        guard zoom < Self.fullZoom else { return candidates(tile, zoom).filter { Tile($0, side: 1 << zoom) == tile } }
        // A tile has 512 points, so this square has 8 points. The icons are larger.
        var shown: [Tile: Place] = [:]
        for place in candidates(tile, zoom) {
            let square = Tile(place, side: 64 << zoom)
            guard square.x >> 6 == x, square.y >> 6 == y else { continue }
            if let other = shown[square], other.kind.rank <= place.kind.rank { continue }
            shown[square] = place
        }
        return Array(shown.values)
    }

    private func candidates(_ tile: Tile, _ zoom: Int) -> [Place] {
        let shift = Self.cellZoom - zoom
        if shift <= 0 { return (cells[Tile(x: tile.x >> -shift, y: tile.y >> -shift)] ?? []).map { places[$0] } }
        return cells.filter { $0.key.x >> shift == tile.x && $0.key.y >> shift == tile.y }.flatMap { $0.value.map { places[$0] } }
    }

    /// The nearest places first. All words of the search must be in the text of the place or in the title of its kind.
    func find(_ kind: PlaceKind? = nil, _ search: String = "", titles: [PlaceKind: String] = [:], from origin: CLLocationCoordinate2D, limit: Int = 100) -> [Hit] {
        let words = search.foldedForSearch.split(whereSeparator: \.isWhitespace).map { Array($0.utf8) }
        let titles = titles.mapValues { Array($0.foldedForSearch.utf8) }
        // A comparison of bytes. The comparison of characters needs more than one second for all places.
        func has(_ text: [UInt8], _ word: [UInt8]) -> Bool { memmem(text, text.count, word, word.count) != nil }
        let missing = titles.mapValues { title in words.filter { !has(title, $0) } }
        let hits = places.indices.compactMap { index -> Hit? in
            let place = places[index]
            guard kind == nil || place.kind == kind,
                  (missing[place.kind] ?? words).allSatisfy({ has(texts[index], $0) }) else { return nil }
            return Hit(place: place, meters: origin.meters(to: place.coordinate))
        }
        return Array(hits.sorted { $0.order < $1.order }.prefix(limit))
    }

    func nearest(from origin: CLLocationCoordinate2D) -> [PlaceKind: Hit] {
        places.reduce(into: [:]) { result, place in
            let hit = Hit(place: place, meters: origin.meters(to: place.coordinate))
            if let other = result[place.kind], other.order <= hit.order { return }
            result[place.kind] = hit
        }
    }
}

/// An installed map package that the app can open.
struct SavedArea: Identifiable, Sendable {
    static let placesPath = "places.json"
    static let routesPath = "routes.tar"
    static let roadsPath = "roads.json"
    static let addressesPath = "addresses.sqlite"

    let manifest: PackageManifest
    let tiles: URL
    let header: TileHeader
    let places: PlaceIndex
    /// The map opens without the list of places if this file is damaged.
    let placesFailed: Bool
    /// The road tiles of Valhalla. A map can have none.
    let routes: RouteTiles?
    /// The map has road tiles, but the side of the traffic is wrong or not known.
    let routesRefused: Bool
    /// The streets and house numbers. Earlier maps have none.
    let addresses: AddressIndex?
    let addressesFailed: Bool

    var id: String { "\(manifest.id)/\(manifest.version)" }

    init(_ package: InstalledPackage) throws {
        guard package.manifest.type == .map, let tiles = package.url(TileCheck.mapPath) else { throw PackageError.invalid }
        header = try TileCheck.open(tiles, .vector)
        manifest = package.manifest
        self.tiles = tiles
        let road = package.manifest.files.first { $0.path == Self.routesPath }
        let facts = package.url(Self.roadsPath).map { (try? Data(contentsOf: $0)) ?? Data() }
        let side = RouteTiles.side(of: package.manifest.regions, facts: facts)
        routes = if let side, let road, let url = package.url(Self.routesPath) { RouteTiles(url: url, size: road.size, sha256: road.sha256, side: side) } else { nil }
        routesRefused = road != nil && side == nil
        let file = package.url(Self.addressesPath)
        addresses = file.flatMap { try? AddressIndex($0) }
        addressesFailed = file != nil && addresses == nil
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
