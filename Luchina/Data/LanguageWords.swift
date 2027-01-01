import Foundation

/// The words of the languages that are not in the lists of the code. `Core/src/languages.rs` has the words for the search and the answers.
struct LanguageWords: Decodable {
    /// The words on labels. A star accepts any ending.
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

    /// A product or a device can come from another country, so its label can have any language.
    static let labels = bundled.sorted { $0.key < $1.key }.map(\.value.label)
}
