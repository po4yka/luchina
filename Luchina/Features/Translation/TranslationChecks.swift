import SwiftUI

struct TranslationChecks: View {
    @Environment(\.appLocale) private var app
    let source: String
    let result: String

    static func differences(_ source: String, _ result: String) -> [String] {
        let groups = [
            ["აკრძალულია", "აკრძალული", "запрещено", "запрещён", "запрещена", "prohibited", "forbidden", "არ", "არა", "ნუ", "ვერ", "არასოდეს", "не", "нет", "нельзя", "никогда", "no", "not", "never", "don't", "cannot", "can't", "without", "без", "გარეშე"],
            ["₾", "ლარია", "ლარი", "ლარის", "lari", "gel", "лари"], ["$", "usd", "დოლარი", "доллар", "dollars"],
            ["€", "eur", "евро", "ევრო", "euro"], ["%", "percent", "პროცენტი", "процентов"],
            ["km", "კმ", "км", "kilometers", "километров"], ["m", "მ", "метров", "м", "meters"],
            ["kg", "კგ", "кг", "kilograms", "килограммов"], ["°c", "℃"],
            ["დარჩით", "დარჩეთ", "stay", "remain", "оставайтесь", "останьтесь"],
            ["დატოვეთ", "დატოვოთ", "გადით", "leave", "выходите", "выйдите", "покиньте", "покидайте"],
            ["იანვარი", "იანვარს", "января", "january"], ["თებერვალი", "თებერვალს", "февраля", "february"],
            ["მარტი", "მარტს", "марта", "march"], ["აპრილი", "აპრილს", "апреля", "april"],
            ["მაისი", "მაისს", "მაისამდე", "мая", "may"], ["ივნისი", "ივნისს", "июня", "june"],
            ["ივლისი", "ივლისს", "июля", "july"], ["აგვისტო", "აგვისტოს", "августа", "august"],
            ["სექტემბერი", "სექტემბერს", "сентября", "september"], ["ოქტომბერი", "ოქტომბერს", "октября", "october"],
            ["ნოემბერი", "ნოემბერს", "ноября", "november"], ["დეკემბერი", "დეკემბერს", "декабря", "december"],
            ["შედით", "შესასვლელი", "entrance", "შეხვიდეთ", "შესვლა", "enter", "entry", "вход", "войдите", "входите"],
            ["ევაკუაცია", "эвакуация", "эвакуации", "evacuation", "evacuate"],
            ["დაკეტილია", "closed", "закрыта", "закрыто", "закрыт"],
            ["გასასვლელიდან", "გასასვლელი", "გასასვლელთან", "выход", "выхода", "exit", "gate"],
            ["ბაქანი", "ბაქნიდან", "platform", "платформа", "платформы", "путь"],
            ["ქუჩა", "ქუჩაზე", "ул", "улица", "улице", "street", "st"],
            ["თბილისი", "თბილისში", "თბილისის", "თბილისიდან", "tbilisi", "тбилиси"],
            ["ბათუმი", "ბათუმში", "ბათუმის", "батуми", "batumi"],
            ["ქუთაისი", "ქუთაისში", "кутаиси", "kutaisi"], ["რუსთაველი", "რუსთაველის", "руставели", "rustaveli"]
        ]
        func facts(_ text: String) -> [(String, String)] {
            let normalized = text.lowercased().replacingOccurrences(of: "’", with: "'")
            let clock = normalized.replacing(/\b(\d{1,2}):([0-5]\d)(?:\s*([ap])\.?m\.?)?(?!\d)/) { match in
                guard let hour = Int(match.1) else { return String(match.0) }
                if let period = match.3 {
                    guard (1...12).contains(hour) else { return String(match.0) }
                    return String(format: "%02d:", hour % 12 + (period == "p" ? 12 : 0)) + String(match.2)
                }
                return String(format: "%02d:", hour) + String(match.2)
            }
            let words = clock.matches(of: /\d+(?:[:.,\/-]\d+)*|[\p{L}]+(?:'[\p{L}]+)?|°c|[₾$€%℃]/)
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
                let name = String(match.output)
                if ["AM", "PM", "GEL", "USD", "EUR"].contains(name) { continue }
                values.append((name.lowercased(), name))
            }
            return values
        }
        let original = facts(source)
        let translation = facts(result)
        guard original.map(\.0) != translation.map(\.0) else { return [] }
        var seen = Set<String>()
        var changed = [String]()
        for index in 0..<max(original.count, translation.count) {
            let a = original.indices.contains(index) ? original[index] : nil
            let b = translation.indices.contains(index) ? translation[index] : nil
            if a?.0 != b?.0 { changed += [a?.1, b?.1].compactMap(\.self) }
        }
        return changed.filter { seen.insert($0).inserted }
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
