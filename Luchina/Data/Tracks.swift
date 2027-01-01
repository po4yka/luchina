import CoreLocation
import CryptoKit
import Foundation

/// A position of a recorded track.
struct TrackPoint: Equatable, Sendable {
    static let size = 32

    let latitude: Double
    let longitude: Double
    let date: Date
    let accuracy: Float
    /// The iPhone had no position before this point, so the way to it is not known.
    var startsPart = false

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    init(_ fix: Fix, startsPart: Bool) {
        (latitude, longitude, date, accuracy) = (fix.latitude, fix.longitude, fix.date, Float(fix.accuracy))
        self.startsPart = startsPart
    }

    fileprivate var data: Data {
        var data = Data()
        for value in [latitude, longitude, date.timeIntervalSince1970] { withUnsafeBytes(of: value.bitPattern.littleEndian) { data.append(contentsOf: $0) } }
        for value in [accuracy.bitPattern, startsPart ? 1 : 0] { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        return data
    }

    fileprivate init?(_ data: Data) {
        guard data.count == Self.size else { return nil }
        func number<T: FixedWidthInteger>(_ offset: Int, _: T.Type) -> T { data.withUnsafeBytes { T(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: T.self)) } }
        latitude = Double(bitPattern: number(0, UInt64.self))
        longitude = Double(bitPattern: number(8, UInt64.self))
        date = Date(timeIntervalSince1970: Double(bitPattern: number(16, UInt64.self)))
        accuracy = Float(bitPattern: number(24, UInt32.self))
        startsPart = number(28, UInt32.self) & 1 == 1
        guard CLLocationCoordinate2DIsValid(coordinate), date.timeIntervalSince1970.isFinite, accuracy.isFinite else { return nil }
    }
}

struct Track: Identifiable, Sendable {
    let id: UUID
    let points: [TrackPoint]

    /// The recorded parts. Between two parts, the iPhone had no position.
    var parts: [[TrackPoint]] {
        points.reduce(into: []) { parts, point in
            if point.startsPart || parts.isEmpty { parts.append([point]) } else { parts[parts.count - 1].append(point) }
        }
    }

    var start: Date? { points.first?.date }
    var end: Date? { points.last?.date }
    /// The gaps do not count, because their way is not known.
    var meters: Double { parts.reduce(0) { sum, part in sum + zip(part, part.dropFirst()).reduce(0) { $0 + $1.0.coordinate.meters(to: $1.1.coordinate) } } }
}

/// Selects the positions of a track, so that a person who stands still makes no distance.
struct TrackFilter: Sendable {
    /// After this time without a good position, a new part starts.
    static let gap: TimeInterval = 60
    private var last: TrackPoint?
    private var lastGood: Date?
    private(set) var meters = 0.0
    /// The smallest distance between two points. Low Power Mode uses a larger one.
    var spacing = 5.0

    mutating func add(_ fix: Fix) -> TrackPoint? {
        guard fix.isGood, lastGood.map({ fix.date > $0 }) ?? true else { return nil }
        let isNew = lastGood.map { fix.date.timeIntervalSince($0) > Self.gap } ?? true
        lastGood = fix.date
        if let last, !isNew {
            let step = last.coordinate.meters(to: fix.coordinate)
            guard step >= max(spacing, min(fix.accuracy, Double(last.accuracy)) / 2) else { return nil }
            meters += step
        }
        let point = TrackPoint(fix, startsPart: isNew)
        last = point
        return point
    }
}

enum TrackError: Error { case locked, unreadable, notSaved }

/// Writes the points of one track. It has only the public key, so it can write but not read while the plan is locked.
struct TrackWriter {
    private let file: FileHandle
    private var sender: HPKE.Sender

    fileprivate init(_ url: URL, _ id: UUID, _ key: Curve25519.KeyAgreement.PublicKey) throws {
        sender = try HPKE.Sender(recipientKey: key, ciphersuite: TrackStore.suite, info: TrackStore.info(id))
        file = try FileHandle(forUpdating: url)
        // The last record can be incomplete after a sudden end of the app.
        let data = try file.readToEnd() ?? Data()
        try file.truncate(atOffset: UInt64(TrackStore.records(data).end))
        try file.seekToEnd()
        try write(TrackStore.start, sender.encapsulatedKey)
    }

    mutating func append(_ points: [TrackPoint]) throws {
        guard !points.isEmpty else { return }
        try write(TrackStore.points, sender.seal(points.reduce(into: Data()) { $0 += $1.data }))
    }

    private func write(_ kind: UInt8, _ data: Data) throws {
        var record = Data([kind])
        withUnsafeBytes(of: UInt32(data.count).littleEndian) { record.append(contentsOf: $0) }
        try file.write(contentsOf: record + data)
        try file.synchronize()
    }

    func close() { try? file.close() }
}

/// The recorded tracks. Each track is one file, and only the key of the plan opens it. See `docs/MAPS.md`.
struct TrackStore: Sendable {
    fileprivate static let suite = HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly
    fileprivate static let (start, points): (UInt8, UInt8) = (1, 2)
    private static let header = Data("LUCHTRK1".utf8)
    /// About 150 days with one point each second.
    private static let sizeLimit = 400 << 20

    let folder: URL

    static let standard: TrackStore = {
        #if DEBUG && targetEnvironment(simulator)
        // The key of a UI test ends with its process, and so do its tracks.
        if ProcessInfo.processInfo.arguments.contains("-isolatedInventoryTests") {
            return TrackStore(folder: URL.temporaryDirectory.appending(path: "Tracks-\(UUID().uuidString)", directoryHint: .isDirectory))
        }
        #endif
        return TrackStore(folder: URL.applicationSupportDirectory.appending(path: "Private/Tracks", directoryHint: .isDirectory))
    }()

    fileprivate static func info(_ id: UUID) -> Data { Data("Luchina track 1 \(id.uuidString)".utf8) }

    private func url(_ id: UUID) -> URL { folder.appending(path: id.uuidString + ".track") }

    private func prepare() throws {
        // A file that is open stays writable after the iPhone is locked. A closed file is not readable then.
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.completeUnlessOpen])
        var folder = folder
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try folder.setResourceValues(flags)
    }

    /// Starts a new track, or adds a part to an earlier one.
    func write(_ id: UUID, _ key: Curve25519.KeyAgreement.PublicKey) throws -> TrackWriter {
        try prepare()
        let url = url(id)
        if !FileManager.default.fileExists(atPath: url.path) { try Self.header.write(to: url, options: [.completeFileProtectionUnlessOpen, .withoutOverwriting]) }
        return try TrackWriter(url, id, key)
    }

    var ids: [UUID] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { $0.hasSuffix(".track") }.compactMap { UUID(uuidString: String($0.dropLast(6))) }
    }

    func read(_ id: UUID, _ key: Curve25519.KeyAgreement.PrivateKey) throws -> Track {
        let url = url(id)
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= Self.sizeLimit else { throw TrackError.unreadable }
        let data = try Data(contentsOf: url)
        guard data.starts(with: Self.header) else { throw TrackError.unreadable }
        var recipient: HPKE.Recipient?
        var points: [TrackPoint] = []
        for (kind, content) in Self.records(data).records {
            if kind == Self.start {
                recipient = try HPKE.Recipient(privateKey: key, ciphersuite: Self.suite, info: Self.info(id), encapsulatedKey: content)
            } else {
                guard let plain = try recipient?.open(content), plain.count.isMultiple(of: TrackPoint.size) else { throw TrackError.unreadable }
                for offset in stride(from: 0, to: plain.count, by: TrackPoint.size) {
                    guard let point = TrackPoint(Data(plain[plain.startIndex + offset ..< plain.startIndex + offset + TrackPoint.size])) else { throw TrackError.unreadable }
                    points.append(point)
                }
            }
        }
        return Track(id: id, points: points)
    }

    func remove(_ id: UUID) throws { try FileManager.default.removeItem(at: url(id)) }

    /// The complete records, and the place where an incomplete one starts.
    fileprivate static func records(_ data: Data) -> (records: [(kind: UInt8, content: Data)], end: Int) {
        var (records, offset) = ([(UInt8, Data)](), header.count)
        while data.count - offset >= 5 {
            let kind = data[data.startIndex + offset]
            let size = Int(data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: offset + 1, as: UInt32.self)) })
            guard kind == start || kind == points, data.count - offset - 5 >= size else { break }
            records.append((kind, Data(data[data.startIndex + offset + 5 ..< data.startIndex + offset + 5 + size])))
            offset += 5 + size
        }
        return (records, min(offset, data.count))
    }
}

extension Vault {
    /// The key for the tracks comes from the key of the plan, so a track opens only after the plan.
    var trackKey: Curve25519.KeyAgreement.PrivateKey? {
        let secret = HKDF<SHA256>.deriveKey(inputKeyMaterial: key, info: Data("Luchina tracks 1".utf8), outputByteCount: 32)
        return try? secret.withUnsafeBytes { try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: $0) }
    }
}
