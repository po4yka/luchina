import CoreLocation
import CryptoKit
import Foundation
@testable import Luchina
import MapLibre
import SwiftData
import SwiftUI
import Testing
import UIKit
import zlib

final class Marker {}

func sample(_ name: String, _ type: String) throws -> Data {
    try Data(contentsOf: #require(Bundle(for: Marker.self).url(forResource: name, withExtension: type)))
}

/// Writes the files of a package, as an installation does. The real folder also has a space in its path.
func package(id: String = "map.andorra", _ changes: [String: Data] = [:], regions: [String]? = nil) throws -> InstalledPackage {
    let files = try ["map.pmtiles": sample("andorra", "pmtiles"), "places.json": sample("andorra-places", "json")].merging(changes) { $1 }
    let folder = URL.temporaryDirectory.appending(path: "map \(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder.appending(path: "Files"), withIntermediateDirectories: true)
    for (path, data) in files { try data.write(to: folder.appending(path: "Files/" + path)) }
    var fields: [String: any Sendable] = ["license": "ODbL-1.0", "attribution": "© OpenStreetMap contributors"]
    if let regions { fields["regions"] = regions }
    let manifest = try PackageManifest.read(TestPackage(id: id, type: "map", files: files, changes: fields).manifest, app: "9.0.0")
    return InstalledPackage(manifest: manifest, folder: folder)
}

private func index(_ places: String, format: Int = 1, date: String = "2026-12-25") throws -> PlaceIndex {
    try PlaceIndex(Data(#"{"format":\#(format),"date":"\#(date)","places":[\#(places)]}"#.utf8))
}

private let center = CLLocationCoordinate2D(latitude: 42.5, longitude: 1.5)

@Test func placesAreSortedByDistanceAndFoundInEachScript() throws {
    let places = try index(#"""
    {"id":"n1","kind":"pharmacy","lat":42.53,"lon":1.5,"name":"Farmàcia Més","names":{"ru":"Аптека Ёлка"}},
    {"id":"n2","kind":"pharmacy","lat":42.51,"lon":1.5,"address":"Carrer Major 5"},
    {"id":"w3","kind":"hospital","lat":42.6,"lon":1.5,"area":true,"name":"Straßen Klinik"}
    """#)
    #expect(places.date == "2026-12-25")
    #expect(places.find(from: center).map(\.id) == ["n2", "n1", "w3"])
    #expect(places.find(.pharmacy, from: center, limit: 1).map(\.id) == ["n2"])
    #expect(places.find(nil, "farmacia mes", from: center).map(\.id) == ["n1"])
    #expect(places.find(nil, "ЕЛКА", from: center).map(\.id) == ["n1"])
    #expect(places.find(nil, "major 5", from: center).map(\.id) == ["n2"])
    #expect(places.find(nil, "аптеки", titles: [.pharmacy: "Аптеки"], from: center).map(\.id) == ["n2", "n1"])
    #expect(places.find(nil, "nothing", from: center).isEmpty)
    // The keyboard of the iPhone writes a curved apostrophe.
    let other = try index(##"{"id":"a","kind":"clinic","lat":1,"lon":1,"name":"Clinique de l'Étoile","names":{"uk":"Об'єднана лікарня","pl":"Łódź"}}"##)
    for text in ["l’etoile", "l'Étoile", "об’єднана", "обʼєднана", "lodz", "ŁÓDŹ"] { #expect(other.find(nil, text, from: center).count == 1, "\(text)") }
    let nearest = places.nearest(from: center)
    #expect(nearest[.pharmacy]?.id == "n2" && nearest[.hospital]?.id == "w3" && nearest[.water] == nil)
    #expect(abs((nearest[.pharmacy]?.meters ?? 0) - 1111) < 5)
    #expect(places.places[0].name(.russian) == "Аптека Ёлка" && places.places[0].name(.german) == "Farmàcia Més")
}

@Test func placesFileIsUntrusted() throws {
    // A later kind and a wrong position are ignored. The other places stay.
    let places = try index(#"""
    {"id":"a","kind":"volcano","lat":1,"lon":1},{"id":"b","kind":"water","lat":91,"lon":1},{"id":"c","kind":"water","lat":1},
    {"id":"d","kind":"water","lat":1,"lon":1,"water":"well","notForDrinking":true}
    """#)
    #expect(places.places.map(\.id) == ["d"] && places.places[0].notForDrinking == true && places.places[0].water == .well)
    // Water that is not for drinking is never the first result, also if it is nearer.
    let water = try index(#"{"id":"near","kind":"water","lat":1,"lon":1,"notForDrinking":true},{"id":"far","kind":"water","lat":2,"lon":1}"#)
    #expect(water.find(.water, from: .init(latitude: 1, longitude: 1)).map(\.id) == ["far", "near"])
    let place = #"{"id":"a","kind":"water","lat":1,"lon":1}"#
    #expect(throws: (any Error).self) { try index(place + "," + place) }
    #expect(throws: (any Error).self) { try index(place, format: 2) }
    #expect(throws: (any Error).self) { try index(place, date: "yesterday") }
    #expect(throws: (any Error).self) { try PlaceIndex(Data("[]".utf8)) }
    #expect(throws: (any Error).self) { try index(Array(repeating: "{}", count: PlaceIndex.countLimit + 1).joined(separator: ",")) }
    // One character can have many marks.
    #expect(try index(#"{"id":"a","kind":"water","lat":1,"lon":1,"name":"\#("a" + String(repeating: "\u{301}", count: 600))"}"#).places.isEmpty)
    #expect(try index(#"{"id":"a","kind":"water","lat":1,"lon":1,"name":"","names":{"ru":""}}"#).places.first?.name(.russian) == nil)
}

@Test func nearestWaterIsForDrinkingIfPossible() throws {
    let bad = #"{"id":"bad","kind":"water","lat":42.5,"lon":1.5,"notForDrinking":true}"#
    #expect(try index(bad).nearest(from: center)[.water]?.id == "bad")
    #expect(try index(bad + #",{"id":"far","kind":"water","lat":42.6,"lon":1.5}"#).nearest(from: center)[.water]?.id == "far")
}

@Test func aTileOfTheMapHasItsPlaces() throws {
    let places = try index(#"""
    {"id":"shop","kind":"shop","lat":42.5,"lon":1.5},{"id":"hospital","kind":"hospital","lat":42.5001,"lon":1.5001},
    {"id":"far","kind":"water","lat":42.9,"lon":1.9},{"id":"south","kind":"water","lat":-42.5,"lon":1.5},
    {"id":"pole","kind":"water","lat":90,"lon":180}
    """#)
    func ids(_ x: Int, _ y: Int, _ zoom: Int) -> [String] { places.places(tileX: x, y: y, zoom: zoom).map(\.id).sorted() }
    // One tile has the world. The hospital covers the shop and also the water 55 km away.
    #expect(ids(0, 0, 0) == ["hospital", "pole", "south"])
    #expect(ids(1, 0, 1) == ["hospital", "pole"] && ids(1, 1, 1) == ["south"] && ids(0, 0, 1).isEmpty)
    #expect(ids(516, 378, 10) == ["hospital"])
    // Near the ground, the two places have their own icons.
    #expect(ids(8260, 6051, 14) == ["hospital", "shop"] && ids(8261, 6051, 14).isEmpty)
    // Each place is in one tile of each level.
    for zoom in [9, 11, 14] {
        let near = (0 ..< 4 << (zoom - 9)).flatMap { x in (0 ..< 4 << (zoom - 9)).flatMap { ids((257 << (zoom - 9)) + x, (187 << (zoom - 9)) + $0, zoom) } }
        #expect(near.sorted() == (zoom == 14 ? ["far", "hospital", "shop"] : ["far", "hospital"]), "\(zoom)")
    }
}

@Test func directionsHaveEightSectors() {
    let targets = [(1.0, 0.0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    let start = CLLocationCoordinate2D(latitude: 0, longitude: 0)
    #expect(targets.map { start.sector(to: .init(latitude: $0.0, longitude: $0.1)) } == Array(0 ... 7))
}

@Test func tileHeaderIsChecked() throws {
    let data = try sample("andorra", "pmtiles")
    let header = try TileHeader(data, size: data.count)
    #expect(header.zooms == 10 ... 14)
    #expect(abs(header.west - 1.51) < 1e-6 && abs(header.north - 42.515) < 1e-6)
    // The width of 0.03° is 320 points at this level.
    #expect(abs(header.zoomToFit(width: 320, height: 480) - 12.87) < 0.01)
    #expect(header.contains(header.center) && !header.contains(.init(latitude: 41.7, longitude: 44.8)))
    #expect(throws: PackageError.invalid) { try TileHeader(data.prefix(126), size: data.count) }
    #expect(throws: PackageError.invalid, "A part of the file is missing") { try TileHeader(data, size: data.count - 1) }
    // The version, the size of the directory, the compression, the tile type, the zoom levels and the west side.
    for (offset, value) in [(0, 0), (7, 2), (23, 0xFF), (97, 1), (98, 1), (99, 2), (100, 23), (105, 0x7F)] as [(Int, UInt8)] {
        var changed = data.prefix(127)
        changed[offset] = value
        #expect(throws: PackageError.invalid) { try TileHeader(changed, size: data.count) }
    }
}

private func number(_ value: Int) -> Data {
    var (value, result) = (value, Data())
    while value > 127 { result.append(UInt8(value & 127 | 128)); value >>= 7 }
    return result + [UInt8(value)]
}

private func gzip(_ data: Data) -> Data {
    var (stream, data) = (z_stream(), data)
    deflateInit2_(&stream, 1, Z_DEFLATED, 31, 8, Z_DEFAULT_STRATEGY, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
    defer { deflateEnd(&stream) }
    var result = [UInt8](repeating: 0, count: data.count / 100 + 1000)
    let count = data.count
    data.withUnsafeMutableBytes { source in
        result.withUnsafeMutableBufferPointer { target in
            (stream.next_in, stream.avail_in) = (source.bindMemory(to: UInt8.self).baseAddress, UInt32(count))
            (stream.next_out, stream.avail_out) = (target.baseAddress, UInt32(target.count))
            deflate(&stream, Z_FINISH)
        }
    }
    return Data(result.prefix(Int(stream.total_out)))
}

/// One entry of a directory: the tile, the number of tiles (0 for a leaf directory), the length and the start.
private typealias Entry = (tile: Int, run: Int, length: Int, start: Int)

private func directory(_ entries: [Entry]) -> Data {
    let parts = [number(entries.count)] + entries.indices.map { number(entries[$0].tile - ($0 == 0 ? 0 : entries[$0 - 1].tile)) }
        + entries.map { number($0.run) } + entries.map { number($0.length) } + entries.map { number($0.start + 1) }
    return gzip(parts.reduce(Data(), +))
}

/// An archive with a correct header and with other content.
private func archive(_ root: Data = directory([(0, 1, 4, 0)]), metadata: Data = Data("{}".utf8), leaves: Data = Data()) throws -> Data {
    var header = Data(try sample("andorra", "pmtiles").prefix(127))
    var start = 127
    for (index, part) in [root, gzip(metadata), leaves, Data(count: 4)].enumerated() {
        for (field, value) in [start, part.count].enumerated() {
            withUnsafeBytes(of: UInt64(value).littleEndian) { header.replaceSubrange(8 + index * 16 + field * 8 ..< 16 + index * 16 + field * 8, with: $0) }
        }
        start += part.count
    }
    return header + root + gzip(metadata) + leaves + Data(count: 4)
}

/// MapLibre reads these parts without a limit, so the app must refuse the file first.
@Test func archiveIsCheckedBeforeTheLibraryReadsIt() throws {
    func open(_ data: Data) throws { _ = try SavedArea(package(["map.pmtiles": data])) }
    let leaf = directory([(0, 1, 4, 0)])
    try open(archive())
    try open(archive(directory([(0, 0, leaf.count, 0)]), leaves: leaf))
    let wrong: [(String, Data)] = try [
        ("an address of tiles", archive(metadata: Data(#"{"tiles":["https://example.invalid/{z}/{x}/{y}"]}"#.utf8))),
        ("no object", archive(metadata: Data("[]".utf8))),
        ("deep nesting", archive(metadata: Data(repeating: UInt8(ascii: "["), count: 1_000_000))),
        ("metadata that grows", archive(metadata: Data(repeating: 0x20, count: 5 << 20))),
        ("a tile of 4 GB", archive(directory([(0, 1, Int(UInt32.max), 0)]))),
        ("a tile behind the end", archive(directory([(0, 1, 4, 1)]))),
        ("a very large start", archive(directory([(0, 1, 4, Int.max - 1)]))),
        ("an empty tile", archive(directory([(0, 1, 0, 0)]))),
        ("a missing leaf", archive(directory([(0, 0, 4, 0)]))),
        ("a directory that is in the list two times", archive(directory([(0, 0, leaf.count, 0), (1, 0, leaf.count, 0)]), leaves: leaf)),
        ("a directory that contains itself", archive(directory([(0, 0, leaf.count, 0)]), leaves: directory([(0, 0, leaf.count, 0)]))),
        ("a wrong number of entries", archive(gzip(Data([200, 1, 0])))),
        ("a directory that is not compressed", archive(Data(count: 20))),
        ("a directory with more data", archive(gzip(Data([1, 0, 1, 4, 1, 0])))),
    ]
    for (reason, data) in wrong { #expect(throws: (any Error).self, "\(reason)") { try open(data) } }
}

@Test func damagedPlacesDoNotCloseTheMap() throws {
    let whole = try SavedArea(package())
    #expect(!whole.placesFailed && whole.places.places.count == 82 && whole.places.date == "2026-12-25")
    let damaged = try SavedArea(package(["places.json": Data("{".utf8)]))
    #expect(damaged.placesFailed && damaged.places.places.isEmpty)
    #expect(throws: PackageError.invalid) { try SavedArea(package(["map.pmtiles": Data(count: 500)])) }
}

@Test func glyphsCoverTheInterfaceLanguages() throws {
    let folder = URL.temporaryDirectory.appending(path: "glyphs-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let address = try MapGlyphs.prepare(in: folder)
    #expect(address.hasPrefix("file:///") && address.hasSuffix("/{fontstack}/{range}.pbf"))
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.appending(path: MapGlyphs.font).path).count == 256)
    for letter in "AzñßłЖїђγაჰ№ա" {
        let code = Int(try #require(letter.unicodeScalars.first).value)
        // A letter with a drawing has more than its measures.
        #expect(try #require(MapGlyphs.glyph(code), "\(letter)").count > 100, "\(letter)")
    }
    #expect(MapGlyphs.glyph(0x378) == nil, "A code without a letter")
    // iOS can delete a part of the cache.
    try FileManager.default.removeItem(at: folder.appending(path: "\(MapGlyphs.font)/0-255.pbf"))
    _ = try MapGlyphs.prepare(in: folder)
    #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(MapGlyphs.font)/0-255.pbf").path))
}

/// Writes a package with images. The sample is red, and its archive comes from `build-images.py`.
private func images(id: String = "images.andorra", _ data: Data? = nil, date: String = "2026-06-30", regions: [String]? = nil) throws -> InstalledPackage {
    let files = try ["images.pmtiles": data ?? sample("andorra-images", "pmtiles")]
    let folder = URL.temporaryDirectory.appending(path: "images \(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder.appending(path: "Files"), withIntermediateDirectories: true)
    for (path, data) in files { try data.write(to: folder.appending(path: "Files/" + path)) }
    var fields: [String: any Sendable] = ["published": date]
    if let regions { fields["regions"] = regions }
    return InstalledPackage(manifest: try PackageManifest.read(TestPackage(id: id, type: "images", files: files, changes: fields).manifest, app: "9.0.0"), folder: folder)
}

@Test func imagesAreNotAMapAndAMapHasNoImages() throws {
    #expect(try SavedImages(images()).header.zooms == 5 ... 13)
    // Each reader refuses the tiles of the other type.
    #expect(throws: PackageError.invalid) { try SavedImages(images(id: "images.b", sample("andorra", "pmtiles"))) }
    #expect(throws: PackageError.invalid) { try SavedImages(package()) }
    #expect(throws: PackageError.invalid) { try SavedArea(package(["map.pmtiles": sample("andorra-images", "pmtiles")])) }
    #expect(throws: PackageError.invalid) { try SavedArea(images()) }
    var packed = try sample("andorra-images", "pmtiles")
    packed[98] = 2
    #expect(throws: PackageError.invalid) { try TileHeader(packed, size: packed.count, tiles: .webP) }
}

@Test func imagesAreBelowTheStreets() throws {
    for glyphs in ["file:///g/{fontstack}/{range}.pbf", nil] {
        let text = try MapStyle.json(tiles: URL(filePath: "/map.pmtiles"), glyphs: glyphs, images: URL(filePath: "/a b/images.pmtiles"), language: .english, isDark: false)
        let style = try #require(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        let layers = try #require(style["layers"] as? [[String: Any]]).compactMap { $0["id"] as? String }
        let place = try #require(layers.firstIndex(of: "images"))
        #expect(layers.prefix(place).contains("water") && layers.prefix(place).contains("green"))
        #expect(layers.suffix(from: place).contains("minor") && layers.suffix(from: place).contains("route") && layers.suffix(from: place).contains("places"))
        #expect(!text.contains("http"))
        // The paths have a light edge, and the ground of an airport does not cover its image.
        #expect(layers.firstIndex(of: "paths-casing").map { $0 + 1 } == layers.firstIndex(of: "paths"))
        #expect(!text.contains("aerodrome"))
        // The dark streets have too little contrast on the images.
        let dark = try MapStyle.json(tiles: URL(filePath: "/map.pmtiles"), glyphs: glyphs, images: URL(filePath: "/images.pmtiles"), language: .english, isDark: true)
        #expect(!dark.contains("#4b5057"))
    }
}

@Test(arguments: [true, false]) func styleHasOnlyLocalAddresses(isDark: Bool) throws {
    for language in AppLanguage.allCases {
        let text = try MapStyle.json(tiles: URL(filePath: "/a b/map.pmtiles"), glyphs: "file:///g/{fontstack}/{range}.pbf", language: language, isDark: isDark)
        _ = try JSONSerialization.jsonObject(with: Data(text.utf8))
        #expect(!text.contains("http") && !text.contains("\"@"))
        #expect(text.contains("name:\(language.rawValue)"))
        let plain = try MapStyle.json(tiles: URL(filePath: "/map.pmtiles"), glyphs: nil, language: language, isDark: isDark)
        #expect(!plain.contains("text-") && !plain.contains("glyphs") && plain.contains("icon-image"))
    }
}

@Test func lettersAreDrawnOnceForTwoMaps() async throws {
    let folder = URL.temporaryDirectory.appending(path: "glyphs-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    try await withThrowingTaskGroup(of: String.self) { group in
        for _ in 0 ..< 3 { group.addTask { try MapGlyphs.prepare(in: folder) } }
        for try await address in group { #expect(address.hasSuffix("/{fontstack}/{range}.pbf")) }
    }
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [MapGlyphs.font])
}

@Test @MainActor func symbolsExist() {
    let turns = Route.Turn.all.flatMap { [$0.symbol(.left), $0.symbol(.right)] }
    let new = ["road.lanes", "externaldrive.badge.exclamationmark", "stop.fill", "eye.slash", "speaker.slash.fill", "house.fill", "point.bottomleft.forward.to.point.topright.scurvepath", "location.north.fill", "location.magnifyingglass", "arrow.trianglehead.2.clockwise", "record.circle", "location.north.line.fill"]
    for name in PlaceKind.allCases.map(\.symbol) + ["drop.triangle.fill", "square.3.layers.3d", "scope", "ruler", "flag.fill"] + new + turns {
        #expect(UIImage(systemName: name) != nil, "\(name)")
    }
}

@MainActor private final class Watcher: NSObject, @MainActor MLNMapViewDelegate {
    var isDrawn = false
    var failure: (any Error)?
    func mapViewDidFinishRenderingMap(_ map: MLNMapView, fullyRendered: Bool) { isDrawn = isDrawn || fullyRendered }
    func mapViewDidFailLoadingMap(_ map: MLNMapView, withError error: any Error) { failure = error }
}

@MainActor @Suite(.serialized) struct MapNetworkTests {
    private func show(_ style: String, _ watcher: Watcher, until condition: (MLNMapView) -> Bool) async throws -> MLNMapView {
        ClosedMapNetwork.install()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let map = MLNMapView(frame: CGRect(x: 0, y: 0, width: 390, height: 600), styleJSON: style)
        map.delegate = watcher
        map.setCenter(.init(latitude: 42.5075, longitude: 1.525), zoomLevel: 14, animated: false)
        let controller = UIViewController()
        controller.view.addSubview(map)
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        let end = ContinuousClock.now + .seconds(20)
        while !condition(map), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        return map
    }

    /// The map draws streets and names from files, and the library starts no request.
    @Test func mapStartsNoRequest() async throws {
        let area = try SavedArea(package())
        let style = try MapStyle.json(tiles: area.tiles, glyphs: MapGlyphs.prepare(), language: .russian, isDark: false)
        let before = ClosedMapNetwork.refused.withLock { $0 }
        let watcher = Watcher()
        func count(_ layer: String, in map: MLNMapView) -> Int { map.visibleFeatures(in: map.bounds, styleLayerIdentifiers: [layer]).count }
        // The library can place the names after the first complete drawing.
        let map = try await show(style, watcher) { map in
            watcher.isDrawn && count("minor", in: map) > 0 && count("buildings", in: map) > 0 && count("street-names", in: map) > 0
        }
        #expect(watcher.isDrawn && watcher.failure == nil)
        func count(_ layer: String) -> Int { count(layer, in: map) }
        #expect(count("minor") > 0 && count("buildings") > 0)
        // A name is visible only if the letters are correct.
        #expect(count("street-names") > 0)
        #expect(ClosedMapNetwork.refused.withLock { $0 } == before)
    }

    /// The library reads the images from the file. The sample is red.
    @Test func mapDrawsTheImagesWithoutARequest() async throws {
        let area = try SavedArea(package())
        let style = try MapStyle.json(tiles: area.tiles, glyphs: MapGlyphs.prepare(), images: SavedImages(images()).tiles, language: .english, isDark: false)
        let before = ClosedMapNetwork.refused.withLock { $0 }
        let watcher = Watcher()
        func redPart(_ map: MLNMapView) -> Double {
            let size = CGSize(width: 39, height: 60)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            // The loop reads one byte for each color.
            format.preferredRange = .standard
            let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in map.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true) }
            guard let data = image.cgImage?.dataProvider?.data as Data?, let row = image.cgImage?.bytesPerRow else { return 0 }
            let red = (0 ..< 60).reduce(0) { count, y in
                count + (0 ..< 39).count { x in
                    let pixel = data[(y * row + x * 4) ..< (y * row + x * 4 + 3)].sorted()
                    return pixel[2] > 200 && pixel[1] < 90
                }
            }
            return Double(red) / (39 * 60)
        }
        var red = 0.0
        let map = try await show(style, watcher) { map in
            red = redPart(map)
            return watcher.isDrawn && red > 0.2
        }
        #expect(red > 0.2)
        #expect(watcher.failure == nil && map.style?.layer(withIdentifier: "images") != nil)
        #expect(watcher.isDrawn)
        #expect(ClosedMapNetwork.refused.withLock { $0 } == before)
    }

    private struct Host: View {
        @Environment(Session.self) private var session
        let model: MapModel
        var body: some View {
            if case let .ready(area, glyphs) = model.state {
                MapCanvas(area: area, glyphs: glyphs, model: model, pins: MapPin.visible(in: session), destination: nil, line: []) { _ in }
            }
        }
    }

    /// The screen of the app shows the places, and the meeting points only while the plan is unlocked.
    @Test func canvasForgetsTheMeetingPointsAfterALock() async throws {
        let session = Session()
        let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
        await session.unlock(.suggested) { _ in vault }
        #expect(session.update { $0.points = [MeetingPoint(name: "Test", latitude: 42.5075, longitude: 1.525)] })
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        await model.open([try package()])
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Host(model: model).environment(session))
        window.isHidden = false
        defer { window.isHidden = true }
        func find(_ view: UIView) -> MLNMapView? { view as? MLNMapView ?? view.subviews.lazy.compactMap(find).first }
        func count(_ layer: String) -> Int {
            window.rootViewController.flatMap { find($0.view) }.map { $0.visibleFeatures(in: $0.bounds, styleLayerIdentifiers: [layer]).count } ?? 0
        }
        func wait(_ condition: () -> Bool) async throws {
            let end = ContinuousClock.now + .seconds(20)
            while !condition(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        }
        try await wait { model.isDrawn && count("points") > 0 && count("places") > 0 }
        #expect(model.isDrawn && !model.drawingFailed)
        #expect(count("points") > 0 && count("places") > 0)
        #expect(try #require(model.center).meters(to: #require(model.area).header.center) < 50, "The map opens at the saved area")
        session.lock()
        try await wait { count("points") == 0 }
        #expect(count("points") == 0 && count("places") > 0)
    }

    /// The canvas, and not only the style, uses the choice of the user.
    @Test func canvasShowsAndHidesTheImages() async throws {
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        model.showsImages = true
        await model.open([try package()])
        await model.openImages([try images()])
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Host(model: model).environment(Session()))
        window.isHidden = false
        defer { window.isHidden = true }
        func find(_ view: UIView) -> MLNMapView? { view as? MLNMapView ?? view.subviews.lazy.compactMap(find).first }
        /// `nil` until the style is complete.
        func hasImages() -> Bool? {
            guard let style = window.rootViewController.flatMap({ find($0.view) })?.style, style.layer(withIdentifier: "water") != nil else { return nil }
            return style.layer(withIdentifier: "images") != nil
        }
        for shows in [true, false, true] {
            model.showsImages = shows
            let end = ContinuousClock.now + .seconds(20)
            while hasImages() != shows, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
            #expect(hasImages() == shows)
        }
        #expect(!model.drawingFailed)
    }

    /// Proves that the check above sees a request, and that the request does not reach a server.
    @Test func requestIsRefusedAndCounted() async throws {
        let server = try PackageServer()
        defer { server.stop() }
        let style = #"""
        {"version":8,"sources":{"far":{"type":"vector","tiles":["\#(server.address)/{z}/{x}/{y}.mvt"]}},
         "layers":[{"id":"far","type":"line","source":"far","source-layer":"roads"}]}
        """#
        let before = ClosedMapNetwork.refused.withLock { $0 }
        let watcher = Watcher()
        defer { withExtendedLifetime(watcher) {} }
        _ = try await show(style, watcher) { _ in ClosedMapNetwork.refused.withLock { $0 } > before }
        #expect(ClosedMapNetwork.refused.withLock { $0 } > before)
        #expect(server.requests.isEmpty)
        // Without the lock of the library, the same address answers.
        _ = try await URLSession.shared.data(from: #require(URL(string: server.address + "/0/0/0.mvt")))
        #expect(!server.requests.isEmpty)
    }

    /// iOS or the package manager can remove the file while the map is open.
    @Test func mapStaysOpenWithoutItsFile() async throws {
        let installed = try package()
        let area = try SavedArea(installed)
        let watcher = Watcher()
        let style = try MapStyle.json(tiles: area.tiles, glyphs: nil, language: .english, isDark: false)
        let map = try await show(style, watcher) { _ in watcher.isDrawn }
        #expect(watcher.isDrawn)
        try FileManager.default.removeItem(at: installed.folder)
        map.setCenter(.init(latitude: 42.495, longitude: 1.512), zoomLevel: 13, animated: false)
        try await Task.sleep(for: .seconds(1))
        #expect(throws: (any Error).self) { try SavedArea(installed) }
    }

    private struct Tabs: View {
        @Environment(Session.self) private var session
        let model: MapModel
        let selection: Selection
        var body: some View {
            @Bindable var selection = selection
            TabView(selection: $selection.tab) {
                Tab("Map", systemImage: "map", value: 0) { Host(model: model) }
                Tab("Other", systemImage: "book", value: 1) { Text(verbatim: "Other") }
            }
        }
    }

    @Observable @MainActor fileprivate final class Selection { var tab = 0 }

    /// A tool in another tab can lock the plan while the map is not visible.
    @Test func hiddenMapForgetsTheMeetingPoints() async throws {
        let session = Session()
        let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
        await session.unlock(.suggested) { _ in vault }
        #expect(session.update { $0.points = [MeetingPoint(name: "Test", latitude: 42.5075, longitude: 1.525)] })
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        await model.open([try package()])
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let selection = Selection()
        window.rootViewController = UIHostingController(rootView: Tabs(model: model, selection: selection).environment(session))
        window.isHidden = false
        defer { window.isHidden = true }
        func find(_ view: UIView) -> MLNMapView? { view as? MLNMapView ?? view.subviews.lazy.compactMap(find).first }
        func wait(_ condition: () -> Bool) async throws {
            let end = ContinuousClock.now + .seconds(20)
            while !condition(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        }
        let root = try #require(window.rootViewController)
        try await wait { find(root.view) != nil && model.isDrawn }
        let map = try #require(find(root.view))
        // The library keeps the shapes of a source only while an object holds the source.
        let source = try #require(map.style?.source(withIdentifier: "points") as? MLNShapeSource)
        func points() -> Int? { (source.shape as? MLNShapeCollection)?.shapes.count }
        #expect(session.update { $0.points.append(MeetingPoint(name: "Second", latitude: 42.508, longitude: 1.526)) })
        try await wait { points() == 2 }
        #expect(points() == 2)
        selection.tab = 1
        try await wait { map.window == nil }
        session.lock()
        try await wait { points() == 0 }
        #expect(points() == 0)
    }
}

@MainActor @Test func modelShowsImagesOnlyForTheirAreaAndOnRequest() async throws {
    let name = "map-\(UUID().uuidString)"
    let settings = try #require(UserDefaults(suiteName: name))
    defer { settings.removePersistentDomain(forName: name) }
    let model = MapModel(settings: settings)
    // A damaged package does not hide the correct one.
    await model.openImages([try images(id: "images.a", Data(count: 200)), try images()])
    #expect(model.areaImages == nil)
    await model.open([try package()])
    #expect(model.areaImages?.manifest.id == "images.andorra" && model.images == nil)
    model.showsImages = true
    #expect(model.images != nil && MapModel(settings: settings).showsImages)
    func box(_ id: String, _ values: [Double], date: String = "2026-03-31", regions: [String]? = nil) throws -> InstalledPackage {
        var data = try sample("andorra-images", "pmtiles")
        for (index, degrees) in values.enumerated() {
            withUnsafeBytes(of: Int32(degrees * 1e7).littleEndian) { data.replaceSubrange(102 + 4 * index ..< 106 + 4 * index, with: $0) }
        }
        return try images(id: id, data, date: date, regions: regions)
    }
    let far = try box("images.far", [44, 41, 45, 42])
    model.drawingFailed = true
    await model.openImages([far])
    #expect(model.areaImages == nil && model.images == nil)
    #expect(!model.drawingFailed, "The message belongs to the images that are gone")
    // The map is between 1.51 and 1.54 east. A box beside its middle is better than no images.
    let edge = try box("images.edge", [1.4, 42.4, 1.515, 42.6])
    await model.openImages([far, edge])
    #expect(model.images?.manifest.id == "images.edge")
    // The box that covers most of the map wins against a small one at its middle.
    let middle = try box("images.middle", [1.52, 42.505, 1.53, 42.51], date: "2026-09-30")
    let country = try box("images.country", [1, 42, 2, 43])
    await model.openImages([middle, country, edge])
    #expect(model.images?.manifest.id == "images.country")
    // Two boxes cover the complete map, so the size of the rest has no effect and the later date wins.
    await model.openImages([try box("images.new", [0.9, 42, 2.1, 43], date: "2026-06-30"), country])
    #expect(model.images?.manifest.id == "images.new")
    // A large neighbor covers the map with its box, but only the package of the same country has the images there.
    await model.open([try package(regions: ["AD"])])
    let own = try box("images.own", [1.4, 42.4, 1.53, 42.6], regions: ["AD"])
    await model.openImages([own, try box("images.neighbor", [-7, 41, 10, 52], date: "2026-09-30", regions: ["FR"])])
    #expect(model.images?.manifest.id == "images.own")
    model.drawingFailed = true
    model.showsImages = false
    #expect(!model.drawingFailed && model.images == nil)
    model.showsImages = true
    await model.openImages([])
    #expect(model.images == nil)
}

@MainActor @Test func modelKeepsTheSelectedAreaAndReportsAFailure() async throws {
    let name = "map-\(UUID().uuidString)"
    let settings = try #require(UserDefaults(suiteName: name))
    defer { settings.removePersistentDomain(forName: name) }
    let packages = try [package(id: "map.a"), package(id: "map.b"), package(id: "map.c", ["map.pmtiles": Data(count: 200)])]
    let model = MapModel(settings: settings)
    await model.open(packages)
    #expect(model.area?.manifest.id == "map.a")
    model.origin = .point(center)
    await model.open(packages, select: "map.b")
    #expect(model.area?.manifest.id == "map.b" && model.origin == .center)
    let next = MapModel(settings: settings)
    await next.open(packages)
    #expect(next.area?.manifest.id == "map.b")
    next.origin = .device(GeoPoint(latitude: 41.7, longitude: 44.8, accuracy: 10, date: .now))
    #expect(next.isOutside)
    next.origin = .device(GeoPoint(latitude: 42.507, longitude: 1.52, accuracy: 10, date: .now))
    #expect(!next.isOutside)
    await next.open(packages, select: "map.c")
    #expect(next.area == nil)
    if case .failed = next.state {} else { Issue.record("The damaged map has no error") }
    // The last selection wins, also when an earlier one needs more time.
    // An immediate task runs up to its first suspension, so the first request always starts before the second one.
    let first = Task.immediate { await next.open(packages, select: "map.a") }
    #expect(settings.string(forKey: "mapArea") == "map.a" && next.area == nil)
    await next.open(packages, select: "map.b")
    await first.value
    #expect(next.area?.manifest.id == "map.b" && settings.string(forKey: "mapArea") == "map.b")
    // Another map opens after the failure, and a removal closes the map.
    await next.open(packages, select: "map.a")
    #expect(next.area?.manifest.id == "map.a")
    await next.open([])
    #expect(next.area == nil)
}
