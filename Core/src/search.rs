//! A small search in memory for guides and records of the plan. It writes nothing to the disk.
//!
//! Each word becomes a key in Latin letters. A word in Cyrillic, Georgian or Latin letters then has almost the same key.

use std::{collections::HashSet, sync::LazyLock};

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
pub(crate) const TYPO: f32 = 0.6;

/// Words without a subject. They are keys, not spellings.
pub(crate) const STOP: &[&str] = &[
    // English
    "a an and are at but by can cannot cant do does for from get has have he her him his how i in is it me my no not of off on or our out she the they this to up was we what when with without you your",
    // Russian and Ukrainian
    "bez bi chto diak do dlia esli est ego ee eto i iak iakso ia ie iz kak koli mene mi mne moi na ne net ni nema o ot pid po pod pri pro pri s sho sto to ti u v vid vin vona vse z za ze zi delat robiti shcho sho",
    // German, French, Spanish, Italian, Polish
    "l d j m t n c qu all dell nell sull al auf aus au avec bei ce che chi co come con da das de dei del dem den der des di die dla du e ein eine el en er es est et fur gli ich il im in ist jak jest je kein keine la las le les lo los ma mein mi mit mon na nicht nie no non od ohne on par pas per por pour que qui sans se si sie sin su sul sur the ti u un una und une uno von was wie y z za zu",
    // Georgian
    "da ar ra rogor ras tu aris aks",
    // Degrees, and verbs that go with many subjects. A frequent subject must not lose to a guide that has "strong" in its words.
    "high hohe hoher hohes haute alta alto высокая высокий висока wysoka very much more severe strong heavy heavily suddenly has had очень сильно сильный сильная сильное сейчас срочно много дуже сильна сильний сильне зараз терміново багато",
    "sehr stark starke starker viel plötzlich hat habe très beaucoup fort plus il elle son ses ai mucho muy fuerte más esta molto forte tanto più ho ha mio mia bardzo dużo mocno silnie silny silna silne mój moja ძალიან ძლიერი ბევრი მოდის მაქვს",
];

/// Words with one meaning in all languages. A query with one of them agrees with each entry that has another of them.
const BABY: &str = "baby babies newborn infant toddler младенец младенцу младенца грудничок новорожденный малыш малышу немовля немовляті малюк säugling baby neugeborenes kleinkind bébé nourrisson bebé lactante neonato lattante niemowlę niemowlak noworodek ჩვილი ჩვილს ახალშობილი";
const CHILD: &str = "child children kid kids son daughter ребенок ребёнок ребенка ребенку дети детей детям дитя дите сын сыну сынок дочь дочка дочери дитина дитини дитині діти дітей син донька kind kinder kindes sohn tochter enfant enfants fils fille niño niña niños hijo hija bambino bambina bambini bimbo bimba figlio figlia dziecko dziecka dzieci dziecku syn synek córka ბავშვი ბავშვს ბავშვები შვილი შვილს";
const PAIN: &str = "pain pains hurt hurts ache aching боль боли болит болят біль болю болить schmerz schmerzen douleur douleurs mal dolor duele dolores dolore dolori male ból bóle boli ტკივილი მტკივა სტკივა";
const SMELL: &str = "smell smells odor odour stink запах пахнет воняет пахне тхне смердить riecht geruch gestank stinkt odeur sent pue olor huele odore puzza puzzo zapach czuć śmierdzi სუნი";
/// Together with a negation, these words tell that a person needs resuscitation.
const BREATH: &str = "breathing breathe breath breathes дышит дышат дыхания дихає дихання atmet atmung respire respiration respira respiración respiro oddycha oddechu სუნთქავს სუნთქვა pulse пульс пульса пульсу puls pouls pulso polso tętna პულსი";
pub(crate) const NOT: &str = "not no isnt stopped without не нет без перестал перестала немає нема перестав перестала kein keine keinen nicht ne pas plus sans non senza smesso sin dejó nie bez przestał przestała არ აღარ";
/// These also stand after the word.
const NOT_AFTER: &str = "nicht pas plus нет немає";
/// "Cannot breathe" is a different subject, because the person is conscious.
const CAN: &str = "can kann";
/// Words for a state in which a person needs help at once, also in the past. One of them is a subject, however long the sentence is.
const STATES: [&str; 8] = [
    "unconscious unresponsive fainted faint collapsed сознания сознание обморок обмороке непритомний непритомна непритомність знепритомнів знепритомніла свідомість свідомості bewusstlos bewusstlose ohnmächtig ohnmacht inconscient inconsciente connaissance conocimiento conoscenza évanoui évanouie évanouissement desmayó desmayado desmayada desmayo incosciente svenuto svenuta svenimento sensi nieprzytomny nieprzytomna przytomność przytomności zemdlał zemdlała omdlenie უგონოდ გონება",
    "choking choked choke подавился подавилась поперхнулся поперхнулась задыхается вдавився вдавилася вдавилась похлинувся похлинулася задихається verschluckt ersticken erstickt étouffe étouffé étouffée étouffement atragantó atraganta atragantado atragantada atragantamiento ahoga ahogando ahogó soffoca soffocando soffocato soffocamento zakrztusił zakrztusiła krztusi dusi dusił dusiła dławi zadławił zadławiła udławił udławiła გადასცდა იხრჩობა",
    "bleeding bleeds bled кровотечение кровоточит истекает кровотеча кровоточить blutet blutete blutung verblutet saigne saignait saignement hémorragie sangra sangrando sangrado hemorragia sanguina sanguinando sanguinamento emorragia krwawi krwawił krwawiła krwawienie krwotok სისხლდენა",
    "poisoned poisoning overdose отравился отравилась отравление передозировка отруївся отруїлася отруєння vergiftet vergiftung überdosis empoisonné empoisonnée empoisonnement intoxication intoxiqué surdose envenenado envenenada envenenamiento intoxicado intoxicada intoxicación sobredosis avvelenato avvelenata avvelenamento intossicato intossicata intossicazione zatruł zatruła zatrucie przedawkował przedawkowała przedawkowanie მოიწამლა მოწამვლა",
    "seizure seizures convulsion convulsions судороги судорог припадок судоми krampfanfall krämpfe convulsión convulsiones convulsioni drgawki drgawek კრუნჩხვა გულყრა",
    "electrocuted electrocution stromschlag électrocuté électrocutée électrisé électrisée electrocutado electrocutada electrocutó folgorato folgorata folgorazione poraził porażenie",
    "fire burning flames пожар пожара горит загорелся загорелась загорелось огонь пожежа пожежу горить загорівся загорілася вогонь feuer brand brennt flammen feu incendie flammes brûle fuego incendio llamas arde ardiendo fuoco fiamme brucia pożar ogień pali płonie ხანძარი ცეცხლი იწვის",
    "stroke инсульт інсульт schlaganfall avc ictus udar ინსულტი",
];
/// More forms of `BREATH`, only for a complete sentence: "stopped breathing", "cannot breathe".
const BREATHED: &str = "breathed дышать дышал дышала дихати дихав дихала atmen atmete geatmet respirer respirait respirar respiraba respirare respirava oddychać oddychał oddychała სუნთქავდა";
const STOPPED: &str = "stops cannot cant перестаёт перестает перестає aufgehört aufgehörte arrêté arrête cessé cesse deja dejado smette przestaje შეწყვიტა შეუწყდა ვერ ვეღარ";
/// Ordinary words that are also in the names of urgent guides. The words of the first line are never a subject. One thing, or two of one line, is not an urgent subject: "Where can I buy a pan for the kitchen?" A flood has two lines: "water in the house".
const EVERYDAY: [&str; 9] = [
    "after in place person change buy pay open cost weekend после место человек поменять купить оплатить сменить выходные выходных після місце людина замінити купити оплатити вихідні вихідних nach ort person wechseln wechsle kaufen bezahlen bezahle après dans place personne changer acheter payer coûte después lugar persona cambiar cambio comprar compro pagar dopo posto persona cambiare cambio comprare compro pagare po miejsce osoba wymienić kupić zapłacić შემდეგ ადგილი ადამიანი შევცვალო ვიყიდო გადავიხადო",
    "kitchen pan frying cooking oil кухня кухни кухне кухню сковорода сковороду масло кухні сковороди олія олію küche pfanne öl cuisine poêle huile cocina sartén aceite cucina padella olio kuchnia kuchni kuchnię patelnia patelnię olej სამზარეულო სამზარეულოში სამზარეულოსთვის ტაფა ზეთი",
    "house home building дом дома доме дому здание здания здании будинок будинку будинки будівля будівлі haus hause gebäude maison bâtiment casa edificio dom domu budynek budynku სახლი სახლში სახლის შენობა შენობის",
    "car машина машины машине машину автомобиль автомобиля машини машині авто auto wagen voiture coche macchina samochód samochodu samochodem samochodzie მანქანა მანქანის მანქანით",
    "water вода воды воде воду води воді wasser eau l'eau agua acqua l'acqua nell'acqua woda wody wodę wodzie წყალი წყლის წყალში",
    "power electricity electric line wire cable электричество электричества электричеством линия линии провод провода електрика електрику електрики лінія лінії дріт strom stromleitung leitung électricité l'électricité d'électricité électrique ligne câble electricidad eléctrica línea cable elettricità elettrica linea cavo prąd prądu linia linii kabel დენი დენის ხაზი ხაზის",
    "battery lithium phone charge charger телефон телефона зарядить зарядка зарядити заряджання handy telefon laden aufladen téléphone recharger charger móvil teléfono cargar telefono ricaricare caricare telefonu naładować ładowarka ტელეფონი დავტენო დატენვა батарея батареи батарею батарейка батарейку батарейки аккумулятор аккумулятора батарейки акумулятор акумулятора batterie batterien akku pile batería pila batteria bateria baterii baterię akumulator akumulatora ბატარეა ელემენტი აკუმულატორი",
    "gas cylinder bottle газ газа газовый баллон баллона газу газовий балон балона gasflasche flasche gaz bouteille bombona botella bombola bottiglia butla butlę butelka გაზი გაზის ბალონი",
    "clothes sugar одежда одежду одежды сахар сахара одяг одягу цукор цукру kleidung zucker vêtements sucre ropa azúcar vestiti zucchero ubranie ubrania cukier cukru ტანსაცმელი შაქარი",
];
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

pub(crate) fn keys(text: &str) -> Vec<Vec<char>> {
    words(text).into_iter().map(|word| word.0).collect()
}

/// The key, the written word without accents, and if it has only Latin letters.
pub(crate) type Word = (Vec<char>, String, bool);

pub(crate) fn words(text: &str) -> Vec<Word> {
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
            // A copied text can have invisible characters in a word.
            '\u{ad}' | '\u{200b}'..='\u{200f}' | '\u{2060}'..='\u{206f}' | '\u{feff}' => {}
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

/// The words of `subjects`.
struct Vocabulary {
    states: Vec<Vec<Word>>,
    everyday: Vec<Vec<Word>>,
    breath: Vec<Word>,
    stopped: Vec<Word>,
}

static VOCABULARY: LazyLock<Vocabulary> = LazyLock::new(|| Vocabulary {
    states: STATES.iter().map(|group| words(group)).collect(),
    everyday: EVERYDAY.iter().map(|group| words(group)).collect(),
    breath: words(&format!("{BREATH} {BREATHED}")),
    stopped: words(&format!("{NOT} {STOPPED}")),
});

/// The word or another form of it, but no spelling error.
fn is_in(group: &[Word], word: &Word) -> bool {
    let is_same = |known: &Word| {
        let is_long = word.0.len() > 4 && known.0.len() > 4;
        known == word || is_long && quality(&word.0, &known.0, false, false) > TYPO
    };
    group.iter().any(is_same)
}

impl Vocabulary {
    /// "Does not breathe", "stopped breathing", "cannot breathe": the other word is near and can be on both sides.
    fn has_no_breath(&self, words: &[Word], index: usize) -> bool {
        let near = &words[index.saturating_sub(3)..words.len().min(index + 3)];
        is_in(&self.breath, &words[index]) && near.iter().any(|word| is_in(&self.stopped, word))
    }

    fn state(&self, word: &Word) -> Option<usize> {
        self.states.iter().position(|group| is_in(group, word))
    }

    fn everyday(&self, word: &Word) -> Option<usize> {
        self.everyday.iter().position(|group| is_in(group, word))
    }
}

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
pub(crate) fn distance(a: &[char], b: &[char], rest: usize) -> usize {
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
pub(crate) fn quality(query: &[char], word: &[char], typing: bool, typos: bool) -> f32 {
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
    /// The groups of `STATES` in the names.
    states: Vec<usize>,
    text: Vec<Vec<char>>,
    urgent: bool,
    general: bool,
}

#[derive(Default)]
struct Match {
    /// The match in the names, the title or the terms.
    subject: f32,
    is_title: bool,
    is_name: bool,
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
            found.is_name |= has(&self.title) || has(&self.names);
            found.subject = if is_same { 1. } else { found.subject.min(1.) };
            found.score = if is_same { 1. } else { found.score.min(1.) };
        }
        found
    }

    fn find_word(&self, word: &[char], typing: bool) -> Match {
        let best = |words: &[Vec<char>], typos| {
            words
                .iter()
                .map(|w| quality(word, w, typing, typos))
                .fold(0., f32::max)
        };
        // Another form of the word is as good as the word, so the input order decides.
        let level = |quality: f32| if quality > TYPO { 1. } else { quality };
        let (in_title, in_names) = (best(&self.title.words, true), best(&self.names.words, true));
        let title = level(in_title);
        let names = level(in_names) * NAME;
        let subject = title.max(names).max(level(best(&self.terms.words, true)));
        let score = if subject > 0. {
            subject
        } else {
            best(&self.text, false) * TEXT
        };
        Match {
            subject,
            is_title: title > 0.,
            // "Cheese" is near to "chest", so a spelling error alone is not a name.
            is_name: in_title.max(in_names) > TYPO,
            score,
        }
    }
}

/// A subject of a complete text.
#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct TextSubject {
    pub id: String,
    /// Two words of the text belong to the subject, or one word that names it and is not in other guides.
    pub is_certain: bool,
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
        let cards = entries
            .into_iter()
            .map(|entry| {
                let mut text = keys(&entry.text);
                text.sort_unstable();
                text.dedup();
                let names = words(&entry.names);
                Card {
                    states: names
                        .iter()
                        .filter_map(|word| VOCABULARY.state(word))
                        .collect(),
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

    /// The subjects of a complete sentence. `search` is for a person who still writes: it also finds the start of a word and each word in the text of a card.
    pub fn subjects(&self, text: &str) -> Vec<TextSubject> {
        let text: String = text.chars().take(QUERY_LIMIT).collect();
        let all = words(&text);
        let terms: Vec<(&Word, Vec<char>)> = all
            .iter()
            .enumerate()
            .zip(MEANINGS.find(&all))
            .map(|((index, word), mut meanings)| {
                if !meanings.contains(&NO_BREATH) && VOCABULARY.has_no_breath(&all, index) {
                    meanings.push(NO_BREATH);
                }
                (word, meanings)
            })
            .filter(|(word, meanings)| {
                !meanings.is_empty()
                    || !self.stop.contains(&word.0) && !crate::answers::is_question_word(&word.0)
            })
            .collect();
        let cards: Vec<&Card> = self.cards.iter().filter(|card| !card.general).collect();
        // For each word, the value for each card: no match, a match, or a match in the name.
        let matches: Vec<Vec<(bool, bool)>> = terms
            .iter()
            .map(|(word, meanings)| {
                let find = |card: &&Card| {
                    if meanings.is_empty() {
                        let found = card.find(Some(&word.0), None, false);
                        return (found.subject > 0., found.is_name);
                    }
                    let found: Vec<Match> = meanings
                        .iter()
                        // A child is not a subject.
                        .filter(|meaning| !matches!(**meaning, IS_BABY | IS_CHILD))
                        .map(|&meaning| card.find(None, Some(meaning), false))
                        .filter(|found| found.subject > 0.)
                        .collect();
                    // A person without breath is always the subject.
                    let is_name = found.iter().any(|m| m.is_name) || meanings.contains(&NO_BREATH);
                    (!found.is_empty(), !found.is_empty() && is_name)
                };
                cards.iter().map(find).collect()
            })
            .collect();
        // "Water" and "house" are in the names of urgent guides and in many others, so one of them is not a subject.
        let others: Vec<usize> = terms
            .iter()
            .zip(&matches)
            .map(|((_, meanings), row)| {
                if meanings.contains(&NO_BREATH) {
                    return 0;
                }
                let others = cards.iter().zip(row);
                others
                    .filter(|(card, found)| !card.urgent && found.0)
                    .count()
            })
            .collect();
        let states: Vec<Option<usize>> = terms.iter().map(|t| VOCABULARY.state(t.0)).collect();
        let everyday: Vec<Option<usize>> = terms.iter().map(|t| VOCABULARY.everyday(t.0)).collect();
        let mut found = Vec::new();
        for (index, card) in cards.iter().enumerate() {
            let used: Vec<usize> = (0..terms.len()).filter(|&t| matches[t][index].0).collect();
            let has_state = states
                .iter()
                .flatten()
                .any(|state| card.states.contains(state));
            if used.is_empty() && !has_state {
                continue;
            }
            // For an urgent guide, ordinary things need another word that is not one of them.
            let (things, strong): (Vec<usize>, Vec<usize>) = used
                .iter()
                .partition(|&&t| card.urgent && everyday[t].is_some());
            let mut named: Vec<Option<usize>> = things
                .iter()
                .filter(|&&t| matches[t][index].1 && everyday[t] != Some(0))
                .map(|&t| everyday[t])
                .collect();
            named.sort_unstable();
            named.dedup();
            let is_strong = |&t: &usize| {
                matches[t][index].1 && others[t] < 2 || others[t] == 0 && terms.len() == 2
            };
            found.push(TextSubject {
                id: card.id.clone(),
                is_certain: has_state
                    || named.len() > 1
                    || !strong.is_empty() && (used.len() > 1 || used.len() == terms.len())
                    || strong.iter().any(is_strong),
            });
        }
        found
    }

    /// The IDs of the entries, best first. The last word can be incomplete.
    pub fn search(&self, query: &str) -> Vec<String> {
        let query: String = query.chars().take(QUERY_LIMIT).collect();
        let typing = query.chars().next_back().is_some_and(char::is_alphanumeric);
        let all = words(&query);
        let only_stop = all.iter().all(|word| self.stop.contains(&word.0));
        let last = all.last().map(|word| &word.0[..]);
        let mut terms: Vec<(Option<&[char]>, Option<char>)> = Vec::new();
        for (word, meanings) in all.iter().zip(MEANINGS.find(&all)) {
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
                terms.push((word, same));
            }
            let others = meanings.iter().skip(usize::from(same.is_some()));
            terms.extend(others.map(|&meaning| (None, Some(meaning))));
        }
        let mut subject = vec![0f32; self.cards.len()];
        let mut score = vec![0f32; self.cards.len()];
        let mut found = vec![0f32; self.cards.len()];
        let mut in_title = vec![0; self.cards.len()];
        let mut has_topic = vec![false; self.cards.len()];
        let (mut total, mut known) = (0., 0);
        for (word, meaning) in terms {
            let typing = typing && word == last;
            let matches: Vec<Match> = self
                .cards
                .iter()
                .map(|card| card.find(word, meaning, typing))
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
    fn a_state_is_urgent_and_an_ordinary_thing_is_not() {
        let index = SearchIndex::new(vec![
            SearchEntry {
                names: "cooking pan fire kitchen".into(),
                ..entry("pan", "Cooking fire", "", true)
            },
            SearchEntry {
                names: "car in water".into(),
                ..entry("flood", "Car in a flood", "", true)
            },
            SearchEntry {
                names: "unconscious".into(),
                ..entry("faint", "Recovery position", "", true)
            },
            entry("breath", "Resuscitation", "not breathing", true),
        ]);
        let is_certain = |text: &str| index.subjects(text).iter().any(|s| s.is_certain);
        for text in [
            "Where can I buy a pan for the kitchen?",
            "Where can I get water?",
            "How much is a car on the ferry?",
            "She breathes well after the long walk",
        ] {
            assert!(!is_certain(text), "{text}");
        }
        for text in [
            "Our car is in the water near the bridge",
            "My aunt fainted this morning in the kitchen of the neighbours",
            "On the beach my sister suddenly stopped breathing",
            "Meine Schwester hat am Strand plötzlich aufgehört zu atmen",
            "Mia sorella ha smesso di respirare in spiaggia",
        ] {
            assert!(is_certain(text), "{text}");
        }
    }

    #[test]
    fn a_complete_sentence_has_only_its_own_subjects() {
        let index = SearchIndex::new(vec![
            SearchEntry {
                names: "bleeding кровотечение".into(),
                ..entry("bleeding", "Bleeding", "blood кровь рана", true)
            },
            SearchEntry {
                names: "car snow".into(),
                ..entry("snow", "Car in snow", "winter медицина", true)
            },
        ]);
        let ids = |text: &str| -> Vec<(String, bool)> {
            index
                .subjects(text)
                .into_iter()
                .map(|s| (s.id, s.is_certain))
                .collect()
        };
        assert_eq!(
            ids("My brother fell from the roof and he is bleeding"),
            [("bleeding".to_string(), true)]
        );
        assert_eq!(
            ids("When does the ferry run in winter?"),
            [("snow".to_string(), false)]
        );
        // Not the start of "медицина".
        assert!(ids("Где купить мёд").is_empty() && ids("").is_empty());
        // The general word "car" is also in other guides. With a second word, the subject is certain.
        let index = SearchIndex::new(vec![
            SearchEntry {
                names: "car water sinking".into(),
                ..entry("flood", "Car in a flood", "", true)
            },
            entry("snow", "Snow", "car", false),
            entry("fuel", "Fuel", "car", false),
            entry("breath", "Resuscitation", "not breathing", true),
        ]);
        let is_certain = |text: &str| {
            index
                .subjects(text)
                .iter()
                .any(|s| s.id != "snow" && s.id != "fuel" && s.is_certain)
        };
        assert!(!is_certain(
            "How much does it cost to take a car on the ferry?"
        ));
        assert!(is_certain("The car is sinking near the ferry"));
        assert!(is_certain(
            "My grandfather fell in the bathroom near the door and he is not breathing"
        ));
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

    /// The recovery position is only for a person who breathes.
    #[test]
    fn a_person_who_does_not_breathe_needs_resuscitation() {
        let adult = "resuscitation not breathing unconscious не дышит без сознания не дихає nie oddycha nieprzytomny atmet nicht bewusstlos ne respire pas inconscient no respira inconsciente";
        let mut recovery = entry(
            "recovery",
            "Recovery position",
            "breathing дышит atmet respire respira",
            true,
        );
        recovery.names = "unconscious сознания bewusstlos inconscient inconsciente".into();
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
