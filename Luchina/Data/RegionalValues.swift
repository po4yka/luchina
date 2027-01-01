import Foundation

struct ExpirationDay: Codable, Hashable {
    let year: Int
    let month: Int
    let day: Int

    private static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    init(_ date: Date, zone: TimeZone = .current) {
        let calendar = Self.calendar(in: zone)
        year = calendar.component(.year, from: date)
        month = calendar.component(.month, from: date)
        day = calendar.component(.day, from: date)
    }

    init?(year: Int, month: Int, day: Int) {
        guard (1 ... 9999).contains(year), (1 ... 12).contains(month), (1 ... 31).contains(day),
              let date = Self.calendar(in: .gmt).date(from: DateComponents(year: year, month: month, day: day)) else { return nil }
        self.init(date, zone: .gmt)
        guard self.month == month, self.day == day else { return nil }
    }

    init?(lastDayOf month: Int, year: Int) {
        guard let day = [31, 30, 29, 28].lazy.compactMap({ ExpirationDay(year: year, month: month, day: $0) }).first else { return nil }
        self = day
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let legacy = try? container.decode(Date.self) {
            self.init(legacy)
            return
        }
        let values = try container.decode([Int].self)
        guard values.count == 3, let day = Self(year: values[0], month: values[1], day: values[2]) else { throw CocoaError(.fileReadCorruptFile) }
        self = day
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode([year, month, day])
    }

    func date(in zone: TimeZone = .current) -> Date? {
        Self.calendar(in: zone).date(from: DateComponents(year: year, month: month, day: day, hour: 12))
    }

    static let warningDays = 7

    func warningDate(in zone: TimeZone = .current) -> Date? {
        guard let expiry = date(in: zone) else { return nil }
        return Self.calendar(in: zone).date(byAdding: .day, value: 1 - Self.warningDays, to: expiry)
    }

    func inclusiveDays(from date: Date, zone: TimeZone = .current) -> UInt32 {
        let calendar = Self.calendar(in: .gmt)
        guard let start = ExpirationDay(date, zone: zone).date(in: .gmt),
              let end = self.date(in: .gmt),
              let distance = calendar.dateComponents([.day], from: start, to: end).day else { return 0 }
        return UInt32(clamping: distance + 1)
    }
}

extension String {
    func number(in locale: Locale) -> Double? {
        let separator = locale.decimalSeparator ?? "."
        let trimmed = String(trimmingCharacters(in: .whitespacesAndNewlines).map { character -> Character in
            if character == "−" { return "-" }
            guard character.unicodeScalars.count == 1, character.unicodeScalars.first?.properties.numericType == .decimal,
                  let digit = character.wholeNumberValue else { return character }
            return Character(String(digit))
        })
        if separator != ",", trimmed.wholeMatch(of: /[+-]?[1-9][0-9]{0,2},[0-9]{3}/) != nil { return nil }
        let input = trimmed.replacingOccurrences(of: separator, with: ".").replacingOccurrences(of: ",", with: ".")
        guard input.wholeMatch(of: /[+-]?[0-9]+(\.[0-9]+)?/) != nil else { return nil }
        if separator != ".", contains("."), locale.groupingSeparator == ".",
           input.wholeMatch(of: /[+-]?[1-9][0-9]{0,2}\.[0-9]{3}/) != nil { return nil }
        guard let value = Double(input), value.isFinite else { return nil }
        return value
    }

    var internationalPhone: String? {
        let value = trimmingCharacters(in: .whitespaces)
        guard value.first == "+", value.dropFirst().allSatisfy({ "0123456789 ()-".contains($0) }) else { return nil }
        let digits = value.filter(\.isNumber)
        guard (2 ... 15).contains(digits.count), digits.first != "0" else { return nil }
        return "+" + digits
    }
}
