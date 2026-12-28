import CryptoKit
import Foundation

// `scripts/package.sh` compiles this file too, so the signing tool and the app use the same rules.

/// A short public message with a signature. It is reference text and never an urgent guide.
struct Bulletin: Codable, Equatable, Sendable {
    static let titleLimit = 120
    static let textLimit = 2000

    let format: Int
    let id: String
    /// A higher number replaces an earlier version.
    let version: Int
    let title: [String: String]
    let text: [String: String]
    let published: String
    /// The last day of its validity in UTC.
    let expires: String
    let source: String
    let link: URL

    private static func day(_ text: String) -> Date? {
        guard PackageManifest.isDate(text) else { return nil }
        return try? Date(text, strategy: .iso8601.year().month().day())
    }

    var isValid: Bool {
        guard format == 1, PackageManifest.isID(id), version >= 1, let start = Self.day(published), let end = Self.day(expires),
              end >= start, end.timeIntervalSince(start) <= 366 * 86400, title["en"] != nil, Set(title.keys) == Set(text.keys),
              title.keys.allSatisfy({ $0.wholeMatch(of: /[a-z]{2,3}/) != nil }), (1 ... 200).contains(source.count),
              link.scheme == "https", link.host != nil, link.absoluteString.utf8.count <= 500 else { return false }
        func fits(_ values: [String: String], _ limit: Int) -> Bool {
            values.values.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.count <= limit && $0.utf8.count <= limit * 4 }
        }
        return fits(title, Self.titleLimit) && fits(text, Self.textLimit)
    }

    func isExpired(at date: Date = .now) -> Bool {
        guard let end = Self.day(expires) else { return true }
        return date >= end.addingTimeInterval(86400)
    }
}

struct SignedBulletin: Codable, Equatable, Sendable {
    static let sizeLimit = 128 * 1024
    let bulletin: Data
    let signature: Data

    /// Another first line than for a package, so that one signature cannot stand for the other.
    static func message(_ bulletin: Data) -> Data { Data("Luchina bulletin 1\n".utf8) + bulletin }

    static func read(_ data: Data) throws(PackageError) -> Self {
        guard data.count <= sizeLimit, let value = try? JSONDecoder().decode(Self.self, from: data) else { throw .invalid }
        return value
    }

    func open(keys: [Data]) throws(PackageError) -> Bulletin {
        let message = Self.message(bulletin)
        guard keys.contains(where: {
            (try? Curve25519.Signing.PublicKey(rawRepresentation: $0))?.isValidSignature(signature, for: message) == true
        }) else { throw .untrusted }
        struct Header: Decodable { let format: Int }
        guard let header = try? JSONDecoder().decode(Header.self, from: bulletin) else { throw .invalid }
        guard header.format == 1 else { throw .needsNewerApp }
        guard let value = try? JSONDecoder().decode(Bulletin.self, from: bulletin), value.isValid else { throw .invalid }
        return value
    }
}
