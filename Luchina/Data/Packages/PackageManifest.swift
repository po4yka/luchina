import CryptoKit
import Foundation

enum PackageError: String, Error, Codable, CaseIterable {
    case untrusted, invalid, otherPackage, needsNewerApp, notNewer, damaged, noSpace, offline, server, storage
}

struct PackageManifest: Codable, Equatable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case map, book, document, guides, model, images, speech, search, languageID, translation, ocr
    }

    struct File: Codable, Equatable, Sendable {
        let path: String
        let size: Int64
        let sha256: String
    }

    let format: Int
    let id: String
    let type: Kind
    let version: Int
    let minimumApp: String
    let name: [String: String]
    let published: String
    let reviewed: String?
    let languages: [String]?
    let regions: [String]?
    let license: String
    let attribution: String
    let source: URL
    let redistribution: Bool?
    let size: Int64
    let memory: Int?
    let files: [File]

    private struct Header: Decodable {
        let format: Int
        let minimumApp: String?
    }

    static func read(_ data: Data, app: String) throws(PackageError) -> Self {
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw .invalid }
        guard header.format == 1 else { throw .needsNewerApp }
        guard let minimum = header.minimumApp, isAppVersion(minimum), isAppVersion(app) else { throw .invalid }
        guard minimum.compare(app, options: .numeric) != .orderedDescending else { throw .needsNewerApp }
        guard let manifest = try? JSONDecoder().decode(Self.self, from: data), manifest.isValid else { throw .invalid }
        return manifest
    }

    private static func isAppVersion(_ text: String) -> Bool {
        text.wholeMatch(of: /[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}/) != nil
    }

    static func isID(_ text: String) -> Bool {
        text.wholeMatch(of: /[a-z0-9][a-z0-9.\-]{0,63}/) != nil
    }

    static func isDate(_ text: String) -> Bool {
        text.wholeMatch(of: /[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])/) != nil
    }

    static func isPath(_ text: String) -> Bool {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        return text.utf8.count <= 200 && parts.count <= 8
            && parts.allSatisfy { $0.wholeMatch(of: /[A-Za-z0-9_\-][A-Za-z0-9._\-]*/) != nil }
    }

    static let scripts = ["ka": "kat", "hy": "hye", "el": "ell", "he": "heb"]

    private var validTravelFiles: Bool {
        let paths = Set(files.map(\.path))
        switch type {
        case .languageID:
            return id == "language-id.tinylid" && paths == ["tinylid.bin", "vad.onnx"]
        case .ocr:
            guard let languages, languages.count == 1, let code = Self.scripts[languages[0]] else { return false }
            return id == "ocr." + languages[0] && paths == [code + ".traineddata"]
        case .translation:
            if let model = TravelModel.allCases.first(where: { $0.id == id }) {
                let expected: Set<String> = ["index.json", "weights.bin", "LICENSE"]
                return languages == model.languages && memory == model.memory && size == model.size
                    && paths == (model == .madlad ? expected : expected.union(["Notice"]))
                    && files.contains(File(path: "index.json", size: Int64(model.index.size), sha256: model.index.digest))
                    && files.contains(File(path: "weights.bin", size: Int64(model.weights.size), sha256: model.weights.digest))
                    && (model != .translategemma || redistribution == false)
            }
            guard memory == nil, let languages, [["ka", "ru"], ["ka", "en"]].contains(languages) else { return false }
            return id == "opus." + languages.joined(separator: "-") && paths == ["weights.bin", "vocabulary.json"]
        default: return true
        }
    }

    private var isValid: Bool {
        guard Self.isID(id), version >= 1, name["en"]?.isEmpty == false,
              Self.isDate(published), reviewed.map(Self.isDate) ?? true,
              (languages ?? []).allSatisfy({ $0.wholeMatch(of: /[a-z]{2,3}/) != nil }),
              (regions ?? []).allSatisfy({ $0.wholeMatch(of: /[A-Z]{2}/) != nil }),
              !license.isEmpty, !attribution.isEmpty, source.scheme == "https", source.host != nil,
              type == .model ? (1 ... 64).contains(memory ?? 0) : type == .translation || memory == nil,
              type != .speech || (languages?.isEmpty == false && Set(files.map(\.path)).isSuperset(of: ["model.tzf", "vad.onnx"])),
              validTravelFiles,
              type != .search || Set(files.map(\.path)).isSuperset(of: ["model.litertlm", "vectors.bin"]),
              (1 ... 1000).contains(files.count) else { return false }
        let limit: Int64 = 1_000_000_000_000
        guard files.allSatisfy({
            Self.isPath($0.path) && (1 ... limit).contains($0.size) && $0.sha256.wholeMatch(of: /[0-9a-f]{64}/) != nil
        }), size <= limit, files.reduce(0, { $0 + $1.size }) == size else { return false }
        let paths = Set(files.map { $0.path.lowercased() })
        return paths.count == files.count && paths.allSatisfy { path in
            var folder = path[...]
            while let slash = folder.lastIndex(of: "/") {
                folder = folder[..<slash]
                if paths.contains(String(folder)) { return false }
            }
            return true
        }
    }
}

struct SignedPackage: Codable, Equatable, Sendable {
    let manifest: Data
    let signature: Data

    static func message(_ manifest: Data) -> Data { Data("Luchina package 1\n".utf8) + manifest }

    func isTrusted(_ keys: [Data]) -> Bool {
        let message = Self.message(manifest)
        return keys.contains {
            (try? Curve25519.Signing.PublicKey(rawRepresentation: $0))?.isValidSignature(signature, for: message) == true
        }
    }

    func open(keys: [Data], app: String) throws(PackageError) -> PackageManifest {
        guard manifest.count <= 1 << 20 else { throw .invalid }
        guard isTrusted(keys) else { throw .untrusted }
        return try PackageManifest.read(manifest, app: app)
    }
}

struct PackageCatalog: Codable, Sendable {
    static let sizeLimit = 8 << 20

    var format = 1
    var packages: [String: SignedPackage]
}

func packageHash(_ url: URL) throws -> (size: Int64, sha256: String) {
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    var hash = SHA256()
    var size: Int64 = 0
    while try autoreleasepool(invoking: {
        guard let part = try file.read(upToCount: 1 << 20), !part.isEmpty else { return false }
        hash.update(data: part)
        size += Int64(part.count)
        return true
    }) {}
    return (size, hash.finalize().map { String(format: "%02x", $0) }.joined())
}
