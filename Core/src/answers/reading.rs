use super::{LISTS, Passage, addresses_a_model, is_same, keys, names};

const MONTHS: [&str; 12] = [
    "january январь января январе",
    "february февраль февраля феврале",
    "march март марта марте",
    "april апрель апреля апреле",
    "may май мая мае",
    "june июнь июня июне",
    "july июль июля июле",
    "august август августа августе",
    "september сентябрь сентября сентябре",
    "october октябрь октября октябре",
    "november ноябрь ноября ноябре",
    "december декабрь декабря декабре",
];

fn month(word: &str) -> Option<usize> {
    MONTHS
        .iter()
        .position(|names| names.split_whitespace().any(|name| name == word))
}

fn in_season(wanted: usize, text: &[&str]) -> bool {
    text.windows(3).any(|range| {
        let (Some(first), Some(last)) = (month(range[0]), month(range[2])) else {
            return false;
        };
        matches!(range[1], "through" | "to" | "по" | "до")
            && (wanted + 12 - first) % 12 <= (last + 12 - first) % 12
    })
}

fn equivalents(word: &str) -> &'static str {
    match word {
        "buy" | "purchase" => "sell sells sold selling",
        "купить" | "куплю" | "покупать" => "продают продается продаются продаёт",
        "borrow" => "lend lends loans",
        "дают" | "взять" | "брать" => "выдает выдаёт выдают выдачи",
        "pay" | "price" | "fare" | "cost" => "free costs cost fee fare price",
        "платят" | "платить" | "цена" | "стоимость" => {
            "бесплатно бесплатный стоит стоят"
        }
        "kid" | "kids" => "child children",
        "ride" | "rides" => "travel travels",
        "depart" | "departs" | "departure" => "leave leaves departs departure",
        "уходит" | "отправляется" => "отходит отправление",
        "fit" | "capacity" => "places spaces holds seats",
        "помещается" | "вместимость" => "места мест место вмещает",
        "broadcast" | "broadcasts" | "air" => "sends airs broadcasts transmits",
        "передают" => "передает передаёт транслирует",
        "closing" | "close" => "closes closing",
        "opening" | "open" => "opens opening",
        "lorry" | "lorries" => "truck trucks",
        "allowed" | "permitted" => "allowed permitted prohibited forbidden closed banned",
        "пускают" | "разрешены" => "запрещен запрещены закрыт закрыта разрешены",
        "drive" | "driving" => "cross drive driving",
        "развести" | "разводить" => "запрещены разрешены",
        "карта" | "карту" => "карты карт",
        "дням" => "дни",
        "грузовики" => "грузовиков",
        "frequency" => "khz mhz ghz hz",
        "радио" => "радиостанция",
        "работает" => "открыта закрывается передает передаёт",
        _ => "",
    }
}

fn priced_item(word: &str, terms: &[&str]) -> bool {
    let Some(stem) = word.strip_suffix('а') else {
        return false;
    };
    let chars: Vec<_> = stem.chars().collect();
    if chars.len() < 5 {
        return false;
    }
    terms.iter().any(|term| {
        let other: Vec<_> = term.chars().collect();
        chars.len() == other.len()
            && chars[0] == other[0]
            && super::distance(&chars, &other, 0) <= 1
    })
}

fn matches(question: &str, passage: &Passage, language: &str) -> bool {
    let lists = LISTS.get(language);
    let names = names(question);
    let lower = question.to_lowercase();
    let query: Vec<_> = lower
        .split(|c: char| !c.is_alphanumeric())
        .filter(|w| !w.is_empty())
        .collect();
    let source = format!("{} {}", passage.context, passage.text);
    let source = source.to_lowercase();
    let terms: Vec<_> = source
        .split(|c: char| !c.is_alphanumeric())
        .filter(|w| !w.is_empty())
        .collect();
    let source_keys = keys(&source);
    let has = |choices: &str| choices.split_whitespace().any(|w| terms.contains(&w));
    let asks = |choices: &str| choices.split_whitespace().any(|w| query.contains(&w));
    let clock = has("noon midnight полдень полночь утра вечера")
        || source.as_bytes().windows(4).any(|w| {
            w[0].is_ascii_digit() && w[1] == b':' && w[2..].iter().all(u8::is_ascii_digit)
        });
    let count = terms.iter().any(|w| w.chars().all(char::is_numeric))
        || has(
            "one two three four five six seven eight nine ten один два две три четыре пять шесть семь восемь девять десять",
        );
    let weekday = has(
        "monday tuesday wednesday thursday friday saturday sunday daily понедельник понедельникам вторник вторникам среду средам четверг четвергам пятницу пятницам субботу субботам воскресенье воскресеньям ежедневно",
    );
    if asks("old age deep depth why почему глубина возраст")
        || (asks("time hour скольки часу") || lower.contains("во сколько")) && !clock
        || asks("day weekday день дням") && !weekday
        || asks("many number количество") && !count
        || asks("long") && !has("minute minutes hours days weeks months years")
    {
        return false;
    }
    let mut anchor = false;
    let mut relation = (lower.contains("во сколько") || asks("time hour")) && clock
        || asks("day weekday день дням") && weekday
        || asks("many number количество") && count;
    for &word in &query {
        let token = keys(word);
        let [key] = token.as_slice() else {
            return false;
        };
        if lists.stop.contains(key) {
            continue;
        }
        if let Some(m) = month(word) {
            if !terms.contains(&word) && !in_season(m, &terms) {
                return false;
            }
            relation = true;
            continue;
        }
        if names.contains(key) || word.chars().any(char::is_numeric) {
            if !terms.contains(&word) {
                return false;
            }
            anchor = true;
        } else if terms.contains(&word)
            || language == "ru"
                && asks("цена стоимость")
                && has("стоит стоят цена стоимость")
                && priced_item(word, &terms)
            || match word {
                "погода" => has("погоды"),
                "рыночный" => has("рынок рынке"),
                "костёр" | "костер" => has("костры"),
                _ => false,
            }
        {
            anchor = true;
        } else if has(equivalents(word))
            || match word {
                "time" | "hour" | "часу" | "скольки" => clock,
                "day" | "weekday" | "день" | "дням" => weekday,
                "number" | "количество" => count,
                "котором" => asks("часу") && clock,
                "night" => has("only") && has("daylight daytime"),
                "ночью" => has("только") && has("днем днём"),
                "boat" => asks("ferry") && has("ferry"),
                "use" => asks("frequency") && has("mhz khz hz ghz"),
                "over" => asks("drive") && has("cross"),
                _ => false,
            }
        {
            relation = true;
        } else if is_same(key, &source_keys)
            || word.len() >= 3 && terms.contains(&format!("{word}s").as_str())
        {
            anchor = true;
        } else {
            return false;
        }
    }
    anchor && relation && !addresses_a_model(&source)
}

#[uniffi::export]
pub fn book_matches(question: &str, passages: Vec<Passage>, language: &str) -> Vec<u32> {
    if !matches!(language, "en" | "ru") {
        return Vec::new();
    }
    passages
        .iter()
        .enumerate()
        .filter(|(_, p)| p.language.as_deref() == Some(language) && matches(question, p, language))
        .map(|(index, _)| index as u32)
        .collect()
}
