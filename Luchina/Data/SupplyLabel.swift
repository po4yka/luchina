import Foundation

/// One printed line. A larger height means larger print.
struct LabelLine: Hashable {
    let text: String
    var height = 0.0
}

struct LabelReading: Equatable {
    var codes: [String] = []
    var lines: [LabelLine] = []

    var isEmpty: Bool { codes.isEmpty && lines.isEmpty }

    /// Adds another side of the same package.
    mutating func add(_ other: LabelReading) {
        for code in other.codes where !codes.contains(code) { codes.append(code) }
        for line in other.lines where !lines.contains(where: { $0.text == line.text }) { lines.append(line) }
    }
}

/// A date as printed. The app does not select a reading or a meaning for the user.
struct LabelDate: Hashable, Identifiable {
    enum Meaning { case expiry, production, unknown }

    let text: String
    let meaning: Meaning
    let readings: [ExpirationDay]
    /// The label has no day. Each reading is the last day of its month.
    var wholeMonth = false
    /// The parts can also be a day and a month without a year.
    var unsure = false

    var id: Self { self }
    var clear: Bool { meaning == .expiry && readings.count == 1 && !unsure }
}

struct LabelQuantity: Hashable, Identifiable {
    let text: String
    let amount: Double
    let unit: StockUnit
    var id: Self { self }
}

/// The number that identifies a product in every shop.
enum ProductCode {
    static func normalized(_ payload: String) -> String? {
        let digits = payload.utf8.compactMap { (48 ... 57).contains($0) ? Int($0) - 48 : nil }
        guard digits.count == payload.utf8.count, var full = expanded(digits) else { return nil }
        while full.count > 13, full.first == 0 { full.removeFirst() }
        if full.count == 12 { full.insert(0, at: 0) }
        // A shop gives these numbers to its own goods. The same number can be another product in another shop.
        let own = full.count == 8 ? [0, 2].contains(full[0]) : full.count == 13 && (full[0] == 2 || full[0] == 0 && [2, 4].contains(full[1]))
        return own ? nil : full.map(String.init).joined()
    }

    private static func expanded(_ digits: [Int]) -> [Int]? {
        if digits.count == 8, digits[0] == 0 {
            // UPC-E leaves out zeros of a UPC-A number.
            let d = Array(digits[1 ... 6])
            let body = switch d[5] {
            case 0 ... 2: [d[0], d[1], d[5], 0, 0, 0, 0, d[2], d[3], d[4]]
            case 3: [d[0], d[1], d[2], 0, 0, 0, 0, 0, d[3], d[4]]
            case 4: [d[0], d[1], d[2], d[3], 0, 0, 0, 0, 0, d[4]]
            default: [d[0], d[1], d[2], d[3], d[4], 0, 0, 0, 0, d[5]]
            }
            let long = [0] + body + [digits[7]]
            return checked(long) ? long : nil
        }
        return [8, 12, 13, 14].contains(digits.count) && checked(digits) ? digits : nil
    }

    private static func checked(_ digits: [Int]) -> Bool {
        digits.contains { $0 != 0 } && digits.reversed().enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 0 ? 1 : 3) } % 10 == 0
    }
}

/// Finds possible values in the text of a label. It works without a connection and never selects a value.
struct SupplyLabel {
    let names: [String]
    let quantities: [LabelQuantity]
    let dates: [LabelDate]

    init(_ lines: [LabelLine], today: Date = .now) {
        let year = ExpirationDay(today).year
        let ordered = lines.enumerated().sorted { ($0.element.height, $1.offset) > ($1.element.height, $0.offset) }.map(\.element)
        var names: [String] = [], quantities: [LabelQuantity] = [], dates: [LabelDate] = []
        for (index, line) in lines.enumerated() {
            let before = index > 0 ? lines[index - 1].text : ""
            dates += LabelText(line.text).dates(year: year, before: before).map(\.date).filter { !dates.contains($0) }
        }
        for line in ordered {
            let text = LabelText(line.text)
            let found = text.dates(year: year, before: "").map(\.range)
            for new in text.quantities(outside: found) where !quantities.contains(where: { $0.amount == new.amount && $0.unit == new.unit }) { quantities.append(new) }
            let value = line.text.trimmed
            let letters = value.count(where: \.isLetter)
            guard found.isEmpty, LabelWords.meanings(value).isEmpty, letters >= 3, value.count <= 60,
                  letters > value.count(where: \.isNumber), !names.contains(where: { $0.localizedCaseInsensitiveCompare(value) == .orderedSame }) else { continue }
            names.append(value)
        }
        self.names = names
        self.quantities = quantities
        self.dates = dates
    }
}

/// Splits one line into numbers, words and the marks between them.
private struct LabelText {
    struct Token {
        enum Kind { case number, word, mark }
        let kind: Kind
        let text: String
        let range: Range<String.Index>
    }

    /// A number or a month name, with the marks before it.
    struct Part {
        var number: String?
        var month: Int?
        var gap: String
        let range: Range<String.Index>
    }

    let line: String
    let tokens: [Token]

    init(_ line: String) {
        self.line = line
        func kind(_ character: Character) -> Token.Kind {
            if character.isASCII, character.isNumber { return .number }
            return character.isLetter ? .word : .mark
        }
        var tokens: [Token] = []
        var start = line.startIndex
        while start < line.endIndex {
            let type = kind(line[start])
            let end = line[start...].firstIndex { kind($0) != type } ?? line.endIndex
            tokens.append(Token(kind: type, text: String(line[start ..< end]), range: start ..< end))
            start = end
        }
        self.tokens = tokens
    }

    private var parts: [Part] {
        var parts: [Part] = []
        var gap = ""
        for token in tokens {
            switch token.kind {
            case .mark: gap += token.text
            case .number: parts.append(Part(number: token.text, gap: gap, range: token.range)); gap = ""
            case .word:
                if let month = LabelWords.month(token.text) {
                    parts.append(Part(month: month, gap: gap, range: token.range))
                    gap = ""
                } else if parts.last != nil, LabelWords.fillers.contains(LabelWords.folded(token.text)) {
                    gap += " "
                } else {
                    parts.append(Part(gap: gap, range: token.range))
                    gap = ""
                }
            }
        }
        for index in parts.indices {
            let trimmed = parts[index].gap.trimmed
            parts[index].gap = trimmed.isEmpty ? " " : ["–", "−", "—"].contains(trimmed) ? "-" : trimmed
        }
        // The numbers of a time are not parts of a date.
        for index in parts.indices.dropFirst() where parts[index].gap == ":" {
            if parts[index].number != nil, let hour = parts[index - 1].number, hour.count <= 2 {
                parts[index - 1].number = nil
                parts[index].number = nil
            }
        }
        return parts
    }

    func dates(year: Int, before: String) -> [(date: LabelDate, range: Range<String.Index>)] {
        let parts = parts
        var result: [(LabelDate, Range<String.Index>)] = []
        var index = 0
        var start = line.startIndex
        // After "01.02.2026 MFD 01.02.2027 EXP" each word belongs to the date before it.
        var trailing = false
        while index < parts.count {
            let prefix = String(line[start ..< parts[index].range.lowerBound])
            let labelled = !LabelWords.meanings(prefix).isEmpty || !LabelWords.meanings(before).isEmpty
            guard let match = DateMatch(parts, at: index, year: year, labelled: labelled, monthFirst: LabelWords.monthFirst(prefix)) else { index += 1; continue }
            let range = parts[index].range.lowerBound ..< parts[index + match.count - 1].range.upperBound
            if result.isEmpty { trailing = LabelWords.meanings(prefix).isEmpty }
            result.append((LabelDate(text: String(line[range]), meaning: trailing ? .unknown : LabelWords.meaning(prefix), readings: match.days,
                                     wholeMonth: match.wholeMonth, unsure: match.unsure), range))
            start = range.upperBound
            index += match.count
        }
        return result
    }

    func quantities(outside dates: [Range<String.Index>]) -> [LabelQuantity] {
        let labelled = !LabelWords.meanings(line).isEmpty
        return tokens.indices.flatMap { index -> [LabelQuantity] in
            guard tokens[index].kind == .number, !dates.contains(where: { $0.overlaps(tokens[index].range) }), !isFraction(index),
                  let (value, next) = decimal(at: index), let (unit, scale, last) = unit(at: next) else { return [] }
            // "2027 г." is a year.
            if labelled, unit == .kilogram, last == next || last == next + 1, let number = Int(tokens[index].text), (1990 ... 2099).contains(number) { return [] }
            // "100 g" after "per" describes the food and not the package.
            if index > 0, tokens[index - 1].kind == .mark, tokens[index - 1].text.contains("/") { return [] }
            if index > 1, tokens[index - 1].text == ":", tokens[index - 2].kind == .number { return [] }
            if index > 1, tokens[index - 1].kind == .mark, LabelWords.per.contains(LabelWords.folded(tokens[index - 2].text)) { return [] }
            if last + 1 < tokens.count, tokens[last + 1].text.hasPrefix("/") { return [] }
            var found: [LabelQuantity] = []
            if let (count, first) = multiplier(before: index), let total = quantity(value * scale * count, unit, first, last) { found.append(total) }
            if let single = quantity(value * scale, unit, index, last) { found.append(single) }
            return found
        }
    }

    private func quantity(_ value: Decimal, _ unit: StockUnit, _ first: Int, _ last: Int) -> LabelQuantity? {
        // Through whole thousandths, because a direct conversion of 0.330 is not exact.
        guard let thousandths = Int(exactly: NSDecimalNumber(decimal: value * 1000)), thousandths > 0 else { return nil }
        let amount = Double(thousandths) / 1000
        guard amount.isStockNumber else { return nil }
        return LabelQuantity(text: String(line[tokens[first].range.lowerBound ..< tokens[last].range.upperBound]), amount: amount, unit: unit)
    }

    private func isFraction(_ index: Int) -> Bool {
        index > 1 && [".", ","].contains(tokens[index - 1].text) && tokens[index - 2].kind == .number
    }

    private func decimal(at index: Int) -> (Decimal, Int)? {
        let whole = tokens[index].text
        guard whole.count <= 6 else { return nil }
        guard index + 2 < tokens.count, [".", ","].contains(tokens[index + 1].text), tokens[index + 2].kind == .number else {
            return Decimal(string: whole).map { ($0, index + 1) }
        }
        let fraction = tokens[index + 2].text
        // "1.500" can be one and a half or one thousand five hundred.
        guard fraction.count < 3 || fraction.count == 3 && whole == "0" else { return nil }
        return Decimal(string: whole + "." + fraction, locale: Locale(identifier: "en_US_POSIX")).map { ($0, index + 3) }
    }

    private func unit(at index: Int) -> (StockUnit, Decimal, Int)? {
        var index = index
        if index < tokens.count, tokens[index].kind == .mark {
            guard tokens[index].text.trimmed.isEmpty else { return nil }
            index += 1
        }
        guard index < tokens.count, tokens[index].kind == .word else { return nil }
        var word = LabelWords.folded(tokens[index].text)
        if word == "вт", index + 2 < tokens.count, LabelWords.folded(tokens[index + 2].text) == "ч" || LabelWords.folded(tokens[index + 2].text) == "год" {
            word = "wh"
            index += 2
        }
        // "L2345" after a number is a lot.
        guard let (unit, scale) = LabelWords.units[word], index + 1 >= tokens.count || tokens[index + 1].kind != .number else { return nil }
        return (unit, scale, index)
    }

    private func multiplier(before index: Int) -> (Decimal, Int)? {
        var index = index - 1
        var sign = false
        while index >= 0, tokens[index].kind != .number {
            let text = LabelWords.folded(tokens[index].text).trimmed
            if ["x", "х", "×", "*"].contains(text), !sign { sign = true } else if !text.isEmpty { return nil }
            index -= 1
        }
        guard sign, index >= 0, !isFraction(index), tokens[index].text.count <= 3 else { return nil }
        return Decimal(string: tokens[index].text).map { ($0, index) }
    }
}

/// The calendar days that a group of numbers and month names can mean.
private struct DateMatch {
    var days: [ExpirationDay] = []
    var count = 0
    var wholeMonth = false
    var unsure = false

    private let year: Int

    /// `monthFirst` is true for words that are usual on packages from the United States.
    init?(_ parts: [LabelText.Part], at index: Int, year: Int, labelled: Bool, monthFirst: Bool) {
        self.year = year
        func number(_ offset: Int) -> String? { index + offset < parts.count ? parts[index + offset].number : nil }
        func month(_ offset: Int) -> Int? { index + offset < parts.count ? parts[index + offset].month : nil }
        /// Month names accept any usual mark on each side.
        func near(_ offset: Int) -> Bool { index + offset < parts.count && [" ", ".", "-", "/", ",", "'", "’"].contains(parts[index + offset].gap) }

        if let name = month(0) { afterMonth(name, near(1) ? number(1) : nil, near(1) && near(2) ? number(2) : nil, labelled) }
        else if let first = number(0) {
            if let name = month(1), near(1) {
                let second = near(2) ? number(2) : nil
                // In "5 MAR 12 2027" the first number is not part of the date.
                if let second, second.count <= 2, near(3), number(3)?.count == 4 { return nil }
                monthInside(first, name, second)
                // The last number of "03 APR 14.35" can be a time.
                if second?.count == 2, number(3) != nil { unsure = true }
            } else if let second = number(1) {
                let mark = parts[index + 1].gap
                guard [".", "/", "-"].contains(mark) || mark == " " && labelled else { return nil }
                if index > 0, parts[index - 1].number != nil, parts[index].gap == mark { return nil }
                if let third = number(2), parts[index + 2].gap == mark {
                    if mark != " ", number(3) != nil, parts[index + 3].gap == mark { return nil }
                    numbers(first, second, third, monthFirst || mark != ".")
                } else {
                    monthAndYear(first, second, labelled)
                }
            } else if labelled {
                compact(first)
            }
        }
        if days.isEmpty { return nil }
    }

    private mutating func numbers(_ a: String, _ b: String, _ c: String, _ monthFirst: Bool) {
        guard b.count <= 2 else { return }
        count = 3
        if a.count == 4, c.count <= 2 {
            add(a, b, c)
        } else if a.count <= 2, c.count == 4 || c.count == 2 {
            add(c, b, a)
            // Points usually separate the parts in countries that write the day first.
            if monthFirst { add(c, a, b) }
            if a.count == 2, c.count == 2, recent(a) { add(a, b, c) }
        }
    }

    private mutating func monthInside(_ a: String, _ month: Int, _ c: String?) {
        let name = String(month)
        if a.count == 4 {
            if let c, c.count <= 2 { count = 3; add(a, name, c) }
            else { count = 2; addMonth(a, month) }
        } else if a.count <= 2, let c, c.count == 4 || c.count == 2 {
            count = 3
            add(c, name, a)
            if a.count == 2, c.count == 2, recent(a) { add(a, name, c) }
        }
    }

    private mutating func afterMonth(_ month: Int, _ b: String?, _ c: String?, _ labelled: Bool) {
        guard let b else { return }
        if b.count == 4 {
            count = 2
            addMonth(b, month)
        } else if b.count <= 2, let c, c.count == 4 || c.count == 2 {
            count = 3
            add(c, String(month), b)
            // The last number of "MAR 27 14" can be a line code.
            if b.count == 2, c.count == 2, recent(b) {
                unsure = true
                addMonth(b, month)
            }
        } else if b.count == 2, labelled, recent(b) {
            (count, unsure) = (2, true)
            addMonth(b, month)
        }
    }

    private mutating func monthAndYear(_ a: String, _ b: String, _ labelled: Bool) {
        count = 2
        if a.count <= 2, b.count == 4 { addMonth(b, Int(a)) }
        else if a.count == 4, b.count <= 2 { addMonth(a, Int(b)) }
        else if a.count == 2, b.count == 2, labelled {
            unsure = true
            if recent(b) { addMonth(b, Int(a)) }
            if recent(a) { addMonth(a, Int(b)) }
        }
    }

    private mutating func compact(_ text: String) {
        guard text.count == 6 || text.count == 8 else { return }
        count = 1
        let digits = Array(text)
        func part(_ range: Range<Int>) -> String { String(digits[range]) }
        let end = part(4 ..< digits.count)
        add(end, part(2 ..< 4), part(0 ..< 2))
        add(end, part(0 ..< 2), part(2 ..< 4))
        let split = digits.count - 4
        if split == 4 || recent(part(0 ..< 2)) { add(part(0 ..< split), part(split ..< split + 2), part(split + 2 ..< split + 4)) }
        guard digits.count == 6 else { return }
        // "042027" can also be a month and a year.
        for (year, month) in [(part(2 ..< 6), part(0 ..< 2)), (part(0 ..< 4), part(4 ..< 6))] where year.hasPrefix("20") && recent(String(year.suffix(2))) {
            let known = days.count
            addMonth(year, Int(month))
            if days.count > known { unsure = true }
        }
    }

    /// The year of a package in use. It only removes readings with the year first and with a year alone.
    private func recent(_ text: String) -> Bool { Int(text).map { (year - 5 ... year + 30).contains(2000 + $0) } ?? false }

    private func full(_ text: String) -> Int? {
        guard let value = Int(text) else { return nil }
        let result = text.count == 4 ? value : 2000 + value
        return (year - 40 ... year + 50).contains(result) ? result : nil
    }

    private mutating func add(_ yearText: String, _ month: String, _ day: String) {
        guard let year = full(yearText), let month = Int(month), let day = Int(day),
              let date = ExpirationDay(year: year, month: month, day: day), !days.contains(date) else { return }
        wholeMonth = false
        days.append(date)
    }

    private mutating func addMonth(_ yearText: String, _ month: Int?) {
        guard let year = full(yearText), let month, let day = ExpirationDay(lastDayOf: month, year: year), !days.contains(day) else { return }
        wholeMonth = wholeMonth || days.isEmpty
        days.append(day)
    }
}

/// Words on labels in the languages of the app. A star accepts any ending.
private enum LabelWords {
    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
    }

    /// "2027 m. balandžio 3 d." in Lithuanian and "2027. gada 3. aprīlis" in Latvian.
    static let fillers: Set<String> = ["de", "del", "of", "th", "st", "nd", "rd", "er", "m", "men", "d", "gada"]
    static let per = Set("per na на pro je pour par por w в у ogni cada".split(separator: " ").map(String.init))
        .union(LanguageWords.labels.flatMap { folded($0.per).split(separator: " ").map(String.init) })

    static let units: [String: (StockUnit, Decimal)] = {
        let groups: [(String, StockUnit, Decimal)] = [
            ("ml мл მლ", .litre, Decimal(string: "0.001")!), ("cl", .litre, Decimal(string: "0.01")!), ("dl", .litre, Decimal(string: "0.1")!),
            ("l л ლ lt litre litres liter liters litro litros litri litr litry литр литра литров літр літри літрів ლიტრი", .litre, 1),
            ("g gr г гр გ გრ", .kilogram, Decimal(string: "0.001")!), ("kg кг კგ", .kilogram, 1),
            ("pcs pc pieces шт stuck stk pieces uds ud unidades pz pezzi szt ც ცალი", .piece, 1),
            ("servings serving порции порция порціи порціи порція portionen portion portions porciones porzioni porcje porcji ულუფა", .serving, 1),
            ("wh", .wattHour, 1),
        ]
        let own = LanguageWords.labels.flatMap { label in
            [(label.millilitre, StockUnit.litre, Decimal(string: "0.001")!), (label.litre, .litre, 1), (label.gram, .kilogram, Decimal(string: "0.001")!),
             (label.kilogram, .kilogram, 1), (label.piece, .piece, 1), (label.serving, .serving, 1)]
        } + [("dkg dag", .kilogram, Decimal(string: "0.01")!)]
        // The common words come last, so they win.
        return (own + groups).reduce(into: [:]) { table, group in
            for word in group.0.split(separator: " ") { table[folded(String(word))] = (group.1, group.2) }
        }
    }()

    private static let months: [[String]] = [
        "jan january januar janner janvier janv ene enero gen genn gennaio sty stycznia styczen янв январь января січ січень січня იან იანვარი იანვრის",
        "feb febr february februar fev fevr fevrier febrero febbraio lut luty lutego фев февр февраль февраля лют лютий лютого თებ თებერვალი თებერვლის",
        "mar march mrz marz mars marzo marzec marca мар март марта бер березень березня მარ მარტი მარტის",
        "apr april avr avril abr abril aprile kwi kwiecien kwietnia апр апрель апреля кві квітень квітня აპრ აპრილი აპრილის",
        "may mai mayo mag maggio maj maja май мая тра травень травня მაი მაისი მაისის",
        "jun june juni juin junio giu giugno cze czerwiec czerwca июн июнь июня чер червень червня ივნ ივნისი ივნისის",
        "jul july juli juil juillet julio lug luglio lip lipiec lipca июл июль июля лип липень липня ივლ ივლისი ივლისის",
        "aug august aou aout ago agosto sie sierpien sierpnia авг август августа сер серпень серпня აგვ აგვისტო აგვისტოს",
        "sep sept september septembre septiembre set sett settembre wrz wrzesien wrzesnia сен сент сентябрь сентября вер вересень вересня სექ სექტ სექტემბერი სექტემბრის",
        "oct october okt oktober octobre octubre ott ottobre paz pazdziernik pazdziernika окт октябрь октября жов жовтень жовтня ოქტ ოქტომბერი ოქტომბრის",
        "nov november novembre noviembre lis listopad listopada ноя нояб ноябрь ноября лис листопад листопада ნოე ნოემბერი ნოემბრის",
        "dec december dez dezember decembre dic diciembre dicembre gru grudzien grudnia дек декабрь декабря гру грудень грудня დეკ დეკემბერი დეკემბრის",
    ].enumerated().map { index, common in
        ([common] + LanguageWords.labels.map { $0.months[index] }).flatMap { $0.split(separator: " ").map { folded(String($0)) } }
    }

    static func month(_ word: String) -> Int? {
        let word = folded(word)
        return months.firstIndex { $0.contains(word) }.map { $0 + 1 }
    }

    private static let expiry = [
        "best before", "best by", "best if used", "bb", "bbe", "bbd", "use by", "use before", "exp", "expires", "expiry", "expiration", "consume by",
        "годен*", "годна*", "годно*", "употребить до", "использовать до", "хранить до",
        "придатн*", "вжити до", "спожити до", "використати до",
        "haltbar*", "mhd", "verbrauchen bis", "verwendbar bis",
        "à consommer", "consommer de préférence", "consommer avant", "dlc", "ddm", "dluo", "péremption",
        "consumir preferentemente", "consumo preferente", "consumir antes", "caducidad", "caduca", "cad", "vence", "vencimiento",
        "consumarsi", "consumare entro", "scad", "scade", "scadenza",
        "najlepiej spożyć", "należy spożyć", "spożyć przed", "termin przydatności", "przydatności do", "data ważności", "ważne do", "ważny do",
        "ვარგის*", "ვადა",
    ] + LanguageWords.labels.flatMap(\.expiry)
    private static let production = [
        "mfg*", "mfd", "manufactur*", "production*", "produced*", "prod", "packed*", "packaged*", "pkd", "made on", "packing date", "pack date",
        "изготовл*", "изгот", "произвед*", "производств*", "выработ*", "расфасов*", "фасов*", "упакован*", "упаковки", "розлив*",
        "виготовл*", "виробл*", "виробництв*", "запакован*", "пакування", "розлит*",
        "hergestellt*", "herstellung*", "produktionsdatum", "produziert*", "abgepackt*", "verpackt am", "abgefüllt*",
        "fabriqué*", "fabrication", "emballé*", "conditionné*",
        "fabricación", "fabricado*", "elaboración", "elaborado*", "envasado*", "producción",
        "prodotto il", "produzione", "confezionat*", "imbottigliat*",
        "wyprodukowan*", "produkcji", "pakowania", "zapakowan*",
        "დამზად*", "წარმოებ*", "გამოშვებ*",
    ] + LanguageWords.labels.flatMap(\.production)
    private static let phrases = expiry.map { (folded($0), LabelDate.Meaning.expiry) } + production.map { (folded($0), .production) }

    /// The only words that can stand between a phrase and its date. "Ab", "с" and "from" start a period, so they are not here.
    private static let connectors = Set("""
    date data datum дата end ende the on by day bis zum am do до конца кінця avant le la fin de du d preference antes del el mes preferentemente preferente
    entro il fine di preferibilmente przed koncem dnia მდე
    """.split { $0.isWhitespace }.map { folded(String($0)) } + LanguageWords.labels.flatMap { folded($0.connectors).split(separator: " ").map(String.init) })
    private static let durations = ["month*", "monat*", "мес*", "міс*", "mois", "mes*", "miesi*", "day*", "tag*", "jour*", "dia*", "giorn*", "dni*", "дн*", "ден*", "сут*",
                                    "год", "года", "лет", "рік", "роки", "років", "year*", "jahr*", "ans", "anos", "anni", "lat", "თვ*", "დღ*", "წელ*"].map(folded)
        + LanguageWords.labels.flatMap(\.durations).map(folded)
    private static let american = ["best by", "best if used", "use by", "exp", "expires", "expiry", "expiration", "sell by"]

    private static func words(_ text: String) -> String {
        " " + folded(text).split { !$0.isLetter && !$0.isNumber }.joined(separator: " ") + " "
    }

    /// The text after the last use of a phrase.
    private static func rest(_ words: String, after phrase: String) -> Substring? {
        guard phrase.hasSuffix("*") else { return words.range(of: " " + phrase + " ", options: .backwards).map { words[$0.upperBound...] } }
        return words.range(of: " " + phrase.dropLast(), options: .backwards).map { words[$0.upperBound...].drop { $0 != " " } }
    }

    private static func matches(_ text: String) -> [(meaning: LabelDate.Meaning, rest: Substring)] {
        let words = words(text)
        return phrases.compactMap { phrase, meaning in rest(words, after: phrase).map { (meaning, $0) } }
    }

    static func meanings(_ text: String) -> Set<LabelDate.Meaning> { Set(matches(text).map(\.meaning)) }

    static func monthFirst(_ prefix: String) -> Bool {
        let words = words(prefix)
        return american.contains { rest(words, after: $0) != nil }
    }

    /// Gives a meaning only if nothing unknown stands between the phrase and the date. In "12 months from 01.02.2026" the user must decide.
    static func meaning(_ prefix: String) -> LabelDate.Meaning {
        let found = matches(prefix)
        let words = words(prefix)
        let period = words.contains(where: \.isNumber) && durations.contains { rest(words, after: $0) != nil }
        guard !period, let first = found.first, found.allSatisfy({ $0.meaning == first.meaning }),
              found.contains(where: { $0.rest.split(separator: " ").allSatisfy { connectors.contains(String($0)) } }) else { return .unknown }
        return first.meaning
    }
}
