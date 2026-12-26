//! A small search in memory for guides and records of the plan. It writes nothing to the disk.
//!
//! Each word becomes a key in Latin letters. A word in Cyrillic, Georgian or Latin letters then has almost the same key.

use std::collections::HashSet;

/// The input order is the order of entries with the same result.
#[derive(Clone, uniffi::Record)]
pub struct SearchEntry {
    pub id: String,
    pub title: String,
    /// The words for the subject itself. They are stronger than the terms, because many entries can share a term.
    pub names: String,
    /// Words that lead to this entry, in any language.
    pub terms: String,
    pub text: String,
    pub urgent: bool,
    /// The card for each emergency. It comes after the urgent cards with an exact subject and before all others.
    pub general: bool,
}

const QUERY_LIMIT: usize = 200;
const NAME: f32 = 1.2;
const TEXT: f32 = 0.35;
const FORM: f32 = 0.9;
const TYPO: f32 = 0.6;

/// Words without a subject. They are keys, not spellings.
const STOP: &[&str] = &[
    // English
    "a an and are at but by can cannot cant do does for from get has have he her him his how i in is it me my no not of off on or our out she the they this to up was we what when with without you your",
    // Russian and Ukrainian
    "bez bi chto diak do dlia esli est ego ee eto i iak iakso ia ie iz kak koli mene mi mne moi na ne net ni nema o ot pid po pod pri pro pri s sho sto to ti u v vid vin vona vse z za ze zi delat robiti shcho sho",
    // German, French, Spanish, Italian, Polish
    "al auf aus au avec bei ce che chi co come con da das de dei del dem den der des di die dla du e ein eine el en er es est et fur gli ich il im in ist jak jest je kein keine la las le les lo los ma mein mi mit mon na nicht nie no non od ohne on par pas per por pour que qui sans se si sie sin su sul sur the ti u un una und une uno von was wie y z za zu",
    // Georgian
    "da ar ra rogor ras tu aris aks",
];

fn fold(letter: char, out: &mut String) {
    let latin = match letter {
        'a'..='z' | '0'..='9' => return out.push(letter),
        'ä' | 'à' | 'â' | 'á' | 'ã' | 'å' | 'ą' | 'æ' => "a",
        'ç' | 'ć' | 'č' => "c",
        'é' | 'è' | 'ê' | 'ë' | 'ę' | 'ě' => "e",
        'í' | 'ì' | 'î' | 'ï' => "i",
        'ł' => "l",
        'ñ' | 'ń' => "n",
        'ö' | 'ó' | 'ò' | 'ô' | 'õ' | 'ø' | 'œ' => "o",
        'ś' | 'š' | 'ß' => "s",
        'ü' | 'ú' | 'ù' | 'û' => "u",
        'ý' | 'ÿ' => "i",
        'ź' | 'ż' | 'ž' => "z",
        'а' | 'ა' => "a",
        'б' | 'ბ' => "b",
        'в' | 'ვ' => "v",
        'г' | 'ґ' | 'გ' | 'ღ' => "g",
        'д' | 'დ' => "d",
        'е' | 'ё' | 'э' | 'ე' => "e",
        'є' => "ie",
        'ж' | 'з' | 'ზ' | 'ჟ' => "z",
        'и' | 'й' | 'і' | 'ї' | 'ы' | 'ი' | 'ჯ' => "i",
        'к' | 'კ' | 'ქ' | 'ყ' => "k",
        'л' | 'ლ' => "l",
        'м' | 'მ' => "m",
        'н' | 'ნ' => "n",
        'о' | 'ო' => "o",
        'п' | 'პ' | 'ფ' => "p",
        'р' | 'რ' => "r",
        'с' | 'ს' => "s",
        'т' | 'თ' | 'ტ' => "t",
        'у' | 'უ' => "u",
        'ф' => "f",
        'х' | 'ხ' | 'ჰ' => "h",
        'ц' | 'ც' | 'წ' => "ts",
        'ч' | 'ჩ' | 'ჭ' => "ch",
        'ш' | 'щ' | 'შ' => "sh",
        'ძ' => "dz",
        'ю' => "iu",
        'я' => "ia",
        'ь' | 'ъ' => "",
        other => return out.push(other),
    };
    out.push_str(latin);
}

/// Different ways to write one sound in Latin letters. The order is important.
const SOUNDS: [(&str, &str); 14] = [
    ("tsch", "ch"),
    ("shch", "sh"),
    ("sch", "sh"),
    ("kh", "h"),
    ("gh", "g"),
    ("zh", "z"),
    ("ph", "f"),
    ("th", "t"),
    ("ts", "c"),
    ("tz", "c"),
    ("ck", "k"),
    ("x", "h"),
    ("w", "v"),
    ("q", "k"),
];

/// The letters "ä", "ö" and "ü" on a keyboard that does not have them.
const UMLAUTS: [(&str, &str); 3] = [("ae", "a"), ("oe", "o"), ("ue", "u")];

/// `word` has only the letters from `fold`.
fn key(word: &str, is_latin: bool) -> Vec<char> {
    let mut latin = word.replace(['y', 'j'], "i");
    let umlauts = if is_latin { &UMLAUTS[..] } else { &[] };
    for (from, to) in SOUNDS.iter().chain(umlauts) {
        if latin.contains(from) {
            latin = latin.replace(from, to);
        }
    }
    let mut key: Vec<char> = latin.chars().collect();
    // A number keeps its equal digits.
    key.dedup_by(|a, b| a == b && !a.is_numeric());
    key
}

fn keys(text: &str) -> Vec<Vec<char>> {
    let mut words = Vec::new();
    let mut word = String::new();
    let mut is_latin = true;
    for letter in text.chars().flat_map(char::to_lowercase).chain([' ']) {
        match letter {
            // Accents as separate characters, and the signs inside a word.
            '\u{300}'..='\u{36f}' | '\'' | '’' | 'ʼ' | '`' | '´' => {}
            _ if letter.is_alphanumeric() => {
                is_latin &= letter < '\u{250}';
                fold(letter, &mut word);
            }
            _ if word.is_empty() => {}
            _ => {
                words.push(key(&word, is_latin));
                word.clear();
                is_latin = true;
            }
        }
    }
    words
}

/// Changes that make `a` equal to `b` or to a start of `b` with at most `rest` more letters.
fn distance(a: &[char], b: &[char], rest: usize) -> usize {
    let mut before: Vec<usize> = Vec::new();
    let mut last: Vec<usize> = (0..=b.len()).collect();
    for i in 1..=a.len() {
        let mut row = vec![i];
        for j in 1..=b.len() {
            let mut best = (last[j] + 1)
                .min(row[j - 1] + 1)
                .min(last[j - 1] + usize::from(a[i - 1] != b[j - 1]));
            if i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] {
                best = best.min(before[j - 2] + 1);
            }
            row.push(best);
        }
        before = std::mem::replace(&mut last, row);
    }
    let from = b.len().saturating_sub(rest);
    last[from..].iter().copied().min().unwrap_or(usize::MAX)
}

/// How well a word of the query agrees with a word of an entry. Zero means that it does not.
fn quality(query: &[char], word: &[char], typing: bool, typos: bool) -> f32 {
    if query == word {
        return 1.;
    }
    let shorter = query.len().min(word.len());
    let longer = query.len().max(word.len());
    // The start of a word that the user still writes.
    let is_start = typing && shorter > 1 && word.starts_with(query);
    if query.iter().chain(word).any(|c| c.is_numeric()) {
        return if is_start { FORM } else { 0. };
    }
    let common = query.iter().zip(word).take_while(|(a, b)| a == b).count();
    // The endings of a longer word are longer.
    let ending = (longer / 3).max(3);
    if is_start && common > 2 || common > 3 && longer - common <= ending && common * 5 >= longer * 3
    {
        return FORM;
    }
    // The last part of a compound tells the subject, for example in "Pilzvergiftung".
    if typos && word.len() > 5 && query.ends_with(word) {
        return FORM;
    }
    // A short word can have another vowel at its end, for example in "вода" and "воду".
    let vowel = |word: &[char]| word.last().is_some_and(|c| "aeiou".contains(*c));
    if common == 3 && longer == 4 && shorter == 4 && vowel(query) && vowel(word) {
        return FORM;
    }
    let near = |a: char, b: char| {
        // One sound with two usual spellings.
        a == b
            || ["ao", "ei", "gh", "uv", "sz"]
                .iter()
                .any(|pair| pair.contains(a) && pair.contains(b))
    };
    // Some languages do not speak the first "h".
    let is_silent = |a: &[char], b: &[char]| a[0] == 'h' && b.first() == a.get(1);
    if !typos
        || shorter < 4
        || !(near(query[0], word[0]) || is_silent(query, word) || is_silent(word, query))
    {
        return 0.;
    }
    let allowed = if shorter < 9 { 1 } else { 2 };
    // Four letters are too few for a changed letter. Only a missing one is an error.
    if shorter == 4 && longer != 5 {
        return 0.;
    }
    // A word can have an error and another ending.
    let ending = if shorter > 5 { 3 } else { 0 };
    if distance(query, word, ending) <= allowed || distance(word, query, ending) <= allowed {
        return TYPO;
    }
    0.
}

struct Card {
    id: String,
    title: Vec<Vec<char>>,
    names: Vec<Vec<char>>,
    terms: Vec<Vec<char>>,
    text: Vec<Vec<char>>,
    urgent: bool,
    general: bool,
}

struct Match {
    /// The match in the names, the title or the terms.
    subject: f32,
    is_title: bool,
    score: f32,
}

impl Card {
    fn find(&self, word: &[char], typing: bool) -> Match {
        let best = |words: &[Vec<char>], typos| {
            words
                .iter()
                .map(|w| quality(word, w, typing, typos))
                .fold(0., f32::max)
        };
        // Another form of the word is as good as the word, so the input order decides.
        let level = |quality: f32| if quality > TYPO { 1. } else { quality };
        let title = level(best(&self.title, true));
        let names = level(best(&self.names, true)) * NAME;
        let subject = title.max(names).max(level(best(&self.terms, true)));
        let score = if subject > 0. {
            subject
        } else {
            best(&self.text, false) * TEXT
        };
        Match {
            subject,
            is_title: title > 0.,
            score,
        }
    }
}

#[derive(uniffi::Object)]
pub struct SearchIndex {
    cards: Vec<Card>,
    stop: HashSet<Vec<char>>,
}

#[uniffi::export]
impl SearchIndex {
    #[uniffi::constructor]
    pub fn new(entries: Vec<SearchEntry>) -> Self {
        let unique = |text: &str| {
            let mut words = keys(text);
            words.sort_unstable();
            words.dedup();
            words
        };
        let cards = entries
            .into_iter()
            .map(|entry| Card {
                title: unique(&entry.title),
                names: unique(&entry.names),
                terms: unique(&entry.terms),
                text: unique(&entry.text),
                id: entry.id,
                urgent: entry.urgent,
                general: entry.general,
            })
            .collect();
        let stop = STOP.iter().flat_map(|words| keys(words)).collect();
        Self { cards, stop }
    }

    /// The IDs of the entries, best first. The last word can be incomplete.
    pub fn search(&self, query: &str) -> Vec<String> {
        let query: String = query.chars().take(QUERY_LIMIT).collect();
        let typing = query.chars().next_back().is_some_and(char::is_alphanumeric);
        let mut words = keys(&query);
        let last = words.last().cloned();
        if !words.iter().all(|word| self.stop.contains(word)) {
            words.retain(|word| !self.stop.contains(word));
        }
        let mut subject = vec![0f32; self.cards.len()];
        let mut score = vec![0f32; self.cards.len()];
        let mut found = vec![0f32; self.cards.len()];
        let mut in_title = vec![0; self.cards.len()];
        let (mut total, mut known) = (0., 0);
        for word in &words {
            let typing = typing && Some(word) == last.as_ref();
            let matches: Vec<Match> = self
                .cards
                .iter()
                .map(|card| card.find(word, typing))
                .collect();
            let count = matches.iter().filter(|m| m.score > 0.).count();
            if count == 0 {
                continue;
            }
            // A rare word tells more about the subject.
            let weight = (1. + self.cards.len() as f32 / count as f32).ln();
            total += weight;
            known += 1;
            for (index, m) in matches.iter().enumerate() {
                subject[index] += weight * m.subject;
                score[index] += weight * m.score;
                found[index] += if m.score > 0. { weight } else { 0. };
                in_title[index] += usize::from(m.is_title);
            }
        }
        // The complete query is the title.
        for index in 0..self.cards.len() {
            if known > 1 && in_title[index] == known {
                subject[index] *= NAME;
                score[index] *= NAME;
            }
        }
        let best = (0..self.cards.len())
            .filter(|&index| !self.cards[index].general)
            .map(|index| subject[index])
            .fold(0., f32::max);
        let mut hits: Vec<(u8, f32, usize)> = (0..self.cards.len())
            .filter(|&index| score[index] > 0.)
            .filter_map(|index| {
                let card = &self.cards[index];
                let is_urgent = (card.urgent || card.general) && subject[index] > 0.;
                // An entry with the name of the subject comes before an urgent entry with only a term.
                let level = if is_urgent && subject[index] >= best * 0.85 {
                    u8::from(card.general)
                } else {
                    2
                };
                // Another entry must have more than half of the known words.
                (is_urgent || found[index] > total * 0.5).then_some((level, score[index], index))
            })
            .collect();
        hits.sort_by(|a, b| a.0.cmp(&b.0).then(b.1.total_cmp(&a.1)).then(a.2.cmp(&b.2)));
        hits.into_iter()
            .map(|hit| self.cards[hit.2].id.clone())
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn entry(id: &str, title: &str, terms: &str, urgent: bool) -> SearchEntry {
        SearchEntry {
            id: id.into(),
            title: title.into(),
            // The first term is the name.
            names: terms.split(' ').next().unwrap_or("").into(),
            terms: terms.into(),
            text: String::new(),
            urgent,
            general: id == "call",
        }
    }

    fn index() -> SearchIndex {
        let mut water = entry(
            "water",
            "Как сделать воду безопаснее",
            "вода кипятить фильтр",
            false,
        );
        water.text = "Прокипятите воду. Дайте ей остыть.".into();
        SearchIndex::new(vec![
            entry(
                "call",
                "Экстренный вызов",
                "пожар кровотечение помощь 112",
                true,
            ),
            entry(
                "bleeding",
                "Сильное кровотечение",
                "кровь рана жгут Blutung სისხლდენა",
                true,
            ),
            entry("fire", "Пожар дома", "огонь дым горит Feuer ხანძარი", true),
            entry("burns", "Ожоги", "ожог кипяток огонь", false),
            water,
        ])
    }

    #[test]
    fn urgent_card_comes_first_and_the_general_card_after_it() {
        assert_eq!(index().search("кровотечение"), ["bleeding", "call"]);
        assert_eq!(index().search("ПОЖАР!"), ["fire", "call"]);
        // The terms of both cards have the word.
        assert_eq!(index().search("огонь"), ["fire", "burns"]);
        // Only this title has the word, so an urgent card with a weaker match is not first.
        assert_eq!(index().search("воду")[0], "water");
    }

    #[test]
    fn spelling_forms_and_writing_systems() {
        for query in [
            "кровотечения",
            "кровотичение",
            "кравотечение",
            "крвотечение",
            "krovotechenie",
            "krovotecheniye",
            "Blutungen",
            "blutng",
            "სისხლდენის",
            "siskhldena",
            "sisxldena",
            "у меня сильное кровотечение что делать",
            "кровотеч",
            "krovot",
        ] {
            assert_eq!(
                index().search(query).first().map(String::as_str),
                Some("bleeding"),
                "{query}"
            );
        }
        for query in [
            "пожары",
            "pozhar",
            "požar",
            "ხანძარია",
            "khandzari",
            "xandzari",
            "Feür",
        ] {
            assert_eq!(
                index().search(query).first().map(String::as_str),
                Some("fire"),
                "{query}"
            );
        }
    }

    #[test]
    fn other_words_find_nothing() {
        for query in [
            "",
            " ",
            "?!",
            "что делать",
            "дозировка",
            "библиотека",
            "концерт",
            "1122",
            "😀",
        ] {
            assert!(
                index().search(query).is_empty(),
                "{query}: {:?}",
                index().search(query)
            );
        }
        assert_eq!(index().search("112"), ["call"]);
    }

    #[test]
    fn a_word_in_the_text_is_weaker_than_the_subject() {
        assert_eq!(index().search("остыть"), ["water"]);
        assert_eq!(index().search("кипяток")[0], "burns");
    }

    #[test]
    fn composed_and_separate_accents_are_equal() {
        assert_eq!(
            keys("Йод ёлка Überdosis"),
            keys("И\u{306}од е\u{308}лка U\u{308}berdosis")
        );
        assert_eq!(
            keys("п’ять п'ять"),
            [key("piat", false), key("piat", false)]
        );
    }

    proptest::proptest! {
        #[test]
        fn any_text_is_safe(query in "\\PC{0,40}", text in "\\PC{0,40}") {
            let mut card = entry("a", &text, &text, true);
            card.text = text.clone();
            SearchIndex::new(vec![card]).search(&query);
        }
    }
}
