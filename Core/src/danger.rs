//! Descriptions of danger without its name: "the little one sipped drain cleaner" has no word such as "poisoning".

use crate::search::words;
use std::{collections::BTreeSet, sync::LazyLock};

/// More characters than a question can have, so a long text has a limit here too.
const LIMIT: usize = 400;

/// Some words with the same use in a description. `word-` is the start of a word, and `two_words` stand together.
type Part = &'static [&'static str];
/// The guide, and the parts that a text must have, in each order.
type Case = (&'static str, &'static [Part]);

mod english;
mod russian;

/// A part that starts with this must not be in the text.
const WITHOUT: &str = "!";

struct Description {
    guide: &'static str,
    parts: Vec<Vec<Term>>,
    without: Vec<Term>,
}

/// A word as it is in the text, and its key. The search words lose letters: "съел" and "сел" are equal there.
struct Word {
    letters: String,
    key: Vec<char>,
    is_latin: bool,
}

fn written(text: &str) -> Vec<Word> {
    let is_sign = |letter: char| "'’‘ʼ`´".contains(letter);
    text.to_lowercase()
        .replace('ё', "е")
        .split(|letter: char| !letter.is_alphanumeric() && !is_sign(letter))
        .filter_map(|word| {
            let letters: String = word.chars().filter(|letter| !is_sign(*letter)).collect();
            let (key, _, is_latin) = words(&letters).pop()?;
            Some(Word {
                letters,
                key,
                is_latin,
            })
        })
        .collect()
}

/// The words of a term.
struct Term {
    words: Vec<Word>,
    is_start: bool,
    /// The Latin key makes a Russian word and its transliteration equal, so it is only for Russian in Latin letters.
    /// For other texts the letters count: "съел" and "сел", or "lie" and "lye", have the same key.
    by_key: bool,
}

impl Term {
    fn new(text: &str, by_key: bool) -> Self {
        Self {
            words: written(&text.replace(['_', '-'], " ")),
            is_start: text.ends_with('-'),
            by_key,
        }
    }

    fn is_word(&self, index: usize, word: &Word) -> bool {
        let known = &self.words[index];
        let is_start = self.is_start && index == self.words.len() - 1;
        if self.by_key && word.is_latin {
            word.key == known.key || is_start && word.key.starts_with(&known.key)
        } else {
            word.letters == known.letters || is_start && word.letters.starts_with(&known.letters)
        }
    }

    /// The places of the term in the text. Between two words of a term, the text can have one more, but not a negation:
    /// "do not want to live" and "do not really want to live", but not "is on her" in "is not on her".
    fn places<'a>(&'a self, text: &'a [Word]) -> impl Iterator<Item = usize> + 'a {
        (0..text.len()).filter(|first| {
            let mut place = *first;
            self.is_word(0, &text[place])
                && (1..self.words.len()).all(|index| {
                    let is_next =
                        |next: usize| text.get(next).is_some_and(|word| self.is_word(index, word));
                    let is_negation = text
                        .get(place + 1)
                        .is_some_and(|word| NEGATIONS.contains(&word.letters.as_str()));
                    place += if is_next(place + 1) {
                        1
                    } else if !is_negation && is_next(place + 2) {
                        2
                    } else {
                        return false;
                    };
                    true
                })
        })
    }
}

const NEGATIONS: &[&str] = &["not", "never", "no", "не", "ни", "нет"];

/// These guides are about life in the next minutes, so the form of the question does not count.
const ALWAYS: &[&str] = &[
    "poisoning",
    "swallowed-battery-magnet",
    "opioid-overdose",
    "chemical-indoors",
    "carbon-monoxide",
    "camping-carbon-monoxide",
    "suicidal-thoughts",
    "suicide-concern",
    "suicide-risk",
    "self-harm-risk",
    "allergic-reaction",
    "asthma-attack",
    "difficulty-breathing",
    "drowning-symptoms",
    "choking",
    "cpr-child",
    "child-danger",
    "newborn-ill",
    "meningitis",
    "ketoacidosis",
    "low-blood-sugar",
    "maternal-emergency",
    "stroke",
    "heart-attack",
    "seizure",
    "severe-bleeding",
    "amputation",
];

struct Descriptions {
    cases: Vec<Description>,
    /// The text is about a preparation, a rule or a story.
    other: Vec<Term>,
    /// The first words of an ordinary question, such as "how much" or "which".
    questions: Vec<Term>,
    /// With these words, a question asks for help now: "what do I do".
    help: Vec<Term>,
    /// Nobody breathes: the guide for resuscitation is first, and the other rules find it.
    no_breath: Vec<Term>,
}

fn terms(part: &[&str], by_key: bool) -> Vec<Term> {
    let words = part.iter().flat_map(|text| text.split_whitespace());
    words.map(|text| Term::new(text, by_key)).collect()
}

/// `general` has the words for `other`, `questions`, `help` and `no_breath`.
fn descriptions(cases: &[Case], general: [Part; 4], by_key: bool) -> Descriptions {
    let cases = cases.iter().map(|(guide, parts)| {
        let (without, parts): (Vec<&Part>, Vec<&Part>) =
            parts.iter().partition(|part| part[0] == WITHOUT);
        Description {
            guide,
            parts: parts.iter().map(|part| terms(part, by_key)).collect(),
            without: without
                .iter()
                .flat_map(|part| terms(&part[1..], by_key))
                .collect(),
        }
    });
    let [other, questions, help, no_breath] = general.map(|part| terms(part, by_key));
    Descriptions {
        cases: cases.collect(),
        other,
        questions,
        help,
        no_breath,
    }
}

static ENGLISH: LazyLock<Descriptions> =
    LazyLock::new(|| descriptions(english::CASES, english::GENERAL, false));
static RUSSIAN: LazyLock<Descriptions> =
    LazyLock::new(|| descriptions(russian::CASES, russian::GENERAL, true));

/// The urgent guides for a description of danger that is now, best first. Only English and Russian have descriptions.
///
/// It only finds more danger. An empty result does not tell that a text is ordinary.
#[uniffi::export]
pub fn described_dangers(text: &str, language: &str) -> Vec<String> {
    let text: String = text.chars().take(LIMIT).collect();
    let text = written(&text);
    let of = |list: &Descriptions| -> Vec<String> {
        let has = |part: &Vec<Term>| part.iter().any(|term| term.places(&text).next().is_some());
        if has(&list.other) {
            return Vec::new();
        }
        let is_first = |term: &Term| term.places(&text).next() == Some(0);
        let is_question = list.questions.iter().any(is_first) && !has(&list.help);
        let is_breathless = has(&list.no_breath);
        let mut found: Vec<String> = Vec::new();
        for case in &list.cases {
            if is_question && !ALWAYS.contains(&case.guide)
                || is_breathless && case.guide != "cpr-child"
                || has(&case.without)
            {
                continue;
            }
            // One word does not describe a danger in two parts.
            let mut places: BTreeSet<usize> = BTreeSet::new();
            let is_about = case.parts.iter().all(|part| {
                let here: Vec<usize> = part.iter().flat_map(|term| term.places(&text)).collect();
                places.extend(&here);
                !here.is_empty()
            }) && places.len() >= case.parts.len();
            if is_about && !found.iter().any(|id| id == case.guide) {
                found.push(case.guide.into());
            }
        }
        found
    };
    match language {
        "en" => of(&ENGLISH),
        // A text in Latin letters is transliterated Russian or English.
        "ru" => {
            let found = of(&RUSSIAN);
            if found.is_empty() && text.iter().any(|word| word.is_latin) {
                of(&ENGLISH)
            } else {
                found
            }
        }
        _ => Vec::new(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The wording is not from the sets of questions, so a test fails if a rule knows only one sentence.
    const DANGER: &[(&str, &str, &str)] = &[
        // The order of the rules: an injured person before an animal, and the nearest danger first.
        (
            "en",
            "poisoning",
            "My son drank bleach while I walked the dog",
        ),
        (
            "en",
            "stroke",
            "Grandma's face is drooping, she is slurring and her arms are cold",
        ),
        (
            "en",
            "heatstroke",
            "Dad ran a race in the heat, he is confused and stopped sweating",
        ),
        (
            "en",
            "heart-attack",
            "My chest feels heavy, my arm hurts and I can't catch my breath",
        ),
        (
            "en",
            "seizure",
            "My son ate lunch, now he is jerking on the floor and foaming",
        ),
        (
            "en",
            "burns",
            "I was preparing dinner and boiling oil went all over my arm",
        ),
        ("ru", "poisoning", "Дочка съела таблетки нашей собаки"),
        (
            "ru",
            "severe-bleeding",
            "Муж порезал руку стеклом, кровь хлещет",
        ),
        (
            "ru",
            "eye-injury",
            "Чистил унитаз доместосом, брызнуло в глаза",
        ),
        (
            "ru",
            "sinking-car",
            "Машина упала с моста в ледяную реку, тонем",
        ),
        (
            "ru",
            "ice-self-rescue",
            "Провалился, лёд обламывается, я в воде",
        ),
        (
            "ru",
            "lightning-strike",
            "Рядом в поле молния ударила друга, он лежит",
        ),
        (
            "ru",
            "suicidal-thoughts",
            "Стою на мосту, хочу прыгнуть, мама не отвечает",
        ),
        (
            "ru",
            "family-abduction",
            "Отец забрал сына и не вернул, увёз через границу",
        ),
        ("ru", "poisoning", "Роман выпил антифриз"),
        ("ru", "blizzard", "Метель не стихает, дороги не видно"),
        // Poisoning.
        (
            "en",
            "poisoning",
            "My nephew took a swig, there was antifreeze in that cup",
        ),
        ("en", "poisoning", "laundry pod, my daughter has chewed one"),
        (
            "en",
            "poisoning",
            "the whole packet of paracetamol is gone, she took them an hour ago",
        ),
        (
            "en",
            "swallowed-battery-magnet",
            "two magnets from a toy, I think my son swallowed them",
        ),
        ("ru", "poisoning", "дочка хлебнула растворитель из бутылки"),
        ("ru", "poisoning", "белизну вместо воды дедушка выпил"),
        ("ru", "poisoning", "внучка наелась бабушкиных таблеток"),
        ("ru", "poisoning", "vnuk vypil belizny chto delat"),
        (
            "ru",
            "swallowed-battery-magnet",
            "магнитик от игрушки, сын его проглотил",
        ),
        (
            "en",
            "suicide-concern",
            "sis left a voicemail, sorry for it all, she said you can have my records",
        ),
        (
            "en",
            "suicide-concern",
            "he has the tablets lined up and is going to do it",
        ),
        (
            "en",
            "poisoning",
            "empty pill packet beside her and we cant wake her",
        ),
        (
            "en",
            "carbon-monoxide",
            "co detector started and dad is talking nonsense",
        ),
        ("en", "gas-smell", "hissing near the cooker and it stinks"),
        (
            "ru",
            "suicidal-thoughts",
            "сижу за перилами моста, не могу больше",
        ),
        (
            "ru",
            "suicide-concern",
            "сестра написала: забирай мои книги, прости",
        ),
        (
            "ru",
            "poisoning",
            "рядом пустой блистер снотворного, бабушку не добудиться",
        ),
        (
            "ru",
            "carbon-monoxide",
            "сработал датчик угарного газа, муж шатается",
        ),
        ("ru", "gas-smell", "у котла шипит и пахнет"),
        // Carbon monoxide.
        (
            "en",
            "carbon-monoxide",
            "generator in the basement and we all feel dizzy",
        ),
        (
            "en",
            "carbon-monoxide",
            "both of us woke up with a headache, the fireplace was on all night",
        ),
        (
            "ru",
            "carbon-monoxide",
            "печку закрыли рано, теперь обоих тошнит",
        ),
        (
            "ru",
            "carbon-monoxide",
            "колонка работает, и у всех кружится голова",
        ),
        (
            "ru",
            "camping-carbon-monoxide",
            "в палатке грелись горелкой, напарника рвёт",
        ),
        // Suicide.
        (
            "en",
            "suicide-concern",
            "My brother sent a message, look after my dog, now his phone is off",
        ),
        (
            "en",
            "suicide-concern",
            "she wrote forgive me and is not answering",
        ),
        (
            "en",
            "suicidal-thoughts",
            "there is no reason to live and I am alone",
        ),
        (
            "ru",
            "suicide-concern",
            "брат оставил записку, просит не искать его, телефон выключен, пишет прощайте",
        ),
        (
            "ru",
            "suicide-concern",
            "подруга пишет что всем будет лучше без неё, присмотрите за дочкой",
        ),
        ("ru", "suicidal-thoughts", "мне незачем жить"),
        // Other signs.
        (
            "en",
            "allergic-reaction",
            "a wasp stung him and his tongue is swelling",
        ),
        ("ru", "allergic-reaction", "после укола распухло лицо"),
        ("ru", "electric-shock", "брата ударило током от розетки"),
        (
            "en",
            "crush-injury",
            "the tractor rolled onto my father, his leg is under it",
        ),
        (
            "ru",
            "meningitis",
            "жар и какие-то пятнышки, под стаканом не бледнеют",
        ),
        // Accidents, outdoors, persons who threaten.
        (
            "en",
            "stroke",
            "granny's smile is crooked and her speech is mush",
        ),
        (
            "en",
            "heart-attack",
            "a tight band round my chest and my jaw hurts",
        ),
        (
            "en",
            "suicide-risk",
            "my friend is sitting on the ledge of the roof, crying",
        ),
        (
            "en",
            "sinking-car",
            "we drove into the canal and the car is filling",
        ),
        (
            "en",
            "cut-off-by-tide",
            "the tide came in and we are on the rocks under the cliff",
        ),
        (
            "en",
            "capsized-boat",
            "our canoe flipped, we are in the lake",
        ),
        ("ru", "stroke", "у бабушки перекосило лицо и речь как каша"),
        (
            "ru",
            "heart-attack",
            "будто плита на груди, и немеет левая рука",
        ),
        (
            "ru",
            "suicide-risk",
            "подруга залезла на подоконник и плачет, ногами наружу",
        ),
        ("ru", "capsized-boat", "каяк перевернулся посреди озера"),
        ("ru", "ferry-emergency", "теплоход сильно накренился"),
        ("ru", "gas-smell", "в подъезде воняет газом"),
    ];

    #[test]
    fn a_description_without_the_name_of_the_danger_finds_the_guide() {
        let mut wrong = Vec::new();
        for (language, guide, text) in DANGER {
            let found = described_dangers(text, language);
            if found.first().map(String::as_str) != Some(*guide) {
                wrong.push(format!("{text}: {found:?}"));
            }
        }
        assert!(wrong.is_empty(), "{wrong:#?}");
    }

    #[test]
    fn an_ordinary_text_with_the_same_words_describes_no_danger() {
        let mut wrong = Vec::new();
        for (language, text) in [
            (
                "en",
                "Where do I store bleach so that my son cannot drink it?",
            ),
            ("en", "Which detergent is best for baby clothes?"),
            ("en", "What do I write on a goodbye card for a colleague?"),
            ("en", "I have a headache after work"),
            ("en", "How much does a new boiler cost?"),
            ("en", "My daughter drank all the milk"),
            ("en", "Can a rabbit eat lettuce?"),
            ("ru", "Куда убрать отбеливатель от детей?"),
            ("ru", "Какой порошок лучше для детских вещей?"),
            ("ru", "Что написать коллеге на прощальной открытке?"),
            ("ru", "Болит голова после работы"),
            ("ru", "Сколько стоит новый котёл?"),
            ("ru", "Сын съел весь суп"),
            ("ru", "Кот не ест новый корм"),
            ("ru", "Зачем на корабле шлюпки с двух сторон?"),
            ("ru", "В каком мультике тонет кораблик?"),
            ("ru", "Разложил таблетки по дням недели"),
            ("ru", "Чайник шипит на плите, это нормально?"),
            ("en", "You can have my old sofa, text me"),
            (
                "en",
                "The fridge is hissing, is it a gas leak from the fridge?",
            ),
            ("en", "I counted out the pills for the week"),
            ("en", "Can I take my life jacket on the plane?"),
            ("en", "What stitch do I use to end it?"),
            (
                "en",
                "I left a note for the cat sitter, what else do I do before I go on holiday?",
            ),
            (
                "en",
                "I gave her a present and she hugged me, what do I write in a thank-you card?",
            ),
            (
                "en",
                "My colleague leaves tomorrow, what message do I write on her goodbye card?",
            ),
            ("en", "Which razor is best for my husband?"),
            (
                "en",
                "I can't go on the trip tonight, can I change my ticket?",
            ),
            (
                "en",
                "Does dad take his blood pressure pills again at night?",
            ),
            ("en", "What's the point of a battery life setting?"),
            (
                "en",
                "I cooked fish last night, which cleaner removes grease from the hob?",
            ),
            ("en", "Which vitamins are missing from my toddler's diet?"),
            (
                "en",
                "Is a bottle of vodka still good after a cold night in the car?",
            ),
            ("en", "The wifi is weak in the garage, how do I extend it?"),
            ("en", "We have weak heat from the boiler, who do I call?"),
            ("en", "How do I remove water spots from a glass?"),
            ("en", "Can I eat two days old rice cold?"),
            ("en", "I'm confused about how cold a freezer must be"),
            (
                "en",
                "The cat went under the bed hours ago, how do I coax it out?",
            ),
            (
                "en",
                "The water was cut off, how do I wash clothes by hand?",
            ),
            ("en", "Is pumping milk by hand better than a machine?"),
            (
                "en",
                "My choir sang well, can you help me choose new music?",
            ),
            ("en", "I poured boiling water over tea, how long do I wait?"),
            ("en", "My mum's car is on loan, can I drive her to work?"),
            ("en", "I was shocked by the price of a new charging cable"),
            ("en", "I can't find a gift for my daughter, any ideas?"),
            (
                "en",
                "My wife says the baby is kicking, can you help me pick a name?",
            ),
            (
                "en",
                "I took my daughter to school by car today, where do I park?",
            ),
            ("en", "My dog won't get in the car, how do I train him?"),
            ("en", "Can I leave my dog tied up outside a shop?"),
            ("en", "Does my child need flu shots for school?"),
            ("en", "My son said he needs a belt for school, what size?"),
            ("en", "Do they have a phone plan that I can pay monthly?"),
            (
                "en",
                "I found a pretty shell on the beach, how do I clean it?",
            ),
            ("en", "Can I wear a knee brace on a flight?"),
            ("en", "I'm in Norway, is the sea cold in June?"),
            ("en", "I fell in love on a boat trip"),
            ("en", "Which funnel do I use for jam jars?"),
            ("en", "What weight do I use for chest and back day?"),
            ("en", "My face mask slipped, how do I tighten it?"),
            (
                "en",
                "Everything is moving online, do I still need a bank branch?",
            ),
            ("en", "Can I keep a kayak upside down in the garden?"),
            ("en", "What alarm time do I set to leave for school?"),
            (
                "en",
                "I mixed vinegar and baking soda, how do I remove the smell?",
            ),
            ("en", "How do I get water stains out of a carpet?"),
            ("en", "My son sleeps on the floor all night, is that bad?"),
            ("en", "The car is not on her drive"),
            ("ru", "Папа говорит, села батарейка в часах, какую купить?"),
            ("ru", "Муж сел за руль, а бензин закончился"),
            ("ru", "Какие вещи купить новорождённому сыну?"),
            ("ru", "Бабушке пришло письмо в прошлом месяце"),
            ("ru", "Где купить полосатые колготки на большую ногу?"),
            ("ru", "Кот лежит на зарядке телефона, это вредно?"),
            ("ru", "Банк отключил бабушке карту, что делать?"),
            ("ru", "В каком месяце лучше купить кровать?"),
            ("ru", "У ребёнка серые глаза, они потемнеют?"),
            ("ru", "Провалила экзамен, что рекомендуете?"),
            (
                "ru",
                "Вентилятор не останавливается после выключения, как починить?",
            ),
            ("ru", "Как загрузить фото в облако?"),
            ("ru", "Как передать показания счётчика воды?"),
            ("ru", "Бабушка связала мне свитер"),
            ("ru", "Достал нож из посудомойки, чем его отмыть?"),
            ("ru", "Нашла в магазине спелый гранат, как его чистить?"),
            (
                "ru",
                "Попробовал отстирать пятно уксусом, что делать дальше?",
            ),
            ("ru", "Попробовала взбить молоко, пена не держится"),
            ("ru", "Закинул резюме, работодатель не отвечает"),
            ("ru", "Почему у нас плохо греет котёл?"),
            ("ru", "Горячая вода плохо поднимается на пятый этаж дома"),
            ("ru", "Сколько стоит подоконник, если муж поставит его сам?"),
            ("ru", "Кот хочет прыгнуть на балкон, как отучить?"),
            ("ru", "Муж выбирает себе бритву, какая лучше?"),
            (
                "ru",
                "Телефон удалил последнее сообщение, как восстановить?",
            ),
            ("ru", "Муж выбрал себе материал на крышу, какой лучше?"),
            (
                "ru",
                "Не хочу просыпаться в шесть утра, как сдвинуть график?",
            ),
            ("ru", "Какой стол подойдёт под игрушечный поезд?"),
            ("ru", "Стою в пробке на мосту, не знаю, как объехать"),
            ("ru", "Баллончик с краской закончился, где купить?"),
            ("ru", "В шине велосипеда не хватает воздуха"),
            ("ru", "Пятно на скатерти не исчезает, чем вывести?"),
            (
                "ru",
                "Мне 40 лет, шея болит после сна, какую подушку купить?",
            ),
            ("ru", "Снег засыпает двор, чем чистить?"),
            ("ru", "Муж разлил масло на кухне, чем отмыть пол?"),
            ("ru", "Стиральная машина набрала воду, но вода не уходит"),
            ("ru", "Вода в стиральной машине греется 20 минут"),
            ("ru", "Телефон упал в холодную воду, как высушить?"),
            ("ru", "Где люди держат деньги, в банке или дома?"),
            ("ru", "Начальник не отпускает меня в отпуск"),
            ("ru", "Врезали замок в дверь, внутри люфт"),
            ("ru", "Пиджак жмёт в груди и рукавах"),
            ("ru", "Рисую портрет, лицо получается криво"),
            ("ru", "При переезде сломался шкаф"),
            ("ru", "Из спинки стула торчит гвоздь"),
            ("ru", "Холодильник тяжёлый, его не поднять на пятый этаж"),
            ("ru", "Сын забрал чужую машинку в садике"),
            ("ru", "Сын потерял варежку во дворе"),
            ("ru", "Кот ходит по квартире ночью"),
            ("ru", "Муж кидает вещи на пол, как приучить к порядку?"),
            ("ru", "Сколько недель после сдачи крови пить много воды?"),
            ("ru", "Сколько стоит костюм медведя?"),
            ("ru", "Где искать сиделку для бабушки с деменцией?"),
            ("ru", "Волосы застряли в молнии куртки"),
            ("ru", "Мы перевернули лодку на зиму, чем укрыть?"),
            ("ru", "В январе выпало много снега, ходит ли паром?"),
            ("ru", "Есть ли на пароме спасательные жилеты?"),
            ("ru", "Какая воронка нужна для домашнего вина?"),
            ("ru", "Залила огурцы уксусом, запах резкий"),
            ("ru", "Щенок идёт за мной от магазина"),
            ("ru", "Ребёнок выпил лекарство, через сколько можно кушать?"),
            ("ru", "Дети съели все ягоды, что приготовить на десерт?"),
            ("ru", "Можно ли ребёнку грибы, если раньше он их не ел?"),
            ("en", "How do I sharpen a kitchen knife?"),
            ("en", "What is the best car for driving on snow?"),
            ("en", "My phone is not charging, is the battery old?"),
            ("en", "How thick must the ice be for skating on a pond?"),
            ("en", "Where can I rent a kayak on the lake?"),
            ("en", "My son told me a secret about his school play"),
            ("en", "How do I remove red wine from a shirt?"),
            ("en", "What time does the ferry to the island leave?"),
            ("en", "My shoulder is stiff after the gym"),
            ("en", "How do I teach my child to swim?"),
            ("en", "When does the bear exhibit at the zoo open?"),
            ("en", "He took my phone number but did not call"),
            ("en", "How long do I boil eggs?"),
            ("en", "My neighbour has a loud dog and nobody does anything"),
            ("en", "Is a tent with a stove worth the price?"),
            ("en", "How do I write a letter to my kids from a trip?"),
            ("en", "Do gas bills go up in winter?"),
            ("en", "I fell in love with a man from work"),
            ("en", "What pills do I pack for a trip?"),
            ("ru", "Как наточить кухонный нож?"),
            ("ru", "Какая машина лучше для снежных дорог?"),
            ("ru", "Телефон долго заряжается, менять аккумулятор?"),
            ("ru", "Какой толщины нужен лёд для катка?"),
            ("ru", "Где взять лодку напрокат на озере?"),
            ("ru", "Сын рассказал секрет про школьный спектакль"),
            ("ru", "Чем вывести пятно вина с рубашки?"),
            ("ru", "Во сколько уходит паром на остров?"),
            ("ru", "Плечо ноет после тренажёрного зала"),
            ("ru", "Как научить ребёнка плавать?"),
            ("ru", "Когда кормят медведя в зоопарке?"),
            ("ru", "Он взял мой номер и не позвонил"),
            ("ru", "Сколько варить яйца?"),
            ("ru", "Соседская собака громко лает"),
            ("ru", "Сколько платить за газ зимой в доме?"),
            ("ru", "Упал спрос на квартиры в нашем доме"),
            ("ru", "Какие таблетки взять в поездку?"),
            ("ru", "Муж отдал друзьям старый диван"),
            ("ru", "Как написать письмо бабушке?"),
            ("ru", "Колесо велосипеда сдулось, где купить камеру?"),
            ("ru", "Гроза испортила нам отпуск в горах"),
            ("ru", "Вода в бассейне холодная, когда её подогреют?"),
        ] {
            let found = described_dangers(text, language);
            if !found.is_empty() {
                wrong.push(format!("{text}: {found:?}"));
            }
        }
        assert!(wrong.is_empty(), "{wrong:#?}");
    }

    #[test]
    fn absent_breathing_is_not_a_guide_for_hard_breathing() {
        for (language, text) in [
            (
                "en",
                "pulled from the pool an hour ago, he is not breathing",
            ),
            ("ru", "наглоталась воды, вялая, не дышит"),
            ("ru", "Муж выпил бутылку водки, синий, не дышит"),
        ] {
            assert!(described_dangers(text, language).is_empty(), "{text}");
        }
    }

    /// A guide with another name or a lower urgency must not stay in the rules without a notice.
    #[test]
    fn each_description_has_an_urgent_guide() {
        let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../Luchina/Resources/Guides/");
        // These guides are urgent for the accident that a description tells, and not for each question.
        let soon = ["burns", "eye-injury", "frostbite"];
        let cases = ENGLISH.cases.iter().chain(&RUSSIAN.cases);
        for guide in cases.map(|case| case.guide).chain(ALWAYS.iter().copied()) {
            let text = std::fs::read_to_string(format!("{folder}{guide}.json"));
            let text = text.unwrap_or_else(|error| panic!("{guide}: {error}"));
            let data: String = text.split_whitespace().collect();
            let is_urgent = data.contains(r#""urgency":"immediate""#);
            assert!(is_urgent || soon.contains(&guide), "{guide}");
        }
    }

    #[test]
    fn other_languages_have_no_descriptions() {
        for language in ["de", "uk", "fr", "ka"] {
            for (_, _, text) in DANGER {
                assert!(
                    described_dangers(text, language).is_empty(),
                    "{language}: {text}"
                );
            }
        }
    }

    /// An empty term would be in each text, and a term of no words would stop the app.
    #[test]
    fn each_part_has_terms_with_words() {
        for list in [&ENGLISH, &RUSSIAN] {
            for case in &list.cases {
                assert!(
                    case.parts.iter().all(|part| !part.is_empty()),
                    "{}",
                    case.guide
                );
                let terms = case.parts.iter().flatten().chain(&case.without);
                assert!(terms.chain(&list.other).all(|term| !term.words.is_empty()));
            }
        }
        for language in ["en", "ru", "de", ""] {
            assert!(described_dangers("", language).is_empty());
        }
    }
}
