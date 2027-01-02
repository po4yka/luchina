import SwiftUI

struct TranslationChecks: View {
    @Environment(\.appLocale) private var app
    let source: String
    let result: String

    static func differences(_ source: String, _ result: String) -> [String] {
        let groups = [
            ["არ", "არა", "ნუ", "ვერ", "არასოდეს", "не", "нет", "нельзя", "никогда", "no", "not", "never", "don't", "cannot", "can't", "without", "без", "გარეშე"],
            ["₾", "ლარი", "ლარის", "lari", "gel", "лари"], ["$", "usd", "დოლარი", "доллар", "dollars"],
            ["€", "eur", "евро", "ევრო", "euro"], ["%", "percent", "პროცენტი", "процентов"],
            ["km", "კმ", "км", "kilometers", "километров"], ["m", "მ", "метров", "м", "meters"],
            ["kg", "კგ", "кг", "kilograms", "килограммов"], ["°c", "℃"],
            ["შეხვიდეთ", "შესვლა", "enter", "entry", "вход", "войдите", "входите"],
            ["ევაკუაცია", "эвакуация", "эвакуации", "evacuation", "evacuate"],
            ["დაკეტილია", "closed", "закрыта", "закрыто", "закрыт"],
            ["გასასვლელი", "გასასვლელთან", "выход", "выхода", "exit", "gate"],
            ["ბაქანი", "ბაქნიდან", "platform", "платформа", "платформы", "путь"],
            ["ქუჩა", "ქუჩაზე", "ул", "улица", "улице", "street", "st"],
            ["თბილისი", "თბილისში", "თბილისის", "თბილისიდან", "tbilisi", "тбилиси"],
            ["ბათუმი", "ბათუმში", "ბათუმის", "батуми", "batumi"],
            ["ქუთაისი", "ქუთაისში", "кутаиси", "kutaisi"], ["რუსთაველი", "რუსთაველის", "руставели", "rustaveli"]
        ]
        func facts(_ text: String) -> [(String, String)] {
            let normalized = text.lowercased().replacingOccurrences(of: "’", with: "'")
            let words = normalized.matches(of: /\d+(?:[:.,\/-]\d+)*|[\p{L}]+(?:'[\p{L}]+)?|°c|[₾$€%℃]/)
            var values: [(String, String)] = []
            for word in words {
                let token = String(word.output)
                if token.first?.isNumber == true {
                    values.append((token.replacingOccurrences(of: ",", with: "."), token))
                } else if let index = groups.firstIndex(where: { $0.contains(token) }) {
                    values.append(("#\(index)", token))
                }
            }
            for match in text.matches(of: /\b(?:[A-ZА-Я]{2,}\d*|[A-ZА-Я][a-zа-я]+\s+[A-ZА-Я][a-zа-я]+)\b/) {
                values.append((String(match.output).lowercased(), String(match.output)))
            }
            return values
        }
        let original = facts(source)
        let translation = facts(result)
        guard original.map(\.0) != translation.map(\.0) else { return [] }
        var seen = Set<String>()
        return (original + translation).map(\.1).filter { seen.insert($0).inserted }
    }

    var body: some View {
        if source.unicodeScalars.contains(where: { (0x10A0 ... 0x10FF).contains($0.value) || (0x1C90 ... 0x1CBF).contains($0.value) }) {
            Text(app.text("The translation can change or omit instructions. Check the original.", table: "Travel"))
                .font(.callout.weight(.medium)).accessibilityIdentifier("translation.instructions")
        }
        let values = Self.differences(source, result)
        if !values.isEmpty {
            Label(app.text("Compare with the original", table: "Travel") + " · " + values.joined(separator: " · "),
                  systemImage: "exclamationmark.triangle.fill")
                .font(.callout.weight(.medium)).foregroundStyle(.orange)
                .textSelection(.enabled).accessibilityIdentifier("translation.differences")
        }
    }
}
