import Foundation

struct TravelPhrases {
    struct Topic: Decodable, Identifiable {
        let id: String
        let places: [String]
        let services: [String]

        var symbol: String {
            switch id {
            case "emergency": "exclamationmark.triangle"
            case "health": "cross.case"
            case "police": "shield"
            case "transit": "bus"
            case "flights": "airplane"
            case "housing": "bed.double"
            case "utilities": "bolt"
            case "shopping": "cart"
            case "food": "fork.knife"
            case "banking": "creditcard"
            case "authorities": "building.columns"
            case "children": "figure.and.child.holdinghands"
            case "work": "briefcase"
            default: "iphone"
            }
        }
    }

    struct Entry: Identifiable {
        let subject: String
        let question: String
        var id: String { subject + "." + question }
    }

    struct Index: Decodable {
        let format: Int
        let topics: [Topic]
        let placeQuestions: [String]
        let serviceQuestions: [String]
        let controls: [String]

        func entries(for topic: Topic) -> [Entry] {
            topic.places.flatMap { place in placeQuestions.map { Entry(subject: place, question: $0) } }
                + topic.services.flatMap { service in serviceQuestions.map { Entry(subject: service, question: $0) } }
        }
    }

    struct Pair {
        let language: String
        let source: [String: String]
        let target: [String: String]
        let index: Index
        let isTranslation: Bool

        func label(_ key: String) -> String { source[key, default: key] }
        func local(_ key: String) -> String { target[key, default: key] }

        func render(_ entry: Entry, translated: Bool) -> String {
            let words = translated ? target : source
            return words[entry.subject, default: ""] + "\n" + words[entry.question, default: ""]
        }

        func matches(_ entry: Entry, query: String) -> Bool {
            query.isEmpty || render(entry, translated: false).localizedStandardContains(query)
                || render(entry, translated: true).localizedStandardContains(query)
        }
    }

    static let bundled = TravelPhrases(files: Phrasebook.read("Phrasebook/Travel"))
    private let index: Index
    private let words: [String: [String: String]]

    init?(files: [String: Data]) {
        struct File: Decodable {
            let format: Int
            let language: String
            let phrases: [String: String]
        }
        let decoder = JSONDecoder()
        guard let raw = files["index"], let index = try? decoder.decode(Index.self, from: raw),
              index.format == 1, index.topics.count == 14, index.placeQuestions.count == 5,
              index.serviceQuestions.count == 5,
              index.topics.allSatisfy({ $0.places.count == 3 && $0.services.count == 4 }) else { return nil }
        let keys = index.topics.flatMap { [$0.id] + $0.places + $0.services }
            + index.placeQuestions + index.serviceQuestions + index.controls
        let expected = Set(keys)
        guard expected.count == keys.count, expected.isSuperset(of: ["cost", "meet", "pain", "body", "draw"]) else { return nil }
        var words: [String: [String: String]] = [:]
        for code in Phrasebook.languages {
            guard let data = files[code], let file = try? decoder.decode(File.self, from: data),
                  file.format == 1, file.language == code, Set(file.phrases.keys) == expected,
                  file.phrases.allSatisfy({ key, text in
                      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !text.contains("\n")
                          && text.components(separatedBy: "{value}").count == (["cost", "meet"].contains(key) ? 2 : 1)
                  }) else { continue }
            words[code] = file.phrases
        }
        self.index = index
        self.words = words
    }

    func pair(_ language: String, for interface: AppLanguage) -> Pair? {
        guard let target = words[language], let source = words[interface.rawValue] else { return nil }
        return Pair(language: language, source: source, target: target, index: index,
                    isTranslation: language != "en" || interface != .english)
    }

    static func price(_ input: String, currency: String) -> String? {
        let parts = input.replacing(",", with: ".").split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), (1...8).contains(parts[0].count),
              parts.count == 1 || (1...2).contains(parts[1].count),
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let amount = Int(parts[0]) else { return nil }
        let fraction = parts.count == 2 ? "." + parts[1] : ""
        return "\(amount)\(fraction) \(currency)"
    }
}
