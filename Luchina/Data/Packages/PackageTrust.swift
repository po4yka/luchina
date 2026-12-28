import Foundation

/// The keys and the server that a release accepts. `docs/PACKAGES.md` describes how the owner changes them.
struct PackageTrust: Sendable {
    /// Base64 of the public Ed25519 keys. Without a key, the app refuses every package.
    static let keys: [String] = ["0lx12np1TcCKtqVOl6RrhLytbD3VKPU4FLAFJRMnf+Y="]
    /// The HTTPS address of the folder that contains `catalog.json`.
    static let server: URL? = URL(string: "https://huggingface.co/datasets/po4yka/luchina-packages/resolve/main")

    let keys: [Data]
    let server: URL?
    let app: String

    init(keys: [String] = Self.keys, server: URL? = Self.server, app: String? = nil) {
        self.keys = keys.compactMap { Data(base64Encoded: $0) }
        self.server = server
        self.app = app ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var canDownload: Bool { !keys.isEmpty && server != nil }
}
