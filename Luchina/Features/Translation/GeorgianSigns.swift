import Foundation

enum GeorgianSigns {
    private static let labels: [String: (ru: String, en: String)] = [
        "თბილისი": ("Тбилиси", "Tbilisi"), "ბათუმი": ("Батуми", "Batumi"), "ქუთაისი": ("Кутаиси", "Kutaisi"),
        "გორი": ("Гори", "Gori"), "ზუგდიდი": ("Зугдиди", "Zugdidi"), "რუსთავი": ("Рустави", "Rustavi"),
        "შესასვლელი": ("Вход", "Entrance"), "გასასვლელი": ("Выход", "Exit"), "სათადარიგო გასასვლელი": ("Запасной выход", "Emergency exit"),
        "ბაქანი": ("Платформа", "Platform"), "რეისი": ("Рейс", "Flight"), "ავტობუსი": ("Автобус", "Bus"),
        "მატარებელი": ("Поезд", "Train"), "გაჩერება": ("Остановка", "Stop"), "სადგური": ("Станция", "Station"),
        "მენიუ": ("Меню", "Menu"), "პური": ("Хлеб", "Bread"), "რძე": ("Молоко", "Milk"),
        "ყავა": ("Кофе", "Coffee"), "ჩაი": ("Чай", "Tea"), "ფასი": ("Цена", "Price"), "ხაჭაპური": ("Хачапури", "Khachapuri"),
        "შემადგენლობა": ("Состав", "Ingredients"), "წონა": ("Вес", "Weight"), "ვადა": ("Срок", "Term"),
        "გამგზავრება": ("Отправление", "Departure"), "ჩამოსვლა": ("Прибытие", "Arrival"),
        "მეტრო": ("Метро", "Metro"), "აეროპორტი": ("Аэропорт", "Airport"), "აფთიაქი": ("Аптека", "Pharmacy"),
        "პოლიცია": ("Полиция", "Police"), "საავადმყოფო": ("Больница", "Hospital"), "თავშესაფარი": ("Укрытие", "Shelter"),
        "ყურადღება": ("Внимание", "Attention"), "საფრთხე": ("Опасность", "Danger"), "ევაკუაცია": ("Эвакуация", "Evacuation"),
        "შესვლა აკრძალულია": ("Вход запрещён", "No entry"), "არ შეხვიდეთ": ("Не входите", "Do not enter"),
        "არ შეხვიდეთ შენობაში": ("Не входите в здание", "Do not enter the building"),
        "გზა დაკეტილია": ("Дорога закрыта", "Road closed"), "დაკეტილია": ("Закрыто", "Closed"),
        "გახსნილია": ("Открыто", "Open"), "წყალი": ("Вода", "Water"), "სასმელი წყალი": ("Питьевая вода", "Drinking water")
    ]

    static func camera(_ text: String, target: String) -> String? {
        if let exact = match(text, target: target) { return exact }
        let parts = text.split(whereSeparator: \.isWhitespace)
        guard let offset = parts.firstIndex(where: { $0.first?.isNumber == true }), offset > 0 else { return nil }
        let suffix = parts[offset...].joined(separator: " ")
        guard suffix.allSatisfy({ $0.isNumber || " :.,–-₾%€$".contains($0) }),
              let translated = match(parts[..<offset].joined(separator: " "), target: target) else { return nil }
        return translated + " " + suffix
    }

    static func match(_ text: String, target: String) -> String? {
        guard target == "ru" || target == "en" else { return nil }
        let original = text.trimmed.lowercased()
        let book = Phrasebook.bundled
        if let phrase = book.phrases.first(where: { book.text($0, in: "ka")?.lowercased() == original }) {
            return book.text(phrase, in: target)
        }
        let body = original.trimmingCharacters(in: CharacterSet(charactersIn: ".!"))
        guard original.hasPrefix(body), !body.isEmpty else { return nil }
        let parts = body.split(whereSeparator: \.isWhitespace)
        let number = parts.last.flatMap { $0.allSatisfy(\.isNumber) ? String($0) : nil }
        let key = parts.dropLast(number == nil ? 0 : 1).joined(separator: " ")
        guard let item = labels[key] else { return nil }
        return (target == "ru" ? item.ru : item.en) + (number.map { " " + $0 } ?? "") + original.dropFirst(body.count)
    }
}
