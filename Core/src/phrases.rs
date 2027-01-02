use std::collections::HashMap;

use crate::search::{is_here, is_plan};

const QUERY_LIMIT: usize = 200;
const ORDINARY: f32 = 0.1;
const DANGER: f32 = 0.3;
const CLEAR: f32 = 0.5;
const PRICE: [&str; 6] = [
    " cost ",
    " price ",
    " for free ",
    " сколько стоит ",
    " цена ",
    " бесплатно ",
];

const CALM: &str = "film, films, movie, movies, tv series, documentary, lyrics, recipe, costume, halloween, themed party, school project, science fair, homework, crossword, joke, meme, how do you say, how to spell, spell, safety course, cpr course, first aid course, course dates, opening hours, what time does, how much is a, how much is the, how much does, how much are, price, for sale, where can i buy, where to buy, what is the difference, what year, who invented, history of, definition of, meaning of the word, board game, video game, cartoon, poem, essay, exam, quiz, \
фильм, фильма, фильмы, фильме, сериал, сериала, песня, песни, рецепт, костюм, хэллоуин, по английски, на английском, как пишется, как правильно пишется, что значит слово, курсы, реферат, доклад, кроссворд, анекдот, мем, подарить, пдд, расписание, во сколько отходит, во сколько открывается, сколько стоит, цена, где купить, какой выбрать, какую выбрать, чем отличается, в каком году, кто придумал, кто изобрел, история создания, что означает слово, настольная игра, мультик, мультфильм, стих, сочинение, экзамен, викторина";
const SOMEONE: &str = "im my me we us our he she him her his they them someone somebody man woman guy boy girl baby child kid son daughter wife husband mother father mum mom dad brother sister friend neighbour neighbor grandfather grandmother grandpa grandma colleague now help cant cannot not wont \
я мне меня мой моя мое мою моего моей мы нам нас наш наша он она его ее её ему ей они их кто человек мужчина женщина парень девушка мальчик девочка ребенок ребёнок ребенка ребёнка ребенку ребёнку малыш сын сына дочь дочка муж мужа жена жену мама маму папа папу мать отец брат брата сестра сестру друг друга подруга бабушка дедушка сосед соседка коллега сейчас помогите срочно не";

fn plain(text: &str) -> String {
    let text = text.to_lowercase().replace(['\'', '\u{2019}'], "");
    let words: Vec<&str> = text
        .split(|c: char| !c.is_alphanumeric())
        .filter(|word| !word.is_empty())
        .collect();
    format!(" {} ", words.join(" "))
}

#[uniffi::export]
pub fn is_calm(text: &str) -> bool {
    let text = plain(text);
    CALM.split(", ")
        .any(|calm| text.contains(&format!(" {} ", calm.trim())))
        && !text
            .split(' ')
            .any(|word| !word.is_empty() && SOMEONE.split_whitespace().any(|one| one == word))
}

pub(crate) fn is_price(text: &str) -> bool {
    let text = plain(text);
    PRICE.iter().any(|price| text.contains(price))
}

#[derive(Clone, uniffi::Record)]
pub struct ExamplePhrase {
    pub id: String,
    pub text: String,
    pub danger: bool,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct PhraseMatch {
    pub id: String,
    pub score: f32,
    pub danger: bool,
}

#[derive(uniffi::Object)]
pub struct PhraseIndex {
    ids: Vec<String>,
    owners: Vec<(usize, bool)>,
    groups: HashMap<String, (f32, Vec<(usize, f32)>)>,
}

pub(crate) fn groups(text: &str) -> HashMap<String, f32> {
    let text = text.to_lowercase().replace('ё', "е");
    let mut found = HashMap::new();
    for word in text.split(|c: char| !c.is_alphanumeric()) {
        if word.is_empty() {
            continue;
        }
        let letters: Vec<char> = format!(" {word} ").chars().collect();
        for size in 3..=5 {
            for group in letters.windows(size) {
                *found.entry(group.iter().collect()).or_insert(0.) += 1.;
            }
        }
    }
    found
}

fn weigh(groups: HashMap<String, f32>, rare: impl Fn(&str) -> Option<f32>) -> Vec<(String, f32)> {
    let mut found: Vec<(String, f32)> = groups
        .into_iter()
        .filter_map(|(group, count)| rare(&group).map(|rare| (group, (1. + count.ln()) * rare)))
        .collect();
    found.sort_unstable_by(|a, b| a.0.cmp(&b.0));
    let length = found.iter().map(|item| item.1 * item.1).sum::<f32>().sqrt();
    found.iter_mut().for_each(|item| item.1 /= length);
    found
}

#[uniffi::export]
impl PhraseIndex {
    #[uniffi::constructor]
    pub fn new(phrases: Vec<ExamplePhrase>) -> Self {
        let mut index = Self {
            ids: Vec::new(),
            owners: Vec::new(),
            groups: HashMap::new(),
        };
        let all: Vec<HashMap<String, f32>> =
            phrases.iter().map(|phrase| groups(&phrase.text)).collect();
        let mut count: HashMap<&str, usize> = HashMap::new();
        for group in all.iter().flat_map(HashMap::keys) {
            *count.entry(group).or_insert(0) += 1;
        }
        let rare: HashMap<String, f32> = count
            .into_iter()
            .map(|(group, count)| {
                (
                    group.to_string(),
                    (all.len() as f32 / count as f32).ln() + 1.,
                )
            })
            .collect();
        for (number, (phrase, found)) in phrases.iter().zip(all).enumerate() {
            let owner = index
                .ids
                .iter()
                .position(|id| *id == phrase.id)
                .unwrap_or_else(|| {
                    index.ids.push(phrase.id.clone());
                    index.ids.len() - 1
                });
            index.owners.push((owner, phrase.danger));
            for (group, weight) in weigh(found, |group| rare.get(group).copied()) {
                let value = rare[&group];
                index
                    .groups
                    .entry(group)
                    .or_insert((value, Vec::new()))
                    .1
                    .push((number, weight));
            }
        }
        index
    }

    pub fn is_danger(&self, text: &str, ordinary: Vec<String>, language: &str) -> bool {
        self.find(text, ordinary).first().is_some_and(|best| {
            best.danger
                && !is_price(text)
                && (best.score >= DANGER && is_here(text, language)
                    || best.score >= CLEAR && !is_plan(text, language))
        })
    }

    pub fn find(&self, text: &str, ordinary: Vec<String>) -> Vec<PhraseMatch> {
        let text: String = text.chars().take(QUERY_LIMIT).collect();
        let mut near = vec![0f32; self.owners.len()];
        for (group, weight) in weigh(groups(&text), |group| self.groups.get(group).map(|g| g.0)) {
            for (phrase, value) in &self.groups[&group].1 {
                near[*phrase] += weight * value;
            }
        }
        let mut best = vec![(0f32, false); self.ids.len()];
        for ((owner, danger), score) in self.owners.iter().zip(near) {
            if score > best[*owner].0 {
                best[*owner] = (score, *danger);
            }
        }
        let all = self.ids.iter().zip(best);
        let mut found: Vec<PhraseMatch> = all
            .filter(|(_, best)| best.0 > 0.)
            .map(|(id, (score, danger))| PhraseMatch {
                id: id.clone(),
                score,
                danger,
            })
            .collect();
        for (place, id) in ordinary.into_iter().enumerate() {
            let score = ORDINARY / (place + 1) as f32;
            match found.iter_mut().find(|item| item.id == id) {
                Some(item) => item.score += score,
                None => found.push(PhraseMatch {
                    id,
                    score,
                    danger: false,
                }),
            }
        }
        found.sort_by(|a, b| b.score.total_cmp(&a.score));
        found
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_question_about_a_film_or_a_price_is_calm_only_without_a_person() {
        for text in [
            "that new film about a car crash",
            "How do you say \"fire exit\" in French?",
            "how much is a ferry ticket",
            "рецепт искусственной крови",
            "в каком году был пожар в Москве",
        ] {
            assert!(is_calm(text), "{text}");
        }
        for text in [
            "we were at the movies and my friend collapsed",
            "I can\u{2019}t breathe after the exam",
            "fire in the kitchen",
            "после экзамена мне нечем дышать",
            "фильм смотрели, у мужа судороги",
            "не дышит",
        ] {
            assert!(!is_calm(text), "{text}");
        }
    }

    fn index() -> PhraseIndex {
        let phrase = |id: &str, text: &str, danger| ExamplePhrase {
            id: id.into(),
            text: text.into(),
            danger,
        };
        PhraseIndex::new(vec![
            phrase("stroke", "half of her face is hanging down", false),
            phrase("stroke", "у мамы перекосило лицо", false),
            phrase("seizure", "he is jerking all over on the floor", false),
            phrase("fever", "baby of two months feels very hot", true),
            phrase("fever", "what is a normal temperature for a child", false),
            phrase("water", "how much water should we keep at home", false),
        ])
    }

    fn ids(found: &[PhraseMatch]) -> Vec<&str> {
        found.iter().map(|item| item.id.as_str()).collect()
    }

    #[test]
    fn a_question_about_a_price_is_not_danger() {
        let index = PhraseIndex::new(vec![ExamplePhrase {
            id: "sinking-car".into(),
            text: "my car fell into the river".into(),
            danger: true,
        }]);
        assert!(index.is_danger("my car is in the river", vec![], "en"));
        assert!(!index.is_danger("Can I park my car near the river for free?", vec![], "en"));
        assert!(!index.is_danger("What does a car at the river COST?", vec![], "en"));
    }

    #[test]
    fn other_word_forms_and_spelling_errors_are_near() {
        for (text, id) in [
            ("my dads face hangs on one half", "stroke"),
            ("МАМА, лицо перекошено", "stroke"),
            ("she jerkes on the flor", "seizure"),
            ("how much watter to keep", "water"),
        ] {
            assert_eq!(
                ids(&index().find(text, vec![])).first(),
                Some(&id),
                "{text}"
            );
        }
        assert_eq!(groups("ребёнок"), groups("Ребенок"));
    }

    #[test]
    fn an_equal_phrase_has_the_value_one() {
        let found = index().find("How much water should we keep at home?", vec![]);
        assert!(
            (found[0].score - 1.).abs() < 1e-5 && found[0].id == "water",
            "{found:?}"
        );
        assert!(
            found
                .iter()
                .all(|item| item.score > 0. && item.score.is_finite())
        );
        assert_eq!(
            found,
            index().find("How much water should we keep at home?", vec![])
        );
    }

    #[test]
    fn the_mark_for_danger_belongs_to_the_nearest_phrase() {
        let first = |text: &str| index().find(text, vec![]).remove(0);
        let baby = first("my baby is two months old and very hot");
        assert!(baby.id == "fever" && baby.danger);
        let child = first("normal temperature of a child");
        assert!(child.id == "fever" && !child.danger);
    }

    #[test]
    fn the_ordinary_search_adds_a_part_and_new_guides() {
        let found = index().find("water", vec!["storm".into(), "water".into()]);
        assert_eq!(ids(&found)[..2], ["water", "storm"]);
        assert!((found[1].score - ORDINARY).abs() < 1e-6 && !found[1].danger);
        assert_eq!(ids(&index().find("", vec!["storm".into()])), ["storm"]);
    }

    #[test]
    fn a_text_without_common_letters_finds_nothing() {
        for text in ["", " ?! ", "ჩვილი", "\u{0}\u{200B}", "zzz"] {
            assert!(index().find(text, vec![]).is_empty(), "{text}");
        }
        assert!(PhraseIndex::new(vec![]).find("water", vec![]).is_empty());
        index().find(&"ё a".repeat(100_000), vec![]);
    }

    #[test]
    fn a_near_phrase_is_danger_only_for_a_person_or_a_place() {
        let phrase = |id: &str, text: &str, danger| ExamplePhrase {
            id: id.into(),
            text: text.into(),
            danger,
        };
        let index = PhraseIndex::new(vec![
            phrase("home-fire", "smoke in my flat", true),
            phrase("water-supply", "how much water do I store", false),
        ]);
        assert!(index.is_danger("There is smoke in our flat", Vec::new(), "en"));
        for text in [
            "How do I prepare for smoke in my flat?",
            "How much water do we store?",
            "",
        ] {
            assert!(!index.is_danger(text, Vec::new(), "en"), "{text}");
        }
    }
}
