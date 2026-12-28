import CoreLocation
import Foundation
import zlib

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
    static let mapPath = "map.pmtiles"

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
