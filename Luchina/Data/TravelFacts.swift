import Foundation
import NaturalLanguage

struct TravelFact: Equatable, Sendable {
    enum Kind: Sendable { case date, time, phone, address, place, name, deadline, amount, transport, restriction }

    let kind: Kind
    let value: String
    let source: String
    let block: Int
    let uncertain: Bool
    var settlement: String?

    var query: String? {
        switch kind {
        case .address, .place: settlement ?? GeorgianNames.query(value)
        default: nil
        }
    }

    static func extract(_ blocks: [NoticeBlock], settlements: Set<String> = []) -> [Self] {
        var facts = [Self]()
        for (index, block) in blocks.enumerated() {
            if Task.isCancelled { break }
            func add(_ kind: Kind, _ value: String, _ source: String, _ unclear: Bool = false) {
                facts.append(Self(kind: kind, value: value, source: source, block: index, uncertain: unclear || block.isUncertain))
            }
            for fact in NoticeFact.find(in: [block]) {
                let kind: Kind = switch fact.kind {
                case .date: .date
                case .time, .dateOrTime: .time
                case .address: .address
                case .phone: .phone
                }
                add(kind, fact.text, fact.line, fact.isUncertain || fact.kind == .dateOrTime)
            }
            for line in block.lines {
                for (kind, pattern) in patterns {
                    for match in pattern.matches(in: line, range: NSRange(line.startIndex..., in: line)) {
                        add(kind, (line as NSString).substring(with: match.range), line)
                    }
                }
                for word in line.split(whereSeparator: { !$0.isLetter && $0 != "-" }) {
                    let word = String(word)
                    if let town = GeorgianNames.settlement(word, in: settlements) {
                        facts.append(Self(kind: .place, value: word, source: line, block: index, uncertain: block.isUncertain, settlement: town))
                    } else if GeorgianNames.known(word) {
                        add(.place, word, line)
                    }
                }
                if Task.isCancelled { return [] }
                if line.contains(where: \.isUppercase) {
                    let tagger = NLTagger(tagSchemes: [.nameType])
                    tagger.string = line
                    tagger.enumerateTags(in: line.startIndex ..< line.endIndex, unit: .word, scheme: .nameType, options: [.joinNames, .omitWhitespace]) { tag, range in
                        let value = String(line[range])
                        if tag == .placeName && !GeorgianNames.known(value) { add(.place, value, line) }
                        if tag == .personalName || tag == .organizationName { add(.name, value, line) }
                        return true
                    }
                }
            }
        }
        return facts
    }

    private static let patterns: [(Kind, NSRegularExpression)] = {
        let rules: [(Kind, String)] = [
            (.deadline, #"(?<!\p{L})(?:deadline|no later than|until|by(?=\h+\d)|крайний срок|не позднее|до(?=\h+\d)|ბოლო ვადა|არაუგვიანეს)(?!\p{L})[^\n;·]{0,48}|(?:\d{1,2}:\d{2}|\d{1,2}\h+[ა-ჰ]+?)-?მდე"#),
            (.amount, #"(?:[₾$€₽]\h*\d+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?\h*(?:₾|\$|€|₽|GEL|USD|EUR|ლარი|ლარის|лари|руб\.?|lari)(?!\p{L}))"#),
            (.transport, #"(?<!\p{L})(?:bus|train|flight|route|gate|platform|exit|рейс|маршрут|выход|автобус|поезд|платформ[аы]|путь|ბაქანი|ბაქნიდან|გასასვლელი|ავტობუსი|რეისი|მარშრუტი|მატარებელი)\h*[-:№#]?\h*[a-zа-яა-ჰ]{0,3}\h*\d{1,6}[\p{L}]?(?![\d:])"#),
            (.restriction, #"(?<!\p{L})(?:no|not|never|cannot|don['’]t|prohibited|closed|не|нет|нельзя|запрещен[оаы]?|закрыт[аоы]?|ნუ|არ|ვერ|აკრძალულია|დაკეტილია)(?!\p{L})[^.!?;·\n]{0,64}"#),
            (.name, #"(?<!\p{L})(?:სახელი|გვარი|name|имя|фамилия)\h*:\h*\p{L}+(?:\h+\p{L}+){0,2}"#),
            (.place, #"(?<!\p{L})(?:[ა-ჰ]+\h+){1,2}(?:სადგური|აეროპორტი|საავადმყოფო|მოედანი)(?!\p{L})"#)
        ]
        return rules.compactMap { kind, rule in
            (try? NSRegularExpression(pattern: rule, options: .caseInsensitive)).map { (kind, $0) }
        }
    }()
}

enum GeorgianNames {
    private static let forms = [
        ["თბილისი", "თბილისში", "თბილისის", "თბილისიდან", "თბილისამდე", "ტფილისი", "tbilisi", "tiflis", "тифлис", "тбилиси"],
        ["ბათუმი", "ბათუმში", "ბათუმის", "ბათუმიდან", "batumi", "batum", "батум", "батуми"],
        ["ქუთაისი", "ქუთაისში", "ქუთაისის", "ქუთაისიდან", "kutaisi", "кутаис", "кутаиси"],
        ["გორი", "გორში", "გორიდან", "gori", "гори"],
        ["რუსთავი", "რუსთავში", "rustavi", "рустави"],
        ["ზუგდიდი", "ზუგდიდში", "zugdidi", "зугдиди"],
        ["მცხეთა", "მცხეთაში", "mtskheta", "мцхета"],
        ["რუსთაველი", "რუსთაველის", "rustaveli", "руставели"],
        ["ყაზბეგი", "ყაზბეგში", "kazbegi", "казбеги"],
        ["სტეფანწმინდა", "სტეფანწმინდაში", "stepantsminda", "степанцминда"]
    ]
    private static let aliases = Dictionary(uniqueKeysWithValues: forms.flatMap { group in group.map { ($0, group[0]) } })

    static func settlement(_ value: String, in names: Set<String>) -> String? {
        guard !names.isEmpty, (3 ... 110).contains(value.utf8.count) else { return nil }
        let lower = value.lowercased()
        if names.contains(lower) { return lower }
        for suffix in ["იდან", "დან", "ში", "ამდე", "მდე", "ის"] where lower.hasSuffix(suffix) {
            let stem = String(lower.dropLast(suffix.count))
            for candidate in [stem, stem + "ი"] where names.contains(candidate) { return candidate }
        }
        return nil
    }

    static func known(_ value: String) -> Bool { aliases[value.lowercased()] != nil }

    static func query(_ value: String) -> String {
        let lower = value.trimmed.lowercased()
        return aliases[lower] ?? value.replacing("ქუჩაზე", with: "ქუჩა").replacing("გამზირზე", with: "გამზირი")
            .replacing("№", with: " ").trimmed
    }

    static func alternatives(_ text: String) -> [String] {
        var found = [String]()
        for word in text.addressWords {
            if let group = forms.first(where: { $0.contains(word) }) {
                found.append(contentsOf: group)
            }
        }
        return found
    }

    private static let alphabet = Dictionary(uniqueKeysWithValues: zip("აბგდევზთიკლმნოპჟრსტუფქღყშჩცძწჭხჯჰ",
        ["a","b","g","d","e","v","z","t","i","k","l","m","n","o","p","zh","r","s","t","u","p","k","gh","q","sh","ch","ts","dz","ts","ch","kh","j","h"]))

    static func latin(_ text: String) -> String {
        text.map { letter in letter.lowercased().first.flatMap { alphabet[$0] } ?? String(letter) }.joined()
    }
}
