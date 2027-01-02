import Foundation

enum TravelModel: String, CaseIterable, Codable, Sendable {
    case translategemma, madlad, tbilisi

    var id: String { "translation." + rawValue }
    var title: String {
        switch self {
        case .translategemma: "TranslateGemma 4B"
        case .madlad: "MADLAD-400 3B"
        case .tbilisi: "Tbilisi AI Lab"
        }
    }
    var memory: Int { self == .translategemma ? 6 : 4 }
    var languages: [String] { self == .tbilisi ? ["ka", "en"] : ["ka", "en", "ru"] }
    var weights: (size: Int, digest: String) {
        switch self {
        case .translategemma: (3298866368, "bdbf939b402e2f88fbe3e918beb777813009335756b4c17be7fe008dfe4815d4")
        case .madlad: (1654597280, "ea6e5531a3e95213c7f0635988d119e078a655c09306e47851e15d4c0c3f9c37")
        case .tbilisi: (1625943024, "5edda0c89efd106f16728e644c78614aaca6966537c18db55ac530d8662a1c1a")
        }
    }
    var index: (size: Int, digest: String) {
        switch self {
        case .translategemma: (9829088, "b3a5d6d4b67e50db652c4d98ec1927af5ac018e2b0b0b1cac6512b45e37ade8b")
        case .madlad: (7978666, "e004a2f35577048e24598a61d360e22cf3542f834759fdb6657ec9fd5218f98c")
        case .tbilisi: (4385556, "cdf64320dd1353d2549529789c45f8c18e08ccd1d68d3f89cabcac013fb60d03")
        }
    }
    var size: Int64 {
        Int64(weights.size + index.size + (self == .translategemma ? 8528 : self == .madlad ? 11347 : 12763))
    }
    func supports(_ source: String, _ target: String) -> Bool {
        source != target && (self == .tbilisi ? source == "ka" && target == "en" : languages.contains(source) && languages.contains(target))
    }
}
