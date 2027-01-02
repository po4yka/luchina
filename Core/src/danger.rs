use crate::search::words;
use std::{collections::BTreeSet, sync::LazyLock};

const LIMIT: usize = 400;

type Part = &'static [&'static str];
type Case = (&'static str, &'static [Part]);

mod english;
mod russian;

const WITHOUT: &str = "!";

struct Description {
    guide: &'static str,
    parts: Vec<Vec<Term>>,
    without: Vec<Term>,
}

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

struct Term {
    words: Vec<Word>,
    is_start: bool,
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
    other: Vec<Term>,
    questions: Vec<Term>,
    help: Vec<Term>,
    no_breath: Vec<Term>,
}

fn terms(part: &[&str], by_key: bool) -> Vec<Term> {
    let words = part.iter().flat_map(|text| text.split_whitespace());
    words.map(|text| Term::new(text, by_key)).collect()
}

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

    const DANGER: &[(&str, &str, &str)] = &[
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
        (
            "en",
            "abdominal-injury",
            "my lad went over the bars of his bike and his tummy is like a board, he looks white",
        ),
        (
            "en",
            "abdominal-injury",
            "a horse kneed her in the stomach, now she is clammy and being sick",
        ),
        (
            "en",
            "ketoacidosis",
            "she has been peeing and drinking litres for days, her breath smells of acetone and she is sleepy",
        ),
        (
            "en",
            "poisoning",
            "he swallowed nail polish remover, his breath smells of acetone and he is peeing himself",
        ),
        (
            "en",
            "chemical-burn",
            "toilet cleaner splashed over my wrist and the skin is stinging",
        ),
        (
            "en",
            "chemical-burn",
            "caustic soda dripped on his foot, there are blisters",
        ),
        (
            "en",
            "forced-travel",
            "my father took my passport, we fly tomorrow and they will marry me to a stranger",
        ),
        (
            "en",
            "forced-marriage",
            "my family is forcing me into a wedding with my cousin and they locked me in",
        ),
        (
            "en",
            "aggressive-person",
            "a drunk man is throwing bottles right in front of me at the station",
        ),
        (
            "en",
            "being-followed",
            "some guy is behind me, I changed streets and he speeds up every time I do",
        ),
        (
            "en",
            "crush-injury",
            "the quad tipped over and it is lying on her legs",
        ),
        (
            "en",
            "man-overboard",
            "my husband was knocked off the deck, I am alone on the sail boat",
        ),
        (
            "en",
            "virtual-kidnapping",
            "an officer from the embassy called, I have to hide in a room and not tell my family",
        ),
        (
            "en",
            "battery-warning",
            "my tablet is bulging and it is too hot to hold",
        ),
        (
            "en",
            "car-in-flood",
            "the engine has stalled in the underpass and the flood is up to the doors",
        ),
        (
            "en",
            "chemical-indoors",
            "the janitor mixed cleaners in the bathroom and the office is coughing",
        ),
        (
            "en",
            "cut-off-by-tide",
            "we walked to an islet over the sand and now the sea covered the path back",
        ),
        (
            "en",
            "dementia-missing",
            "grandma walked out two hours ago, she gets confused and has no coat",
        ),
        (
            "en",
            "rubble-witness",
            "the garage collapsed and I can hear a voice from under the bricks",
        ),
        (
            "ru",
            "abdominal-injury",
            "дочку лягнула лошадь, живот каменный и она вся белая",
        ),
        (
            "ru",
            "abdominal-injury",
            "врезался животом в столб на самокате, его рвёт и он побелел",
        ),
        (
            "ru",
            "ketoacidosis",
            "неделю много пьёт и бегает в туалет, изо рта пахнет ацетоном, стала вялая",
        ),
        (
            "ru",
            "poisoning",
            "сын хлебнул ацетон из бутылки, его рвёт, изо рта пахнет ацетоном",
        ),
        (
            "ru",
            "chemical-burn",
            "брызнуло чистящим для духовки на запястье, щиплет и волдыри",
        ),
        (
            "ru",
            "chemical-burn",
            "пролила отбеливатель для унитаза на ноги, кожа слезает",
        ),
        (
            "ru",
            "forced-travel",
            "отец забрал мой паспорт, везут в аул и хотят женить против воли",
        ),
        (
            "ru",
            "forced-marriage",
            "семья заставляет меня выйти замуж, заперли в комнате",
        ),
        (
            "ru",
            "aggressive-person",
            "пьяный швыряет бутылки рядом со мной на остановке",
        ),
        (
            "ru",
            "virtual-kidnapping",
            "по телефону следователь велит снять номер в гостинице и никому не говорить",
        ),
        (
            "ru",
            "battery-warning",
            "планшет вздулся и сильно нагрелся, стекло отходит",
        ),
        (
            "ru",
            "car-in-flood",
            "машина заглохла в тоннеле, вода до дверей и прибывает",
        ),
        (
            "ru",
            "chemical-indoors",
            "в туалете на работе смешали чистящие, весь коридор кашляет",
        ),
        (
            "ru",
            "cracking-ice",
            "идём по озеру, под нами хрустит и пошли трещины",
        ),
        (
            "ru",
            "cut-off-by-tide",
            "дошли по песку до скалы, а море поднялось и тропинку назад залило",
        ),
        (
            "ru",
            "dementia-missing",
            "дедушка ушёл утром без куртки и не вернулся, он всё забывает",
        ),
        (
            "ru",
            "rubble-witness",
            "гараж обвалился, из-под обломков кто-то зовёт",
        ),
        (
            "ru",
            "man-overboard",
            "мужа смыло с палубы волной, на яхте я одна",
        ),
        (
            "en",
            "swallowed-battery-magnet",
            "hearing aid cell is nowhere to be seen, my toddler keeps dribbling and refuses food",
        ),
        (
            "en",
            "swallowed-battery-magnet",
            "a button battery has vanished from the scales and the baby was on the floor",
        ),
        (
            "en",
            "swallowed-battery-magnet",
            "her toy magnet is gone, my daughter gags when she eats",
        ),
        (
            "en",
            "missing-child",
            "my son has vanished at the market and his phone has a flat battery",
        ),
        (
            "ru",
            "swallowed-battery-magnet",
            "куда-то делась батарейка от брелока, у малыша слюни текут и он давится",
        ),
        (
            "ru",
            "swallowed-battery-magnet",
            "пропал магнитик с холодильника, дочка отказывается от еды и кашляет",
        ),
        (
            "ru",
            "missing-child",
            "сын пропал на рынке, на телефоне у него села батарейка",
        ),
        ("ru", "poisoning", "белизну вместо воды дедушка выпил"),
        (
            "en",
            "man-overboard",
            "my husband fell overboard from the boat and I have no phone signal",
        ),
        (
            "en",
            "trapped-under-rubble",
            "the ceiling caved in, I am trapped under the rubble and I hear voices",
        ),
        (
            "en",
            "poisoning",
            "my toddler drank nail polish remover, his breath smells of it and he is thirsty",
        ),
        (
            "en",
            "eye-injury",
            "oven cleaner splashed in my eyes and on my face, it burns",
        ),
        (
            "en",
            "sinking-car",
            "my car went into the river, water is up to the windows",
        ),
        (
            "en",
            "battery-fire",
            "the scooter battery is smoking and popping",
        ),
        (
            "en",
            "armed-attack",
            "a man with a machete is swinging at people outside the shop",
        ),
        (
            "ru",
            "abdominal-injury",
            "ударился животом о руль, не спит, болит сильно",
        ),
        (
            "ru",
            "poisoning",
            "сын наглотался ацетона, изо рта пахнет, жажда",
        ),
        ("ru", "sinking-car", "машина съехала в реку, вода до окон"),
        (
            "ru",
            "chemical-indoors",
            "супруга смешала чистящие средства в туалете, кашляем",
        ),
        (
            "ru",
            "missing-child",
            "дочка пропала в лесопарке, не можем найти",
        ),
        ("ru", "armed-attack", "мужик с топором кидается на прохожих"),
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
            ("en", "my tummy hurts a bit after the handlebar yoga class"),
            ("en", "a friend bumped her belly on the table, she is fine"),
            (
                "en",
                "nail polish remover smells of acetone, I drink water and it helps with the smell",
            ),
            ("en", "my hands smell of bleach after cleaning the oven"),
            ("en", "this foot cream stings, it is for dry skin"),
            (
                "en",
                "our cousin gets married abroad in May and my parents paid the flight",
            ),
            ("en", "I do not want a big wedding, mum and dad do"),
            (
                "en",
                "drunk man in a comedy show shouting jokes at the audience",
            ),
            ("en", "my dog walks behind me on the street every evening"),
            ("en", "the wardrobe door fell off, which hinge fits?"),
            (
                "en",
                "my phone fell off the boat into the water, is it insured?",
            ),
            (
                "en",
                "the police officer called about my stolen bike, I was in a hotel",
            ),
            (
                "en",
                "my phone is warm while charging and the battery is flat",
            ),
            (
                "en",
                "the engine stalled at the traffic light, the battery is old",
            ),
            (
                "en",
                "I mixed a cleaner for the bathroom tiles and it works well",
            ),
            ("en", "when is the tide low at the island beach?"),
            (
                "en",
                "grandma does not remember where her glasses have gone",
            ),
            (
                "en",
                "our neighbour came down to say she can hear our voices under her flat",
            ),
            (
                "en",
                "I twisted my ankle a little, it is swollen but I can walk on it",
            ),
            (
                "ru",
                "ударился животом о стол, уже не болит, какой крем взять?",
            ),
            ("ru", "лак для ногтей пахнет ацетоном, можно ли проветрить"),
            ("ru", "руки пахнут хлоркой после уборки"),
            ("ru", "крем для рук щиплет кожу зимой"),
            (
                "ru",
                "сестра выходит замуж за границей, родители купили билет",
            ),
            ("ru", "мама спрашивает, когда я женюсь, а я не хочу"),
            ("ru", "пьяный сосед поёт песню на балконе, смешно"),
            ("ru", "телефон упал с лодки в озеро, страховка покроет?"),
            (
                "ru",
                "следователь звонил про украденный велосипед, я был в отеле",
            ),
            ("ru", "телефон нагрелся на солнце и выключился"),
            ("en", "a stomach bug hit us and everyone is throwing up"),
            (
                "en",
                "my phone keeps popping up ads and the battery dies fast",
            ),
            ("en", "my ankle is swollen and hot, I took a tablet"),
            ("en", "my mum will kill me if I marry without inviting her"),
            (
                "en",
                "my husband and I were forced to change our flight, they lost our bags",
            ),
            (
                "en",
                "the police called about noise in my flat, I did not talk to them",
            ),
            (
                "en",
                "at customs they asked me to switch off my phone, now I am in the hotel",
            ),
            (
                "en",
                "my husband left home early and always forgets his lunch",
            ),
            ("en", "dad walked out in slippers to get the paper"),
            ("en", "the cat is lying on my leg in the car"),
            ("en", "I spilled water over the seats in my car"),
            (
                "en",
                "when we get back from the beach we are covered in sand and there is no hot water",
            ),
            ("en", "spilled bleach on my jeans and washed them by hand"),
            (
                "en",
                "I mixed paint for the bathroom and opened a window for the fumes",
            ),
            ("en", "she went off the ferry with her mum to buy ice cream"),
            ("en", "the footbridge over the canal creaks under my feet"),
            (
                "en",
                "a man behind me held the door and I turned to thank him",
            ),
            (
                "en",
                "the man next to me says the concert is kicking off at eight",
            ),
            (
                "en",
                "this wine is fruity, fills the mouth, very deep colour",
            ),
            ("ru", "живот крутит, рвёт, давление упало"),
            ("ru", "батарея горячая и шипит, как спустить воздух?"),
            ("ru", "снег хрустит под ногами, идём к реке"),
            ("ru", "ламинат хрустит под ногами, что рекомендуете?"),
            ("ru", "упал с самоката, нога распухла и горячая"),
            ("ru", "парень не хочет жениться, я его не заставляю"),
            (
                "ru",
                "деталь ушла в брак, начальник заставляет меня переделывать",
            ),
            ("ru", "выхожу замуж, родители меня убьют, что не сказала"),
            (
                "ru",
                "выхожу замуж, мама забрала платье, не хочу его носить",
            ),
            (
                "ru",
                "на Майорке в отеле отключили интернет, телефон не ловит",
            ),
            (
                "ru",
                "секретарь посольства звонила, подтвердите отель для визы",
            ),
            ("ru", "мама ушла в магазин, папа не помнит, где соль"),
            ("ru", "дед вышел на пенсию, забывает поливать цветы"),
            ("ru", "двигатель машины перегрелся и заглох, вода закипела"),
            ("ru", "помыл машину, открыл двери и багажник, вода грязная"),
            ("ru", "на пляже дорого, вода холодная, цены подняли"),
            ("ru", "краска попала на руки, оттираю растворителем"),
            (
                "ru",
                "рабочий выпал через борт грузовика на песок, цел и смеётся",
            ),
            ("ru", "мужчина рядом орёт в телефон"),
            ("ru", "полка обвалилась, кот кричит из-под дивана"),
            (
                "en",
                "neighbour came down, he hears our voices through the floor under the rug",
            ),
            (
                "ru",
                "подвернула ногу на лестнице в подъезде, синяк небольшой",
            ),
            ("ru", "родители везут меня на свадьбу брата, не хочу"),
            ("ru", "мама заставляет меня идти на свадьбу к дяде"),
            ("en", "my boss is forcing me to work on my wedding day"),
            (
                "en",
                "mum is making me fly abroad for a cousin's wedding, so boring",
            ),
            ("ru", "машина заглохла на светофоре, аккумулятор старый"),
            ("ru", "смешала чистящее с водой для ванной, отлично отмыло"),
            ("ru", "лёд на озере красиво блестит, идём кататься"),
            ("ru", "море у острова тёплое, обратно паром вечером"),
            ("ru", "бабушка забывает, куда ушла передача"),
            (
                "ru",
                "сложила вещи в шкаф, слышно как внутри стучит вешалка",
            ),
            (
                "ru",
                "подвернула ногу на ступеньке, немного опухла, но хожу",
            ),
            ("ru", "оступился, нога опухла, наступать могу"),
            ("ru", "вывихнул палец год назад, теперь всё в порядке"),
            (
                "en",
                "the battery is missing from my son's toy car, what size does it need?",
            ),
            (
                "en",
                "the cell in the doorbell is gone, my daughter took it to the recycling",
            ),
            ("en", "my baby is teething and drooling a lot"),
            ("ru", "у малыша режутся зубы и слюни текут"),
            ("ru", "дочка потеряла телефон, батарейка в нём старая"),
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

    #[test]
    fn each_description_has_an_urgent_guide() {
        let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../Luchina/Resources/Guides/");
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
