use std::collections::{BTreeSet, HashMap, HashSet};

use crate::answers::is_question_word;
use crate::phrases::{ExamplePhrase, groups};
use crate::search::keys;

const QUERY_LIMIT: usize = 200;
const PHRASE: f32 = 0.5;
const UNKNOWN: f32 = 0.5;
const ANSWER: f32 = 0.35;
const COVERAGE: f32 = 0.5;
const DANGER: f32 = 0.15;
const DANGER_PART: f32 = 0.3;
const CERTAIN_DANGER_PART: f32 = 0.6;
const LIMIT: usize = 5;
const MEANING: f32 = 5.;
const MEANING_START: f32 = 3.5;
const MEANING_SCALE: f32 = 0.45;
const NEAR: f32 = 0.03;
const NEIGHBOURS: usize = 30;
const DANGER_SHARE: f32 = 0.65;
const LETTERS_PART: f32 = 0.17;
const MEANING_ANSWER: f32 = 0.97;

#[derive(Clone, uniffi::Record)]
pub struct GuideWords {
    pub id: String,
    pub text: String,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct GuideMatch {
    pub id: String,
    pub score: f32,
    pub danger: bool,
    pub is_answer: bool,
}

#[derive(Clone, uniffi::Record)]
pub struct TextMeaning {
    pub id: Option<String>,
    pub score: f32,
    pub danger: bool,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct GuideMeaning {
    pub id: String,
    pub score: f32,
    pub danger: bool,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct QuestionMeaning {
    pub guides: Vec<GuideMeaning>,
    pub ordinary: f32,
    pub danger: f32,
}

#[uniffi::export]
pub fn question_meaning(texts: Vec<TextMeaning>) -> Option<QuestionMeaning> {
    let mut texts: Vec<&TextMeaning> = texts.iter().filter(|text| text.score.is_finite()).collect();
    texts.sort_by(|a, b| b.score.total_cmp(&a.score));
    let best = texts.first()?.score;
    let mut guides: HashMap<&str, (f32, f32)> = HashMap::new();
    let mut ordinary = 0f32;
    for text in &texts {
        let weight = ((text.score - best) / NEAR).exp();
        match &text.id {
            Some(id) => {
                let (all, danger) = guides.entry(id).or_default();
                *all += weight;
                *danger += if text.danger { weight } else { 0. };
            }
            None => ordinary += weight,
        }
    }
    let score = |weight: f32| best + NEAR * weight.max(f32::MIN_POSITIVE).ln();
    let mut guides: Vec<GuideMeaning> = guides
        .into_iter()
        .map(|(id, (all, danger))| GuideMeaning {
            id: id.into(),
            score: score(all),
            danger: danger > all / 2.,
        })
        .collect();
    guides.sort_by(|a, b| a.id.cmp(&b.id));
    Some(QuestionMeaning {
        guides,
        ordinary: score(ordinary),
        danger: danger_share(
            texts
                .iter()
                .take(NEIGHBOURS)
                .map(|text| (text.score, text.danger)),
            best,
            NEAR,
        ),
    })
}

fn danger_share(texts: impl Iterator<Item = (f32, bool)>, best: f32, near: f32) -> f32 {
    let (mut danger, mut all) = (0f32, 0f32);
    for (score, is_danger) in texts {
        let weight = ((score - best) / near).exp();
        all += weight;
        danger += if is_danger { weight } else { 0. };
    }
    if all > 0. { danger / all } else { 0. }
}

struct Space {
    groups: HashMap<String, (f32, Vec<(usize, f32)>)>,
    count: usize,
}

impl Space {
    fn new<'a>(texts: impl Iterator<Item = &'a str>) -> Self {
        let texts: Vec<_> = texts.map(groups).collect();
        let mut found: HashMap<String, (f32, Vec<(usize, f32)>)> = HashMap::new();
        for (number, text) in texts.iter().enumerate() {
            for (group, count) in text {
                found
                    .entry(group.clone())
                    .or_default()
                    .1
                    .push((number, 1. + count.ln()));
            }
        }
        let rarest = (texts.len().max(1) as f32).ln() + 1.;
        let mut lengths = vec![0f32; texts.len()];
        let mut names: Vec<String> = found.keys().cloned().collect();
        names.sort_unstable();
        for name in &names {
            let (rare, texts) = found.get_mut(name).expect("a key of this map");
            *rare = rarest - (texts.len() as f32).ln();
            for (number, value) in texts {
                *value *= *rare;
                lengths[*number] += *value * *value;
            }
        }
        for (_, texts) in found.values_mut() {
            for (number, value) in texts {
                *value /= lengths[*number].sqrt();
            }
        }
        Self {
            groups: found,
            count: texts.len(),
        }
    }

    fn knows(&self, text: &str) -> bool {
        groups(text)
            .keys()
            .all(|group| self.groups.contains_key(group))
    }

    fn compare(&self, text: &str) -> Vec<f32> {
        let mut near = vec![0f32; self.count];
        let rarest = (self.count.max(1) as f32).ln() + 1.;
        let mut asked: Vec<(String, f32)> = groups(text).into_iter().collect();
        asked.sort_unstable_by(|a, b| a.0.cmp(&b.0));
        let mut length = 0f32;
        for (group, count) in asked {
            let weight = 1. + count.ln();
            match self.groups.get(&group) {
                Some((rare, texts)) => {
                    let weight = weight * rare;
                    length += weight * weight;
                    for (number, value) in texts {
                        near[*number] += weight * value;
                    }
                }
                None => length += UNKNOWN * (weight * rarest).powi(2),
            }
        }
        if length > 0. {
            near.iter_mut().for_each(|value| *value /= length.sqrt());
        }
        near
    }
}

#[derive(uniffi::Object)]
pub struct GuideIndex {
    ids: Vec<String>,
    owners: Vec<(usize, bool)>,
    phrases: Space,
    subjects: Space,
    profiles: Space,
    words: Vec<HashSet<String>>,
    frequency: HashMap<String, usize>,
    is_cyrillic: bool,
    language: String,
}

#[uniffi::export]
impl GuideIndex {
    #[uniffi::constructor]
    pub fn new(
        phrases: Vec<ExamplePhrase>,
        words: Vec<GuideWords>,
        ordinary: Vec<String>,
        language: String,
    ) -> Self {
        let mut ids: Vec<String> = Vec::new();
        let mut profiles: Vec<String> = Vec::new();
        let mut owners = Vec::new();
        let all = phrases
            .iter()
            .map(|phrase| (&phrase.id, &phrase.text, Some(phrase.danger)))
            .chain(words.iter().map(|guide| (&guide.id, &guide.text, None)));
        for (id, text, danger) in all {
            let owner = ids.iter().position(|known| known == id).unwrap_or_else(|| {
                ids.push(id.clone());
                profiles.push(String::new());
                ids.len() - 1
            });
            profiles[owner].push_str(text);
            profiles[owner].push(' ');
            if let Some(danger) = danger {
                owners.push((owner, danger));
            }
        }
        let words: Vec<HashSet<String>> =
            profiles.iter().map(|text| split(text).collect()).collect();
        let mut frequency = HashMap::new();
        for word in words.iter().flatten() {
            *frequency.entry(word.clone()).or_insert(0) += 1;
        }
        Self {
            words,
            frequency,
            is_cyrillic: phrases
                .iter()
                .any(|phrase| phrase.text.contains(is_cyrillic)),
            phrases: Space::new(phrases.iter().map(|phrase| phrase.text.as_str())),
            subjects: Space::new(
                phrases
                    .iter()
                    .map(|phrase| &phrase.text)
                    .chain(&ordinary)
                    .map(String::as_str),
            ),
            profiles: Space::new(profiles.iter().map(String::as_str)),
            ids,
            owners,
            language,
        }
    }

    pub fn find(&self, text: &str, meaning: Option<QuestionMeaning>) -> Vec<GuideMatch> {
        let text = self.written(text);
        let mut best = vec![(0f32, false); self.ids.len()];
        for ((owner, danger), score) in self.owners.iter().zip(self.phrases.compare(&text)) {
            if score > best[*owner].0 {
                best[*owner] = (score, *danger);
            }
        }
        let is_ordinary = meaning.is_none() && self.is_ordinary(&text);
        let near: HashMap<&str, &GuideMeaning> = meaning
            .iter()
            .flat_map(|meaning| &meaning.guides)
            .map(|item| (item.id.as_str(), item))
            .collect();
        let ordinary = meaning.as_ref().map_or(0., |meaning| meaning.ordinary);
        let mut found: Vec<(usize, f32, bool)> = self
            .profiles
            .compare(&text)
            .into_iter()
            .enumerate()
            .map(|(guide, profile)| {
                let letters = PHRASE * best[guide].0 + profile;
                let Some(item) = near.get(self.ids[guide].as_str()) else {
                    let is_answer = !is_ordinary && letters >= ANSWER;
                    return (
                        guide,
                        letters,
                        is_answer && self.coverage(&text, guide) >= COVERAGE,
                    );
                };
                best[guide].1 = item.danger;
                let score = letters + MEANING * item.score - MEANING_START;
                let certain = 2. * item.score - ordinary + LETTERS_PART * letters;
                (guide, score * MEANING_SCALE, certain >= MEANING_ANSWER)
            })
            .filter(|item| item.1 > 0.)
            .collect();
        found.sort_by(|a, b| b.1.total_cmp(&a.1));
        found.truncate(LIMIT);
        found
            .into_iter()
            .map(|(guide, score, is_answer)| GuideMatch {
                id: self.ids[guide].clone(),
                score,
                danger: best[guide].1,
                is_answer,
            })
            .collect()
    }

    pub fn is_danger(&self, text: &str, has_sign: bool, meaning: Option<QuestionMeaning>) -> bool {
        if meaning.is_some_and(|meaning| meaning.danger > DANGER_SHARE) {
            return true;
        }
        let found = self.find(text, None);
        let sum = |only_danger: bool| -> f32 {
            found
                .iter()
                .filter(|item| item.danger || !only_danger)
                .map(|item| item.score)
                .sum()
        };
        let Some(first) = found.first() else {
            return false;
        };
        let (score, part) = (first.score, sum(true) / sum(false));
        has_sign && score >= DANGER && part >= DANGER_PART
            || first.danger && first.is_answer && part >= CERTAIN_DANGER_PART
    }
}

impl GuideIndex {
    fn is_ordinary(&self, text: &str) -> bool {
        let near = self.subjects.compare(text);
        let (guides, ordinary) = near.split_at(self.owners.len());
        let best = |values: &[f32]| values.iter().copied().fold(0., f32::max);
        best(ordinary) > best(guides)
    }

    fn coverage(&self, text: &str, guide: usize) -> f32 {
        let asked: BTreeSet<String> = split(text)
            .filter(|word| {
                word.chars().nth(1).is_some()
                    && !keys(word)
                        .iter()
                        .any(|key| is_question_word(key, &self.language))
            })
            .collect();
        let (mut found, mut all) = (0f32, 0f32);
        for word in &asked {
            let count = self.frequency.get(word).copied().unwrap_or(0);
            let weight = ((self.ids.len() + 1) as f32 / (count + 1) as f32).ln() + 1.;
            all += weight;
            if self.words[guide].iter().any(|other| is_form(word, other)) {
                found += weight;
            }
        }
        if all > 0. { found / all } else { 0. }
    }

    fn written(&self, text: &str) -> String {
        let text: String = text.chars().take(QUERY_LIMIT).collect();
        if !self.is_cyrillic || !text.contains(|c: char| c.is_ascii_alphabetic()) {
            return text;
        }
        text.split(|c: char| !c.is_alphanumeric() && c != '\'')
            .map(|word| {
                if word.contains(|c: char| c.is_ascii_alphabetic()) && !self.phrases.knows(word) {
                    cyrillic(word)
                } else {
                    word.into()
                }
            })
            .collect::<Vec<_>>()
            .join(" ")
    }
}

fn split(text: &str) -> impl Iterator<Item = String> {
    text.to_lowercase()
        .replace('ё', "е")
        .split(|c: char| !c.is_alphanumeric())
        .filter(|word| !word.is_empty())
        .map(String::from)
        .collect::<Vec<_>>()
        .into_iter()
}

fn is_form(word: &str, other: &str) -> bool {
    let groups = |word: &str| -> HashSet<[char; 3]> {
        let letters: Vec<char> = format!(" {word} ").chars().collect();
        letters.windows(3).map(|g| [g[0], g[1], g[2]]).collect()
    };
    if word == other {
        return true;
    }
    if word.chars().count().abs_diff(other.chars().count()) > 5 {
        return false;
    }
    let asked = groups(word);
    2 * asked.intersection(&groups(other)).count() >= asked.len()
}

fn is_cyrillic(letter: char) -> bool {
    ('\u{400}'..='\u{4ff}').contains(&letter)
}

const LETTERS: [(&str, &str); 40] = [
    ("shch", "щ"),
    ("sch", "щ"),
    ("zh", "ж"),
    ("kh", "х"),
    ("ch", "ч"),
    ("sh", "ш"),
    ("ya", "я"),
    ("yu", "ю"),
    ("yo", "е"),
    ("ye", "е"),
    ("ts", "ц"),
    ("ia", "ия"),
    ("iy", "ий"),
    ("yy", "ый"),
    ("a", "а"),
    ("b", "б"),
    ("v", "в"),
    ("w", "в"),
    ("g", "г"),
    ("d", "д"),
    ("e", "е"),
    ("z", "з"),
    ("i", "и"),
    ("j", "й"),
    ("k", "к"),
    ("l", "л"),
    ("m", "м"),
    ("n", "н"),
    ("o", "о"),
    ("p", "п"),
    ("r", "р"),
    ("s", "с"),
    ("t", "т"),
    ("u", "у"),
    ("f", "ф"),
    ("h", "х"),
    ("c", "ц"),
    ("x", "х"),
    ("q", "к"),
    ("'", "ь"),
];

fn cyrillic(word: &str) -> String {
    let word = word.to_lowercase();
    let mut rest = word.as_str();
    let mut out = String::new();
    while let Some(letter) = rest.chars().next() {
        if let Some((from, to)) = LETTERS.iter().find(|(from, _)| rest.starts_with(from)) {
            out.push_str(to);
            rest = &rest[from.len()..];
        } else {
            out.push(match letter {
                'y' if out.ends_with(|c| "аеиоуыэюя".contains(c)) => 'й',
                'y' => 'ы',
                other => other,
            });
            rest = &rest[letter.len_utf8()..];
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn index() -> GuideIndex {
        let phrase = |id: &str, text: &str, danger| ExamplePhrase {
            id: id.into(),
            text: text.into(),
            danger,
        };
        let words = |id: &str, text: &str| GuideWords {
            id: id.into(),
            text: text.into(),
        };
        GuideIndex::new(
            vec![
                phrase("cooking-fire", "горит сковородка на плите", true),
                phrase("cooking-fire", "масло вспыхнуло на кухне", true),
                phrase("home-fire", "в квартире пожар и дым", true),
                phrase("water", "сколько воды держать дома", false),
                phrase("water", "запас воды на неделю", false),
                phrase("wifi", "не работает wifi", false),
            ],
            vec![
                words("water", "вода запас бутылки"),
                words("tent", "палатка место для лагеря"),
            ],
            vec![
                "рецепт торта на день рождения".into(),
                "сколько стоит сковорода в магазине".into(),
            ],
            "en".into(),
        )
    }

    #[test]
    fn a_russian_word_in_latin_letters_finds_its_guide() {
        for (word, expected) in [
            ("skovorodka", "сковородка"),
            ("dym", "дым"),
            ("moy", "мой"),
            ("pozhar", "пожар"),
            ("Tryasyot", "трясет"),
            ("7", "7"),
        ] {
            assert_eq!(cyrillic(word), expected);
        }
        assert_eq!(index().find("GORIT SKOVORODKA", None)[0].id, "cooking-fire");
        assert_eq!(index().written("wifi не pashet"), "wifi не пашет");
    }

    #[test]
    fn the_names_of_a_guide_without_a_phrase_find_it() {
        assert_eq!(index().find("где поставить палатку", None)[0].id, "tent");
    }

    #[test]
    fn unknown_words_make_the_score_lower() {
        let score = |text: &str| index().find(text, None)[0].score;
        assert!(score("запас воды") > score("запас воды для марсохода"));
        assert!(score("сколько воды держать дома") > 0.9);
        for text in ["", " ?! ", "ჩვილი", "\u{0}\u{200B}"] {
            assert!(index().find(text, None).is_empty(), "{text}");
        }
        assert!(
            GuideIndex::new(vec![], vec![], vec![], "en".into())
                .find("вода", None)
                .is_empty()
        );
    }

    #[test]
    fn a_sign_of_danger_needs_a_near_guide_about_danger() {
        assert!(index().is_danger("горит сковородка", true, None));
        for text in ["сколько воды держать", "рецепт торта", ""] {
            assert!(!index().is_danger(text, true, None), "{text}");
        }
    }

    #[test]
    fn without_a_sign_the_first_guide_must_be_an_answer_about_danger() {
        assert!(index().is_danger("горит сковородка", false, None));
        assert!(!index().is_danger("сколько воды держать", false, None));
        assert!(!index().is_danger("сковородка для торта", false, None));
    }

    #[test]
    fn an_answer_has_most_words_of_the_question() {
        let is_answer = |text: &str| index().find(text, None)[0].is_answer;
        assert!(is_answer("какой запас воды нужен"));
        assert!(!is_answer("запас хомяков Австралии"));
    }

    #[test]
    fn other_forms_of_a_word_are_equal() {
        assert!(is_form("палатку", "палатка") && is_form("watter", "water"));
        assert!(!is_form("мэр", "море") && !is_form("film", "fire"));
    }

    fn meaning(texts: &[(&str, f32, bool)]) -> Option<QuestionMeaning> {
        let item = |&(id, score, danger): &(&str, f32, bool)| TextMeaning {
            id: (!id.is_empty()).then(|| id.into()),
            score,
            danger,
        };
        question_meaning(texts.iter().map(item).collect())
    }

    #[test]
    fn an_ordinary_question_is_no_answer() {
        for text in ["сколько стоит сковородка", "рецепт торта на плите"]
        {
            let found = index().find(text, None);
            assert!(found.iter().all(|item| !item.is_answer), "{text}");
        }
    }

    #[test]
    fn an_ordinary_question_does_not_change_the_value_of_a_guide_or_remove_a_sign() {
        let mut other = index();
        other.subjects = Space::new(other.owners.iter().map(|_| ""));
        for text in ["сколько стоит сковородка", "горит сковорода", "запас воды"]
        {
            let values = |index: &GuideIndex| -> Vec<(String, f32)> {
                let found = index.find(text, None).into_iter();
                found.map(|item| (item.id, item.score)).collect()
            };
            assert_eq!(values(&index()), values(&other), "{text}");
            assert_eq!(
                index().is_danger(text, true, None),
                other.is_danger(text, true, None),
                "{text}"
            );
        }
    }

    #[test]
    fn a_model_finds_a_guide_without_a_common_word() {
        let text = "кухня в огне";
        let near = meaning(&[
            ("cooking-fire", 0.95, true),
            ("tent", 0.6, false),
            ("", 0.6, false),
        ]);
        let first = &index().find(text, near.clone())[0];
        assert_eq!(
            (first.id.as_str(), first.is_answer, first.danger),
            ("cooking-fire", true, true)
        );
        assert!(index().is_danger(text, false, near));
    }

    #[test]
    fn a_guide_that_is_not_nearer_than_an_ordinary_question_is_no_answer() {
        let near = meaning(&[
            ("cooking-fire", 0.75, true),
            ("tent", 0.7, false),
            ("", 0.85, false),
        ]);
        let found = index().find("рецепт торта", near.clone());
        assert!(found.iter().all(|item| !item.is_answer));
        assert!(!index().is_danger("рецепт торта", true, near));
    }

    #[test]
    fn a_model_never_removes_a_danger_that_the_words_show() {
        let near = meaning(&[("water", 0.9, false), ("", 0.8, false)]);
        assert!(index().is_danger("горит сковородка на плите", false, near));
    }

    #[test]
    fn one_wrong_neighbour_does_not_decide_about_danger() {
        let mut texts = vec![("water", 0.8, false)];
        texts.extend([("home-fire", 0.79, true); 6]);
        let found = meaning(&texts).unwrap();
        assert!(found.danger > 0.8, "{}", found.danger);
        let score = |id: &str| found.guides.iter().find(|g| g.id == id).unwrap().score;
        assert!(score("home-fire") > score("water"));
    }

    #[test]
    fn a_value_that_is_not_a_number_does_not_count() {
        assert_eq!(meaning(&[("tent", f32::NAN, false)]), None);
        assert_eq!(meaning(&[]), None);
        let values = meaning(&[("tent", f32::NAN, false), ("water", 0.7, false)]).unwrap();
        assert!(values.guides.len() == 1 && values.ordinary < 0. && values.danger == 0.);
    }

    #[test]
    fn a_guide_without_a_value_keeps_its_letters() {
        let text = "где поставить палатку";
        let found = index().find(text, meaning(&[("water", 0.6, false)]));
        assert_eq!(found[0], index().find(text, None)[0]);
    }
}
