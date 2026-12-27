import CoreLocation
import Foundation
import zlib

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
    /// The map and the search read all places at the same time.
    static let countLimit = 100_000
    static let empty = PlaceIndex(date: nil, places: [], texts: [])

    /// The date of the OpenStreetMap data.
    let date: String?
    let places: [Place]
    private let texts: [[UInt8]]

    private init(date: String?, places: [Place], texts: [[UInt8]]) {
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
        self.init(date: file.date, places: places, texts: places.map { Array($0.searchText.utf8) })
    }

    // shortcut: a scan of all places, replace it with a spatial index before you increase `countLimit`.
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

/// The part of the PMTiles header that the map needs. https://github.com/protomaps/PMTiles/blob/main/spec/v3/spec.md
struct TileHeader: Equatable, Sendable {
    let zooms: ClosedRange<Int>
    let west: Double, south: Double, east: Double, north: Double
    /// The root directory, the metadata, the leaf directories and the tiles.
    let sections: [Range<UInt64>]

    /// The type and the compression of the tiles, as the header stores them.
    enum Tiles { case vector, webP }

    /// - Parameter size: the size of the complete file.
    init(_ data: Data, size: Int, tiles: Tiles = .vector) throws(PackageError) {
        let bytes = [UInt8](data.prefix(127))
        // Version 3 with a gzip directory. Vector tiles have gzip too, and WebP tiles have no more compression.
        let (compression, type): (UInt8, UInt8) = tiles == .vector ? (2, 1) : (1, 4)
        guard bytes.count == 127, bytes.starts(with: Array("PMTiles".utf8)), bytes[7] == 3, bytes[97] == 2, bytes[98] == compression, bytes[99] == type,
              bytes[100] <= bytes[101], bytes[101] <= 22 else { throw .invalid }
        // The root directory, the metadata, the leaf directories and the tiles must be in the file.
        var sections: [Range<UInt64>] = []
        for start in stride(from: 8, to: 72, by: 16) {
            func number(_ start: Int) -> UInt64 { (0 ..< 8).reduce(0) { $0 | UInt64(bytes[start + $1]) << (8 * $1) } }
            let (end, isTooLarge) = number(start).addingReportingOverflow(number(start + 8))
            guard !isTooLarge, end <= UInt64(size) else { throw .invalid }
            sections.append(number(start) ..< end)
        }
        self.sections = sections
        func degrees(_ start: Int) -> Double {
            Double(Int32(bitPattern: (0 ..< 4).reduce(0) { $0 | UInt32(bytes[start + $1]) << (8 * $1) })) / 1e7
        }
        zooms = Int(bytes[100]) ... Int(bytes[101])
        (west, south, east, north) = (degrees(102), degrees(106), degrees(110), degrees(114))
        guard -180 <= west, west < east, east <= 180, -90 <= south, south < north, north <= 90 else { throw .invalid }
    }

    var center: CLLocationCoordinate2D { .init(latitude: (south + north) / 2, longitude: (west + east) / 2) }

    /// The area that both boxes contain, in square degrees.
    func overlap(_ other: Self) -> Double {
        max(0, min(east, other.east) - max(west, other.west)) * max(0, min(north, other.north) - max(south, other.south))
    }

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

/// Reads the metadata and the directories of an archive before MapLibre does.
///
/// MapLibre reserves memory for each length in the file, unpacks each block completely and reads nested metadata without a limit.
/// A wrong value can thus end the app. `build-map.py` checks the unpacked size of each tile, because the app cannot read all tiles at each start.
struct TileCheck {
    static let tileLimit: UInt64 = 2 << 20
    private static let metadataLimit = 4 << 20
    private static let directoryLimit = 32 << 20
    /// MapLibre reads these values from the metadata and not from the header. `tiles` can name a server or another file.
    private static let refused = ["tiles", "bounds", "center", "minzoom", "maxzoom", "scheme", "encoding"]

    private let file: FileHandle
    private let header: TileHeader
    private var leafBytes: UInt64 = 0

    static func open(_ url: URL, _ tiles: TileHeader.Tiles) throws -> TileHeader {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let start = try file.read(upToCount: 127) ?? Data()
        let header = try TileHeader(start, size: Int(file.seekToEnd()), tiles: tiles)
        try run(file, header)
        return header
    }

    private static func run(_ file: FileHandle, _ header: TileHeader) throws {
        var check = Self(file: file, header: header)
        if !header.sections[1].isEmpty {
            // This reader refuses deep nesting.
            let metadata = try JSONSerialization.jsonObject(with: check.unpack(header.sections[1], limit: metadataLimit)) as? [String: Any]
            guard let metadata, refused.allSatisfy({ metadata[$0] == nil }) else { throw PackageError.invalid }
        }
        try check.directory(header.sections[0], depth: 0)
    }

    private init(file: FileHandle, header: TileHeader) { (self.file, self.header) = (file, header) }

    private mutating func directory(_ range: Range<UInt64>, depth: Int) throws {
        let (leaves, tiles) = (header.sections[2], header.sections[3])
        var next: [Range<UInt64>] = []
        try unpack(range, limit: Self.directoryLimit).withUnsafeBytes { bytes in
            var index = 0
            func number(_ limit: UInt64 = .max) throws -> UInt64 {
                var (value, shift) = (UInt64(0), UInt64(0))
                while index < bytes.count, shift < 64 {
                    let byte = UInt64(bytes[index])
                    index += 1
                    value |= (byte & 127) << shift
                    if byte < 128 {
                        guard value <= limit else { break }
                        return value
                    }
                    shift += 7
                }
                throw PackageError.invalid
            }
            // Each entry has at least four bytes.
            let count = Int(try number(UInt64(bytes.count / 4)))
            var tile: UInt64 = 0
            for _ in 0 ..< count {
                let (sum, isTooLarge) = tile.addingReportingOverflow(try number())
                guard !isTooLarge else { throw PackageError.invalid }
                tile = sum
            }
            let isLeaf = try (0 ..< count).map { _ in try number(UInt64(UInt32.max)) == 0 }
            let lengths = try (0 ..< count).map { _ in try number(UInt64(UInt32.max)) }
            var end: UInt64?
            for entry in 0 ..< count {
                let value = try number()
                guard let start = value == 0 ? end : value - 1 else { throw PackageError.invalid }
                let section = isLeaf[entry] ? leaves : tiles
                let length = lengths[entry]
                let size = UInt64(section.count)
                guard length > 0, length <= size, start <= size - length else { throw PackageError.invalid }
                end = start + length
                if isLeaf[entry] {
                    // Two entries cannot have the same directory, so the work has a limit.
                    leafBytes += length
                    guard leafBytes <= size, depth < 3 else { throw PackageError.invalid }
                    next.append(section.lowerBound + start ..< section.lowerBound + start + length)
                } else {
                    guard length <= Self.tileLimit else { throw PackageError.invalid }
                }
            }
            guard index == bytes.count else { throw PackageError.invalid }
        }
        for range in next { try autoreleasepool { try directory(range, depth: depth + 1) } }
    }

    private func unpack(_ range: Range<UInt64>, limit: Int) throws -> Data {
        guard range.count <= limit else { throw PackageError.invalid }
        try file.seek(toOffset: range.lowerBound)
        guard var packed = try file.read(upToCount: range.count), packed.count == range.count else { throw PackageError.invalid }
        var stream = z_stream()
        // 31 means the gzip format.
        guard inflateInit2_(&stream, 31, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else { throw PackageError.invalid }
        defer { inflateEnd(&stream) }
        var result = Data()
        var part = [UInt8](repeating: 0, count: 1 << 16)
        try packed.withUnsafeMutableBytes { packed in
            stream.next_in = packed.bindMemory(to: UInt8.self).baseAddress
            stream.avail_in = UInt32(packed.count)
            var code = Z_OK
            while code == Z_OK {
                let written = part.withUnsafeMutableBufferPointer { part in
                    stream.next_out = part.baseAddress
                    stream.avail_out = UInt32(part.count)
                    code = inflate(&stream, Z_NO_FLUSH)
                    return part.count - Int(stream.avail_out)
                }
                result.append(contentsOf: part[..<written])
                guard result.count <= limit else { throw PackageError.invalid }
            }
            guard code == Z_STREAM_END else { throw PackageError.invalid }
        }
        return result
    }
}

/// An installed package with satellite images. The map shows them below its streets and names.
struct SavedImages: Equatable, Sendable {
    static let tilesPath = "images.pmtiles"

    let manifest: PackageManifest
    let tiles: URL
    let header: TileHeader

    init(_ package: InstalledPackage) throws {
        guard package.manifest.type == .images, let tiles = package.url(Self.tilesPath) else { throw PackageError.invalid }
        header = try TileCheck.open(tiles, .webP)
        (manifest, self.tiles) = (package.manifest, tiles)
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
    let routes: RouteTiles?
    /// The map has road tiles, but the side of the traffic is wrong or not known.
    let routesRefused: Bool

    var id: String { "\(manifest.id)/\(manifest.version)" }

    init(_ package: InstalledPackage) throws {
        guard package.manifest.type == .map, let tiles = package.url(Self.tilesPath) else { throw PackageError.invalid }
        header = try TileCheck.open(tiles, .vector)
        manifest = package.manifest
        self.tiles = tiles
        let road = package.manifest.files.first { $0.path == Self.routesPath }
        let isRightSide = RouteTiles.isRightSide(package.manifest.regions)
        routes = if isRightSide, let road, let url = package.url(Self.routesPath) { RouteTiles(url: url, size: road.size, sha256: road.sha256) } else { nil }
        routesRefused = road != nil && !isRightSide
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
