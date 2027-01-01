// Runs only on the Mac of the owner. It uses the package rules of the app and publishes nothing.
import CryptoKit
import Foundation

struct Failure: Error { let text: String }

let usage = """
Usage:
  package.sh create-key <new key file>
  package.sh public-key <key file>
  package.sh sign <key file> <manifest> <folder with files> <output folder>
  package.sh verify <public key> <output folder> [package ID ...]
  package.sh sign-bulletin <key file> <bulletin> <new signed file>
  package.sh verify-bulletin <public key> <signed file>
"""

func readKey(_ path: String) throws -> Curve25519.Signing.PrivateKey {
    let text = try String(contentsOfFile: path, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
    guard let data = Data(base64Encoded: text) else { throw Failure(text: "The key file is not valid") }
    return try .init(rawRepresentation: data)
}

func createKey(_ path: String) throws {
    var folder = URL(filePath: path).deletingLastPathComponent().resolvingSymlinksInPath()
    while true {
        if FileManager.default.fileExists(atPath: folder.appending(path: ".git").path) {
            throw Failure(text: "Do not keep a private key in a Git worktree: \(folder.path)")
        }
        if folder.path == "/" { break }
        folder.deleteLastPathComponent()
    }
    let key = Curve25519.Signing.PrivateKey()
    // O_EXCL refuses an existing file, so a key is never overwritten.
    let file = open(path, O_CREAT | O_EXCL | O_WRONLY, 0o600)
    guard file >= 0 else { throw Failure(text: "Cannot create \(path): \(String(cString: strerror(errno)))") }
    let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
    try handle.write(contentsOf: Data((key.rawRepresentation.base64EncodedString() + "\n").utf8))
    try handle.synchronize()
    print(key.publicKey.rawRepresentation.base64EncodedString())
}

func readCatalog(_ output: URL) throws -> PackageCatalog {
    let file = output.appending(path: "catalog.json")
    guard FileManager.default.fileExists(atPath: file.path) else { return PackageCatalog(packages: [:]) }
    return try JSONDecoder().decode(PackageCatalog.self, from: Data(contentsOf: file))
}

func sign(_ keyFile: String, _ manifestFile: String, _ folder: URL, _ output: URL) throws {
    let key = try readKey(keyFile)
    let files = FileManager.default
    let paths = try files.subpathsOfDirectory(atPath: folder.path).sorted().filter { path in
        // macOS adds "._" files on a disk without extended attributes, such as exFAT.
        let name = (path as NSString).lastPathComponent
        guard name != ".DS_Store", !name.hasPrefix("._") else { return false }
        let type = try files.attributesOfItem(atPath: folder.appending(path: path).path)[.type] as? FileAttributeType
        guard type == .typeRegular || type == .typeDirectory else { throw Failure(text: "Not a regular file: \(path)") }
        return type == .typeRegular
    }
    guard var manifest = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(filePath: manifestFile))) as? [String: Any] else {
        throw Failure(text: "The manifest is not a JSON object")
    }
    let entries = try paths.map { path in
        let hash = try packageHash(folder.appending(path: path))
        return ["path": path, "size": hash.size, "sha256": hash.sha256] as [String: Any]
    }
    manifest["files"] = entries
    manifest["size"] = entries.reduce(Int64(0)) { $0 + ($1["size"] as? Int64 ?? 0) }
    let data = try JSONSerialization.data(withJSONObject: manifest, options: [.sortedKeys, .withoutEscapingSlashes])
    let package = try SignedPackage(manifest: data, signature: key.signature(for: SignedPackage.message(data)))
    let checked = try package.open(keys: [key.publicKey.rawRepresentation], app: manifest["minimumApp"] as? String ?? "")
    if checked.type == .guides, paths.contains("withdrawals.json") {
        _ = try GuideWithdrawals.read(Data(contentsOf: folder.appending(path: "withdrawals.json")))
    }
    var catalog = try readCatalog(output)
    if let old = catalog.packages[checked.id],
       let version = (try JSONSerialization.jsonObject(with: old.manifest) as? [String: Any])?["version"] as? Int, version >= checked.version {
        throw Failure(text: "The catalog already contains version \(version)")
    }
    let target = output.appending(path: "\(checked.id)/\(checked.version)")
    guard !files.fileExists(atPath: target.path) else { throw Failure(text: "\(target.path) exists. A published version never changes.") }
    for path in paths {
        let copy = target.appending(path: path)
        try files.createDirectory(at: copy.deletingLastPathComponent(), withIntermediateDirectories: true)
        try files.copyItem(at: folder.appending(path: path), to: copy)
    }
    catalog.packages[checked.id] = package
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
    let text = try encoder.encode(catalog)
    guard text.count <= PackageCatalog.sizeLimit else { throw Failure(text: "The catalog is too large") }
    try text.write(to: output.appending(path: "catalog.json"), options: .atomic)
    print("Signed \(checked.id) version \(checked.version): \(checked.files.count) files, \(checked.size) bytes")
}

/// Without IDs, it checks each package of the catalog. With IDs, the folder needs only the files of these packages.
func verify(_ publicKey: String, _ output: URL, _ ids: [String]) throws {
    guard let key = Data(base64Encoded: publicKey) else { throw Failure(text: "The public key is not valid") }
    let catalog = try readCatalog(output)
    guard catalog.format == 1, !catalog.packages.isEmpty else { throw Failure(text: "No packages in the catalog") }
    if let missing = ids.first(where: { catalog.packages[$0] == nil }) { throw Failure(text: "The catalog has no package \(missing)") }
    for (id, package) in catalog.packages.sorted(by: { $0.key < $1.key }) where ids.isEmpty || ids.contains(id) {
        let manifest = try package.open(keys: [key], app: "9999.0.0")
        guard manifest.id == id else { throw Failure(text: "\(id) contains the package \(manifest.id)") }
        for file in manifest.files {
            let hash = try packageHash(output.appending(path: "\(id)/\(manifest.version)/\(file.path)"))
            guard hash == (file.size, file.sha256) else { throw Failure(text: "\(id): \(file.path) is not correct") }
        }
        print("\(id) version \(manifest.version) is correct")
    }
}

func signBulletin(_ keyFile: String, _ text: URL, _ output: URL) throws {
    let key = try readKey(keyFile)
    guard !FileManager.default.fileExists(atPath: output.path) else { throw Failure(text: "\(output.path) exists") }
    let data = try Data(contentsOf: text)
    let signed = try SignedBulletin(bulletin: data, signature: key.signature(for: SignedBulletin.message(data)))
    let bulletin = try signed.open(keys: [key.publicKey.rawRepresentation])
    let file = try JSONEncoder().encode(signed)
    _ = try SignedBulletin.read(file)
    try file.write(to: output, options: .withoutOverwriting)
    print("Signed \(bulletin.id) version \(bulletin.version), valid until \(bulletin.expires)")
}

func verifyBulletin(_ publicKey: String, _ file: URL) throws {
    guard let key = Data(base64Encoded: publicKey) else { throw Failure(text: "The public key is not valid") }
    let bulletin = try SignedBulletin.read(Data(contentsOf: file)).open(keys: [key])
    print("\(bulletin.id) version \(bulletin.version) is correct, valid until \(bulletin.expires)")
}

do {
    let arguments = Array(CommandLine.arguments.dropFirst())
    switch (arguments.first, arguments.count) {
    case ("create-key", 2): try createKey(arguments[1])
    case ("public-key", 2): print(try readKey(arguments[1]).publicKey.rawRepresentation.base64EncodedString())
    case ("sign", 5): try sign(arguments[1], arguments[2], URL(filePath: arguments[3]), URL(filePath: arguments[4]))
    case ("verify", 3...): try verify(arguments[1], URL(filePath: arguments[2]), Array(arguments.dropFirst(3)))
    case ("sign-bulletin", 4): try signBulletin(arguments[1], URL(filePath: arguments[2]), URL(filePath: arguments[3]))
    case ("verify-bulletin", 3): try verifyBulletin(arguments[1], URL(filePath: arguments[2]))
    default: throw Failure(text: usage)
    }
} catch {
    let text = (error as? Failure)?.text ?? (error as? PackageError).map { "The package is refused: \($0.rawValue)" } ?? error.localizedDescription
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(1)
}
