//! Finds the guides for a question among all guides. It compares the question with the nearest example phrase of a guide and with a profile of all its phrases, names and terms.

use std::collections::{BTreeSet, HashMap, HashSet};

use crate::answers::is_question_word;
use crate::phrases::{ExamplePhrase, groups};
use crate::search::keys;

const QUERY_LIMIT: usize = 200;
/// The part of the nearest phrase beside the profile of the guide.
const PHRASE: f32 = 0.5;
/// The part of a group of letters that no guide has. Without it, "a recipe for a birthday cake" is near a guide because of its common words only.
const UNKNOWN: f32 = 0.5;
/// The used questions in `docs/ANSWERS.md` gave these limits. An answer needs a near guide that also has most of the words: "Who is the mayor of the valley?" is near a guide only because of one rare word.
const ANSWER: f32 = 0.35;
const COVERAGE: f32 = 0.6;
/// The first guide needs this value, and the guides about danger need this part of the values of the first five.
const DANGER: f32 = 0.15;
const DANGER_PART: f32 = 0.3;
/// Without a sign of danger, the first guide must also be an answer about danger, and this part of the values must be about danger.
const CERTAIN_DANGER_PART: f32 = 0.6;
const LIMIT: usize = 5;
/// The part of the model beside the letters. The similarity of a model is almost never near zero, so the start and the scale give a common value the same limits as a value of the letters.
const MEANING: f32 = 5.;
const MEANING_START: f32 = 3.5;
const MEANING_SCALE: f32 = 0.45;
/// A guide with this value is an answer without common words.
const MEANING_ANSWER: f32 = 0.5;

/// The names and the terms of a guide.
#[derive(Clone, uniffi::Record)]
pub struct GuideWords {
    pub id: String,
    pub text: String,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct GuideMatch {
    pub id: String,
    pub score: f32,
    /// The nearest phrase describes danger to life now.
    pub danger: bool,
    /// The guide is so near that it can be an answer.
    pub is_answer: bool,
}

/// How near a guide is to a question for a model of meaning.
#[derive(Clone, uniffi::Record)]
pub struct GuideMeaning {
    pub id: String,
    /// The similarity of the nearest text, from -1 to 1.
    pub score: f32,
    /// The nearest text describes danger to life now.
    pub danger: bool,
}

/// Texts as weights of their groups of letters. Each text has the length 1.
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
        // The sum of the numbers depends on the order, and the order of a map is different each time.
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

    /// The similarity of each text, from 0 to 1.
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
    /// The guide of each phrase, as an index of `ids`, and its mark for danger.
    owners: Vec<(usize, bool)>,
    phrases: Space,
    profiles: Space,
    /// The words of each guide, and the number of guides that have each word.
    words: Vec<HashSet<String>>,
    frequency: HashMap<String, usize>,
    is_cyrillic: bool,
    /// The language of the interface.
    language: String,
}

#[uniffi::export]
impl GuideIndex {
    #[uniffi::constructor]
    pub fn new(phrases: Vec<ExamplePhrase>, words: Vec<GuideWords>, language: String) -> Self {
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
            profiles: Space::new(profiles.iter().map(String::as_str)),
            ids,
            owners,
            language,
        }
    }

    /// At most five guides, best first. Almost each text has some common letters with a guide. `meaning` has the values of a model for all guides, or nothing without a model.
    pub fn find(&self, text: &str, meaning: &[GuideMeaning]) -> Vec<GuideMatch> {
        let text = self.written(text);
        let mut best = vec![(0f32, false); self.ids.len()];
        for ((owner, danger), score) in self.owners.iter().zip(self.phrases.compare(&text)) {
            if score > best[*owner].0 {
                best[*owner] = (score, *danger);
            }
        }
        let near: HashMap<&str, &GuideMeaning> = meaning
            .iter()
            .filter(|item| item.score.is_finite())
            .map(|item| (item.id.as_str(), item))
            .collect();
        let mut found: Vec<(usize, f32)> = self
            .profiles
            .compare(&text)
            .into_iter()
            .enumerate()
            .map(|(guide, profile)| {
                let letters = PHRASE * best[guide].0 + profile;
                if near.is_empty() {
                    return (guide, letters);
                }
                // Without a value, nothing is known about the meaning of the guide.
                let Some(item) = near.get(self.ids[guide].as_str()) else {
                    return (guide, letters);
                };
                if item.score > 0. {
                    best[guide].1 = item.danger;
                }
                let score = letters + MEANING * item.score - MEANING_START;
                (guide, score * MEANING_SCALE)
            })
            .filter(|item| item.1 > 0.)
            .collect();
        found.sort_by(|a, b| b.1.total_cmp(&a.1));
        found.truncate(LIMIT);
        found
            .into_iter()
            .map(|(guide, score)| GuideMatch {
                id: self.ids[guide].clone(),
                score,
                danger: best[guide].1,
                is_answer: score >= ANSWER && self.coverage(&text, guide) >= COVERAGE
                    || !near.is_empty() && score >= MEANING_ANSWER,
            })
            .collect()
    }

    /// Tells if the text is about danger to life. `has_sign` is true if the words of the text have a sign of danger. Then a guide about danger must only be near: the word "Australia" looked like a word of the guide about spiders.
    pub fn is_danger(&self, text: &str, has_sign: bool, meaning: &[GuideMeaning]) -> bool {
        let found = self.find(text, meaning);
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
    /// The part of the words of the text that the guide has, also in another form. A rare word has a larger weight.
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

    /// The start of the text. Russian words in Latin letters change to Cyrillic, but a word of the phrases such as "wifi" stays.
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

/// The other word has at least a half of the groups of three letters.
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

/// The usual ways to write Russian in Latin letters. The longer ones are first.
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
            // "Y" is a separate vowel after a consonant: "dym", but "moy".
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
        assert_eq!(index().find("GORIT SKOVORODKA", &[])[0].id, "cooking-fire");
        assert_eq!(index().written("wifi не pashet"), "wifi не пашет");
    }

    #[test]
    fn the_names_of_a_guide_without_a_phrase_find_it() {
        assert_eq!(index().find("где поставить палатку", &[])[0].id, "tent");
    }

    #[test]
    fn unknown_words_make_the_score_lower() {
        let score = |text: &str| index().find(text, &[])[0].score;
        assert!(score("запас воды") > score("запас воды для марсохода"));
        assert!(score("сколько воды держать дома") > 0.9);
        for text in ["", " ?! ", "ჩვილი", "\u{0}\u{200B}"] {
            assert!(index().find(text, &[]).is_empty(), "{text}");
        }
        assert!(
            GuideIndex::new(vec![], vec![], "en".into())
                .find("вода", &[])
                .is_empty()
        );
    }

    #[test]
    fn a_sign_of_danger_needs_a_near_guide_about_danger() {
        assert!(index().is_danger("горит сковородка", true, &[]));
        for text in ["сколько воды держать", "рецепт торта", ""] {
            assert!(!index().is_danger(text, true, &[]), "{text}");
        }
    }

    #[test]
    fn without_a_sign_the_first_guide_must_be_an_answer_about_danger() {
        assert!(index().is_danger("горит сковородка", false, &[]));
        assert!(!index().is_danger("сколько воды держать", false, &[]));
        assert!(!index().is_danger("сковородка для торта", false, &[]));
    }

    #[test]
    fn an_answer_has_most_words_of_the_question() {
        let is_answer = |text: &str| index().find(text, &[])[0].is_answer;
        assert!(is_answer("какой запас воды нужен"));
        assert!(!is_answer("запас хомяков Австралии"));
    }

    #[test]
    fn other_forms_of_a_word_are_equal() {
        assert!(is_form("палатку", "палатка") && is_form("watter", "water"));
        assert!(!is_form("мэр", "море") && !is_form("film", "fire"));
    }

    fn near(values: &[(&str, f32, bool)]) -> Vec<GuideMeaning> {
        let item = |&(id, score, danger): &(&str, f32, bool)| GuideMeaning {
            id: id.into(),
            score,
            danger,
        };
        values.iter().map(item).collect()
    }

    #[test]
    fn a_model_finds_a_guide_without_a_common_word() {
        let text = "кухня в огне";
        let near = near(&[("cooking-fire", 0.95, true), ("tent", 0.6, false)]);
        let first = &index().find(text, &near)[0];
        assert_eq!(
            (first.id.as_str(), first.is_answer, first.danger),
            ("cooking-fire", true, true)
        );
        assert!(index().is_danger(text, false, &near));
    }

    #[test]
    fn a_guide_that_is_far_for_the_model_is_no_answer() {
        let near = near(&[("cooking-fire", 0.55, true), ("tent", 0.6, false)]);
        assert!(
            index()
                .find("рецепт торта", &near)
                .iter()
                .all(|item| !item.is_answer)
        );
        assert!(!index().is_danger("рецепт торта", true, &near));
    }

    #[test]
    fn a_value_that_is_not_a_number_does_not_count() {
        let near = near(&[("tent", f32::NAN, false)]);
        let text = "где поставить палатку";
        assert_eq!(index().find(text, &near), index().find(text, &[]));
    }

    #[test]
    fn a_guide_without_a_value_keeps_its_letters() {
        let text = "где поставить палатку";
        let found = index().find(text, &near(&[("water", 0.6, false)]));
        assert_eq!(found[0], index().find(text, &[])[0]);
    }
}
