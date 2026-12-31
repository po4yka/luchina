import Foundation

/// A paragraph or a table row of a notice.
struct NoticeBlock: Equatable, Sendable {
    /// The lines as they are on the paper.
    let lines: [String]
    /// The iPhone is not sure of the text.
    var isUncertain = false

    var text: String { lines.joined(separator: " ") }

    /// The lines that contain a part of `text`.
    func source(of range: NSRange) -> String {
        var start = 0
        return lines.filter { line in
            defer { start += line.utf16.count + 1 }
            return NSIntersectionRange(NSRange(location: start, length: line.utf16.count), range).length > 0
        }.joined(separator: " ")
    }
}

/// A date, a time, a phone number or an address in a notice, exactly as recognized. The app does not interpret or check it.
struct NoticeFact: Equatable, Sendable {
    enum Kind: Sendable { case date, time, dateOrTime, phone, address }

    let kind: Kind
    let text: String
    /// The text around it, for a comparison with the photo.
    let line: String
    /// The iPhone is not sure of the text, or the number can continue in the next line.
    var isUncertain = false

    /// iOS asks before each call from a link. A short or unclear number gives no link.
    var call: URL? {
        guard kind == .phone, !isUncertain, text.count(where: \.isNumber) >= 7 else { return nil }
        // German numbers use a slash after the area code. In other places, a slash starts a second number.
        let phone = text.replacing(/^(\(?0\d{1,5}\)?) ?\/ ?/) { "\($0.1) " }
        return CallTarget(id: UUID(), name: "", phone: phone).url
    }

    static func find(in blocks: [NoticeBlock]) -> [NoticeFact] {
        var seen = Set<String>()
        return blocks.flatMap(find).filter { seen.insert("\($0.kind) \($0.text) \($0.line)").inserted }
    }

    private static func find(in block: NoticeBlock) -> [NoticeFact] {
        // A phone number must not continue in the next line. The length is the same as with spaces.
        let text = block.lines.joined(separator: "\n")
        var found: [(kind: Kind, range: NSRange, isUncertain: Bool)] = []
        func add(_ kind: Kind, _ ranges: [NSRange]) {
            for range in ranges where !found.contains(where: { NSIntersectionRange($0.range, range).length > 0 }) { found.append((kind, range, block.isUncertain)) }
        }
        func addDotted(_ ranges: [NSRange]) {
            for range in ranges {
                let values = numbers(text.part(range))
                let pairs = stride(from: 0, to: values.count - 1, by: 2).map { (values[$0], values[$0 + 1]) }
                let isDay = pairs.allSatisfy { (1 ... 31).contains($0.0) && (1 ... 12).contains($0.1) }
                let isClock = pairs.allSatisfy { $0.0 <= 24 && $0.1 < 60 }
                if isDay || isClock { add(isDay && isClock ? .dateOrTime : isDay ? .date : .time, [range]) }
            }
        }
        let system = detected(in: text)
        add(.date, Pattern.dates.flatMap { $0.ranges(in: text) }.filter { range in
            // "ул. 8 Марта" is a street.
            isDate(text.part(range)) && Pattern.streetBefore.ranges(in: text.before(range)).isEmpty
        })
        add(.time, Pattern.times.flatMap { $0.ranges(in: text) })
        addDotted(Pattern.dottedAlone.ranges(in: text))
        // The other patterns see the text without these values. Otherwise the day becomes a house number and the opening hours a part of a phone number.
        var rest = text.hiding(found.map(\.range))
        let addresses = system.addresses.filter { range in !found.contains { NSIntersectionRange($0.range, range).length > 0 } }
        add(.address, joined(Pattern.streets.flatMap { $0.ranges(in: rest) } + addresses))
        rest = text.hiding(found.map(\.range))
        for range in phones(in: rest, system: system.phones) where !found.contains(where: { NSIntersectionRange($0.range, range).length > 0 }) {
            found.append((.phone, range, block.isUncertain || isBroken(range, in: text)))
        }
        addDotted(Pattern.dotted.ranges(in: text))
        add(.date, Pattern.slashed.ranges(in: text).filter { isDate(text.part($0)) })
        // Days such as "tomorrow" in the languages that iOS knows.
        add(.date, system.dates.filter { !text.part($0).contains("24/7") })
        add(.date, Pattern.weekday.ranges(in: text))
        return found.sorted { $0.range.location < $1.range.location }.map {
            NoticeFact(kind: $0.kind, text: text.part($0.range).replacing("\n", with: " ").trimmed, line: block.source(of: $0.range), isUncertain: $0.isUncertain)
        }
    }

    private static func detected(in text: String) -> (dates: [NSRange], phones: [NSRange], addresses: [NSRange]) {
        let types: NSTextCheckingResult.CheckingType = [.date, .phoneNumber, .address]
        let matches = (try? NSDataDetector(types: types.rawValue))?.matches(in: text, range: text.all) ?? []
        func ranges(_ type: NSTextCheckingResult.CheckingType) -> [NSRange] { matches.filter { $0.resultType == type }.map(\.range) }
        return (ranges(.date), ranges(.phoneNumber), ranges(.address))
    }

    /// Joins the ranges that overlap.
    private static func joined(_ ranges: [NSRange]) -> [NSRange] {
        ranges.sorted { $0.location < $1.location }.reduce(into: []) { result, range in
            if let last = result.last, NSIntersectionRange(last, range).length > 0 { result[result.count - 1] = NSUnionRange(last, range) } else { result.append(range) }
        }
    }

    /// The numbers in a text, also in Arabic or Hindi digits.
    private static func numbers(_ text: String) -> [Int] {
        text.split { $0.wholeNumberValue == nil }.map { $0.prefix(9).reduce(0) { $0 * 10 + ($1.wholeNumberValue ?? 0) } }
    }

    /// A numeric date must exist in the order day and month, or month and day.
    private static func isDate(_ text: String) -> Bool {
        // Always open, not 24 July.
        guard !text.contains(where: \.isLetter), text != "24/7" else { return text != "24/7" }
        let values = numbers(text)
        let size = values.count.isMultiple(of: 3) ? 3 : 2
        guard !values.isEmpty, values.count.isMultiple(of: size) else { return false }
        return stride(from: 0, to: values.count, by: size).allSatisfy { index in
            let (first, second) = size == 3 && values[index] > 999 ? (values[index + 2], values[index + 1]) : (values[index], values[index + 1])
            return (1 ... 31).contains(first) && (1 ... 12).contains(second) || (1 ... 12).contains(first) && (1 ... 31).contains(second)
        }
    }

    private static func phones(in text: String, system: [NSRange]) -> [NSRange] {
        let named = Pattern.namedPhone.ranges(in: text, group: 1)
        let numbers = Pattern.phone.ranges(in: text).filter { range in
            text.part(range).hasPrefix("+") || system.contains { NSIntersectionRange($0, range).length > 0 }
        }
        return (named + numbers).map { range in
            // iOS knows better where a number ends, for example before "24 hours".
            if let known = system.first(where: { $0.location == range.location && $0.length < range.length }) { return known }
            // "Call 112 24 hours"
            let groups = text.part(range).split(separator: " ")
            if groups.count > 1, groups[0].count == 3, groups[1].count < 3, groups.joined().count < 7 { return NSRange(location: range.location, length: 3) }
            return range
        }.filter { range in
            // "14.01 8.30" is a date and a time.
            guard !text.part(range).contains(/^\d{1,2}[.\/]\d{1,2}(?: \d{1,2}[.\/]\d{1,2})*$/) else { return false }
            // An account or a tax number is not a phone number.
            return Pattern.accountBefore.ranges(in: String(text.before(range).suffix(40))).isEmpty
        }
    }

    /// A part of a number at the end of a line can call another person.
    private static func isBroken(_ range: NSRange, in text: String) -> Bool {
        let after = String((text as NSString).substring(from: NSMaxRange(range)).prefix(6))
        let isShort = text.part(range).count(where: \.isNumber) < 9
        return after.contains(/^[ (]*[-–][ ]*\n/) || isShort && after.contains(/^[ (]*\n[ (]*\d/)
            || isShort && String(text.before(range).suffix(4)).contains(/[\d)][-– ]*\n[ ]*$/)
    }
}

/// The words and formats of the languages that the iPhone reads from a photo.
private struct Pattern {
    let regex: NSRegularExpression?

    init(_ pattern: String) { regex = try? NSRegularExpression(pattern: pattern) }

    func ranges(in text: String, group: Int = 0) -> [NSRange] {
        regex?.matches(in: text, range: text.all).map { $0.range(at: group) }.filter { $0.length > 0 } ?? []
    }

    private static let languages = ["en", "ru", "uk", "de", "fr", "es", "it", "pl", "pt", "nl", "tr", "cs", "ro", "da", "sv", "nb", "fi", "id", "ms"]

    /// Takes the longest word first, so that "mar" does not hide "march".
    private static func words(_ list: [String]) -> String {
        let clean = Set(list.map { $0.lowercased().trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)) }).filter { $0.count > 1 && !$0.contains(where: \.isNumber) }
        return "(?i:" + clean.sorted { ($0.count, $0) > ($1.count, $1) }.map(NSRegularExpression.escapedPattern).joined(separator: "|") + ")(?!\\p{L})"
    }

    private static let calendars: [Calendar] = languages.map {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: $0)
        return calendar
    }
    private static let month = words(calendars.flatMap { $0.monthSymbols + $0.standaloneMonthSymbols + $0.shortMonthSymbols })
    private static let day = words(calendars.flatMap { $0.weekdaySymbols + $0.standaloneWeekdaySymbols }
        + ["среду", "пятницу", "субботу", "середу", "п’ятницю", "п'ятницю", "суботу", "неділю", "środę", "sobotę", "niedzielę"])

    private static let start = #"(?<![\p{L}\d])(?<!\d[.,:/\-])"#
    private static let end = #"(?!\d)(?![.,:/\-]\d)"#
    private static let clock = #"(?:[01]?\d|2[0-4])"#
    private static let join = #"(?:\s*[-–—]\s*|\s+(?i:to|until|till|and|до|по|bis|und|à|et|a|al|alle|e|y|do|i)\s+(?i:las\s+|las\s+)?)"#

    static let dates = [
        // 14 января 2027 года, 14–16 January, 14 de enero de 2027
        Pattern(start + #"(?:\#(day),?\s+(?i:den\s+|the\s+|le\s+)?)?(?:\d{1,2}\.?(?:\#(join)))?\d{1,2}(?:\.|-?(?i:го|е|er|st|nd|rd|th|º|°))?\s*(?i:de\s+|of\s+)?\#(month)\.?(?:,?\s*(?i:de\s+|del\s+)?\d{4}(?!\d)(?:\s*(?i:года|году|год|року|roku|г\.|р\.|r\.))?)?"#),
        // January 14, 2027
        Pattern(start + #"(?<!\d\s)(?:\#(day),?\s+)?\#(month)\.?\s+\d{1,2}(?i:st|nd|rd|th)?(?![\d:.]*\d)(?:,?\s*\d{4}(?!\d))?"#),
        Pattern(start + #"\d{4}-\d{2}-\d{2}"# + end),
        Pattern(start + #"\d{1,2}([./])\s?\d{1,2}\1\s?(?:\d{4}|\d{2})(?:\#(join)\d{1,2}\1\d{1,2}\1(?:\d{4}|\d{2}))?"# + end),
        Pattern(start + #"\d{1,2}-\d{1,2}-\d{4}"# + end),
    ]
    static let weekday = Pattern(#"(?<!\p{L})"# + day)

    static let times: [Pattern] = {
        let suffix = #"\s*(?:(?i:uhr|a\.m\.|p\.m\.|am|pm|o['’]clock)(?!\p{L})|(?i:h)(?:[0-5]\d)?(?![\p{L}\d]))"#
        let part = #"\s*(?i:час(?:а|ов)?\s+|годин[аиі]?\s+)?(?i:утра|дня|вечера|ночи|ранку|вечора|ночі)(?!\p{L})"#
        let value = #"\#(clock)(?:[:.][0-5]\d)?"#
        return [
            // 8–18 Uhr, 8h30, 5 pm, 8 часов утра
            Pattern(start + #"(?:\#(value)(?:\#(suffix))?\#(join))?\#(value)(?:\#(suffix)|\#(part))"#),
            // godz. 8, ore 8.30, a las 8
            Pattern(#"(?<!\p{L})(?i:godz\.|godzin[aęyie]+|ore|(?:a|de) las)\s*\#(value)(?:\#(join)(?i:godz\.\s*|ore\s+)?\#(value))?"# + end),
            // 08:00–18:00, 8:00 до 18:00
            Pattern(start + #"\#(clock):[0-5]\d(?::[0-5]\d)?(?:\#(join)\#(clock):[0-5]\d)?"# + end),
        ]
    }()

    private static let dots = #"\d{1,2}\.\d{2}(?:\#(join)\d{1,2}\.\d{2})?"#
    private static let noUnit = #"(?!\s*(?:[€$£₽₴₾%°]|(?i:руб|грн|zł|eur|usd|gel|km|км|kg|кг|m|м|l|л|мм|mm|cm|см)(?!\p{L})))"#
    /// 14.01 or 8.30. A price, a length and a chapter number are not times.
    static let dotted = Pattern(start + dots + end + noUnit)
    /// Not a group of a phone number such as 01 55.50 14.
    static let dottedAlone = Pattern(#"(?<!\d[ )])"# + start + dots + end + #"(?! ?\d)"# + noUnit)
    static let slashed = Pattern(start + #"\d{2}/\d{2}"# + end)

    private static let digits = #"\+?\(?\d(?:[ \u00A0().\-–/]{0,3}\d)"#
    static let phone = Pattern(#"(?<![\p{L}\d+])(?<!\d[.,:/\-])"# + digits + #"{6,14}(?!\d)"#)
    /// A number after a word such as "tel." can be short.
    static let namedPhone = Pattern(#"(?<!\p{L})(?i:"#
        + #"tel(?:e(?:ph|f)[oó]n[a-zęąo]*|éphone|èfono)?|phone|call|hotline|helpline|infolin[a-z]+|dial|appel(?:er|ez)|llam[ea]r?|chiam(?:are|ate|a)|anrufen|rufnummer|dzwoni[ćj]|dzwoń|"#
        + #"тел(?:ефон[а-яіи]*)?|звон(?:ите|ить|іть)|телефонуйте|дзвон(?:іть|ити)|горяч[а-я]+ лини[а-я]+|гаряч[а-яії]+ ліні[а-яії]+"#
        + #")(?!\p{L})[.:]?\s*(?:(?i:us|on|at|the|number|numer|nr|no|по|за|номер[ау]?|телефон[ау]?|al|le|el|il|au|der|die|pod|numero|número|numéro|n[.°º])[.:]?\s+){0,3}[.:]?\s*("# + digits + #"{2,14})(?!\d)"#)
    static let accountBefore = Pattern(#"(?<!\p{L})(?i:инн|кпп|огрн|бик|єдрпоу|мфо|iban|bic|nip|regon|krs|vat|p\.? ?iva|siret|siren|nif|cif|konto|kontonummer|account|р/с|р/р|рахунок|рахунку|сч[её]та?|№|ref|az|aktenzeichen|договор[а-я]*|договір|договору|заказа?|заявк[аи]|contract|contrat|contrato|contratto|umow[ay]|vertrag|vertragsnummer|order|invoice|rechnung|rechnungsnummer|faktur[ay]|facture|factura|fattura)[.:]?\s*(?i:№|no\.?|nr\.?|n[.°º]|номер|numer|número|numero|numéro|number|nummer)?[.:]?\s*$"#)

    /// The start of a street name with a date in it, such as "ул. 8 Марта".
    static let streetBefore = Pattern(#"(?<!\p{L})(?i:ул\.?|улиц[аеуы]|вул\.?|вулиц[яіюи]|пл\.|площад[ьи]|via|viale|piazza|calle|avenida|avda\.|plaza|rue|avenue|place|ul\.?|ulic[ay]|al\.|aleja|pl\.|plac)\s*(?i:du\s+|del\s+)?$"#)

    static let streets: [Pattern] = {
        let name = #"(?:\p{Lu}[\p{L}’'\-]+|\p{Lu}\.|\d{1,3}(?:-?(?:й|я|го|a|º))?)"#
        let house = #"(?:,?\s*(?:(?i:д|дом|буд|будинок|n|nr|n\.?º|№)\.?\s*)?\d{1,4}(?:\s?[/\-]\s?\d{1,3})?(?:(?:[a-zа-яії]|\s?[A-ZА-ЯІЇ])(?![\p{L}.]))?(?![\d:.]\d)(?!\d))"#
        let extra = #"(?:,?\s*(?i:корп|корпус|к|стр|строение|кв|под)\.?\s*\d{1,4})*"#
        let cyrillic = #"(?i:ул\.|ул|улиц[аеуы]|вул\.|вул|вулиц[яіюи]|пр-т|пр\.|просп\.|проспект[аеуі]?|пер\.|переул(?:ок|ке|ка)|пров\.|провулок|пл\.|площад[ьи]|площ[аіу]|наб\.|набережн[а-яї]+|бул\.|бульвар[аеуі]?|ш\.|шоссе)"#
        let after = #"(?:,?\s*\d{5}\s+\p{Lu}[\p{L}\-]+|,?\s*\d{2}-\d{3}\s+\p{Lu}[\p{L}\-]+)?"#
        let particles = #"(?:(?:de|del|della|dei|delle|di|da|do|la|las|los|le|les|des|du|et|y|i|e|den|der|im|am)\s+|d['’]|l['’])*"#
        let romance = #"(?i:rue|avenue|av\.|boulevard|bd|place|quai|chemin|allée|impasse|route)"#
        return [
            // ул. Садовая, д. 5
            Pattern(#"(?<!\p{L})\#(cyrillic)\s*\#(name)(?:\s+\#(name)){0,3}?\#(house)\#(extra)"#),
            Pattern(#"(?<!\p{L})\#(cyrillic)\s*\p{Lu}[\p{L}’'\-]+(?:\s+\p{Lu}[\p{L}’'\-]+)?"#),
            // Садовая улица, 5
            Pattern(#"(?<!\p{L})\p{Lu}[\p{Ll}\-]+\s+\#(cyrillic)\#(house)\#(extra)"#),
            // Hauptstraße 5, Berliner Straße 5
            Pattern(#"(?<!\p{L})\p{Lu}[\p{L}\-]*\s?(?i:straße|strasse|str\.|weg|platz|allee|gasse|damm|ufer)\s*\d{1,4}\s?(?:[a-z](?!\p{L}))?"# + after),
            // 12 rue de la Paix, 75002 Paris
            Pattern(#"(?<!\d)\d{1,4}\s?(?:bis|ter)?,?\s+\#(romance)\s+\#(particles)\p{Lu}[\p{L}’'\-]*(?:\s+\#(particles)\p{Lu}[\p{L}’'\-]*){0,3}"# + after),
            // Via Roma 5, Calle Mayor, 5, ul. Długa 5
            Pattern(#"(?<!\p{L})(?i:via|viale|piazza|corso|largo|calle|c/|avenida|avda\.|plaza|paseo|ul\.|ul|ulica|ulicy|al\.|aleja|alei|pl\.|plac|placu|os\.|osiedle)\s*(?:\d{1,2}\s+)?\#(particles)\p{Lu}[\p{L}’'\-]*\.?(?:\s+\#(particles)\p{Lu}[\p{L}’'\-]*){0,3}\#(house)"# + after),
            // 25 Main Street
            Pattern(#"(?<!\d)\d{1,5}[A-Za-z]?\s+(?:\p{Lu}[\p{L}’'\-]*\.?\s+){1,4}(?i:street|st|road|rd|avenue|ave|lane|ln|drive|dr|square|sq|boulevard|blvd|highway|hwy|court)(?!\p{L})\.?"#),
        ]
    }()
}

private extension String {
    var all: NSRange { NSRange(startIndex..., in: self) }
    func part(_ range: NSRange) -> String { (self as NSString).substring(with: range) }
    func before(_ range: NSRange) -> String { (self as NSString).substring(to: range.location) }

    /// Replaces the ranges with a mark that no pattern accepts. The positions stay the same.
    func hiding(_ ranges: [NSRange]) -> String {
        let text = NSMutableString(string: self)
        for range in ranges { text.replaceCharacters(in: range, with: String(repeating: "\u{FFFC}", count: range.length)) }
        return text as String
    }
}
