import CryptoKit
import Foundation
import ImageIO
import UIKit

struct BelongingPhoto: SealedRecord, Identifiable, Codable, Equatable {
    enum Role: String, Codable, CaseIterable { case before, after, receipt }

    enum Problem: Error { case unreadable, tooMany, noSpace }

    static let maxPixels = LabelRecognition.maxPixels
    static let sizeLimit = 500 * 1024
    static let countLimit = 500
    static let totalLimit = 150 * 1024 * 1024
    static let groupLimit = 12

    let id: UUID
    let role: Role
    let size: Int
    let taken: Date?
    let added: Date
    let key: Data

    init(_ photo: PreparedPhoto, role: Role, at date: Date = .now) {
        id = UUID()
        self.role = role
        size = photo.jpeg.count
        taken = photo.taken.flatMap { $0 <= date.addingTimeInterval(86400) ? $0 : nil }
        added = date
        key = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
    }

    var valid: Bool { (1 ... Self.sizeLimit).contains(size) && key.count == 32 }
}

struct PreparedPhoto: Equatable {
    let jpeg: Data
    let taken: Date?

    @concurrent static func make(_ data: Data, taken: Date? = nil) async throws -> PreparedPhoto {
        guard data.count <= 64 * 1024 * 1024, let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw BelongingPhoto.Problem.unreadable }
        for pixels in [BelongingPhoto.maxPixels, 1200, 800] {
            if let jpeg = try LabelRecognition.jpeg(source, pixels: pixels, limit: BelongingPhoto.sizeLimit, qualities: [0.7, 0.5, 0.35]) {
                return PreparedPhoto(jpeg: jpeg, taken: taken ?? date(in: source))
            }
        }
        throw BelongingPhoto.Problem.unreadable
    }

    private static func date(in source: CGImageSource) -> Date? {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        guard let exif = properties?[kCGImagePropertyExifDictionary] as? [CFString: Any],
              let text = exif[kCGImagePropertyExifDateTimeOriginal] as? String else { return nil }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        if let offset = exif[kCGImagePropertyExifOffsetTimeOriginal] as? String {
            format.dateFormat = "yyyy:MM:dd HH:mm:ssxxx"
            if let date = format.date(from: text + offset) { return date }
        }
        format.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return format.date(from: text)
    }

    @concurrent static func thumbnail(_ jpeg: Data, pixels: Int) async -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { UIImage(cgImage: $0) }
    }
}

struct RecordedRoom: Identifiable, Codable, Equatable {
    private(set) var id = UUID()
    var name = ""
    var photos: [BelongingPhoto] = []
    var plan: UUID?

    var valid: Bool { !name.trimmed.isEmpty && name.count <= Belonging.nameLimit && photos.allSatisfy { $0.role != .receipt } }
}

struct Belonging: Identifiable, Codable, Equatable {
    enum Condition: String, Codable, CaseIterable { case unknown, undamaged, damaged, lost }

    struct Price: Codable, Equatable {
        let amount: Decimal
        let currency: String

        var valid: Bool { amount >= 0 && amount <= 1_000_000_000_000 && currency.wholeMatch(of: /[A-Z]{3}/) != nil }
    }

    static let nameLimit = 200
    static let noteLimit = 2000

    private(set) var id = UUID()
    var name = ""
    var room: UUID?
    var serial = ""
    var purchased: ExpirationDay?
    var price: Price?
    var note = ""
    var photos: [BelongingPhoto] = []
    var condition = Condition.unknown
    var damage = ""

    var valid: Bool {
        !name.trimmed.isEmpty && name.count <= Self.nameLimit && serial.count <= Self.nameLimit &&
            note.count <= Self.noteLimit && damage.count <= Self.noteLimit && price?.valid != false
    }
}

struct RecordedEvent: Codable, Equatable {
    var name = ""
    var day: ExpirationDay

    var valid: Bool { name.count <= Belonging.nameLimit }
}

struct BelongingsRecord: Codable, Equatable {
    static let roomLimit = 100
    static let thingLimit = 1000

    var rooms: [RecordedRoom] = []
    var things: [Belonging] = []
    var event: RecordedEvent?
    var copyAdviceSeen = false

    var photos: [BelongingPhoto] { rooms.flatMap(\.photos) + things.flatMap(\.photos) }
    var isEmpty: Bool { rooms.isEmpty && things.isEmpty }

    var valid: Bool {
        let photos = photos
        let known = Set(rooms.map(\.id))
        return rooms.count <= Self.roomLimit && things.count <= Self.thingLimit && rooms.allSatisfy(\.valid) && things.allSatisfy(\.valid) &&
            known.count == rooms.count && Set(things.map(\.id)).count == things.count &&
            things.allSatisfy { $0.room.map(known.contains) ?? true } && event?.valid != false &&
            photos.allSatisfy(\.valid) && Set(photos.map(\.id)).count == photos.count &&
            photos.count <= BelongingPhoto.countLimit && photos.reduce(0) { $0 + $1.size } <= BelongingPhoto.totalLimit
    }

    func things(in room: UUID?) -> [Belonging] { things.filter { $0.room == room } }

    mutating func save(_ room: RecordedRoom) {
        if let index = rooms.firstIndex(where: { $0.id == room.id }) { rooms[index] = room } else { rooms.append(room) }
    }

    mutating func save(_ thing: Belonging) {
        if let index = things.firstIndex(where: { $0.id == thing.id }) { things[index] = thing } else { things.append(thing) }
    }

    mutating func removeRoom(_ id: UUID) {
        rooms.removeAll { $0.id == id }
        for index in things.indices where things[index].room == id { things[index].room = nil }
    }

    mutating func removeComparison() {
        event = nil
        for index in rooms.indices { rooms[index].photos.removeAll { $0.role == .after } }
        for index in things.indices {
            things[index].photos.removeAll { $0.role == .after }
            things[index].condition = .unknown
            things[index].damage = ""
        }
    }
}

struct BelongingTotals: Equatable {
    let sums: [Belonging.Price]
    let unpriced: Int

    init(_ things: [Belonging]) {
        var values: [String: Decimal] = [:]
        for price in things.compactMap(\.price) { values[price.currency, default: 0] += price.amount }
        sums = values.sorted { $0.key < $1.key }.map { Belonging.Price(amount: $0.value, currency: $0.key) }
        unpriced = things.count { $0.price == nil }
    }
}

enum SerialNumber {
    private nonisolated(unsafe) static let label = try! Regex(
        #"(?i)(?:\bs\s*/\s*n\b|\bsn\b|serial(?:\s*(?:no|number|nr))?\b|serien-?\s*(?:nr|nummer)|(?:num[eé]ro|número|n[°ºo])\.?\s*(?:de|di)\s*s[eé]rie|numer seryjny|nr seryjny|серийный\s*(?:номер|№)|серійний\s*(?:номер|№)|зав(?:одской|одський)?\.?\s*№|სერიული\s*ნომერი"# + own + #")[\s.:#№]*(.*)"#,
        as: (Substring, Substring).self
    )

    private static let own = LanguageWords.bundled.values.flatMap(\.serialNumber).sorted { ($0.count, $0) > ($1.count, $1) }.map { label in
        "|" + label.split(separator: " ").map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: #"\s*"#)
    }.joined()

    static func suggestions(_ candidates: [LabelCandidate]) -> [String] {
        var labeled: [String] = []
        var others: [String] = []
        var expectsValue = false
        for candidate in candidates {
            let text = candidate.value.trimmed
            if !candidate.isCode, let match = text.firstMatch(of: label) {
                let value = String(match.output.1).trimmed
                if looksLikeNumber(value, minimum: 3) { labeled.append(value) }
                expectsValue = value.isEmpty
                continue
            }
            if expectsValue, looksLikeNumber(text, minimum: 3) { labeled.append(text) } else if looksLikeNumber(text, minimum: 6) { others.append(text) }
            expectsValue = false
        }
        var seen: Set<String> = []
        return Array((labeled + others).filter { seen.insert($0).inserted }.prefix(10))
    }

    private static func looksLikeNumber(_ text: String, minimum: Int) -> Bool {
        (minimum ... 40).contains(text.count) && text.contains(where: \.isNumber) &&
            text.allSatisfy { $0.isLetter || $0.isNumber || "-/. ".contains($0) } && text.count(where: { $0 == " " }) <= 3
    }
}

extension Household {
    mutating func recordRooms(_ scanned: [ScannedRoom], name: (ScannedRoom) -> String) {
        for room in scanned {
            saveRoom(room)
            var recorded = RecordedRoom()
            recorded.name = String(name(room).prefix(Belonging.nameLimit))
            recorded.plan = room.id
            changeBelongings { $0.save(recorded) }
        }
        updateHome { _ in }
    }

    mutating func changeBelongings(_ edit: (inout BelongingsRecord) throws -> Void) rethrows {
        var value = belongings ?? BelongingsRecord()
        try edit(&value)
        belongings = value
    }
}
