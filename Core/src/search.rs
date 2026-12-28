//! A small search in memory for guides and records of the plan. It writes nothing to the disk.
//!
//! Each word becomes a key in Latin letters. A word in Cyrillic, Georgian or Latin letters then has almost the same key.

use std::{
    collections::{HashMap, HashSet},
    sync::LazyLock,
};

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
    "l d j m t n c qu all dell nell sull al auf aus au avec bei ce che chi co come con da das de dei del dem den der des di die dla du e ein eine el en er es est et fur gli ich il im in ist jak jest je kein keine la las le les lo los ma mein mi mit mon na nicht nie no non od ohne on par pas per por pour que qui sans se si sich sie sin su sul sur the ti u un una und une uno von was wie y z za zu",
    // Georgian
    "da ar ra rogor ras tu aris aks",
    // Degrees, and verbs that go with many subjects. A frequent subject must not lose to a guide that has "strong" in its words.
    "high hohe hoher hohes haute alta alto высокая высокий висока wysoka very much more severe strong heavy heavily suddenly has had очень сильно сильный сильная сильное сейчас срочно много дуже сильна сильний сильне зараз терміново багато",
    "sehr stark starke starker viel plötzlich hat habe très beaucoup fort plus il elle son ses ai mucho muy fuerte más esta molto forte tanto più ho ha mio mia bardzo dużo mocno silnie silny silna silne mój moja ძალიან ძლიერი ბევრი მოდის მაქვს",
];

/// Who needs help. Such a word only helps an entry that also has another word of the query: "nonna caduta" is a fall, but "nonna infarto" is not. And "mon mari" does not find "raz-de-marée".
/// They are spellings and not keys: "Vater" and "water" have one key, and also "друг" and "drug". A child is not here, because a child needs other guides.
const PEOPLE: &str = "husbands wifes mother mothers mom moms mum mums mommy father fathers dad dads daddy brother brothers sister sisters grandmother grandmothers grandma grandmas granny grandfather grandfathers grandpa grandpas friend friends boyfriend girlfriend partners neighbour neighbours neighbor neighbors colleague colleagues coworker man mans woman womans aunt uncle \
мама мамы маме маму мать матери папа папы папе папу отец отца отцу брат брата брату сестра сестры сестре сестру бабушка бабушки бабушке бабушку бабуля дедушка дедушки дедушке дедушку дед деда деду друг друга другу подруга подруги подруге подругу сосед соседа соседу соседка соседки соседке соседку коллега коллеги коллеге коллегу мужчина мужчины мужчине мужчину женщина женщины женщине женщину дядя дяди дяде дядю тетя тети тете тетю мой моя моего моему моей мою \
мами мамі матір батько батька батьку батькові тато тата тату татові братові сестри сестрі бабуся бабусі бабусю дідусь дідуся дідусю дідусеві дід діда другові подрузі сусід сусіда сусіду сусідові сусідка сусідки сусідці сусідку колега колеги колезі колегу жінка жінки жінці жінку дядько дядька тітка тітки тітці тітку мій мого моєму моєї моїй \
mannes mutter mama vater papa bruder schwester großmutter oma großvater opa freund freundes freundin nachbar nachbarn nachbarin kollege kollegen kollegin tante onkel meine meinem meinen meiner meines \
mère maman père frère sœur soeur grand mamie papi ami amie copain copine compagnon compagne voisin voisine collègue homme oncle mes \
madre mamá padre papá hermano hermana abuela abuelo amigo amiga vecino vecina compañero compañera colega novio novia hombre tía tío señor señora mis \
mamma babbo fratello sorella nonna nonno amico amica vicino vicina collega fidanzato fidanzata uomo donna zia zio signore signora miei mie \
matka matki matce matkę mamy mamie mamę ojciec ojca ojcu tata taty tacie tatę brat brata bratu siostra siostry siostrze siostrę babcia babci babcię dziadek dziadka dziadkowi przyjaciel przyjaciela przyjacielowi przyjaciółka przyjaciółki przyjaciółce kolega kolegi koledze kolegę koleżanka koleżanki koleżance koleżankę sąsiad sąsiada sąsiadowi sąsiadka sąsiadki sąsiadce sąsiadkę mężczyzna mężczyzny mężczyźnie kobieta kobiety kobiecie ciocia wujek mojej mojego mojemu moją \
ქმარმა მეუღლემ ცოლმა დედა დედას დედამ დედაჩემი დედაჩემს მამა მამას მამამ მამაჩემი მამაჩემს ძმა ძმას ძმამ დას დამ ბებია ბებიას ბებიამ ბაბუა ბაბუას ბაბუამ მეგობარი მეგობარს მეგობარმა მეზობელი მეზობელს მეზობელმა კოლეგა კოლეგას კოლეგამ თანამშრომელი თანამშრომელს კაცი კაცს კაცმა ქალი ქალს ქალმა ჩემი ჩემს ჩემმა";

/// Words with one meaning in all languages. A query with one of them agrees with each entry that has another of them.
/// A blow of any kind, and a fall in German, where only one guide has the word. The other word tells the subject: the current, the lightning, the heat or the head. These words are spellings too, and they follow the rule for a person.
const BLOW: &str = "hit hits hitting struck strike strikes blow knocked \
удар удара ударил ударила ударило ударили ударился ударилась вдарив вдарила вдарило вдарили вдарився вдарилась \
schlag schläge geschlagen getroffen angeschlagen gestürzt hingefallen coup coups frappé frappée heurté cogné \
golpe golpes golpeado golpeada golpeó golpeé colpo colpi colpito colpita battuto \
uderzenie uderzył uderzyła uderzyło uderzony დარტყმა დაარტყა დაარტყეს";
/// A husband, a wife or a partner. Beside another subject, they have no weight, because they must not lead to the guides on violence.
const SPOUSE: &str = "husband wife partner spouse муж мужа мужу мужем жена жены жене жену женой супруг супруга супругу супруге партнер партнера партнеру партнерша чоловік чоловіка чоловіку чоловікові дружина дружини дружині дружину mann ehemann frau ehefrau partnerin mari femme épouse époux conjoint conjointe marido mujer esposo esposa pareja marito moglie compagno compagna mąż męża mężowi żona żony żonie żonę partnerka ქმარი ქმარს ქმრის ცოლი ცოლს ცოლის მეუღლე მეუღლეს მეუღლის";
/// "Himself" tells the subject only together with "kill": "burned herself" is a burn.
const REFLEXIVE: &str = "himself herself myself themselves yourself";
const BABY: &str = "baby babies newborn infant toddler младенец младенцу младенца грудничок новорожденный малыш малышу немовля немовляті малюк säugling baby neugeborenes kleinkind bébé nourrisson bebé lactante neonato lattante niemowlę niemowlak noworodek ჩვილი ჩვილს ახალშობილი";
const CHILD: &str = "child children kid kids son daughter ребенок ребёнок ребенка ребенку дети детей детям дитя дите сын сына сыну сынок дочь дочка дочку дочери дитина дитини дитині діти дітей син донька kind kinder kindes sohn tochter enfant enfants fils fille niño niña niños hijo hija bambino bambina bambini bimbo bimba figlio figlia dziecko dziecka dzieci dziecku syn synek córka ბავშვი ბავშვს ბავშვები შვილი შვილს";
const PAIN: &str = "pain pains hurt hurts ache aching боль боли болит болят біль болю болить schmerz schmerzen douleur douleurs mal dolor duele dolores dolore dolori male ból bóle boli ტკივილი მტკივა სტკივა";
const SMELL: &str = "smell smells odor odour stink запах пахнет воняет пахне тхне смердить riecht geruch gestank stinkt odeur sent pue olor huele odore puzza puzzo zapach czuć śmierdzi სუნი";
/// Together with a negation, these words tell that a person needs resuscitation.
const BREATH: &str = "breathing breathe breath breathes дышит дышат дыхания дихає дихання atmet atmung respire respiration respira respiración respiro oddycha oddechu სუნთქავს სუნთქვა pulse пульс пульса пульсу puls pouls pulso polso tętna პულსი";
const NOT: &str = "not no isnt stopped without не нет без перестал перестала немає нема перестав перестала kein keine keinen nicht ne pas plus sans non senza smesso sin dejó nie bez przestał przestała არ აღარ";
/// These also stand after the word.
const NOT_AFTER: &str = "nicht pas plus нет немає";
/// "Cannot breathe" is a different subject, because the person is conscious.
const CAN: &str = "can kann";
/// The other words of a query about a child tell the subject.
const PERSON: f32 = 0.5;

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
        'е' | 'ё' | 'є' | 'э' | 'ე' => "e",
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

/// The short words before an apostrophe in French and Italian.
const ELISIONS: &[&str] = &[
    "l", "d", "j", "m", "t", "s", "n", "c", "qu", "un", "all", "dell", "nell", "sull",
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
    words(text).into_iter().map(|word| word.0).collect()
}

/// The key, the written word without accents, and if it has only Latin letters.
type Word = (Vec<char>, String, bool);
/// A word of the query if it counts, its meaning, and its rank.
type Term<'a> = (Option<&'a [char]>, Option<char>, Rank);

fn words(text: &str) -> Vec<Word> {
    let mut words = Vec::new();
    let mut word = String::new();
    let mut is_latin = true;
    for letter in text.chars().flat_map(char::to_lowercase).chain([' ']) {
        match letter {
            // "L'eau" has the word "eau".
            '\'' | '’' if is_latin && ELISIONS.contains(&word.as_str()) => {
                words.push((key(&word, true), std::mem::take(&mut word), true));
            }
            // Accents as separate characters, and the signs inside a word.
            '\u{300}'..='\u{36f}' | '\'' | '’' | 'ʼ' | '`' | '´' => {}
            _ if letter.is_alphanumeric() => {
                is_latin &= letter < '\u{250}';
                fold(letter, &mut word);
            }
            _ if word.is_empty() => {}
            _ => {
                words.push((key(&word, is_latin), std::mem::take(&mut word), is_latin));
                is_latin = true;
            }
        }
    }
    words
}

/// The meanings that all languages share.
const IS_BABY: char = 'b';
const IS_CHILD: char = 'c';
const IS_PAIN: char = 'p';
const IS_SMELL: char = 's';
const NO_BREATH: char = 'n';

struct Meanings {
    groups: Vec<(char, Vec<Word>)>,
    breath: Vec<Word>,
    not: Vec<Word>,
    not_after: Vec<Word>,
    can: Vec<Word>,
}

/// How much a word tells about the subject, best first.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Rank {
    Subject,
    Blow,
    Person,
    Spouse,
}

static RANKS: LazyLock<HashMap<Word, Rank>> = LazyLock::new(|| {
    [
        (BLOW, Rank::Blow),
        (REFLEXIVE, Rank::Blow),
        (PEOPLE, Rank::Person),
        (CHILD, Rank::Person),
        (SPOUSE, Rank::Spouse),
    ]
    .into_iter()
    .flat_map(|(list, rank)| words(list).into_iter().map(move |word| (word, rank)))
    .collect()
});

/// The words for a person with three letters.
static SHORT: LazyLock<HashSet<Vec<char>>> = LazyLock::new(|| {
    [PEOPLE, SPOUSE]
        .into_iter()
        .flat_map(keys)
        .filter(|word| word.len() == 3)
        .collect()
});

static MEANINGS: LazyLock<Meanings> = LazyLock::new(|| Meanings {
    groups: vec![
        (IS_BABY, words(BABY)),
        (IS_CHILD, words(CHILD)),
        (IS_PAIN, words(PAIN)),
        (IS_SMELL, words(SMELL)),
    ],
    breath: words(BREATH),
    not: words(NOT),
    not_after: words(NOT_AFTER),
    can: words(CAN),
});

impl Meanings {
    /// The meanings of each word. A short word must have the same letters, because its key is not sufficient: "syn" and "сын" are a child, and "sin" is "without".
    fn find(&self, words: &[Word]) -> Vec<Vec<char>> {
        let is_in = |index: Option<usize>, group: &[Word]| {
            index
                .and_then(|index| words.get(index))
                .is_some_and(|word| {
                    group.iter().any(|known| {
                        known == word
                            || word.0.len() == 4 && known.0 == word.0
                            || word.0.len() > 4
                                && known.0.len() > 4
                                && quality(&word.0, &known.0, false, false) > 0.
                    })
                })
        };
        (0..words.len())
            .map(|index| {
                let is_meant = |group: &[Word]| is_in(Some(index), group);
                let mut found: Vec<char> = self
                    .groups
                    .iter()
                    .filter(|(_, group)| is_meant(group))
                    .map(|group| group.0)
                    .collect();
                // A baby is a child, but not the other way round.
                if found.contains(&IS_BABY) && !found.contains(&IS_CHILD) {
                    found.push(IS_CHILD);
                }
                let is_not = is_in(index.checked_sub(1), &self.not)
                    && !is_in(index.checked_sub(2), &self.can);
                if is_meant(&self.breath) && (is_not || is_in(Some(index + 1), &self.not_after)) {
                    found.push(NO_BREATH);
                }
                found
            })
            .collect()
    }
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
    // The last part of a compound tells the subject, for example in "Pilzvergiftung". It is weaker than the full word: "кровотечение" is not "течение".
    if typos && word.len() > 5 && query.ends_with(word) {
        return TYPO;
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
    // Do not compare each letter of a very long word.
    if longer - shorter > allowed + 3 {
        return 0.;
    }
    // A word can have an error and another ending.
    let ending = if shorter > 5 { 3 } else { 0 };
    if distance(query, word, ending) <= allowed || distance(word, query, ending) <= allowed {
        return TYPO;
    }
    0.
}

struct Part {
    words: Vec<Vec<char>>,
    meanings: Vec<char>,
}

impl Part {
    fn new(text: &str) -> Self {
        let words = words(text);
        let meanings = MEANINGS.find(&words).concat();
        let mut words: Vec<Vec<char>> = words.into_iter().map(|word| word.0).collect();
        words.sort_unstable();
        words.dedup();
        Self { words, meanings }
    }
}

struct Card {
    id: String,
    title: Part,
    names: Part,
    terms: Part,
    text: Vec<Vec<char>>,
    urgent: bool,
    general: bool,
}

#[derive(Default)]
struct Match {
    /// The match in the names, the title or the terms.
    subject: f32,
    is_title: bool,
    score: f32,
}

impl Card {
    /// A word, a meaning, or both for a word that has this meaning.
    fn find(&self, word: Option<&[char]>, meaning: Option<char>, typing: bool) -> Match {
        let mut found = word.map_or_else(Match::default, |word| self.find_word(word, typing));
        if let Some(meaning) = meaning {
            // A meaning has the same value in the names and in the terms.
            let has = |part: &Part| part.meanings.contains(&meaning);
            let is_same = has(&self.title) || has(&self.names) || has(&self.terms);
            found.is_title |= has(&self.title);
            found.subject = if is_same { 1. } else { found.subject.min(1.) };
            found.score = if is_same { 1. } else { found.score.min(1.) };
        }
        found
    }

    fn find_word(&self, word: &[char], typing: bool) -> Match {
        let best = |words: &[Vec<char>]| {
            words
                .iter()
                .map(|w| quality(word, w, typing, true))
                .fold(0., f32::max)
        };
        // Another form of the word is as good as the word, so the input order decides.
        let level = |quality: f32| if quality > TYPO { 1. } else { quality };
        let title = level(best(&self.title.words));
        let names = level(best(&self.names.words)) * NAME;
        let subject = title.max(names).max(level(best(&self.terms.words)));
        let score = if subject > 0. {
            subject
        } else {
            // In a text, a vowel for a consonant at the end makes another word, for example "météo" and "meter".
            let other = |w: &[char]| {
                let vowel = |w: &[char]| "aeiou".contains(w[4]);
                word.len() == 5 && w.len() == 5 && word[..4] == w[..4] && vowel(word) != vowel(w)
            };
            let text = self.text.iter().filter(|w| !other(w.as_slice()));
            text.map(|w| quality(word, w, typing, false))
                .fold(0., f32::max)
                * TEXT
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

impl SearchIndex {
    /// Two or three words that together are a word of a title or a name: "heat stroke" is "heatstroke" and not a stroke.
    /// "To die" has only stop words, because "die" is an article in German.
    fn join(&self, words: &[Word]) -> Vec<Word> {
        let mut joined = Vec::with_capacity(words.len());
        let mut rest = words;
        while let Some(first) = rest.first() {
            let whole = [3, 2].into_iter().find_map(|count| {
                let part = rest.get(..count)?;
                let is_latin = part.iter().all(|word| word.2);
                let text: String = part.iter().map(|word| word.1.as_str()).collect();
                let whole = key(&text, is_latin);
                let is_name = part.iter().all(|word| word.0.len() > 1)
                    && self.cards.iter().any(|card| {
                        [&card.title, &card.names]
                            .iter()
                            .any(|part| part.words.binary_search(&whole).is_ok())
                    });
                is_name.then_some((count, (whole, text, is_latin)))
            });
            let (count, word) = whole.unwrap_or_else(|| (1, first.clone()));
            joined.push(word);
            rest = &rest[count..];
        }
        joined
    }
}

#[uniffi::export]
impl SearchIndex {
    #[uniffi::constructor]
    pub fn new(entries: Vec<SearchEntry>) -> Self {
        let cards = entries
            .into_iter()
            .map(|entry| {
                let mut text = keys(&entry.text);
                text.sort_unstable();
                text.dedup();
                Card {
                    title: Part::new(&entry.title),
                    names: Part::new(&entry.names),
                    terms: Part::new(&entry.terms),
                    text,
                    id: entry.id,
                    urgent: entry.urgent,
                    general: entry.general,
                }
            })
            .collect();
        let stop = STOP.iter().flat_map(|words| keys(words)).collect();
        Self { cards, stop }
    }

    /// The IDs of the entries, best first. The last word can be incomplete.
    pub fn search(&self, query: &str) -> Vec<String> {
        let query: String = query.chars().take(QUERY_LIMIT).collect();
        let typing = query.chars().next_back().is_some_and(char::is_alphanumeric);
        let all = self.join(&words(&query));
        let only_stop = all.iter().all(|word| self.stop.contains(&word.0));
        let last = all.last().map(|word| &word.0[..]);
        let mut terms: Vec<Term> = Vec::new();
        for (word, meanings) in all.iter().zip(MEANINGS.find(&all)) {
            let rank = RANKS.get(word).copied().unwrap_or(Rank::Subject);
            let is_used = only_stop || !self.stop.contains(&word.0) || !meanings.is_empty();
            let word = is_used.then_some(&word.0[..]);
            // "Not breathing" is more than "breathing", so it is a term of its own.
            let same = meanings
                .first()
                .copied()
                .filter(|&meaning| meaning != NO_BREATH);
            // The start of a longer word can look like a word with a meaning, for example "son" in "Sonja".
            let word = word.filter(|_| same.is_none() || typing && word == last);
            if is_used {
                terms.push((word, same, rank));
            }
            let others = meanings.iter().skip(usize::from(same.is_some()));
            terms.extend(others.map(|&meaning| (None, Some(meaning), Rank::Subject)));
        }
        // The subjects first, because a word for a person needs them.
        terms.sort_by_key(|term| term.2);
        let find = |card: &Card, word: Option<&[char]>, meaning, rank| {
            let found = card.find(word, meaning, typing && word == last);
            match word {
                // "Мужа" is "муж". For other words, a stem of three letters is too short.
                Some([stem @ .., 'a' | 'e' | 'i' | 'o' | 'u'])
                    if found.score == 0. && rank >= Rank::Person && SHORT.contains(stem) =>
                {
                    card.find(Some(stem), None, false)
                }
                _ => found,
            }
        };
        // The best words that an entry has are the subject: the blow in "my husband hits me", and the person in "mom phone".
        // This is known before the first of them, so that one word for a person does not depend on another.
        let subject_rank = terms
            .iter()
            .find(|&&(word, meaning, rank)| {
                self.cards
                    .iter()
                    .any(|card| find(card, word, meaning, rank).subject > 0.)
            })
            .map_or(Rank::Subject, |term| term.2);
        let mut subject = vec![0f32; self.cards.len()];
        let mut score = vec![0f32; self.cards.len()];
        let mut found = vec![0f32; self.cards.len()];
        let mut in_title = vec![0; self.cards.len()];
        let mut has_topic = vec![false; self.cards.len()];
        let (mut total, mut known) = (0., 0);
        for (word, meaning, rank) in terms {
            let is_related = rank > subject_rank;
            if is_related && rank == Rank::Spouse {
                continue;
            }
            let matches: Vec<Match> = self
                .cards
                .iter()
                .zip(&has_topic)
                .map(|(card, &has_topic)| {
                    let found = find(card, word, meaning, rank);
                    // Without a spelling error, and not in the text of a step.
                    if is_related && !(has_topic && found.subject >= 1.) {
                        return Match::default();
                    }
                    found
                })
                .collect();
            let count = matches.iter().filter(|m| m.score > 0.).count();
            if count == 0 {
                continue;
            }
            // A rare word tells more about the subject.
            let is_person = matches!(meaning, Some(IS_BABY | IS_CHILD));
            let weight = (1. + self.cards.len() as f32 / count as f32).ln()
                * if is_person { PERSON } else { 1. };
            total += weight;
            known += 1;
            for (index, m) in matches.iter().enumerate() {
                subject[index] += if is_person { 0. } else { weight * m.subject };
                score[index] += weight * m.score;
                found[index] += if m.score > 0. { weight } else { 0. };
                in_title[index] += usize::from(m.is_title);
                has_topic[index] |= !is_person && m.subject > 0.;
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
                // The word "child" alone does not tell which urgent guide is the right one.
                let is_urgent =
                    card.general && score[index] > 0. || card.urgent && has_topic[index];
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
    fn a_word_for_a_person_helps_only_an_entry_with_another_match() {
        let index = SearchIndex::new(vec![
            entry("wave", "Tsunami", "tsunami raz de marée", true),
            entry("choking", "Étouffement", "étouffe", true),
            entry("stroke", "AVC", "avc", true),
            entry("fall", "Chute", "chute grand mère", false),
            entry("water", "Water", "water", false),
        ]);
        for (query, id) in [
            ("mon mari s'étouffe", "choking"),
            ("ma grand-mère AVC", "stroke"),
            ("chute de ma grand-mère", "fall"),
            // One key, but another word than "Vater".
            ("water", "water"),
            ("no water", "water"),
        ] {
            assert_eq!(index.search(query)[0], id, "{query}");
        }
        // Alone, the word is the subject.
        assert_eq!(index.search("grand-mère")[0], "fall");
    }

    #[test]
    fn the_other_word_tells_the_subject_of_a_blow() {
        let index = SearchIndex::new(vec![
            entry("shock", "Удар током", "ударило удар ток", true),
            entry("heat", "Тепловой удар", "тепловой удар", true),
            entry("head", "Травма головы", "голова", true),
        ]);
        for (query, id) in [
            ("удар по голове", "head"),
            ("удар током", "shock"),
            ("тепловой удар", "heat"),
            // Alone, the word is the subject.
            ("ударило", "shock"),
        ] {
            assert_eq!(index.search(query)[0], id, "{query}");
        }
    }

    #[test]
    fn two_or_three_words_can_be_one_name() {
        let index = SearchIndex::new(vec![
            entry("stroke", "Stroke", "stroke", true),
            entry("heatstroke", "Too much heat", "heatstroke", true),
            entry("suicide", "", "todie", true),
            entry("birth", "", "babyiscoming", true),
            entry("fire", "Fire on the stove", "cooking", true),
        ]);
        for (query, id) in [
            ("heat stroke", "heatstroke"),
            ("heatstroke", "heatstroke"),
            ("stroke", "stroke"),
            ("stroke heat", "stroke"),
            ("i want to die", "suicide"),
            ("my baby is coming", "birth"),
        ] {
            assert_eq!(index.search(query)[0], id, "{query}");
        }
    }

    /// The plan uses the same index. There a person can be the subject.
    /// "Gestürzt" is a rare word, so the guide for a fall was before the guide for an unconscious person.
    #[test]
    fn a_fall_is_the_subject_without_another_one() {
        let index = SearchIndex::new(vec![
            entry("fall", "Sturz", "gestürzt", true),
            entry("unconscious", "Seitenlage", "bewusstlos", true),
            entry("cpr", "Reanimation", "bewusstlos", true),
            entry("child", "Kind", "Kind", true),
        ]);
        for (query, id) in [
            ("gestürzt", "fall"),
            ("Kind gestürzt", "fall"),
            ("Oma gestürzt und bewusstlos", "unconscious"),
        ] {
            assert_eq!(
                index.search(query).first().map(String::as_str),
                Some(id),
                "{query}"
            );
        }
    }

    #[test]
    fn a_word_for_a_person_is_the_subject_without_another_one() {
        let names = [
            "Мама",
            "Mom",
            "Муж",
            "Husband",
            "Брат",
            "Сын",
            "Паспорт мамы",
        ];
        let index = SearchIndex::new(names.map(|name| entry(name, name, name, false)).into());
        for (query, id) in [
            ("телефон мамы", "Мама"),
            ("номер моей мамы", "Мама"),
            ("mom phone", "Mom"),
            ("call mom", "Mom"),
            ("call my husband", "Husband"),
            ("телефон мужа", "Муж"),
            ("номер брата", "Брат"),
            ("телефон сына", "Сын"),
            ("мама", "Мама"),
            ("муж", "Муж"),
            ("Паспорт мамы", "Паспорт мамы"),
        ] {
            assert_eq!(
                index.search(query).first().map(String::as_str),
                Some(id),
                "{query}"
            );
        }
    }

    #[test]
    fn himself_helps_only_another_subject() {
        let index = SearchIndex::new(vec![
            entry("suicide", "", "suicide himself kill", true),
            entry("burns", "Burns", "burned", false),
        ]);
        assert_eq!(index.search("kill himself")[0], "suicide");
        assert_eq!(index.search("burned himself"), ["burns"]);
    }

    #[test]
    fn the_end_of_a_compound_is_weaker_than_the_full_word() {
        let mut rip = entry("rip", "Отбойное течение", "течение", true);
        rip.text = "большая волна".into();
        let blood = entry("blood", "Сильное кровотечение", "кровотечение", true);
        let index = SearchIndex::new(vec![rip, blood]);
        assert_eq!(index.search("большое кровотечение")[0], "blood");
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

    #[test]
    fn a_vowel_for_a_consonant_makes_another_word_in_a_text() {
        let mut card = entry("gas", "Запах газа", "газ утечка", true);
        card.text = "Close the valve at the gas meter. Не открывайте банка.".into();
        let index = SearchIndex::new(vec![card]);
        assert!(index.search("météo").is_empty());
        assert!(index.search("meteo ").is_empty());
        assert_eq!(index.search("банку"), ["gas"]);
        assert_eq!(index.search("meters"), ["gas"]);
        assert_eq!(index.search("mete"), ["gas"]);
    }

    /// "My husband" tells who needs help. It must not lead to the guide on violence.
    #[test]
    fn a_word_for_a_spouse_is_not_a_subject() {
        // A rare word is strong. The word for a spouse is in one guide, and "unconscious" is in many.
        let unconscious = "help unconscious сознания inconscient";
        let mut entries = vec![
            entry("call", "Call", "help", true),
            entry(
                "escape",
                "Leave home",
                "violence hits бьет frappe husband wife муж жена mari",
                false,
            ),
            entry("violence", "Violence at home", "hits бьет frappe", true),
            entry(
                "recovery",
                "Recovery position",
                "unconscious сознания inconscient",
                true,
            ),
        ];
        entries.extend(["heat", "cold", "gas", "drugs"].map(|id| entry(id, id, unconscious, true)));
        let index = SearchIndex::new(entries);
        for (query, id) in [
            ("my husband is unconscious", "recovery"),
            ("wife unconscious", "recovery"),
            ("жена без сознания", "recovery"),
            ("mon mari est inconscient", "recovery"),
            ("my husband hits me", "violence"),
            ("муж бьет меня", "violence"),
        ] {
            assert_eq!(index.search(query)[0], id, "{query}");
        }
    }

    /// The recovery position is only for a person who breathes.
    #[test]
    fn a_person_who_does_not_breathe_needs_resuscitation() {
        let adult = "resuscitation not breathing unconscious не дышит без сознания не дихає nie oddycha nieprzytomny atmet nicht bewusstlos ne respire pas inconscient no respira inconsciente non respira incosciente";
        let mut recovery = entry(
            "recovery",
            "Recovery position",
            "breathing дышит atmet respire respira",
            true,
        );
        recovery.names =
            "unconscious сознания непритомний bewusstlos inconscient inconsciente incosciente"
                .into();
        let index = SearchIndex::new(vec![
            entry("call", "Call", "help", true),
            entry("adult", "CPR for an adult", adult, true),
            entry(
                "child",
                "CPR for a child or an infant",
                &format!("{adult} baby"),
                true,
            ),
            recovery,
        ]);
        let first = |query: &str| index.search(query)[0].clone();
        for query in [
            "unconscious not breathing",
            "без сознания не дышит",
            "bewusstlos atmet nicht",
            "bewusstlos und atmet nicht mehr",
            "inconscient il ne respire plus",
            "inconsciente no respira",
            "непритомний не дихав",
            "без сознания не дышал",
            "nieprzytomny nie oddychał",
            "bewusstlos atmete nicht",
            "inconscient ne respirait pas",
            "inconsciente no respiraba",
            "incosciente non respirava",
            "не дихав",
            "не дышал",
            "nie oddychał",
            "atmete nicht",
            "ne respirait pas",
            "no respiraba",
            "non respirava",
        ] {
            assert_eq!(first(query), "adult", "{query}");
        }
        for query in [
            "unconscious breathing",
            "без сознания но дышит",
            "bewusstlos aber atmet",
            "inconscient mais respire",
            "inconsciente pero respira",
        ] {
            assert_eq!(first(query), "recovery", "{query}");
        }
        for query in [
            "kid not breathing",
            "ребенок не дышит",
            "syn nie oddycha",
            "syn nieprzytomny nie oddycha",
            "син не дихає",
            "сын не дышит",
            "säugling atmet nicht",
            "enfant ne respire pas",
            "bebe no respira",
            "ჩვილი no respira",
        ] {
            assert_eq!(first(query), "child", "{query}");
        }
        // "Without" in Spanish has the same key as "son" in Polish, Russian and Ukrainian.
        assert_eq!(first("inconsciente sin respirar"), "adult");
    }

    #[test]
    fn a_child_alone_does_not_tell_the_subject() {
        let index = SearchIndex::new(vec![
            entry("call", "Call", "help child", true),
            entry("child", "CPR for a child", "resuscitation", true),
        ]);
        assert_eq!(index.search("kid swallowed something"), ["call", "child"]);
        // The user can still write the name "Sonja".
        let names = SearchIndex::new(vec![entry("a", "Sonja", "", false)]);
        assert_eq!(names.search("son"), ["a"]);
    }

    #[test]
    fn a_short_word_before_an_apostrophe_is_a_word_of_its_own() {
        assert_eq!(keys("l'eau dell’acqua"), keys("l eau dell acqua"));
        assert_eq!(keys("can't п'ять").len(), 2);
    }

    #[test]
    fn unusual_and_very_long_texts_are_safe() {
        let index = index();
        for query in [
            "щ".repeat(100_000),
            "\u{301}".repeat(500),
            "👨‍👩‍👧".repeat(100),
            "a\u{301}".repeat(300),
            "'".repeat(300),
            "l'".repeat(300),
            "abc дефг აბგ ".repeat(100),
        ] {
            index.search(&query);
        }
        // Only the first letters count.
        assert_eq!(
            index.search(&format!("пожар{}кровь", " ".repeat(QUERY_LIMIT))),
            ["fire", "call"]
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
