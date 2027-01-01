import CoreLocation
import Foundation
import SQLite3
import Synchronization

// `docs/MAPS.md` describes `addresses.sqlite`. `scripts/build-addresses.py` makes it.

/// A street or a settlement from OpenStreetMap with the house numbers in it.
struct Street: Identifiable, Equatable, Sendable {
    let id: Int
    /// A settlement and not a street. Its houses can have numbers without a street.
    let isPlace: Bool
    let name: String
    let names: [String: String]
    let town: String?
    let townNames: [String: String]
    let code: String?
    let houseCount: Int
    let coordinate: CLLocationCoordinate2D

    static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.name == b.name }

    func name(_ language: AppLanguage) -> String { names[language.rawValue] ?? name }
    func town(_ language: AppLanguage) -> String? { townNames[language.rawValue] ?? town }
}

struct House: Identifiable, Equatable, Sendable {
    let number: String
    let coordinate: CLLocationCoordinate2D
    var id: String { number }

    static func == (a: Self, b: Self) -> Bool {
        a.number == b.number && a.coordinate.latitude == b.coordinate.latitude && a.coordinate.longitude == b.coordinate.longitude
    }
}

extension String {
    /// The words without case and accents. `fold` in `scripts/build-addresses.py` must give the same words.
    var addressWords: [String] {
        var text = String.UnicodeScalarView()
        for letter in decomposedStringWithCompatibilityMapping.lowercased().decomposedStringWithCompatibilityMapping.unicodeScalars {
            if let same = Self.sameLetters[letter] {
                text.append(contentsOf: same.unicodeScalars)
                continue
            }
            switch letter.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber, .letterNumber, .otherNumber: text.append(letter)
            case .nonspacingMark, .spacingMark, .enclosingMark: continue
            default: text.append(" ")
            }
        }
        return String(text).split(separator: " ").map(String.init)
    }

    private static let sameLetters: [Unicode.Scalar: String] = [
        "ß": "ss", "ł": "l", "đ": "d", "ø": "o", "æ": "ae", "œ": "oe", "ı": "i", "ς": "σ", "\u{2BC}": " ", "\u{2BB}": " ", "\u{2B9}": " ",
    ]
}

/// The streets of one area. The file stays on the disk, because a large country has more than one million streets.
final class AddressIndex: Sendable {
    struct Hit: Identifiable, Equatable, Sendable {
        let street: Street
        /// The house that the user looks for.
        let house: House?
        /// The number that the user looks for, if the street has no such house in the data.
        let missing: String?
        let meters: Double
        var id: Int { street.id }
        var coordinate: CLLocationCoordinate2D { house?.coordinate ?? street.coordinate }
    }

    private static let application: Int32 = 0x4C55_4348
    private static let format: Int32 = 1
    static let hitLimit = 50
    private static let wordLimit = 8
    /// Only the nearest streets are read from the file.
    private static let readLimit = 300

    /// The date of the OpenStreetMap data.
    let date: String
    let streetCount: Int
    let houseCount: Int
    /// Latitude and longitude of each street in units of 0.00001 degrees.
    private let positions: [Int32]
    private let base: Mutex<Base>

    /// The library must not change the file or run a function from it.
    private final class Base {
        let handle: OpaquePointer

        init(_ url: URL) throws {
            var handle: OpaquePointer?
            let address = url.absoluteString + "?immutable=1"
            let result = sqlite3_open_v2(address, &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_NOMUTEX, nil)
            guard result == SQLITE_OK, let handle else {
                sqlite3_close_v2(handle)
                throw PackageError.invalid
            }
            self.handle = handle
            sqlite3_exec(handle, "PRAGMA trusted_schema = OFF; PRAGMA cell_size_check = ON; PRAGMA query_only = ON; PRAGMA cache_size = -4000", nil, nil, nil)
            sqlite3_limit(handle, SQLITE_LIMIT_LENGTH, 64 << 20)
        }

        deinit { sqlite3_close_v2(handle) }

        /// Reads rows until `read` returns false. A damaged file throws.
        func rows(_ query: String, _ values: [any Sendable] = [], _ read: (OpaquePointer) throws -> Bool) throws {
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(handle, query, -1, &statement, nil) == SQLITE_OK, let statement else { throw PackageError.invalid }
            defer { sqlite3_finalize(statement) }
            for (index, value) in values.enumerated() {
                let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
                switch value {
                case let text as String: sqlite3_bind_text(statement, Int32(index + 1), text, -1, transient)
                case let number as Int: sqlite3_bind_int64(statement, Int32(index + 1), Int64(number))
                default: throw PackageError.invalid
                }
            }
            while true {
                switch sqlite3_step(statement) {
                case SQLITE_ROW: if try !read(statement) { return }
                case SQLITE_DONE: return
                default: throw PackageError.invalid
                }
            }
        }

        func number(_ query: String) throws -> Int32 {
            var result: Int32 = 0
            try rows(query) { result = sqlite3_column_int($0, 0); return false }
            return result
        }
    }

    init(_ url: URL) throws {
        let base = try Base(url)
        guard try base.number("PRAGMA application_id") == Self.application, try base.number("PRAGMA user_version") == Self.format else { throw PackageError.invalid }
        var facts: (date: String, streets: Int, houses: Int, positions: [Int32])?
        try base.rows("SELECT date, streets, houses, positions FROM facts") { row in
            guard let date = Self.text(row, 0), PackageManifest.isDate(date) else { throw PackageError.invalid }
            let data = Self.data(row, 3)
            let positions = data.withUnsafeBytes { bytes in (0 ..< bytes.count / 4).map { Int32(littleEndian: bytes.loadUnaligned(fromByteOffset: $0 * 4, as: Int32.self)) } }
            facts = (date, Int(sqlite3_column_int64(row, 1)), Int(sqlite3_column_int64(row, 2)), positions)
            return false
        }
        guard let facts, facts.streets > 0, facts.positions.count == facts.streets * 2 else { throw PackageError.invalid }
        (date, streetCount, houseCount, positions) = (facts.date, facts.streets, facts.houses, facts.positions)
        // A missing table is an error now and not in the first search.
        try base.rows("SELECT s.place, s.names, s.code, s.count, s.houses, t.name, t.names FROM streets s LEFT JOIN towns t ON t.id = s.town LIMIT 1") { _ in false }
        // The index keeps no text, so it answers only a search.
        try base.rows("SELECT rowid FROM words WHERE words MATCH 'a' LIMIT 1") { _ in false }
        self.base = Mutex(base)
    }

    // MARK: Search

    /// The nearest streets first. Each word of the search must start a word of the street, its town or its postal code. One word can be a house number.
    func find(_ search: String, from origin: CLLocationCoordinate2D, limit: Int = hitLimit) throws -> [Hit] {
        let parts = search.prefix(200).split { $0.isWhitespace || $0 == "," || $0 == ";" }.map(String.init)
        var hits: [Hit] = []
        for (number, words) in Self.readings(parts) where !words.isEmpty {
            for hit in try find(words, number, from: origin, limit: limit) {
                // A street with the number comes before the same street without it.
                if let index = hits.firstIndex(where: { $0.id == hit.id }) {
                    if hits[index].house == nil, hit.house != nil || hits[index].missing == nil && hit.missing != nil { hits[index] = hit }
                } else { hits.append(hit) }
            }
        }
        let name = Dictionary(hits.map { ($0.id, Self.isName(of: $0.street, in: parts)) }) { a, _ in a }
        func order(_ hit: Hit) -> (Int, Int, Double) { (hit.house == nil ? 1 : 0, name[hit.id] == true ? 0 : 1, hit.meters) }
        return Array(hits.sorted { order($0) < order($1) }.prefix(limit))
    }

    /// `Main 12 a` can be the house 12a. `17. Juni` and a postal code are words, so the search also reads each text without a house number.
    static func readings(_ parts: [String]) -> [(number: String?, words: [String])] {
        var result: [(String?, [String])] = []
        for (index, part) in parts.enumerated() where part.contains(where: \.isNumber) {
            var rest = parts
            rest.remove(at: index)
            if index < rest.count, rest[index].count == 1, rest[index].first?.isLetter == true, part.allSatisfy(\.isNumber) {
                var shorter = rest
                result.append((part + shorter.remove(at: index), shorter.flatMap(\.addressWords)))
            }
            result.append((part, rest.flatMap(\.addressWords)))
        }
        // The last number is the house in most countries, and the first one is the house in the others.
        return result + [(nil, parts.flatMap(\.addressWords))]
    }

    private static func isName(of street: Street, in parts: [String]) -> Bool {
        let words = Set(parts.flatMap(\.addressWords))
        return ([street.name] + street.names.values).contains { words.isSuperset(of: $0.addressWords) }
    }

    private func find(_ words: [String], _ number: String?, from origin: CLLocationCoordinate2D, limit: Int) throws -> [Hit] {
        // The words have only letters and digits, so they cannot change the query.
        let query = Set(words.prefix(Self.wordLimit)).sorted().map { "\"\($0)\"*" }.joined(separator: " AND ")
        let width = cos(origin.latitude * .pi / 180)
        return try base.withLock { base in
            var near: [(id: Int, order: Double)] = []
            try base.rows("SELECT rowid FROM words WHERE words MATCH ?", [query]) { row in
                let id = Int(sqlite3_column_int64(row, 0))
                guard let place = coordinate(id) else { throw PackageError.invalid }
                let (north, east) = (place.latitude - origin.latitude, abs(place.longitude - origin.longitude))
                let step = min(east, 360 - east) * width
                near.append((id, north * north + step * step))
                return true
            }
            near.sort { $0.order < $1.order }
            var hits: [Hit] = []
            for (id, _) in near.prefix(Self.readLimit) {
                guard let street = try Self.street(id, base, coordinate(id)) else { throw PackageError.invalid }
                var house: House?
                if let number { house = Self.house(number, in: try Self.houses(street, base)) }
                let meters = origin.meters(to: house?.coordinate ?? street.coordinate)
                hits.append(Hit(street: street, house: house, missing: house == nil ? number : nil, meters: meters))
            }
            return hits
        }
    }

    func houses(of street: Street) throws -> [House] { try base.withLock { try Self.houses(street, $0) } }

    private static func house(_ number: String, in houses: [House]) -> House? {
        func key(_ text: String) -> String { text.addressWords.joined(separator: " ").replacing(/([0-9]) ([^0-9])/) { "\($0.1)\($0.2)" } }
        let wanted = key(number)
        if let house = houses.first(where: { key($0.number) == wanted }) { return house }
        // One building can have the numbers 12-14.
        guard let value = Int(number) else { return nil }
        return houses.first { house in
            let ends = house.number.split(separator: "-").map { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard ends.count == 2, let low = ends[0], let high = ends[1], low < high, high - low <= 40 else { return false }
            return (low ... high).contains(value) && (value - low).isMultiple(of: (high - low).isMultiple(of: 2) ? 2 : 1)
        }
    }

    // MARK: Rows

    private func coordinate(_ id: Int) -> CLLocationCoordinate2D? {
        guard (1 ... streetCount).contains(id) else { return nil }
        let place = CLLocationCoordinate2D(latitude: Double(positions[id * 2 - 2]) / 1e5, longitude: Double(positions[id * 2 - 1]) / 1e5)
        return CLLocationCoordinate2DIsValid(place) ? place : nil
    }

    private static func street(_ id: Int, _ base: Base, _ coordinate: CLLocationCoordinate2D?) throws -> Street? {
        guard let coordinate else { return nil }
        var street: Street?
        try base.rows("SELECT s.place, s.name, s.names, t.name, t.names, s.code, s.count FROM streets s LEFT JOIN towns t ON t.id = s.town WHERE s.id = ?", [id]) { row in
            guard let name = text(row, 1), !name.isEmpty else { throw PackageError.invalid }
            street = Street(id: id, isPlace: sqlite3_column_int(row, 0) == 1, name: name, names: names(row, 2), town: text(row, 3), townNames: names(row, 4),
                            code: text(row, 5), houseCount: Int(sqlite3_column_int(row, 6)), coordinate: coordinate)
            return false
        }
        return street
    }

    private static func houses(_ street: Street, _ base: Base) throws -> [House] {
        var houses: [House] = []
        try base.rows("SELECT houses FROM streets WHERE id = ?", [street.id]) { row in
            houses = try Self.houses(data(row, 0), from: street.coordinate)
            return false
        }
        return houses
    }

    /// Each house has the length of its number, the number and the step from the house before it.
    static func houses(_ data: Data, from start: CLLocationCoordinate2D) throws -> [House] {
        var bytes = ArraySlice(data)
        func number() throws -> Int {
            var (result, shift) = (0, 0)
            while let byte = bytes.popFirst() {
                guard shift < 35 else { break }
                result |= Int(byte & 127) << shift
                if byte < 128 { return result }
                shift += 7
            }
            throw PackageError.invalid
        }
        var (latitude, longitude) = (Int((start.latitude * 1e5).rounded()), Int((start.longitude * 1e5).rounded()))
        var houses: [House] = []
        while !bytes.isEmpty {
            let count = try number()
            guard (1 ... 24).contains(count), bytes.count >= count, let text = String(bytes: bytes.prefix(count), encoding: .utf8) else { throw PackageError.invalid }
            bytes = bytes.dropFirst(count)
            let (north, east) = (try number(), try number())
            latitude += north >> 1 ^ -(north & 1)
            longitude += east >> 1 ^ -(east & 1)
            let place = CLLocationCoordinate2D(latitude: Double(latitude) / 1e5, longitude: Double(longitude) / 1e5)
            guard CLLocationCoordinate2DIsValid(place) else { throw PackageError.invalid }
            houses.append(House(number: text, coordinate: place))
        }
        return houses
    }

    private static func text(_ row: OpaquePointer, _ column: Int32) -> String? { sqlite3_column_text(row, column).map { String(cString: $0) } }

    private static func data(_ row: OpaquePointer, _ column: Int32) -> Data {
        guard let start = sqlite3_column_blob(row, column) else { return Data() }
        return Data(bytes: start, count: Int(sqlite3_column_bytes(row, column)))
    }

    private static func names(_ row: OpaquePointer, _ column: Int32) -> [String: String] {
        text(row, column).flatMap { try? JSONDecoder().decode([String: String].self, from: Data($0.utf8)) }?.filter { !$0.value.isEmpty } ?? [:]
    }
}
