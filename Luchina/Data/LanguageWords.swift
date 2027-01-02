import Foundation

struct LanguageWords: Decodable {
    struct Label: Decodable {
        let per, millilitre, litre, gram, kilogram, piece, serving, connectors: String
        let months, expiry, production, durations: [String]
    }

    let children, animals, bites, people: String
    let absentBreathing, electricShock, afterDrowning: [String]
    let serialNumber: [String]
    let label: Label

    static let bundled: [String: Self] = {
        guard let url = Bundle.main.url(forResource: "LanguageWords", withExtension: "json"), let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([String: Self].self, from: data) else {
            assertionFailure("LanguageWords.json is missing or damaged")
            return [:]
        }
        return words
    }()

    static let labels = bundled.sorted { $0.key < $1.key }.map(\.value.label)
}
