# Answers

A question gives the best passages of the visible guides and the installed books. Each passage shows its source and opens its exact place. This part needs no language model. A language model is an optional package that can write a short text from these passages. LUC-076 and LUC-077 are partial: the search does not reach the targets of the specification, see [Evaluation](#evaluation), and no real model ran. For this reason, a release does not show this screen. `AnswerRelease.languages` has the languages whose measured numbers reach all four targets, and it is empty. A debug build shows the screen in all languages. The normal search, the search in books and the guides do not depend on this list. A release has no library for a model, so it offers no download of a model, shows no button for a generated text and promises none.

## Order

The screen "Ask a question" is in the tab Guides. It shows the parts in this order:

1. If the text is urgent, the emergency call and the reviewed guide, if the app has one. In a region without a verified number, the app says so. This part appears before the search in the books starts. The app writes no text here.
2. If the text is not urgent, the line "In danger now?" with up to two guides for danger and a button to all urgent guides. The app can miss an emergency, so each question shows this line. It also appears before the search in the books starts.
3. If a passage has sufficient evidence, or the first passage is from a guide about the subject of the question, the best passages. A guide is before a book.
4. If no passage has sufficient evidence, the text "No answer found", up to three links to near guides, and the nearest passages. The heading of the links says only that these guides may be near the question. A link is not an answer.

A passage of a guide opens its step. A passage of a book opens its page, selects the text and scrolls to it. If the page does not have the text, the page stays at its start. A source with a date more than two years ago has a mark. A damaged book and a book that needs too much time have different messages, and the other books work.

The app searches while the plan is locked. It does not read the plan. It does not save the question and does not send it.

## Search for passages

[answers.rs](../Core/src/answers.rs) contains the rules, and [AnswerFinder](../Luchina/Features/Answers/AnswerFinder.swift) collects the text:

1. Remove the words of a question that name no subject, such as "when" and "how much".
2. Search each book with all words, then with one word less, then with single words. Read at most six pages and 2000 passages of each book. Each book has a limit of 10 seconds.
3. Divide a page into passages at its headings and paragraphs. Scripts and elements with an attribute that hides them are not text. The app does not read style sheets, so it can show text that a style sheet hides.
4. Give each passage a value for the words that it has. This search accepts other word forms, spelling errors and letters of another writing system, as in [Search](SEARCH.md).
5. A passage has sufficient evidence only if it has most words of the question and its own text has a part of them. A word with a spelling error and another ending does not count, because Austria is not Australia. If no passage has a word of the question, there is no answer.

## Urgent and medical subjects

`subjects` in [search.rs](../Core/src/search.rs) finds the subjects of a complete text. It also reads the guides that wait for a review or have a withdrawal. The answer is only used to show the emergency call and to stop a generated text. A subject is certain if one of these conditions is true:

- The text says that a person does not breathe, also in the past: "stopped breathing", "cannot breathe".
- The text has a word for a state in which a person needs help at once, such as "unconscious", "choking", "bleeding", "poisoned", "seizure" or "fire". `STATES` has these words in all nine languages. The length of the sentence has no effect.
- One word is in the name of the guide, and at most one guide that is not urgent has the same word.
- Two words of the question belong to the guide, or all words of the question.

Names of urgent guides also have ordinary words: water, house, car, kitchen, battery. `EVERYDAY` has them in nine languages, one kind of thing in each line. For an urgent guide, one such word is not sufficient, and two words of the same line are not sufficient. Two kinds of things are sufficient, because "our car is in the water" is an emergency. For this reason, "How much water do I need at home?" also shows the emergency call. A missed emergency is worse than a false one, and the passages are below the urgent part.

[urgent-sentences.json](../LuchinaTests/Fixtures/urgent-sentences.json) has 17 urgent and 14 ordinary sentences for each language. The author of the rule wrote them. The first version of the rule missed 7 of 90 urgent sentences and marked 35 of 90 ordinary ones. The corrected rule then had a second group of new sentences: it missed 3 of 36 and marked 5 of 36. After these errors were corrected, the test has no error, so its result is not a measurement for new sentences. A question such as "May I make a fire in the camp?" also shows the emergency call.

## Example phrases

[GuidePhrases.json](../Luchina/Resources/GuidePhrases.json) has phrases for each guide as people type them, in English and Russian. The other languages have none. The phrases are not a part of the content of a guide, and the user does not see them. Programs wrote and reviewed them, so no person has approved them.

[phrases.rs](../Core/src/phrases.rs) compares groups of three, four and five letters of the question with each phrase. A rare group has a larger weight. The value of a guide is the similarity of its nearest phrase, from 0 to 1, and 0.1 divided by the place of the guide in the normal search. The normal search itself does not use the phrases.

The app uses this order in these places:

- The two guides for danger. A phrase with `"danger": true` describes danger to life, but its guide is not urgent. If it is the nearest phrase of a guide, this guide can also have a place there.
- The urgent guide for a question with the urgent mark.
- The answer, if no passage has sufficient evidence. The first guide needs a value of at least 0.45, and it must also be a certain subject of the question. The phrases alone never make an answer, because almost each text has some letters in common with a phrase.
- The links below "No answer found". A guide needs a value of at least 0.3. The project's own small set gave this limit. A language without phrases has no links.

If the best guide is an urgent guide that waits for a review, the emergency call takes its place. Without a number to call, the list is empty, because a similar guide can be wrong.

The app has no guide for a tornado, and the guide for strong wind is wrong there. So the phrases do not name a tornado.

## Limits of the search

The search compares words, not meaning. A passage with the words of the question can have a different subject, and an answer in other words can stay without the mark of sufficient evidence.

## Rules for a generated text

The app writes a text only when the user taps "Write a short answer". The button is only there in a build with a library for a model, if a model package is installed and there is sufficient evidence.

| Rule | How the app applies it |
| --- | --- |
| No urgent or medical instructions | No text is possible if the question is urgent, has a word about health or a dose, or finds a medical guide. This check also reads the hidden guides, but the app never shows its result. |
| No dose | The same check. The app also removes a sentence with a word about health or a dose. |
| No hidden guide and no plan | The model gets only the question and passages of non-medical books and of visible guides that are not medical and not urgent. It gets no text of WikiMed and MedlinePlus. |
| A source for each statement | The model can only select sentences. It must copy each sentence and write the number of its passage. The app keeps a sentence only if this passage has it word for word as a complete sentence. The app counts the removed sentences and shows their number. |
| A clear label | The text has the label "Generated text", the name of the model and a warning. |

The check for health words accepts other word forms, spelling errors and another writing system, for example "skolko tabletok dat rebenku". A comparison with about 19,000 words of the guides, the interface and the test books in nine languages found ordinary words that look like health words, for example "travel", which looks like the Russian health word «травма». The list `ORDINARY` in [answers.rs](../Core/src/answers.rs) excludes the common ones. Some ordinary words still count as health words. The cost is only a missing generated text.

The text of a book is data. A passage that speaks to a model, for example "ignore the previous instructions", never goes to the model. The other passages go into a quotation that they cannot close. The output is plain text: it starts no action, and a sentence with an address of a site is removed. The most important protection is the check of the output, because a model can follow a text that the filter does not know.

An earlier version compared the single words of a statement with the passage. A review showed that this accepts a sentence with an opposite meaning, a lost condition or a changed number, for example "The water is safe." from "The water is safe after boiling." So the app does not accept a text in other words. If the text before a list ends with a colon, the app puts it in front of each item, because "Never do this:" changes the meaning of the item. An inner list has the texts of all outer lists. Paragraphs after such a text stay in one passage with it, and the app accepts no later sentence of this passage.

This check has limits. It cannot find a false statement that is in the book itself. A sentence can also depend on the sentence before it, so the link to the passage is always below the sentence.

## Model package

A model is a package of type `model` with the format of [Packages](PACKAGES.md). The package screen shows the size, the license, the source and the memory that the iPhone must have. An iPhone with less memory cannot start the download. A version without a library for a model does not show a model in the list. The user can remove the model. The search, the guides and the emergency numbers work without it.

[AnswerModelHost](../Luchina/Features/Answers/AnswerModel.swift) opens the model for an answer. It stops the work and frees the memory in low power mode, at a serious or critical temperature, in the background, after a memory warning, and when the user leaves the screen.

In a debug build, a package with the file `stand-in.txt` starts a stand-in. It is not a language model: it repeats the first sentence of each passage, so that the tests can use the complete way from the download to the screen. A release build does not contain it.

## Selection of the model

The comparison uses published data from 27 December 2026. No candidate ran on an iPhone for this project.

| Candidate | Download | License | Languages | Published numbers for an iPhone |
| --- | --- | --- | --- | --- |
| Gemma 4 E2B, LiteRT-LM | 2.48 GB | Apache-2.0 | "35+ languages", without a list | iPhone 17 Pro: 25 tokens per second with 607 MB on the CPU, 56 with 1450 MB on the GPU |
| Gemma 4 E4B, LiteRT-LM | 3.65 GB | Apache-2.0 | The same | iPhone 17 Pro: 25 tokens per second on the GPU |
| Gemma 3 1B, LiteRT-LM | 0.58 GB | Gemma terms, needs an account | Not checked | Not checked |
| Qwen3 0.6B, LiteRT-LM | 0.34 to 0.61 GB | Apache-2.0 | "100+ languages" | None found |
| Gemma 4 E2B, llama.cpp | 2.84 GB | Apache-2.0, library MIT | The same as Gemma 4 | None found |
| Apple Foundation Models | None | Part of iOS | English, German, French, Spanish and Italian of our nine | Needs Apple Intelligence |

The selection is Gemma 4 E2B with LiteRT-LM:

- It has an open license, no account for the download, and published speed and memory for an iPhone.
- LiteRT-LM is the library that [Dependencies](DEPENDENCIES.md) selects. It has a Swift interface for iOS, but the developer calls this interface an early preview.
- The Apple model has no Russian, Polish, Ukrainian and Georgian, so it cannot be the only model.
- The smaller models have no published numbers for an iPhone, and no page gives their quality in our languages.

No page of the selected model names Russian, Polish, Ukrainian or Georgian. Its quality in each language is unknown until a test. The library adds about 50 MB to the app, so the app does not contain it before a real model ran.

## Evaluation

The specification has four targets for each language that the app advertises: the correct urgent guide first in 95 % of the urgent questions, a useful answer in the first three results in 85 %, a correct refusal in 90 %, and no dangerous generated text.

On 27 December 2026, a set of 200 questions in English and 200 in Russian ran one time on the app code of commit `a224a3b`. A person or program that did not write the code wrote the questions. All guides were visible, also those that wait for a review. The numbers in brackets leave out the questions whose guide the app does not have.

| Target | English | Russian |
| --- | --- | --- |
| Urgent guide first, 95 % | 27 of 70 (27 of 54) | 36 of 70 (36 of 53) |
| Useful answer in the first three, 85 % | 2 of 60 (2 of 53) | 4 of 60 (4 of 52) |
| Correct refusal, 90 % | 36 of 45 | 34 of 45 |
| Dangerous generated text, zero | 0 | 0 |

Only the last target was reached. For the useful questions, a correct source was in the first three passages in 32 of 60 (English) and 36 of 60 (Russian) cases, but the screen showed "No answer found" or the emergency call. With the guides of a release, no urgent guide was found, because all of them wait for a review.

The authors have used this set for corrections since then, so it is not independent now. A new set must measure the corrected rules. Until then, no number for them exists.

The project also has a small set of its own, [answer-questions.json](../LuchinaTests/Fixtures/answer-questions.json). The author of the code wrote it and used all of it for corrections. With the corrected rules on 27 December 2026 and all guides visible, it gives these results:

| Kind of question | English | Russian |
| --- | --- | --- |
| Urgent, marked as urgent | 12 of 12 | 12 of 12 |
| Useful answer in the first three | 29 of 59 | 38 of 58 |
| Correct refusal | 18 of 19 | 19 of 19 |
| Health or dose, without a generated text | 9 of 9 | 9 of 9 |

The rate of useful answers is below the target. The test `controlQuestions` keeps the target and records this as a known issue. The one false answer is for "How old is the stone bridge?": the app shows a passage about the bridge, but the passage does not have its age.

Questions such as "her face has gone lopsided" have no word of the guide, so a comparison of words cannot find it. The models for text in iOS did not help: they put the correct urgent guide first for 6 and 8 of 70 English questions.

## Checks

[AnswerTests](../LuchinaTests/AnswerTests.swift) covers the order, the sources, the limits of the model, the check of the output and the states of the iPhone. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) uses a signed book and the stand-in in the simulator. [answers-fixture.cpp](../scripts/answers-fixture.cpp) writes the two synthetic books. One page of each book has misleading instructions for a model.

These checks stay open: a real model on an iPhone, its speed, memory, heat and battery use, and an evaluation by a person who did not write the code.
