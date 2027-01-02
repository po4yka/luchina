import Foundation

struct PackageTrust: Sendable {
    static let keys: [String] = ["0lx12np1TcCKtqVOl6RrhLytbD3VKPU4FLAFJRMnf+Y="]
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
