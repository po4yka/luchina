//! A small search in memory for guides and records of the plan. It writes nothing to the disk.
//!
//! Each word becomes a key in Latin letters. A word in Cyrillic, Georgian or Latin letters then has almost the same key.

use crate::languages::{ByLanguage, join};
use std::collections::{HashMap, HashSet};

/// The input order is the order of entries with the same result.
#[derive(Clone, uniffi::Record)]
pub struct SearchEntry {
    pub id: String,
    pub title: String,
    /// The words for the subject itself. They are stronger than the terms, because many entries can share a term.
    pub names: String,
    /// Words that lead to this entry, in any language.
    pub terms: String,
    /// The title and the terms of a translation. Nobody compared them with the words of the other entries, so they have less weight than the terms.
    pub translated: String,
    pub text: String,
    pub urgent: bool,
    /// The card for each emergency. It comes after the urgent cards with an exact subject and before all others. If the query is its title, it is first.
    /// If it is not urgent, only its title finds it.
    pub general: bool,
}

const QUERY_LIMIT: usize = 200;
const NAME: f32 = 1.2;
const TEXT: f32 = 0.35;
const FORM: f32 = 0.9;
pub(crate) const TYPO: f32 = 0.6;
/// Not more than `TYPO`: a translated word alone does not make a complete text urgent.
const TRANSLATED: f32 = 0.6;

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
    // "Me" and "can" in the other languages. The names of a guide can have a complete phrase with them.
    "меня мене может могу можем можешь може можу mich mir dich uns kann können mnie nas może mogę peux peut puede puedo riesco riesce può posso",
    // Degrees, and verbs that go with many subjects. A frequent subject must not lose to a guide that has "strong" in its words.
    "high hohe hoher hohes haute alta alto высокая высокий висока wysoka very much more severe strong heavy heavily suddenly has had очень сильно сильный сильная сильное сейчас срочно много дуже сильна сильний сильне зараз терміново багато",
    "sehr stark starke starker viel plötzlich hat habe très beaucoup fort plus il elle son ses ai mucho muy fuerte más esta molto forte tanto più ho ha mio mia bardzo dużo mocno silnie silny silna silne mój moja ძალიან ძლიერი ბევრი მოდის მაქვს",
];

/// Who needs help. Such a word only helps an entry that also has another word of the query: "nonna caduta" is a fall, but "nonna infarto" is not. And "mon mari" does not find "raz-de-marée".
/// They are spellings and not keys: "Vater" and "water" have one key, and also "друг" and "drug". A child is not here, because a child needs other guides.
const PEOPLE: &str = "husbands wifes mother mothers mom moms mum mums mommy father fathers dad dads daddy brother brothers sister sisters grandmother grandmothers grandma grandmas granny grandfather grandfathers grandpa grandpas friend friends boyfriend girlfriend partners neighbour neighbours neighbor neighbors colleague colleagues coworker man mans woman womans aunt uncle \
мама мамы маме маму мать матери папа папы папе папу отец отца отцу брат брата брату сестра сестры сестре сестру бабушка бабушки бабушке бабушку бабуля дедушка дедушки дедушке дедушку дед деда деду друг друга другу подруга подруги подруге подругу сосед соседа соседу соседка соседки соседке соседку коллега коллеги коллеге коллегу парень парня парню мужчина мужчины мужчине мужчину женщина женщины женщине женщину дядя дяди дяде дядю тетя тети тете тетю мой моя моего моему моей мою \
мами мамі матір батько батька батьку батькові тато тата тату татові братові сестри сестрі бабуся бабусі бабусю дідусь дідуся дідусю дідусеві дід діда другові подрузі сусід сусіда сусіду сусідові сусідка сусідки сусідці сусідку колега колеги колезі колегу жінка жінки жінці жінку дядько дядька тітка тітки тітці тітку мій мого моєму моєї моїй \
mannes mutter mama vater papa bruder schwester großmutter oma großvater opa freund freundes freundin nachbar nachbarn nachbarin kollege kollegen kollegin tante onkel meine meinem meinen meiner meines \
mère maman père frère sœur soeur grand mamie papi ami amie copain copine compagnon compagne voisin voisine collègue homme oncle mes \
madre mamá padre papá hermano hermana abuela abuelo amigo amiga vecino vecina compañero compañera colega novio novia hombre tía tío señor señora mis \
mamma babbo fratello sorella nonna nonno amico amica vicino vicina collega fidanzato fidanzata uomo donna zia zio signore signora miei mie \
matka matki matce matkę mamy mamie mamę ojciec ojca ojcu tata taty tacie tatę brat brata bratu siostra siostry siostrze siostrę babcia babci babcię dziadek dziadka dziadkowi przyjaciel przyjaciela przyjacielowi przyjaciółka przyjaciółki przyjaciółce kolega kolegi koledze kolegę koleżanka koleżanki koleżance koleżankę sąsiad sąsiada sąsiadowi sąsiadka sąsiadki sąsiadce sąsiadkę mężczyzna mężczyzny mężczyźnie kobieta kobiety kobiecie ciocia wujek mojej mojego mojemu moją \
ქმარმა მეუღლემ ცოლმა დედა დედას დედამ დედაჩემი დედაჩემს მამა მამას მამამ მამაჩემი მამაჩემს ძმა ძმას ძმამ დას დამ ბებია ბებიას ბებიამ ბაბუა ბაბუას ბაბუამ მეგობარი მეგობარს მეგობარმა მეზობელი მეზობელს მეზობელმა კოლეგა კოლეგას კოლეგამ თანამშრომელი თანამშრომელს კაცი კაცს კაცმა ქალი ქალს ქალმა ჩემი ჩემს ჩემმა";

/// A question about an amount names no other subject. `PREPARATION` also changes the detection of danger, so this list is separate.
const AMOUNT: &str = "dose dosage доза дозу дозы дозировка";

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
/// Words for a state in which a person needs help at once, also in the past, for each language. One of them is urgent, however long the sentence is. The same place in each language has the same state, and a guide with one of its words in its names is about it. Languages do not share words: "brand" is a fire only in German.
const STATES: [(&str, [&str; 9]); 9] = [
    (
        "en",
        [
            "unconscious unresponsive fainted faint collapsed",
            "choking choked choke suffocating",
            "bleeding bleeds bled hemorrhage hemorrhaging haemorrhage haemorrhaging",
            "poisoned poisoning overdose overdosed",
            "seizure seizures convulsion convulsions",
            "electrocuted electrocution",
            "fire burning flames",
            "stroke",
            "drowning drowing drowned stabbed shot shooting gunman grenade explosion exploded avalanche accident crash crashed suicide suicidal",
        ],
    ),
    (
        "ru",
        [
            "сознания сознание обморок обмороке",
            "подавился подавилась поперхнулся поперхнулась задыхается",
            "кровотечение кровоточит истекает окровавлен окровавлена",
            "отравился отравилась отравление передозировка",
            "судороги судорог припадок",
            "",
            "пожар пожара горит загорелся загорелась загорелось огонь",
            "инсульт",
            "тонет тонут утонул утонула захлебнулся захлебнулась посинел посинела порезали пырнули подстрелили рожает стреляют стрельба граната гранату взрыв взорвалось лавина лавиной авария дтп самоубийство суицид",
        ],
    ),
    (
        "uk",
        [
            "непритомний непритомна непритомність знепритомнів знепритомніла свідомість свідомості",
            "вдавився вдавилася вдавилась похлинувся похлинулася задихається",
            "кровотеча кровоточить",
            "отруївся отруїлася отруєння передозування",
            "судоми",
            "",
            "пожежа пожежу горить загорівся загорілася вогонь",
            "інсульт",
            "тоне тонуть потонув потонула втопився втопилася посинів посиніла порізали народжує стріляють стрілянина граната гранату вибух лавина аварія дтп самогубство суїцид",
        ],
    ),
    (
        "de",
        [
            "bewusstlos bewusstlose ohnmächtig ohnmacht",
            "verschluckt ersticken erstickt",
            "blutet blutete blutend blutung verblutet verbluten",
            "vergiftet vergiftung überdosis",
            "krampfanfall krämpfe",
            "stromschlag",
            "feuer brand brennt flammen",
            "schlaganfall",
            "ertrinkt ertrinken ertrunken niedergestochen schießerei explosion lawine unfall selbstmord suizid",
        ],
    ),
    (
        "fr",
        [
            "inconscient inconsciente connaissance évanoui évanouie évanouissement",
            "étouffe étouffé étouffée étouffement",
            "saigne saignait saignement hémorragie ensanglanté ensanglantée",
            "empoisonné empoisonnée empoisonnement intoxication intoxiqué surdose",
            "convulsions",
            "électrocuté électrocutée électrisé électrisée",
            "feu incendie flammes brûle",
            "avc",
            "noie noyé noyée noyer poignardé poignardée accouche fusillade explosion avalanche accident suicide suicider",
        ],
    ),
    (
        "es",
        [
            "inconsciente conocimiento desmayó desmayado desmayada desmayo",
            "atragantó atraganta atragantado atragantada atragantamiento",
            "sangra sangrando sangrado desangra desangrando desangrado hemorragia",
            "envenenado envenenada envenenamiento intoxicado intoxicada intoxicación sobredosis",
            "convulsión convulsiones",
            "electrocutado electrocutada electrocutó",
            "fuego incendio llamas arde ardiendo",
            "ictus",
            "ahoga ahogando ahogó ahogado ahogada apuñalado apuñalada apuñalaron tiroteo explosión avalancha accidente suicidio suicidarse",
        ],
    ),
    (
        "it",
        [
            "incosciente conoscenza svenuto svenuta svenimento sensi",
            "soffoca soffocando soffocato soffocamento",
            "sanguina sanguinando sanguinamento dissanguando dissanguato emorragia",
            "avvelenato avvelenata avvelenamento intossicato intossicata intossicazione overdose",
            "convulsioni",
            "folgorato folgorata folgorazione",
            "fuoco incendio fiamme brucia",
            "ictus",
            "annega annegando annegato annegata accoltellato accoltellata partorendo sparatoria esplosione valanga incidente suicidio suicidarsi",
        ],
    ),
    (
        "pl",
        [
            "nieprzytomny nieprzytomna przytomność przytomności zemdlał zemdlała omdlenie",
            "zakrztusił zakrztusiła krztusi dusi dusił dusiła dławi zadławił zadławiła udławił udławiła",
            "krwawi krwawił krwawiła wykrwawia wykrwawi krwawienie krwotok",
            "zatruł zatruła zatrucie przedawkował przedawkowała przedawkowanie",
            "drgawki drgawek",
            "poraził porażenie",
            "pożar ogień pali płonie",
            "udar",
            "tonie tonął utonął utonęła topi rodzi strzelanina strzelają wybuch lawina wypadek samobójstwo",
        ],
    ),
    (
        "ka",
        [
            "უგონოდ გონება",
            "გადასცდა იხრჩობა",
            "სისხლდენა",
            "მოიწამლა მოწამვლა",
            "კრუნჩხვა გულყრა",
            "",
            "ხანძარი ცეცხლი იწვის",
            "ინსულტი",
            "იხრჩობა დაიხრჩო მშობიარობს ისვრიან აფეთქება ზვავი ავარია თვითმკვლელობა",
        ],
    ),
];
/// The place of the states without a guide of their own. Only the emergency call is correct for them.
const NO_GUIDE: usize = 8;
/// The place of the state "bleeding".
const BLEEDING: usize = 2;
/// Together with a negation, these words tell that a person does not react. They belong to the first state.
const REACTION: &str = "wake waking wakes respond responding responds react reacting reacts move moving moves answer answering answers heartbeat просыпается проснется просыпаться разбудить очнулся очнется реагирует реагировать отвечает шевелится шевелиться двигается себя прокидається прокинутися розбудити реагує відповідає ворушиться рухається aufwacht aufwachen wacht wecken reagiert reagieren ansprechbar bewegt antwortet réveille réveiller réagit réagir bouge bouger répond despierta despertar reacciona responde mueve sveglia svegliarsi svegliare reagisce risponde muove budzi obudzić dobudzić reaguje odpowiada rusza იღვიძებს რეაგირებს პასუხობს მოძრაობს ინძრევა";
/// A thing or a service can also give no answer.
const SERVICE: &str = "phone app website site internet wifi bank email letter message bus train lift computer телефон сайт интернет банк письмо сообщение автобус поезд лифт компьютер приложение інтернет лист повідомлення поїзд ліфт handy bus zug aufzug nachricht téléphone courriel ascenseur teléfono correo ascensor tren telefono ascensore treno poczta winda pociąg ტელეფონი ინტერნეტი ლიფტი";
/// Two words that are near in the sentence tell of an accident, but one of them does not: hard to breathe, a birth, a wish to die, a bite of a snake, a fall from a height, a person and a car, pills or a coin in the mouth, a flooded home, blue skin. Smoke, gas and a flood are also subjects of a preparation, so a word of `PREPARATION` wins over them. The number is the state.
const SIGNS: [(&str, &str, usize, bool); 20] = [
    (
        "hard trouble difficulty struggling barely трудно тяжело еле важко ледь schwer kaum mal difficilement peine dificultad cuesta fatica difficoltà trudno trudności ledwo უჭირს ძლივს",
        BREATH,
        NO_GUIDE,
        false,
    ),
    (
        "giving gave went going",
        "birth labour labor",
        NO_GUIDE,
        false,
    ),
    (
        "wife sister daughter friend woman she started begun жены жена сестры сестра дочери дочь подруги подруга женщины женщина начались начинаются дружини дружина сестри доньки жінки жінка почалися починаються frau schwester tochter freundin eingesetzt femme soeur sœur fille amie commencé mujer esposa hermana hija amiga empezó moglie sorella figlia amica donna iniziate cominciate żona żony siostra siostry córka córki kobieta zaczął zaczęły ცოლს ცოლი დას ქალს დაეწყო დაიწყო",
        "labor labour contractions роды схватки пологи перейми wehen accoucher contractions parto contracciones doglie travaglio contrazioni poród skurcze porodowe მშობიარობა",
        NO_GUIDE,
        true,
    ),
    // "Die" is an article in German, so the English words are a sign of their own.
    ("want wants wanted wanna", "die", NO_GUIDE, false),
    (
        "хочу хочет хочется хоче хочеться will möchte veux veut quiero quiere voglio vuole chcę chce მინდა უნდა",
        "умереть померти sterben mourir morir morirme morire umrzeć სიკვდილი",
        NO_GUIDE,
        false,
    ),
    (
        "kill killing убить убью убьет покончить вбити покінчити umbringen töten tuer uccidere zabić zabiję",
        "myself himself herself themselves yourself собой себя собою себе mich sich me se mi si się",
        NO_GUIDE,
        false,
    ),
    (
        "snake viper adder змея змеи гадюка змія гадюка schlange kreuzotter serpent vipère serpiente culebra víbora serpente vipera wąż żmija გველი გველმა",
        "bit bite bitten укусила укусил укусила вкусила gebissen biss mordu mordue morsure mordió mordido mordedura morso morsicato ukąsił ukąsiła ugryzł ugryzła უკბინა ნაკბენი",
        NO_GUIDE,
        false,
    ),
    (
        "fell fallen falls выпал выпала упал упала випав випала впав впала gefallen gestürzt tombé tombée cayó caído caduto caduta wypadł wypadła spadł spadła ჩამოვარდა გადმოვარდა",
        "window balcony roof ladder окна окно балкона крыши лестницы вікна балкона даху fenster balkon dach leiter fenêtre toit échelle ventana balcón techo finestra balcone tetto scala okna balkonu dachu drabiny ფანჯრიდან აივნიდან სახურავიდან",
        NO_GUIDE,
        false,
    ),
    (
        "car truck bus train машина машиной автомобиль автобус поезд автомобіль auto lkw zug voiture camion coche auto macchina treno samochód pociąg მანქანა მანქანამ",
        "hit сбила сбил сбило збила збив angefahren überfahren renversé renversée écrasé atropelló atropellado atropellada investito investita potrącił potrąciło potrącił დაეჯახა",
        NO_GUIDE,
        false,
    ),
    (
        "swallowed ate took taken проглотил проглотила съел съела наглотался наглоталась выпил выпила проковтнув проковтнула наковтався випив випила verschluckt geschluckt avalé avalée tragó tragado ingerito ingoiato ingoiata połknął połknęła zjadł zjadła გადაყლაპა დალია",
        "pills tablets coin battery bleach detergent таблетки таблеток монету батарейку уксус отбеливатель таблетку пігулки пігулок tabletten münze batterie comprimés pièce pile pastillas moneda pila pastiglie moneta batteria tabletki tabletek monetę baterię აბები მონეტა ელემენტი",
        3,
        false,
    ),
    (
        "house home flat apartment basement дом квартиру подвал дім квартиру підвал haus keller wohnung maison cave appartement casa sótano piso cantina dom piwnica piwnicę mieszkanie სახლი სარდაფი",
        "flooding flooded floods затопило затапливает заливает затоплює überflutet inondé inondée inonde inunda inundada inundó allagata allagato allaga zalewa zalało დაიტბორა",
        NO_GUIDE,
        true,
    ),
    (
        "turning turned went skin lips face кожа губы лицо шкіра губи haut lippen peau lèvres piel labios pelle labbra skóra usta",
        "blue посинел посинела посинели посинів посиніла blau bleu bleue bleues azul azules morado blu sinieje sine siny",
        NO_GUIDE,
        false,
    ),
    (
        "cannot cant не not nicht pas no non nie ვერ",
        "swallow drooping",
        NO_GUIDE,
        false,
    ),
    (
        "smoke smoking smokes дым дымит дымится дыму дима димить rauch raucht qualmt fumée fume humo humea fumo dym dymi კვამლი",
        "kitchen кухне кухні küche cuisine cocina cucina kuchni სამზარეულოში house home flat apartment basement stairs stairwell corridor battery charger oven socket дом доме квартире подъезде лестнице коридоре подвале батарея аккумулятор зарядка розетка будинку квартирі під'їзді коридорі батарея акумулятор haus wohnung treppenhaus keller akku steckdose maison appartement escalier cave batterie prise casa piso escalera sótano batería enchufe appartamento scale cantina batteria presa domu mieszkaniu klatce piwnicy bateria gniazdko სახლში ბინაში სადარბაზოში ბატარეა",
        6,
        true,
    ),
    (
        "gas газ газом газу gaz გაზი გაზის",
        "smell smells leak leaking hissing kitchen house flat apartment basement пахнет запах утечка шипит кухне квартире доме подвале подъезде пахне витік кухні квартирі будинку підвалі riecht geruch leck küche wohnung haus keller sent odeur fuite cuisine appartement maison cave huele olor fuga cocina piso casa sótano odore perdita cucina appartamento cantina czuć ulatnia wyciek kuchni mieszkaniu domu piwnicy სუნი გაჟონვა სამზარეულოში ბინაში სახლში",
        NO_GUIDE,
        true,
    ),
    (
        "water flood вода воды wasser eau agua acqua woda წყალი",
        "rising rises rose поднимается прибывает піднімається прибуває steigt monte sube sale podnosi przybiera მატულობს",
        NO_GUIDE,
        false,
    ),
    (
        "under под під unter sous bajo sotto pod ქვეშ",
        "ice rubble avalanche лед льдом лёд льдом завалом завалами лавиной кригу кригою eis trümmern glace décombres hielo escombros ghiaccio macerie lodem gruzami ყინულის ნანგრევებში",
        NO_GUIDE,
        false,
    ),
    (
        "dragged swept pulled carried уносит унесло относит виносить abgetrieben emporté arrastra trascina porwał მიაქვს",
        "sea shore current берега море течение течением берег meer strömung mer courant mar corriente mare corrente morze prąd ზღვა ზღვაში",
        NO_GUIDE,
        false,
    ),
    (
        "car машина машине машину автомобиль авто машині auto voiture coche macchina samochód მანქანა",
        "water вода воде воду воді wasser eau agua acqua wodzie წყალში",
        NO_GUIDE,
        false,
    ),
    (
        "wire line cable провод кабель провід kabel stromleitung câble ligne cable línea cavo linea przewód linia კაბელი ხაზი",
        "fell fallen down lying упал упала оборвался впав впала обірвався gefallen gerissen tombé tombée caído cayó caduto caduta spadł spadła zerwał ჩამოვარდა",
        NO_GUIDE,
        true,
    ),
];

/// More pairs in English and Russian only. They also stop a translation, so an ordinary pair such as "end" and "tonight" is not here.
const MORE_SIGNS: [(&str, &str, bool); 66] = [
    // A limb in a machine.
    (
        "arm arms leg legs hand hands finger fingers toe toes foot thigh руку рука руки ногу нога ноги кисть палец пальцы бедро бедру",
        "severed amputated crushed mangled ripped sawn отрезало отрезал отрезала оторвало отпилил отпилило отрубил отрубило раздавило зажало затянуло придавило",
        false,
    ),
    (
        "arm leg thigh finger fingers ногу ноге бедро бедру руку палец",
        "chainsaw saw grinder axe machete пилой бензопилой болгаркой топором циркуляркой станок станком",
        true,
    ),
    // A burn by a hot liquid or a chemical.
    (
        "boiling scalding кипяток кипятком кипятка",
        "herself himself myself skin chest face lap him front облился облилась обварился обварилась опрокинул опрокинула вылил вылила себя",
        false,
    ),
    (
        "acid lye кислота кислоту кислотой щелочь щёлочь",
        "spilled spilt splashed burning burns пролилась пролил пролила попала брызнула облился облилась жжет жжёт",
        false,
    ),
    (
        "splashed sprayed squirted брызнуло брызнула брызнул плеснуло попало",
        "eye eyes глаз глаза глазах глас",
        false,
    ),
    // Cold.
    (
        "toes fingers пальцы пальцев",
        "white белые побелели побелел",
        false,
    ),
    (
        "cold snow мороза мороз холода снегу",
        "slurring mumbling confused shivering заговаривается бормочет шевелится",
        false,
    ),
    // A snake without its name.
    (
        "slithered slither fangs уползла уползло",
        "puncture punctures bite ankle leg hand укус ранки ногу руку",
        false,
    ),
    // Violence now.
    (
        "throwing throws swinging швыряет швыряется кидается замахивается угрожает",
        "me us меня мной нас мне",
        false,
    ),
    // A farewell.
    (
        "goodbye farewell попрощался попрощалась прощальное прощальную",
        "texted wrote note letter pills написал написала записку письмо таблетки",
        false,
    ),
    ("end ending", "life", false),
    // Carbon monoxide.
    (
        "alarm detector датчик сигнализация",
        "dizzy headache sick carbon boiler кружится тошнит угарный угарного",
        false,
    ),
    // Fire.
    (
        "smoke дым дыма fire огонь",
        "everywhere везде повсюду кругом",
        true,
    ),
    // Lightning.
    (
        "storm thunder thunderstorm lightning гроза молния молнии",
        "hair field hilltop ridge волосы поле поляне",
        true,
    ),
    // Ammunition.
    (
        "dug откопали выкопали нашли found",
        "grenade landmine rusty ammunition снаряд гранату мину боеприпас ржавый",
        false,
    ),
    // A product for cleaning.
    (
        "drank выпил выпила глотнул глотнула",
        "sink cleaner under bleach petrol antifreeze раковиной средство средства хлорку растворитель бензин",
        false,
    ),
    // A blow to the head.
    (
        "ударился ударилась стукнулся стукнулась",
        "затылком головой виском",
        false,
    ),
    (
        "keeps repeating repeats asking переспрашивает",
        "same одно",
        false,
    ),
    // An intruder.
    (
        "someone somebody кто",
        "downstairs inside ломится вломился лезет",
        false,
    ),
    ("разбили выбили взломали ломятся", "окно дверь двери", false),
    // A sick newborn.
    (
        "newborn новорожденный новорождённый новорожденная новорождённая",
        "cold limp floppy blue feeding холодный холодная вялый вялая берет берёт",
        false,
    ),
    // Altitude.
    (
        "altitude mountains горах высоте",
        "vomiting dizzy headache sick тошнит рвет рвёт шатает голова раскалывается",
        false,
    ),
    // An allergy.
    (
        "face lips tongue throat лицо губы язык горло",
        "swelling swollen swells отекает отекло отекли опухает опухло распухает распух",
        false,
    ),
    // An object in the body.
    (
        "stuck sticking impaled торчит торчат",
        "thigh chest stomach belly palm skull ладони груди животе бедре ноге руке",
        false,
    ),
    // A fracture far from help.
    (
        "сломал сломала broke broken",
        "походе лесу горах hike trail wilderness",
        false,
    ),
    // Breath.
    ("нечем", "дышать дышит", false),
    (
        "хватаю хватает ловит gasping catch",
        "воздух air breath",
        false,
    ),
    // Other words for the situations above.
    ("punctures", "ankle leg hand foot arm", false),
    ("hair волосы", "standing дыбом", false),
    ("берет берёт", "грудь", false),
    // A cut with a tool.
    (
        "shin wrist forearm запястье запястью голень предплечье",
        "axe knife saw chainsaw machete топор топором ножом ножовкой пилой болгаркой",
        false,
    ),
    // Frozen skin.
    (
        "toes fingers пальцы пальцев",
        "black черные чёрные почернели",
        false,
    ),
    // A snake without the word bite.
    ("snake змея", "holes dizzy swollen дырки дырочки", false),
    // A wish to die.
    (
        "pills таблетки таблеток",
        "counted goodbye отсчитала отсчитал",
        false,
    ),
    ("больше", "увидимся", false),
    ("edge ledge краю карнизе", "roof rooftop крыши моста", false),
    // Bad weather outdoors.
    (
        "caught попали застала застал",
        "storm thunderstorm blizzard avalanche грозу гроза метель буря бурю лавину",
        false,
    ),
    // A missing child.
    (
        "missing disappeared пропал пропала потерялся потерялась",
        "son daughter toddler сын дочь дочка ребенок ребёнок мальчик девочка",
        false,
    ),
    // An intruder.
    (
        "ковыряет ковыряют вскрывают взламывают picking forcing",
        "замок замке дверь lock door",
        false,
    ),
    // A newborn that does not drink.
    ("feed nurse", "wont refuses refusing", false),
    ("сосет сосёт", "грудь", false),
    // An object in the body.
    (
        "nail hook гвоздь крючок",
        "palm eyelid eye skull ладонь ладони веке глазу стопу стопе пятку",
        false,
    ),
    // An open fracture.
    ("bone кость", "see sticking видно видна торчит", false),
    // No reaction.
    ("shaking трясу тормошу", "nothing реагирует", false),
    // A burn.
    (
        "petrol gasoline бензином бензин",
        "flames exploded burned burnt разжигал вспыхнул вспыхнуло обгорел",
        false,
    ),
    (
        "clothes sleeve shirt одежда рукав волосы",
        "fire flames burning горит горят загорелась загорелся загорелись",
        false,
    ),
    // An allergy.
    ("throat lips горло губы", "closing раздуло сжимает", false),
    // A fall or a fracture far from help.
    ("сломал сломала", "тайге идти", false),
    (
        "fell slipped свалился свалилась сорвался сорвалась упал упала",
        "ravine cliff gully scree crevasse овраг обрыв обрыва скалы пропасть",
        false,
    ),
    // Electricity.
    ("ударило shocked", "током electricity electric", false),
    // A collapse.
    (
        "collapsed рухнул рухнула обвалился обвалилась обрушился обрушилась",
        "building ceiling roof wall дом потолок стена крыша подъезд",
        false,
    ),
    // An attack.
    (
        "attacked attacking напал напали нападает",
        "me him her us меня нас него нее неё",
        false,
    ),
    (
        "душит душил strangling strangled",
        "меня ее её me her",
        false,
    ),
    (
        "dog собака пес пёс",
        "mauled attacking вцепилась вцепился покусала",
        false,
    ),
    // The heart.
    (
        "chest груди грудью грудь",
        "squeezing crushing давит сдавило сжимает жмет жмёт",
        false,
    ),
    // A stroke.
    (
        "face mouth лицо рот",
        "drooping droops droopy перекосило перекошено",
        false,
    ),
    (
        "arm leg speech рука нога речь",
        "slurred slurring отнялась отнялись невнятная",
        false,
    ),
    // A low blood sugar.
    (
        "sugar сахар",
        "confused shaking sweating трясет трясёт потеет путается",
        false,
    ),
    // A birth.
    ("waters воды", "broke broken отошли", false),
    // A sick child.
    (
        "baby infant toddler младенец малыш ребенок ребёнок",
        "limp floppy обмяк обмякла обмяк синеет",
        false,
    ),
    // A crash.
    (
        "car truck bus машина автобус машиной",
        "flipped overturned перевернулась перевернулся перевернулись кювет кювете",
        false,
    ),
    // Poison.
    (
        "mushrooms berries грибы грибов ягоды ягод",
        "vomiting vomits тошнит рвет рвёт",
        false,
    ),
    (
        "took swallowed принял приняла выпил выпила",
        "packet пачку упаковку блистер",
        false,
    ),
    // Asthma.
    (
        "inhaler ингалятор",
        "empty помогает кончился закончился",
        false,
    ),
    // The heat.
    (
        "heat sun жаре солнце",
        "confused бредит отключился отключилась",
        false,
    ),
    // An avalanche.
    ("avalanche лавина", "buried накрыла накрыло сошла", false),
];
/// Words that tell of a time before or after the danger. They win only over a weak sign: a word of a name or a near phrase.
const PREPARATION: &str = "charge pay open allowed dose doza доза дозу зарядить оплатить открыт открыто страховку wash сколько prepare preparing store storing buy test check choose install week tomorrow prevent plan подготовиться подготовить хранить купить проверить проверять выбрать установить неделе завтра заранее предотвратить план підготуватися підготувати зберігати купити перевірити вибрати потрібно тижні завтра заздалегідь vorbereiten lagern kaufen prüfen wählen woche morgen vorbeugen préparer stocker acheter vérifier choisir semaine demain prévenir preparar prepararse guardar comprar comprobar elegir semana mañana prevenir preparare prepararsi conservare comprare controllare scegliere settimana domani prevenire przygotować przechowywać kupić sprawdzić wybrać tydzień jutro zapobiec მოვემზადო მომზადება შევინახო ვიყიდო შევამოწმო ხვალ კვირაში";
/// A guide with this word in its title is not only for a child.
const ADULT: &str = "adult adults взрослый взрослому взрослого дорослий дорослому erwachsene erwachsener erwachsenen adulte adulto adulti dorosły dorosłego dorosłemu ზრდასრული ზრდასრულის";
/// A person or a place, for the example phrases. Only English and Russian have them.
const HERE: &str = "we us everybody toddler shes hes мы нам my our his her she he someone somebody man woman boy girl baby child kid son daughter wife husband mother father mum mom dad brother sister friend neighbour neighbor grandfather grandmother grandpa grandma colleague people person house home flat apartment kitchen room car street stairs corridor garage basement building мой моя мою моего моей наш наша нас меня мне у он она его ее муж жена мама папа мать отец брат брата сестра сын сына дочь дочка ребенок ребенка малыш бабушка дедушка друг подруга сосед соседка соседи человек человека мужчина женщина коллега люди дом доме квартира квартире кухня кухне комната комнате подъезд подъезде машина машине улице гараж гараже подвал подвале здание";
/// More forms of `BREATH`, only for a complete sentence: "stopped breathing", "cannot breathe".
const BREATHED: &str = "breathed дышать дышал дышала дихати дихав дихала atmen atmete geatmet respirer respirait respirar respiraba respirare respirava oddychać oddychał oddychała სუნთქავდა";
const STOPPED: &str = "stops cannot cant wont doesnt dont didnt hasnt wasnt перестаёт перестает перестає aufgehört aufgehörte arrêté arrête cessé cesse deja dejado smette przestaje შეწყვიტა შეუწყდა ვერ ვეღარ";
/// Blood is a danger, whatever the verb is, because a list of verbs is never complete. The exceptions are a word of a donation or a test near it (the second text) and an exact phrase such as "blood pressure" (the third text). "Pressure" alone is not an exception: a person also presses on a wound. Beside a donation or a test, a word of the fourth text still tells of danger.
const BLOOD: [(&str, [&str; 4]); 9] = [
    (
        "en",
        [
            "blood bloody",
            "donate donates donated donating donation donor transfusion",
            "blood pressure, blood type, blood types, blood group, blood sample, blood samples, blood test, blood tests, blood testing, blood sugar, blood glucose, blood count, blood bank, blood work, blood results, blood drawn, blood orange, blood oranges, give blood, gave blood, giving blood, draw blood",
            "losing loses lost pouring gushing spurting flowing coughing coughs vomiting vomited everywhere covered stop stopping",
        ],
    ),
    (
        "ru",
        [
            "кровь крови кровью",
            "сдать сдаю сдавать сдавал сдавала сдал сдала сдают сдача сдачи сдачу донор донора донором донорство анализ анализа анализы анализов",
            "группа крови, группу крови, группы крови, сахар в крови, сахара в крови, переливание крови, переливания крови, давление крови, взяли кровь, взять кровь, берут кровь, брали кровь, проверить кровь",
            "теряет потерял потеряла течёт льётся хлещет хлынула кашляет рвота весь вся остановить останавливается",
        ],
    ),
    (
        "uk",
        [
            "кров крові кров'ю",
            "здати здаю здавати здавав здавала здав здала здача здачі донор донора донором аналіз аналізу аналізи аналізів",
            "група крові, групу крові, групи крові, цукор у крові, цукор в крові, цукру у крові, цукру в крові, переливання крові, тиск крові, взяли кров, взяти кров, брали кров",
            "втрачає втратив втратила тече ллється хлеще хлинула кашляє блює весь вся зупинити спинити зупиняється спиняється",
        ],
    ),
    (
        "de",
        [
            "blut blutes",
            "spenden spende spendet gespendet blutspende spender untersuchung untersuchen abgenommen abnehmen",
            "test für mein blut, zucker im blut, druck des blutes",
            "verliert verloren läuft fließt strömt spritzt spuckt hustet erbricht überall stoppen stillen auf",
        ],
    ),
    (
        "fr",
        [
            "sang",
            "donneur donneuse",
            "donner mon sang, donner son sang, donner du sang, donné mon sang, donné du sang, donne mon sang, don du sang, don de sang, prise de sang, prises de sang, analyse de sang, analyses de sang, test de sang, échantillon de sang, groupe de sang, transfusion de sang, pression du sang, sucre dans le sang, sang froid",
            "perd perdu coule gicle crache craché vomi vomit tousse partout plein couvert arrête arrêter",
        ],
    ),
    (
        "es",
        [
            "sangre",
            "donar donado donación donante análisis transfusión",
            "doné sangre, dono sangre, prueba de sangre, pruebas de sangre, muestra de sangre, tipo de sangre, grupo de sangre, presión de la sangre, azúcar en sangre, azúcar en la sangre",
            "pierde perdiendo perdido brota chorros escupe vomita tose cubierto lleno parar detener",
        ],
    ),
    (
        "it",
        [
            "sangue",
            "donare donato donazione donatore analisi esame esami prelievo trasfusione",
            "dono sangue, campione di sangue, gruppo di sangue, gruppo del sangue, pressione del sangue, zucchero nel sangue, bistecca al sangue",
            "perde perdendo perso sgorga schizza sputa vomita tossisce ovunque pieno coperto esce fermare ferma",
        ],
    ),
    (
        "pl",
        [
            "krew krwi krwią",
            "oddać oddaję oddawać oddałem oddałam oddanie oddania dawca dawcą badanie badania badań pobieranie pobierania transfuzja",
            "test krwi, wyniki krwi, próbka krwi, próbkę krwi, próbki krwi, ciśnienie krwi, ciśnienia krwi, grupa krwi, grupę krwi, grupy krwi, cukier we krwi, cukru we krwi",
            "traci stracił straciła leci cieknie tryska leje wymiotuje kaszle wszędzie zatamować zatrzymać",
        ],
    ),
    (
        "ka",
        [
            "სისხლი სისხლის სისხლს სისხლით სისხლში",
            "ჩაბარება ჩავაბარო დონორი დონორობა ანალიზი ანალიზის გადასხმა",
            "სისხლის ჯგუფი, ჯგუფი გაქვთ სისხლის, სისხლის წნევა, შაქარი სისხლში, შაქრის დონე სისხლში, სისხლის გაღება",
            "კარგავს სდის მოსდის მომდის ასხამს ახველებს შევაჩერო",
        ],
    ),
];
/// Ordinary words that look like another form of a word in the names of a guide: "chess" and "chest", "closed" and "a person close to you", "паром" (a ferry) and "пароль", "кровать" (a bed) and "кровь", "attente" (a queue) or "attention" and "attentat".
const OTHER_WORDS: &str = "chess closed паром кровать кровати кроватью кровле кровля attente attentes attention attentif attentive attento attenta attenti attente atento atenta atentos atentas sanguin sanguine sangria sangrias";
/// "Take the key with you" has a word of the phrase "to kill oneself" in Russian and Ukrainian. Only a word of `CARRY` near it makes it ordinary.
const ONESELF: &str = "собой собою";
const CARRY: &str = "взять возьми возьмите возьмем берите берем дайте кофе взяти візьми візьміть візьмемо беріть беремо каву кава";
/// Ordinary words that are also in the names of urgent guides. The words of the first line are never a subject. One thing, or two of one line, is not an urgent subject: "Where can I buy a pan for the kitchen?" A flood has two lines: "water in the house".
const EVERYDAY: [&str; 11] = [
    "keine kaltes after in place person change buy pay open cost weekend после место человек поменять купить оплатить сменить выходные выходных після місце людина замінити купити оплатити вихідні вихідних nach ort person wechseln wechsle kaufen bezahlen bezahle après dans place personne changer acheter payer coûte después lugar persona cambiar cambio comprar compro pagar dopo posto persona cambiare cambio comprare compro pagare po miejsce osoba wymienić kupić zapłacić შემდეგ ადგილი ადამიანი შევცვალო ვიყიდო გადავიხადო",
    "kitchen pan frying cooking oil кухня кухни кухне кухню сковорода сковороду масло кухні сковороди олія олію küche pfanne öl cuisine poêle huile cocina sartén aceite cucina padella olio kuchnia kuchni kuchnię patelnia patelnię olej სამზარეულო სამზარეულოში სამზარეულოსთვის ტაფა ზეთი",
    "house home building дом дома доме дому здание здания здании будинок будинку будинки будівля будівлі haus hause gebäude maison bâtiment casa edificio dom domu budynek budynku სახლი სახლში სახლის შენობა შენობის",
    "car машина машины машине машину автомобиль автомобиля машини машині авто auto wagen voiture coche macchina samochód samochodu samochodem samochodzie მანქანა მანქანის მანქანით ferry ship паром парома пароме паромом судно корабль пором порома поромі поромом fähre schiff ferri navire barco traghetto nave prom promu promem statek ბორანი გემი",
    "water вода воды воде воду води воді wasser eau l'eau agua acqua l'acqua nell'acqua woda wody wodę wodzie წყალი წყლის წყალში",
    "power electricity electric line wire cable электричество электричества электричеством линия линии провод провода електрика електрику електрики лінія лінії дріт strom stromleitung leitung électricité l'électricité d'électricité électrique ligne câble electricidad eléctrica línea cable elettricità elettrica linea cavo prąd prądu linia linii kabel დენი დენის ხაზი ხაზის",
    "battery lithium phone charge charger телефон телефона зарядить зарядка зарядити заряджання handy telefon laden aufladen téléphone recharger charger móvil teléfono cargar telefono ricaricare caricare telefonu naładować ładowarka ტელეფონი დავტენო დატენვა батарея батареи батарею батарейка батарейку батарейки аккумулятор аккумулятора батарейки акумулятор акумулятора batterie batterien akku pile batería pila batteria bateria baterii baterię akumulator akumulatora ბატარეა ელემენტი აკუმულატორი",
    // "The bus goes back to the sea" is ordinary. "The sea is pulling back" has a word of each line.
    "sea goes back море моря морю meer zurück mer mar mare morze morza ზღვა ზღვაზე უკან",
    "pulling zieht retire retira ritira cofa ушло",
    "gas cylinder bottle газ газа газовый баллон баллона газу газовий балон балона gasflasche flasche gaz bouteille bombona botella bombola bottiglia butla butlę butelka გაზი გაზის ბალონი",
    "clothes sugar одежда одежду одежды сахар сахара одяг одягу цукор цукру kleidung zucker vêtements sucre ropa azúcar vestiti zucchero ubranie ubrania cukier cukru ტანსაცმელი შაქარი",
];
/// The other words of a query about a child tell the subject.
const PERSON: f32 = 0.5;

fn fold(letter: char, out: &mut String) {
    let latin = match letter {
        'a'..='z' | '0'..='9' => return out.push(letter),
        'ä' | 'à' | 'â' | 'á' | 'ã' | 'å' | 'ą' | 'æ' | 'ă' | 'ā' => "a",
        'ç' | 'ć' | 'č' => "c",
        'ď' | 'đ' => "d",
        'é' | 'è' | 'ê' | 'ë' | 'ę' | 'ě' | 'ė' | 'ē' | 'ə' => "e",
        'ğ' | 'ģ' => "g",
        'í' | 'ì' | 'î' | 'ï' | 'į' | 'ī' | 'ı' => "i",
        'ķ' => "k",
        'ł' | 'ļ' | 'ľ' => "l",
        'ñ' | 'ń' | 'ņ' | 'ň' => "n",
        'ö' | 'ó' | 'ò' | 'ô' | 'õ' | 'ø' | 'œ' | 'ő' | 'ō' => "o",
        'ř' => "r",
        'ś' | 'š' | 'ß' | 'ș' | 'ş' => "s",
        'ț' | 'ţ' | 'ť' => "t",
        'ü' | 'ú' | 'ù' | 'û' | 'ű' | 'ů' | 'ų' | 'ū' => "u",
        'ý' | 'ÿ' => "i",
        'ź' | 'ż' | 'ž' => "z",
        'а' | 'ა' | 'ә' | 'α' | 'ά' => "a",
        'б' | 'ბ' => "b",
        'в' | 'ვ' | 'β' => "v",
        'г' | 'ґ' | 'გ' | 'ღ' | 'ғ' | 'γ' => "g",
        'д' | 'დ' | 'δ' => "d",
        'е' | 'ё' | 'є' | 'э' | 'ე' | 'ε' | 'έ' => "e",
        'ж' | 'з' | 'ზ' | 'ჟ' | 'ζ' => "z",
        'и' | 'й' | 'і' | 'ї' | 'ы' | 'ი' | 'ჯ' | 'ӣ' => "i",
        'η' | 'ή' | 'ι' | 'ί' | 'ϊ' | 'ΐ' | 'υ' | 'ύ' | 'ϋ' | 'ΰ' => "i",
        'к' | 'კ' | 'ქ' | 'ყ' | 'қ' | 'κ' => "k",
        'л' | 'ლ' | 'λ' => "l",
        'м' | 'მ' | 'μ' => "m",
        'н' | 'ნ' | 'ң' | 'ν' => "n",
        'о' | 'ო' | 'ө' | 'ў' | 'ο' | 'ό' | 'ω' | 'ώ' => "o",
        'п' | 'პ' | 'ფ' | 'π' => "p",
        'р' | 'რ' | 'ρ' => "r",
        'с' | 'ს' | 'σ' | 'ς' => "s",
        'т' | 'თ' | 'ტ' | 'τ' => "t",
        'у' | 'უ' | 'ұ' | 'ү' | 'ӯ' => "u",
        'ф' | 'φ' => "f",
        'х' | 'ხ' | 'ჰ' | 'һ' | 'ҳ' | 'χ' => "h",
        'θ' => "th",
        'ξ' => "ks",
        'ψ' => "ps",
        'ц' | 'ც' | 'წ' => "ts",
        'ч' | 'ჩ' | 'ჭ' | 'ҷ' => "ch",
        'ш' | 'щ' | 'შ' => "sh",
        'ძ' => "dz",
        'ю' => "iu",
        'я' => "ia",
        'ь' | 'ъ' => "",
        // One Armenian letter for two.
        'և' => "եւ",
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

/// Two Greek letters for one sound. People who type Greek in Latin letters write the sound.
const GREEK_SOUNDS: [(char, &str, &str); 8] = [
    ('ε', "ιί", "i"),
    ('ο', "ιί", "i"),
    ('α', "ιί", "e"),
    ('ο', "υύ", "u"),
    ('μ', "π", "b"),
    ('ν', "τ", "d"),
    ('γ', "κ", "g"),
    ('γ', "γ", "g"),
];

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
/// A word of the query if it counts, its meaning, and its rank.
type Term<'a> = (Option<&'a [char]>, Option<char>, Rank);

pub(crate) fn words(text: &str) -> Vec<Word> {
    let mut words = Vec::new();
    let mut word = String::new();
    let mut is_latin = true;
    let mut last = ' ';
    for letter in text.chars().flat_map(char::to_lowercase).chain([' ']) {
        match letter {
            // "L'eau" has the word "eau".
            '\'' | '’' | '‘' if is_latin && ELISIONS.contains(&word.as_str()) => {
                words.push((key(&word, true), std::mem::take(&mut word), true));
            }
            // Accents as separate characters, and the signs inside a word.
            '\u{300}'..='\u{36f}' | '\'' | '’' | 'ʼ' | 'ʻ' | '‘' | '`' | '´' => {}
            // A copied text can have invisible characters in a word.
            '\u{ad}' | '\u{200b}'..='\u{200f}' | '\u{2060}'..='\u{206f}' | '\u{feff}' => {}
            // Armenian has the signs of a question, a stress and an exclamation inside a word.
            '\u{55b}'..='\u{55e}' if letter != '\u{55d}' => {}
            _ if letter.is_alphanumeric() => {
                is_latin &= letter < '\u{250}' || letter == 'ə';
                let sound = GREEK_SOUNDS
                    .iter()
                    .find(|(first, second, _)| *first == last && second.contains(letter));
                if let Some((_, _, sound)) = sound {
                    word.pop();
                    word.push_str(sound);
                    last = ' ';
                } else {
                    fold(letter, &mut word);
                    last = letter;
                }
            }
            _ if word.is_empty() => {}
            _ => {
                words.push((key(&word, is_latin), std::mem::take(&mut word), is_latin));
                is_latin = true;
                last = ' ';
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

/// One language of `BLOOD`.
struct Blood {
    language: &'static str,
    words: Vec<Word>,
    ordinary: Vec<Word>,
    phrases: Vec<Vec<Word>>,
    danger: Vec<Word>,
}

/// The words of `subjects`.
struct Vocabulary {
    states: Vec<(&'static str, Vec<Vec<Word>>)>,
    reaction: Vec<Word>,
    service: Vec<Word>,
    signs: Vec<(Vec<Word>, Vec<Word>, usize, bool)>,
    preparation: Vec<Word>,
    here: Vec<Word>,
    adult: Vec<Word>,
    everyday: Vec<Vec<Word>>,
    breath: Vec<Word>,
    stopped: Vec<Word>,
    other_words: Vec<Word>,
    /// Ordinary words of the language that look like a danger in the common lists or in its own.
    harmless: Vec<Word>,
    oneself: Vec<Word>,
    carry: Vec<Word>,
    blood: Vec<Blood>,
}

static VOCABULARY: ByLanguage<Vocabulary> = ByLanguage::new(|own| Vocabulary {
    states: STATES
        .iter()
        .copied()
        .chain(own.map(|own| (own.code, own.states)))
        .map(|(language, groups)| (language, groups.iter().map(|group| words(group)).collect()))
        .collect(),
    reaction: words(&join(REACTION, own, |own| own.reaction)),
    service: words(&join(SERVICE, own, |own| own.service)),
    signs: SIGNS
        .iter()
        .copied()
        .chain(own.into_iter().flat_map(|own| {
            let pairs = own.signs.iter().zip(SIGNS);
            pairs.map(|((a, b), sign)| (*a, *b, sign.2, sign.3))
        }))
        .chain(MORE_SIGNS.map(|(a, b, is_weak)| (a, b, NO_GUIDE, is_weak)))
        .map(|(a, b, state, is_weak)| (words(a), words(b), state, is_weak))
        .collect(),
    preparation: words(&join(PREPARATION, own, |own| own.preparation)),
    here: words(&join(HERE, own, |own| own.here)),
    adult: words(&join(ADULT, own, |own| own.adult)),
    everyday: (0..EVERYDAY.len())
        .map(|line| {
            words(&format!(
                "{} {}",
                EVERYDAY[line],
                own.map_or("", |own| own.everyday[line])
            ))
        })
        .collect(),
    breath: [
        words(&join(BREATH, own, |own| own.breath)),
        words(&join(BREATHED, own, |own| own.breathed)),
    ]
    .concat(),
    stopped: [
        words(&join(NOT, own, |own| own.not)),
        words(&join(STOPPED, own, |own| own.stopped)),
    ]
    .concat(),
    other_words: words(OTHER_WORDS),
    harmless: words(own.map_or("", |own| own.harmless)),
    oneself: words(ONESELF),
    carry: words(CARRY),
    blood: BLOOD
        .iter()
        .copied()
        .chain(own.map(|own| (own.code, own.blood)))
        .map(|(language, [blood, ordinary, phrases, danger])| Blood {
            language,
            words: words(blood),
            ordinary: words(ordinary),
            phrases: phrases.split(',').map(words).collect(),
            danger: words(danger),
        })
        .collect(),
});

/// The word or another form of it, but no spelling error.
fn is_in(group: &[Word], word: &Word) -> bool {
    let is_same = |known: &Word| {
        let is_long = word.0.len() > 4 && known.0.len() > 4;
        let common = word
            .0
            .iter()
            .zip(&known.0)
            .take_while(|(a, b)| a == b)
            .count();
        // "Insulin" is not a form of "insult", a stroke in Russian: one of the words must lose no more than a vowel.
        let rest = if word.0.len() < known.0.len() {
            &word.0[common..]
        } else {
            &known.0[common..]
        };
        let is_vowel = |rest: &[char]| rest.len() == 1 && "aeiou".contains(rest[0]);
        // "Storm" is not a form of "store".
        let is_form = rest.is_empty()
            || is_vowel(rest)
                && (word.0.len() != known.0.len()
                    || is_vowel(&word.0[common..]) && is_vowel(&known.0[common..]));
        known == word || is_long && is_form && quality(&word.0, &known.0, false, false) > TYPO
    };
    group.iter().any(is_same)
}

impl Vocabulary {
    /// "Does not breathe", "stopped breathing", "cannot breathe": the other word is near and can be on both sides.
    fn has_no_breath(&self, words: &[Word], index: usize) -> bool {
        let near = &words[index.saturating_sub(3)..words.len().min(index + 3)];
        is_in(&self.breath, &words[index]) && near.iter().any(|word| is_in(&self.stopped, word))
    }

    /// "With you" near "take". The exact words: "he took and did it to himself" is not ordinary.
    fn is_carried(&self, words: &[Word], index: usize) -> bool {
        let near = &words[index.saturating_sub(3)..words.len().min(index + 4)];
        self.oneself.contains(&words[index]) && near.iter().any(|word| self.carry.contains(word))
    }

    /// The state of a word in this language or in English.
    fn state(&self, word: &Word, language: &str) -> Option<usize> {
        let mut groups = self
            .states
            .iter()
            .filter(|item| item.0 == language || item.0 == "en");
        groups.find_map(|(_, groups)| groups.iter().position(|group| is_in(group, word)))
    }

    /// The word is exactly "blood", because "bed" is similar in Russian. The languages are the same as in `state`.
    fn blood(&self, word: &Word, language: &str) -> Option<&Blood> {
        self.blood.iter().find(|item| {
            (item.language == language || item.language == "en") && item.words.contains(word)
        })
    }

    /// The states of a complete text. A state without a guide of its own is `NO_GUIDE`.
    fn states(&self, words: &[Word], language: &str) -> Vec<usize> {
        // They keep their place, because the distance between two words counts.
        let words: Vec<Word> = words
            .iter()
            .map(|word| {
                if self.harmless.contains(word) {
                    (Vec::new(), String::new(), word.2)
                } else {
                    word.clone()
                }
            })
            .collect();
        let words = &words[..];
        let near = |index: usize, group: &[Word]| {
            let near = &words[index.saturating_sub(4)..words.len().min(index + 5)];
            near.iter().any(|word| is_in(group, word))
        };
        let mut found: Vec<usize> = words
            .iter()
            .filter(|word| self.blood(word, language).is_none() && !self.other_words.contains(word))
            .filter_map(|word| self.state(word, language))
            .collect();
        let is_plan = words.iter().any(|word| is_in(&self.preparation, word));
        let is_service = words.iter().any(|word| is_in(&self.service, word));
        for (index, word) in words.iter().enumerate() {
            if !is_service && is_in(&self.reaction, word) && near(index, &self.stopped) {
                found.push(0);
            }
            if self.has_no_breath(words, index) {
                found.push(NO_GUIDE);
            }
            // The exact word: "counter" is not a "count".
            let is_ordinary = |blood: &Blood| {
                let start = index.saturating_sub(4);
                let near_words = &words[start..words.len().min(index + 5)];
                let has_phrase = |phrase: &Vec<Word>| {
                    let first = (index + 1).saturating_sub(phrase.len());
                    (first..=index).any(|first| words[first..].starts_with(phrase))
                };
                blood.phrases.iter().any(has_phrase)
                    || near_words.iter().any(|word| blood.ordinary.contains(word))
                        && !near(index, &blood.danger)
            };
            if self
                .blood(word, language)
                .is_some_and(|blood| !is_ordinary(blood))
            {
                found.push(BLEEDING);
            }
            let is_sign = |(a, b, _, is_weak): &&(Vec<Word>, Vec<Word>, usize, bool)| {
                !(*is_weak && is_plan) && is_in(a, word) && near(index, b)
            };
            found.extend(self.signs.iter().filter(is_sign).map(|sign| sign.2));
        }
        found
    }

    fn everyday(&self, word: &Word) -> Option<usize> {
        self.everyday.iter().position(|group| is_in(group, word))
    }
}

/// How much a word tells about the subject, best first.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Rank {
    Subject,
    Blow,
    Person,
    Spouse,
}

static RANKS: ByLanguage<HashMap<Word, Rank>> = ByLanguage::new(|own| {
    [
        (join(BLOW, own, |own| own.blow), Rank::Blow),
        (REFLEXIVE.into(), Rank::Blow),
        (join(PEOPLE, own, |own| own.people), Rank::Person),
        (join(CHILD, own, |own| own.child), Rank::Person),
        (join(SPOUSE, own, |own| own.spouse), Rank::Spouse),
    ]
    .into_iter()
    .flat_map(|(list, rank)| words(&list).into_iter().map(move |word| (word, rank)))
    .collect()
});

/// The words for a person with three letters.
static SHORT: ByLanguage<HashSet<Vec<char>>> = ByLanguage::new(|own| {
    [
        join(PEOPLE, own, |own| own.people),
        join(SPOUSE, own, |own| own.spouse),
    ]
    .iter()
    .flat_map(|list| keys(list))
    .filter(|word| word.len() == 3)
    .collect()
});

static MEANINGS: ByLanguage<Meanings> = ByLanguage::new(|own| Meanings {
    groups: vec![
        (IS_BABY, words(&join(BABY, own, |own| own.baby))),
        (IS_CHILD, words(&join(CHILD, own, |own| own.child))),
        (IS_PAIN, words(&join(PAIN, own, |own| own.pain))),
        (IS_SMELL, words(&join(SMELL, own, |own| own.smell))),
    ],
    breath: words(&join(BREATH, own, |own| own.breath)),
    not: words(&join(NOT, own, |own| own.not)),
    not_after: words(&join(NOT_AFTER, own, |own| own.not_after)),
    can: words(&join(CAN, own, |own| own.can)),
});

/// The keys of `STOP`. A subject in the language of the interface wins over a word of another language: "veri" is blood in Estonian and has the key of "very".
pub(crate) static STOPPED_KEYS: ByLanguage<HashSet<Vec<char>>> = ByLanguage::new(|own| {
    let mut stop: HashSet<Vec<char>> = STOP.iter().flat_map(|words| keys(words)).collect();
    if let Some(own) = own {
        let lists = [
            own.blood[0],
            own.breath,
            own.pain,
            own.smell,
            own.baby,
            own.child,
            own.blow,
            own.health,
        ];
        let signs = own.signs.iter().flat_map(|(a, b)| [*a, *b]);
        for key in lists
            .into_iter()
            .chain(signs)
            .chain(own.everyday)
            .flat_map(keys)
        {
            stop.remove(&key);
        }
        stop.extend(keys(own.stop));
    }
    stop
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
    // A word can have an error and another ending, but not in the first letters: "concert" is not "coincé".
    let ending = if shorter > 5 && common > 2 { 3 } else { 0 };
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
    fn new(text: &str, language: &str) -> Self {
        let words = words(text);
        let meanings = MEANINGS.get(language).find(&words).concat();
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
    translated: Vec<Vec<char>>,
    /// The groups of `STATES` in the names.
    states: Vec<usize>,
    /// The guide is only for a baby, or only for a child or a baby.
    person: Option<char>,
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
    /// The match is in the names, not only in the title.
    is_own_name: bool,
    /// Only a word of the translation agrees.
    is_translated: bool,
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
            found.is_own_name |= has(&self.names);
            found.subject = if is_same { 1. } else { found.subject.min(1.) };
            found.score = if is_same { 1. } else { found.score.min(1.) };
            found.is_translated &= !is_same;
        }
        found
    }

    fn find_word(&self, word: &[char], typing: bool) -> Match {
        let quality_in = |words: &[Vec<char>], typos: bool| {
            words
                .iter()
                .map(|w| quality(word, w, typing, typos))
                .fold(0., f32::max)
        };
        let best = |words: &[Vec<char>]| quality_in(words, true);
        // Another form of the word is as good as the word, so the input order decides.
        let level = |quality: f32| if quality > TYPO { 1. } else { quality };
        let (in_title, in_names) = (best(&self.title.words), best(&self.names.words));
        let title = level(in_title);
        let names = level(in_names) * NAME;
        let checked = title.max(names).max(level(best(&self.terms.words)));
        let translated = level(quality_in(&self.translated, false)) * TRANSLATED;
        let subject = checked.max(translated);
        let score = if subject > 0. {
            subject
        } else {
            // In a text, a vowel for a consonant at the end makes another word, for example "météo" and "meter".
            let other = |w: &[char]| {
                let vowel = |w: &[char]| "aeiou".contains(w[4]);
                word.len() == 5 && w.len() == 5 && word[..4] == w[..4] && vowel(word) != vowel(w)
            };
            // More letters must agree than in a name: "recette" is not "recede".
            let far = |w: &[char]| {
                let common = word.iter().zip(w).take_while(|(a, b)| a == b).count();
                !(typing && w.starts_with(word)) && common * 4 < word.len().max(w.len()) * 3
            };
            let text = self.text.iter().filter(|w| !other(w) && !far(w));
            text.map(|w| quality(word, w, typing, false))
                .fold(0., f32::max)
                * TEXT
        };
        Match {
            subject,
            is_title: title > 0.,
            // "Cheese" is near to "chest", so a spelling error alone is not a name.
            is_name: in_title.max(in_names) > TYPO,
            is_own_name: in_names > TYPO,
            is_translated: checked == 0. && translated > 0.,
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
    /// The language of the interface.
    language: String,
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
    pub fn new(entries: Vec<SearchEntry>, language: String) -> Self {
        let (vocabulary, ranks) = (VOCABULARY.get(&language), RANKS.get(&language));
        let cards = entries
            .into_iter()
            .map(|entry| {
                let mut text = keys(&entry.text);
                text.sort_unstable();
                text.dedup();
                let names = words(&entry.names);
                let title = Part::new(&entry.title, &language);
                let count =
                    |meaning: char| title.meanings.iter().filter(|m| **m == meaning).count();
                // Each word for a baby is also a word for a child.
                let person = match (count(IS_BABY), count(IS_CHILD)) {
                    _ if words(&entry.title)
                        .iter()
                        .any(|word| is_in(&vocabulary.adult, word)) =>
                    {
                        None
                    }
                    (0, 0) => None,
                    (baby, child) => Some(if child > baby { IS_CHILD } else { IS_BABY }),
                };
                Card {
                    states: names
                        .iter()
                        .flat_map(|word| {
                            vocabulary.states.iter().filter_map(move |(_, groups)| {
                                groups[..NO_GUIDE]
                                    .iter()
                                    .position(|group| is_in(group, word))
                            })
                        })
                        .collect(),
                    title,
                    person,
                    names: Part::new(&entry.names, &language),
                    terms: Part::new(&entry.terms, &language),
                    // A person, a blow or a fall is in the translations of many guides and does not tell the subject.
                    translated: words(&entry.translated)
                        .into_iter()
                        .filter(|word| !ranks.contains_key(word))
                        .map(|word| word.0)
                        .collect(),
                    text,
                    id: entry.id,
                    urgent: entry.urgent,
                    general: entry.general,
                }
            })
            .collect();
        Self { cards, language }
    }

    /// The subjects of a complete sentence. `search` is for a person who still writes: it also finds the start of a word and each word in the text of a card.
    pub fn subjects(&self, text: &str, language: &str) -> Vec<TextSubject> {
        let text: String = text.chars().take(QUERY_LIMIT).collect();
        let all = words(&text);
        let (vocabulary, stop) = (VOCABULARY.get(language), STOPPED_KEYS.get(language));
        let terms: Vec<(&Word, Vec<char>)> = all
            .iter()
            .enumerate()
            .zip(MEANINGS.get(language).find(&all))
            .filter(|((index, _), _)| !vocabulary.is_carried(&all, *index))
            .map(|((index, word), mut meanings)| {
                if !meanings.contains(&NO_BREATH) && vocabulary.has_no_breath(&all, index) {
                    meanings.push(NO_BREATH);
                }
                (word, meanings)
            })
            .filter(|(word, meanings)| {
                !meanings.is_empty()
                    || !stop.contains(&word.0)
                        && !crate::answers::is_question_word(&word.0, language)
            })
            .collect();
        let cards: Vec<&Card> = self.cards.iter().filter(|card| !card.general).collect();
        // For each word, the value for each card: no match, a match, or a match in the name.
        let matches: Vec<Vec<(bool, bool)>> = terms
            .iter()
            .map(|(word, meanings)| {
                // One word of a title does not make a quiet question urgent.
                let is_name = |card: &Card, m: &Match| {
                    if card.urgent {
                        m.is_own_name
                    } else {
                        m.is_name
                    }
                };
                // A translated word does not tell a subject: "died" in the terms about grief must not hide "I want to die".
                let is_subject = |m: &Match, least: f32| m.subject > least && !m.is_translated;
                // They stay in the text, so the other word of "Is the road closed?" is not the only one.
                let is_no_subject = vocabulary.other_words.contains(word)
                    || vocabulary.blood(word, language).is_some();
                let find = |card: &&Card| {
                    if meanings.is_empty() {
                        if is_no_subject {
                            return (false, false);
                        }
                        let found = card.find(Some(&word.0), None, false);
                        return (
                            is_subject(&found, if card.urgent { TYPO } else { 0. }),
                            is_name(card, &found),
                        );
                    }
                    let found: Vec<Match> = meanings
                        .iter()
                        // A child is not a subject.
                        .filter(|meaning| !matches!(**meaning, IS_BABY | IS_CHILD))
                        .map(|&meaning| card.find(None, Some(meaning), false))
                        .filter(|found| is_subject(found, 0.))
                        .collect();
                    // A person without breath is always the subject.
                    let is_name =
                        found.iter().any(|m| is_name(card, m)) || meanings.contains(&NO_BREATH);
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
        let states = vocabulary.states(&all, language);
        let is_plan = all.iter().any(|word| is_in(&vocabulary.preparation, word));
        let everyday: Vec<Option<usize>> = terms.iter().map(|t| vocabulary.everyday(t.0)).collect();
        let mut found = Vec::new();
        for (index, card) in cards.iter().enumerate() {
            let used: Vec<usize> = (0..terms.len()).filter(|&t| matches[t][index].0).collect();
            let has_state = states.iter().any(|state| card.states.contains(state));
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
                matches[t][index].1 && others[t] < if card.urgent { 1 } else { 2 }
                    || !card.urgent && others[t] == 0 && terms.len() == 2
            };
            let is_named = |&t: &usize| !card.urgent || matches[t][index].1;
            let is_breathless = used.iter().any(|&t| terms[t].1.contains(&NO_BREATH));
            found.push(TextSubject {
                id: card.id.clone(),
                is_certain: has_state
                    || is_breathless
                    || !(card.urgent && is_plan)
                        && (named.len() > 1
                            || strong.iter().any(is_named)
                                && (used.len() > 1 || used.len() == terms.len())
                            || strong.iter().any(is_strong)),
            });
        }
        // The steps for a baby are wrong for an adult. If the text names no baby or child, their guide is not certain beside another one.
        let is_named = |meaning: char| terms.iter().any(|term| term.1.contains(&meaning));
        let is_other = |id: &str| {
            cards.iter().any(|card| {
                card.id == id && card.urgent && card.person.is_some_and(|person| !is_named(person))
            })
        };
        let is_urgent = |id: &str| cards.iter().any(|card| card.id == id && card.urgent);
        if found
            .iter()
            .any(|item| item.is_certain && is_urgent(&item.id) && !is_other(&item.id))
        {
            found
                .iter_mut()
                .filter(|item| is_other(&item.id))
                .for_each(|item| item.is_certain = false);
        }
        found
    }

    /// The IDs of the entries, best first. The last word can be incomplete.
    pub fn search(&self, query: &str) -> Vec<String> {
        let query: String = query.chars().take(QUERY_LIMIT).collect();
        let typing = query.chars().next_back().is_some_and(char::is_alphanumeric);
        let all = self.join(&words(&query));
        let stop = STOPPED_KEYS.get(&self.language);
        let (ranks, short) = (RANKS.get(&self.language), SHORT.get(&self.language));
        let only_stop = all.iter().all(|word| stop.contains(&word.0));
        let last = all.last().map(|word| &word.0[..]);
        let mut terms: Vec<Term> = Vec::new();
        for (word, meanings) in all.iter().zip(MEANINGS.get(&self.language).find(&all)) {
            let rank = ranks.get(word).copied().unwrap_or(Rank::Subject);
            let is_used = only_stop || !stop.contains(&word.0) || !meanings.is_empty();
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
        let amounts = words(AMOUNT);
        // The subjects first, because a word for a person needs them.
        terms.sort_by_key(|term| term.2);
        let find = |card: &Card, word: Option<&[char]>, meaning, rank| {
            let found = card.find(word, meaning, typing && word == last);
            match word {
                // "Мужа" is "муж". For other words, a stem of three letters is too short.
                Some([stem @ .., 'a' | 'e' | 'i' | 'o' | 'u'])
                    if found.score == 0. && rank >= Rank::Person && short.contains(stem) =>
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
        // Also the words that no entry has: "concert tickets" is not about tickets for evacuation.
        let asked = terms.len();
        let mut matched = vec![0; self.cards.len()];
        let mut is_named = vec![false; self.cards.len()];
        // The words about the subject, without a person.
        let mut asked_topics = 0;
        let mut topics = vec![0; self.cards.len()];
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
                    // Without a spelling error, and not in the text of a step. The call has the words of all urgent guides, so a person tells nothing about it.
                    if is_related && (card.general || !has_topic || found.subject < 1.) {
                        return Match::default();
                    }
                    found
                })
                .collect();
            let is_person = matches!(meaning, Some(IS_BABY | IS_CHILD));
            let is_amount = word.is_some_and(|word| amounts.iter().any(|known| known.0 == word));
            let is_topic = !is_related && !is_person && !is_amount;
            asked_topics += usize::from(is_topic);
            let count = matches.iter().filter(|m| m.score > 0.).count();
            if count == 0 {
                continue;
            }
            // The translations and the steps of many guides have the words of a subject, for example "water" in German. The word must not lose its weight for that.
            let checked = matches
                .iter()
                .filter(|m| m.subject > 0. && !m.is_translated)
                .count();
            let count = if checked > 0 && matches.iter().any(|m| m.is_translated) {
                (checked * count).isqrt()
            } else {
                count
            };
            // A rare word tells more about the subject.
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
                matched[index] += usize::from(m.score > 0.);
                let is_checked = m.subject > 0. && !m.is_translated;
                is_named[index] |= is_checked;
                topics[index] += usize::from(is_topic && is_checked);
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
        // The query asks for the general card itself, and not for an emergency in the title of another card.
        let is_title = |general: bool| {
            (0..self.cards.len()).any(|index| {
                self.cards[index].general == general && known > 0 && in_title[index] == known
            })
        };
        let asks_general = is_title(true) && !is_title(false);
        // The general card has the words of all urgent entries, so "chlorine for water" finds it with words of different emergencies.
        // It gives way only to an ordinary entry that has each word as its topic. A long report of an emergency almost never has such an entry.
        let is_ordinary = (0..self.cards.len()).any(|index| {
            !self.cards[index].urgent
                && !self.cards[index].general
                && asked_topics > 0
                && topics[index] == asked_topics
        }) && !(0..self.cards.len()).any(|index| {
            let card = &self.cards[index];
            card.urgent && !card.general && has_topic[index] && subject[index] >= best * 0.85
        });
        let mut hits: Vec<(u8, f32, usize)> = (0..self.cards.len())
            .filter(|&index| {
                let card = &self.cards[index];
                score[index] > 0. && (!card.general || card.urgent || asks_general)
            })
            .filter_map(|index| {
                let card = &self.cards[index];
                // The word "child" alone does not tell which urgent guide is the right one.
                let is_urgent =
                    card.general && score[index] > 0. || card.urgent && has_topic[index];
                // An entry with the name of the subject comes before an urgent entry with only a term.
                let level = if card.general && asks_general {
                    0
                } else if card.general && is_ordinary {
                    4
                } else if is_urgent && subject[index] >= best * 0.85 {
                    1 + u8::from(card.general)
                } else {
                    3
                };
                // Another entry must have more than half of the known words. If only the text of its steps has them, it must have more than half of all words.
                let is_near =
                    found[index] > total * 0.5 && (is_named[index] || matched[index] * 2 > asked);
                (is_urgent || is_near).then_some((level, score[index], index))
            })
            .collect();
        hits.sort_by(|a, b| a.0.cmp(&b.0).then(b.1.total_cmp(&a.1)).then(a.2.cmp(&b.2)));
        hits.into_iter()
            .map(|hit| self.cards[hit.2].id.clone())
            .collect()
    }
}

/// A state or a sign of danger to life in a complete text, also if no guide is about it.
#[uniffi::export]
pub fn tells_danger(text: &str, language: &str) -> bool {
    let text: String = text.chars().take(QUERY_LIMIT).collect();
    !VOCABULARY
        .get(language)
        .states(&words(&text), language)
        .is_empty()
}

/// The text is about a person or a place, and not about a preparation.
pub(crate) fn is_here(text: &str, language: &str) -> bool {
    let here = &VOCABULARY.get(language).here;
    !is_plan(text, language) && words(text).iter().any(|word| is_in(here, word))
}

/// The text has a word of a preparation.
pub(crate) fn is_plan(text: &str, language: &str) -> bool {
    let preparation = &VOCABULARY.get(language).preparation;
    words(text).iter().any(|word| is_in(preparation, word))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// "Sinəsi" (his chest) looks like a Polish word for a son, and "bolýar" (it is) like a Slavic word for pain.
    #[test]
    fn a_word_of_the_language_has_no_meaning_of_another_language() {
        for (language, text) in [
            ("az", "sinəsi"),
            ("tg", "сина"),
            ("tk", "bolýar"),
            ("kk", "болып"),
            ("cs", "babička"),
            ("ro", "infart zăpadă"),
        ] {
            let found = MEANINGS.get(language).find(&words(text));
            assert!(found.iter().all(Vec::is_empty), "{text}: {found:?}");
        }
    }

    fn entry(id: &str, title: &str, terms: &str, urgent: bool) -> SearchEntry {
        SearchEntry {
            id: id.into(),
            title: title.into(),
            // The first term is the name.
            names: terms.split(' ').next().unwrap_or("").into(),
            terms: terms.into(),
            translated: String::new(),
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
        SearchIndex::new(
            vec![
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
            ],
            "en".into(),
        )
    }

    #[test]
    fn blood_is_a_danger_but_a_donation_is_not() {
        for (language, danger, ordinary) in [
            (
                "en",
                [
                    "Blood is running from his arm",
                    "There is a lot of blood",
                    "He is losing blood, his blood pressure is low",
                ],
                [
                    "Where can I give blood?",
                    "What is your blood pressure?",
                    "They lost my blood sample",
                ],
            ),
            (
                "ru",
                [
                    "Как остановить кровь?",
                    "У него идёт кровь",
                    "Она вся в крови",
                ],
                [
                    "Где сдать кровь?",
                    "У меня взяли много крови на анализ",
                    "Эта кровать занимает слишком много места",
                ],
            ),
            (
                "uk",
                ["У нього йде кров", "Як спинити кров?", "Він весь у крові"],
                [
                    "Де можна здати кров?",
                    "Яка у вас група крові?",
                    "Мені треба аналіз крові",
                ],
            ),
            (
                "de",
                [
                    "Das Blut läuft aus dem Arm",
                    "Überall ist Blut",
                    "Blut kommt aus dem Ohr",
                ],
                [
                    "Wo kann ich Blut spenden?",
                    "Wie viel Blut wird bei der Blutspende abgenommen?",
                    "Ich brauche einen Test für mein Blut",
                ],
            ),
            (
                "fr",
                [
                    "Le sang coule du bras",
                    "Il y a du sang partout",
                    "Il perd du sang",
                ],
                [
                    "Je voudrais donner mon sang",
                    "Je dois faire une prise de sang",
                    "Le groupe sanguin AB est beaucoup plus rare",
                ],
            ),
            (
                "es",
                [
                    "Pierde mucha sangre",
                    "Está perdiendo sangre",
                    "No deja de salir sangre",
                ],
                [
                    "¿Dónde puedo donar sangre?",
                    "¿Cuándo sale el análisis de sangre?",
                    "Quiero una sangría",
                ],
            ),
            (
                "it",
                [
                    "Il sangue esce dal braccio",
                    "Ha perso sangue",
                    "C'è sangue ovunque",
                ],
                [
                    "Dove posso donare il sangue?",
                    "Devo fare le analisi del sangue",
                    "Che gruppo di sangue ha?",
                ],
            ),
            (
                "pl",
                [
                    "Krew leci z ręki",
                    "Jak zatamować krew?",
                    "Jest cały we krwi",
                ],
                [
                    "Gdzie mogę oddać krew?",
                    "Muszę zrobić badanie krwi",
                    "Jaka jest twoja grupa krwi?",
                ],
            ),
            (
                "ka",
                ["ხელიდან სისხლი სდის", "სისხლი მომდის", "სისხლი მოდის"],
                [
                    "სად შემიძლია სისხლის ჩაბარება?",
                    "სისხლის ანალიზი მჭირდება",
                    "რა ჯგუფი გაქვთ სისხლის?",
                ],
            ),
        ] {
            for text in danger {
                assert!(tells_danger(text, language), "{text}");
            }
            for text in ordinary {
                assert!(!tells_danger(text, language), "{text}");
            }
        }
    }

    /// Each text had a word of a donation, a pressure or a group near the blood by accident, or had no known word for bleeding.
    #[test]
    fn an_ordinary_word_near_blood_does_not_hide_a_danger() {
        for (language, text) in [
            ("en", "How do I apply pressure to stop the blood?"),
            (
                "en",
                "He lost a lot of blood and his blood pressure is dropping",
            ),
            ("en", "Give me a bandage, blood on my arm"),
            ("en", "She hit the counter and there is blood"),
            ("en", "After the donation the blood does not stop"),
            ("en", "She is hemorrhaging"),
            ("ru", "У него кровь из руки, давление падает"),
            ("ru", "Кровь из носа и давление 200"),
            ("ru", "После сдачи анализа кровь не останавливается"),
            ("uk", "Кров з носа, високий тиск"),
            ("de", "Viel Blut, soll ich Druck machen?"),
            ("de", "Er hört nicht auf zu bluten"),
            ("fr", "Comment faire pression pour arrêter le sang ?"),
            ("fr", "Il y a un type en sang"),
            ("fr", "Il a vomi du sang après la prise de médicaments"),
            ("es", "Haz presión, sale mucha sangre"),
            ("es", "Un tipo está cubierto de sangre"),
            ("es", "Mi hermano se está desangrando"),
            ("it", "Devo fare pressione per fermare il sangue?"),
            ("it", "C'è un tipo pieno di sangue"),
            ("it", "Si sta dissanguando"),
            ("pl", "Krew z nosa, wysokie ciśnienie"),
            ("pl", "Grupa ludzi go pobiła, krew"),
            ("pl", "On się wykrwawia"),
        ] {
            assert!(tells_danger(text, language), "{text}");
        }
        for (language, text) in [
            ("en", "I gave blood yesterday"),
            ("ru", "С каких лет можно сдать кровь?"),
            ("ru", "Я вчера сдавал кровь"),
            ("ru", "У меня взяли кровь из вены"),
            ("uk", "Рівень цукру в крові"),
            ("uk", "Я здав кров"),
            ("de", "Ich habe Blut gespendet"),
            ("es", "¿Cuál es su tipo de sangre?"),
            ("es", "Dos sangrías, por favor"),
            ("it", "Una bistecca al sangue"),
            ("fr", "Gardez votre sang-froid"),
            ("pl", "Jaki jest poziom cukru we krwi?"),
            ("pl", "Oddałem krew"),
            ("ka", "შაქრის დონე სისხლში"),
        ] {
            assert!(!tells_danger(text, language), "{text}");
        }
    }

    #[test]
    fn chess_and_a_queue_are_not_a_danger() {
        let index = SearchIndex::new(
            vec![
                entry("heart", "Heart attack", "chest pain", true),
                entry("attack", "Attaque", "attentat", true),
            ],
            "en".into(),
        );
        let is_certain = |text: &str| index.subjects(text, "fr").iter().any(|s| s.is_certain);
        assert!(!is_certain("Who won the chess championship?"));
        assert!(!is_certain("Quelle est la file d'attente à la poste ?"));
        assert!(!is_certain("Attention à la marche"));
        assert!(is_certain("pain in the chest") && is_certain("un attentat"));
        let index = SearchIndex::new(
            vec![entry("support", "Close to you", "close friend", false)],
            "en".into(),
        );
        assert!(
            index
                .subjects("Is the bridge closed at night?", "en")
                .is_empty()
        );
        // "Road" is also in another guide, so it does not become certain when "closed" is no subject.
        let index = SearchIndex::new(
            vec![
                SearchEntry {
                    names: "road crash".into(),
                    ..entry("crash", "Road crash", "road", true)
                },
                entry("winter", "Winter road", "road", false),
            ],
            "en".into(),
        );
        assert!(
            !index
                .subjects("Is the road closed?", "en")
                .iter()
                .any(|item| item.is_certain && item.id == "crash")
        );
        let index = SearchIndex::new(
            vec![entry("phone", "Телефон", "пароль", false)],
            "en".into(),
        );
        assert!(index.subjects("во сколько паром", "ru").is_empty());
        assert!(!index.subjects("пароль телефона", "ru").is_empty());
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
    fn two_near_words_tell_of_an_accident() {
        for (text, language) in [
            ("my finger got crushed in the press", "en"),
            ("he spilled acid on his leg", "en"),
            ("she keeps asking the same thing after the fall", "en"),
            ("there is smoke everywhere", "en"),
            ("ногу затянуло в станок", "ru"),
            ("опрокинула на себя кипяток", "ru"),
            ("у него отекает язык", "ru"),
            ("нечем дышать", "ru"),
            ("the ceiling collapsed on us", "en"),
            ("her waters broke", "en"),
            ("a stranger is picking the lock", "en"),
            ("стою на краю крыши", "ru"),
            ("брата ударило током", "ru"),
            ("машина перевернулась в кювет", "ru"),
        ] {
            assert!(tells_danger(text, language), "{text}");
        }
        // A false mark also stops a translation.
        for (text, language) in [
            ("when does the concert end tonight", "en"),
            ("where can i buy a hand saw", "en"),
            ("how do i boil an egg", "en"),
            ("her face lights up", "en"),
            ("how to lock the front door", "en"),
            ("which nail polish is best for toes", "en"),
            ("what to wear in the heat", "en"),
            ("how many pills are in a pack", "en"),
            ("сколько стоит билет в горы", "ru"),
            ("как помыть окно снаружи", "ru"),
            ("какой станок купить для дома", "ru"),
            ("какой замок поставить на дверь", "ru"),
            ("где растут грибы", "ru"),
            ("сколько стоит покраска потолка", "ru"),
            ("больше не могу ждать автобус", "ru"),
        ] {
            assert!(!tells_danger(text, language), "{text}");
        }
    }

    #[test]
    fn words_of_different_emergencies_do_not_put_the_general_card_first() {
        let index = SearchIndex::new(
            vec![
                entry(
                    "call",
                    "Экстренный вызов",
                    "авария газ хлор наводнение вода утонул",
                    true,
                ),
                entry("chemical", "Химическая авария", "газ хлор", true),
                entry("flood", "Наводнение", "наводнение вода", true),
                entry(
                    "safer",
                    "Как сделать воду безопаснее",
                    "вода хлор кипятить",
                    false,
                ),
                entry("filter", "Фильтр", "фильтр", false),
            ],
            "ru".into(),
        );
        let found = index.search("хлор для воды");
        assert_eq!(found[0], "safer");
        assert!(found.contains(&"call".into()));
        // A word for an amount is not one more subject.
        for query in ["дозировка хлора для воды", "доза хлора для воды"]
        {
            assert_eq!(index.search(query)[0], "safer", "{query}");
        }
        // The amount does not hide an emergency.
        assert_eq!(index.search("дозировка газ хлор")[0], "chemical");
        assert_eq!(index.search("доза хлор вода утонул")[0], "call");
        // No entry has all the words, so the general card stays first.
        assert_eq!(index.search("хлор вода утонул фильтр")[0], "call");
        // One emergency has all the words.
        assert_eq!(index.search("газ хлор")[..2], ["chemical", "call"]);
        assert_eq!(index.search("наводнение")[..2], ["flood", "call"]);
    }

    #[test]
    fn the_name_of_the_general_card_finds_it_first() {
        for (urgent, terms) in [(true, "пожар помощь"), (false, "")] {
            let index = SearchIndex::new(
                vec![
                    entry("aircraft", "Экстренная посадка", "самолет вызов", true),
                    entry("fire", "Пожар дома", "огонь", true),
                    entry("phone", "Телефон", "телефон вызов", false),
                    SearchEntry {
                        general: true,
                        ..entry("call", "Экстренный вызов", terms, urgent)
                    },
                ],
                "en".into(),
            );
            for query in ["экстренный вызов", "вызов экстренный", "экстренный выз"]
            {
                assert_eq!(index.search(query)[0], "call", "{query}");
            }
            assert_eq!(index.search("пожар")[0], "fire");
            // Not urgent: only its complete name finds it.
            let found = index.search("вызов телефон");
            assert_eq!(found.contains(&"call".into()), urgent);
            assert!(
                index
                    .subjects("экстренный вызов", "ru")
                    .iter()
                    .all(|s| s.id != "call")
            );
        }
    }

    #[test]
    fn spelling_forms_and_writing_systems() {
        for query in [
            "кровотечения",
            "кровотичение",
            "кравотечение",
            "кравотечения",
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
        let index = SearchIndex::new(
            vec![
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
                SearchEntry {
                    names: "sea goes back pulling meer zieht zurück".into(),
                    ..entry("wave", "Tsunami", "", true)
                },
            ],
            "en".into(),
        );
        let is_certain = |text: &str| index.subjects(text, "en").iter().any(|s| s.is_certain);
        for text in [
            "Where can I buy a pan for the kitchen?",
            "Where can I get water?",
            "How much is a car on the ferry?",
            "She breathes well after the long walk",
            "Which bus goes to the airport in the morning?",
            "How do we get back to the sea?",
            "Wie komme ich zurück zum Meer?",
        ] {
            assert!(!is_certain(text), "{text}");
        }
        for text in [
            "Our car is in the water near the bridge",
            "My aunt fainted this morning in the kitchen of the neighbours",
            "On the beach my sister suddenly stopped breathing",
            "Meine Schwester hat am Strand plötzlich aufgehört zu atmen",
            "Mia sorella ha smesso di respirare in spiaggia",
            "The sea is suddenly pulling back from the beach",
            "Das Meer zieht sich plötzlich zurück",
        ] {
            assert!(is_certain(text), "{text}");
        }
    }

    #[test]
    fn a_thing_to_take_with_you_is_no_suicide() {
        let index = SearchIndex::new(
            vec![SearchEntry {
                names: "самоубийство покончить собой покінчити собою".into(),
                ..entry("suicide", "", "умереть", true)
            }],
            "en".into(),
        );
        let is_certain = |text: &str| index.subjects(text, "ru").iter().any(|s| s.is_certain);
        for text in [
            "Дверь ночью запирается, возьмите ключ с собой.",
            "Можно взять собаку с собой?",
            "Сделайте, пожалуйста, кофе с собой",
            "Візьміть із собою паспорт.",
        ] {
            assert!(!is_certain(text), "{text}");
        }
        for text in [
            "Он хочет покончить с собой",
            "Боюсь, что он может сделать что-то плохое с собой",
            "Она взяла и сделала что-то с собой",
            "Он кончает с собой",
            "Він щось робить із собою",
        ] {
            assert!(is_certain(text), "{text}");
        }
    }

    #[test]
    fn a_birth_and_a_wish_to_die_are_danger() {
        for (text, language) in [
            ("I want to die", "en"),
            ("My wife is in labor", "en"),
            ("Я хочу умереть", "ru"),
            ("У жены начались роды", "ru"),
            ("Я хочу померти", "uk"),
            ("У дружини почалися пологи", "uk"),
            ("Ich will sterben", "de"),
            ("Meine Frau liegt in den Wehen", "de"),
            ("Je veux mourir", "fr"),
            ("Ma femme est en train d'accoucher", "fr"),
            ("Quiero morir", "es"),
            ("Mi mujer está de parto", "es"),
            ("Voglio morire", "it"),
            ("Mia moglie ha le doglie", "it"),
            ("Chcę umrzeć", "pl"),
            ("Moja żona rodzi", "pl"),
            ("სიკვდილი მინდა", "ka"),
            ("ცოლს მშობიარობა დაეწყო", "ka"),
        ] {
            assert!(tells_danger(text, language), "{text}");
        }
        for (text, language) in [
            ("I want to dye my hair", "en"),
            ("My wife is looking for work", "en"),
            ("Ich will die Karte kaufen", "de"),
            ("Meine Tochter will die Suppe", "de"),
            ("Wo kann meine Frau die Tickets kaufen?", "de"),
            ("Je veux me reposer", "fr"),
            ("Quiero comprar pan", "es"),
            ("Хочу забронировать номер на двоих", "ru"),
            ("Chcę kupić bilet", "pl"),
        ] {
            assert!(!tells_danger(text, language), "{text}");
        }
    }

    #[test]
    fn a_complete_sentence_has_only_its_own_subjects() {
        let index = SearchIndex::new(
            vec![
                SearchEntry {
                    names: "bleeding кровотечение".into(),
                    ..entry("bleeding", "Bleeding", "blood кровь рана", true)
                },
                SearchEntry {
                    names: "car snow".into(),
                    ..entry("snow", "Car in snow", "winter медицина", true)
                },
            ],
            "en".into(),
        );
        let ids = |text: &str| -> Vec<(String, bool)> {
            index
                .subjects(text, "en")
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
        let index = SearchIndex::new(
            vec![
                SearchEntry {
                    names: "car water sinking".into(),
                    ..entry("flood", "Car in a flood", "", true)
                },
                entry("snow", "Snow", "car", false),
                entry("fuel", "Fuel", "car", false),
                entry("breath", "Resuscitation", "not breathing", true),
            ],
            "en".into(),
        );
        let is_certain = |text: &str| {
            index
                .subjects(text, "en")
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
    fn a_word_for_a_person_helps_only_an_entry_with_another_match() {
        let index = SearchIndex::new(
            vec![
                entry("wave", "Tsunami", "tsunami raz de marée", true),
                entry("choking", "Étouffement", "étouffe", true),
                entry("stroke", "AVC", "avc", true),
                entry("fall", "Chute", "chute grand mère", false),
                entry("water", "Water", "water", false),
            ],
            "en".into(),
        );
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
        let index = SearchIndex::new(
            vec![
                entry("shock", "Удар током", "ударило удар ток", true),
                entry("heat", "Тепловой удар", "тепловой удар", true),
                entry("head", "Травма головы", "голова", true),
            ],
            "en".into(),
        );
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
        let index = SearchIndex::new(
            vec![
                entry("stroke", "Stroke", "stroke", true),
                entry("heatstroke", "Too much heat", "heatstroke", true),
                entry("suicide", "", "todie", true),
                entry("birth", "", "babyiscoming", true),
                entry("fire", "Fire on the stove", "cooking", true),
            ],
            "en".into(),
        );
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
        let index = SearchIndex::new(
            vec![
                entry("fall", "Sturz", "gestürzt", true),
                entry("unconscious", "Seitenlage", "bewusstlos", true),
                entry("cpr", "Reanimation", "bewusstlos", true),
                entry("child", "Kind", "Kind", true),
            ],
            "en".into(),
        );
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
        let index = SearchIndex::new(
            names.map(|name| entry(name, name, name, false)).into(),
            "en".into(),
        );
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
        let index = SearchIndex::new(
            vec![
                entry("suicide", "", "suicide himself kill", true),
                entry("burns", "Burns", "burned", false),
            ],
            "en".into(),
        );
        assert_eq!(index.search("kill himself")[0], "suicide");
        assert_eq!(index.search("burned himself"), ["burns"]);
    }

    #[test]
    fn the_end_of_a_compound_is_weaker_than_the_full_word() {
        let mut rip = entry("rip", "Отбойное течение", "течение", true);
        rip.text = "большая волна".into();
        let blood = entry("blood", "Сильное кровотечение", "кровотечение", true);
        let index = SearchIndex::new(vec![rip, blood], "en".into());
        assert_eq!(index.search("большое кровотечение")[0], "blood");
    }

    #[test]
    fn a_pronoun_in_a_name_and_an_unknown_word_select_no_guide() {
        let index = SearchIndex::new(
            vec![
                entry("avalanche-caught", "mnie porwała lawina", "", true),
                entry("violence", "bije pobił", "", true),
                SearchEntry {
                    text: "Keep the tickets for the bus and wait until the water recedes".into(),
                    ..entry("evacuation", "evacuation", "", false)
                },
            ],
            "en".into(),
        );
        assert_eq!(index.search("mąż mnie bije")[0], "violence");
        // Only one of the two words is in the text.
        assert!(index.search("concert tickets").is_empty());
        assert_eq!(index.search("bus tickets"), ["evacuation"]);
        assert!(index.search("recette ").is_empty());
    }

    #[test]
    fn a_person_does_not_put_the_call_first() {
        let index = SearchIndex::new(
            vec![
                SearchEntry {
                    general: true,
                    ..entry("call", "call", "fell mum", true)
                },
                entry("older-fall", "fell", "", false),
            ],
            "en".into(),
        );
        assert_eq!(index.search("mum fell")[0], index.search("fell")[0]);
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
    fn a_word_with_an_error_and_another_ending_keeps_its_first_letters() {
        let index = SearchIndex::new(vec![entry("choking", "", "coincé", true)], "en".into());
        assert!(index.search("concert ").is_empty());
        assert_eq!(index.search("coimcent "), ["choking"]);
    }

    #[test]
    fn a_translated_word_finds_a_guide_but_does_not_displace_a_checked_word() {
        let translated = |id: &str, terms: &str, translated: &str| SearchEntry {
            translated: translated.into(),
            ..entry(id, "", terms, true)
        };
        let index = SearchIndex::new(
            vec![
                translated("birth", "Geburt", "Blutungen Wehen stoppen"),
                translated("bleeding", "Blutung", "starke Blutung"),
                translated("ice", "Eis", "Wasser eingebrochen Person"),
                translated("cold-water", "kaltes Wasser", "Kälteschock"),
                translated("tracks", "Gleis", "Bahnsteig gestürzt"),
            ],
            "de".into(),
        );
        assert_eq!(index.search("Blutung")[0], "bleeding");
        assert_eq!(index.search("Wasser ")[0], "cold-water");
        assert_eq!(index.search("Wehen")[0], "birth");
        // A spelling error is permitted only in a checked word.
        assert_eq!(index.search("Blutumg "), ["bleeding"]);
        assert!(index.search("Wahen ").is_empty());
        // Half of a text is not enough for a guide that is not urgent, and a fall is not about the tracks only.
        assert!(index.search("Kind gestürzt").is_empty());
        // A translated word alone is not a subject of a complete text.
        assert!(index.subjects("Wehen", "de").is_empty());

        let index = SearchIndex::new(
            vec![
                entry("suicide", "", "померти", true),
                SearchEntry {
                    urgent: false,
                    ..translated("grief", "горе", "помер близький померла")
                },
            ],
            "uk".into(),
        );
        let subjects = index.subjects("Я хочу померти", "uk");
        assert!(subjects.iter().any(|s| s.id == "suicide" && s.is_certain));
        assert!(subjects.iter().all(|s| s.id != "grief"));
    }

    #[test]
    fn a_vowel_for_a_consonant_makes_another_word_in_a_text() {
        let mut card = entry("gas", "Запах газа", "газ утечка", true);
        card.text = "Close the valve at the gas meter. Не открывайте банка.".into();
        let index = SearchIndex::new(vec![card], "en".into());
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
        let index = SearchIndex::new(entries, "en".into());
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
        let index = SearchIndex::new(
            vec![
                entry("call", "Call", "help", true),
                entry("adult", "CPR for an adult", adult, true),
                entry(
                    "child",
                    "CPR for a child or an infant",
                    &format!("{adult} baby"),
                    true,
                ),
                recovery,
            ],
            "en".into(),
        );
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
        let index = SearchIndex::new(
            vec![
                entry("call", "Call", "help child", true),
                entry("child", "CPR for a child", "resuscitation", true),
            ],
            "en".into(),
        );
        assert_eq!(index.search("kid swallowed something"), ["call", "child"]);
        // The user can still write the name "Sonja".
        let names = SearchIndex::new(vec![entry("a", "Sonja", "", false)], "en".into());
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
            SearchIndex::new(vec![card], "en".into()).search(&query);
        }
    }

    /// The rules for the text, without a guide.
    #[test]
    fn a_sign_of_danger_needs_no_guide() {
        for text in [
            "He won't wake up",
            "Дедушка не просыпается",
            "Mein Vater wacht nicht auf",
            "Ma fille ne bouge pas",
            "The boy fell from a window",
            "Мальчик выпал из окна",
            "Змея укусила брата",
            "We were prepared, but he is not breathing",
            "Has the house caught fire?",
            "There is smoke in my kitchen",
            "На кухне дым",
        ] {
            let language = if text.is_ascii() { "de" } else { "ru" };
            let language = if text.contains("fille") {
                "fr"
            } else {
                language
            };
            assert!(tells_danger(text, language), "{text}");
        }
        for text in [
            "My phone does not respond",
            "Which brand is good?",
            "How often should I test the smoke alarm in my house?",
            "How often should I test the smoke alarm in my kitchen?",
            "Где хранить инсулин?",
            "I fell in love near the window seat of a cafe in the old town",
            "",
        ] {
            let language = if text.is_ascii() { "en" } else { "ru" };
            assert!(!tells_danger(text, language), "{text}");
        }
        // The same word is a fire in German.
        assert!(tells_danger("Brand in der Küche", "de"));
    }

    /// `states` finds the same state in each language by its place in the list.
    #[test]
    fn each_language_has_each_frequent_state() {
        for (language, groups) in STATES {
            for state in [0, 1, 2, 3, 4, 6, 7, NO_GUIDE] {
                assert!(!groups[state].is_empty(), "{language} {state}");
            }
        }
    }
}
