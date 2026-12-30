import Foundation

/// The ordinary index removes pronouns. In a rescue they can change the first action.
enum WaterSearch {
    private static func words(_ text: String) -> [String] {
        text.lowercased().replacingOccurrences(of: "ё", with: "е")
            .split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// Use complete expressions for short reports. Do not let a single shared noun decide the role.
    private static let expressions: [String: String] = {
        var result = [String: String]()
        let ids = WaterSafetySection.allCases.flatMap(\.ids)
        for id in ids {
            for item in SearchTerms.bundled[id, default: [:]].values {
                if let names = item.names { result[words(names).joined(separator: " ")] = id }
            }
            for language in GuidePhrases.bundled.values {
                for phrase in language[id] ?? [] {
                    result[words(phrase.text).joined(separator: " ")] = id
                }
            }
        }
        return result
    }()

    static func match(_ text: String) -> String? {
        let tokens = words(text)
        guard !tokens.isEmpty, tokens.count <= 24 else { return nil }
        let line = tokens.joined(separator: " ")
        if let id = expressions[line] { return id }
        func has(_ stems: String...) -> Bool {
            stems.contains { stem in tokens.contains { $0.hasPrefix(stem) } }
        }
        let ice = has("лед", "льд", "полынь") || tokens.contains("ice")
        let river = !Set(tokens).isDisjoint(with: ["река", "реки", "реке", "реку", "рекой", "рекою", "river", "rivers", "rapids", "downstream"])
            || has("порог", "речк")
        let witness = has("друг", "ребен", "детей", "сын", "доч", "человек", "муж", "жен", "мальчик", "девоч", "рыбак", "брат", "сестр",
                          "friend", "someone", "somebody", "child", "daughter", "person", "brother", "sister", "husband", "wife", "fisherman")
            || !Set(tokens).isDisjoint(with: ["he", "she", "him", "her", "kid", "boy", "girl", "son", "man", "woman", "он", "она", "его", "ее", "их"])
        let myself = tokens.contains("я") || tokens.contains("меня") || tokens.contains("i") || tokens.contains("me")
        let drowning = has("тонет", "тонут", "утон", "drown")
        let water = river || has("бассейн", "озер")
            || !Set(tokens).isDisjoint(with: ["воду", "вода", "воде", "воды", "водой", "море", "моря", "water", "pool", "lake", "sea", "ocean"])
        let selfDrowning = tokens.contains("тону") || line.contains("i am drowning") || line.contains("i m drowning")
        let fellThrough = (" " + line).contains(" я провалил") || (" " + line).contains(" i fell through")
        if !witness && !selfDrowning && !fellThrough && has("собак", "пес", "кошк", "питом", "dog", "puppy", "cat", "pet")
            && (drowning || ((ice || water) && has("упал", "провал", "fell", "struggling"))) {
            return "pet-in-water"
        }
        if (has("машин", "авто", "vehicle") || tokens.contains("car"))
            && (drowning || has("sinking", "submerged") || (ice && has("провал", "through")) || (water && has("упал", "fell", "слетел"))) {
            return "sinking-car"
        }
        if has("переверн", "опрокин", "capsiz", "overturn", "flipped") && has("лодк", "каяк", "байдар", "сап", "boat", "kayak", "canoe") {
            return "capsized-boat"
        }
        if line.contains("за борт") || tokens.contains("overboard") { return myself && !witness ? "self-rescue-water" : "man-overboard" }
        if has("льдин", "floe") && has("оторв", "унос", "дрейф", "откол", "drift", "stranded") { return "drifting-ice" }
        if has("ныр", "прыж", "diving", "dive") && has("ше", "голов", "удар", "neck", "head", "spinal") { return "diving-injury" }
        if drowning || water {
            if has("вытащил", "достал", "вынес", "спасли", "rescued", "resuscitat")
                || (has("pulled") && (tokens.contains("from") || tokens.contains("out")) && !has("current"))
                || (has("дыш", "breath") && has("не", "not", "isnt", "isn", "stopped") && has("утон", "drowned")) {
                return "after-drowning"
            }
            if has("эпилеп", "припад", "судорог", "seizure", "convuls") { return "water-seizure" }
            if has("наглот", "захлебнул", "вдохнул", "кашл", "cough", "inhaled", "swallow") && !has("таблет", "лекарств", "pill", "medicin") { return "drowning-symptoms" }
        }
        if (has("не", "not", "never", "hasn", "didn") && has("выныр", "всплы", "resurfac"))
            || (water && has("исчез", "скрыл", "пропал", "disappear", "vanish")) || line.contains("ушел под воду") {
            return "submerged-person"
        }
        if ice && has("провал", "пролом", "полынь", "through", "broke") {
            return fellThrough || (myself && !witness) ? "ice-self-rescue" : "fell-through-ice"
        }
        if river && has("унос", "унес", "снос", "несет", "тащ", "swept", "carried", "dragged") {
            return witness ? "river-rescue" : "swept-downstream"
        }
        if ice && has("трес", "трещ", "хруст", "crack", "creak") { return water && witness ? "fell-through-ice" : "cracking-ice" }
        if (has("море", "океан", "ocean") || tokens.contains("sea")) && has("тянет", "течени", "унос", "тащит", "current") { return "rip-current" }
        if selfDrowning { return "self-rescue-water" }
        if has("тонет", "тонут") || tokens.contains("drowning") { return "person-in-water" }
        return nil
    }
}
