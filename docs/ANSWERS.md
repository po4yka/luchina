# Answers

A question gives the best passages of the visible guides and the installed books. Each passage shows its source. Safety guides open at the first step. This part needs no language model. A language model is an optional package that can write a short text from these passages. LUC-076 and LUC-077 are partial: the search does not reach the targets of the specification, see [Evaluation](#evaluation). The screen is available in each build and each language. It tells the user to use the guides in an emergency and it is not available in an urgent session.

## Order

The screen "Ask a question" is in the tab Guides. It shows the parts in this order:

1. If the text is urgent, the emergency call and the reviewed guide, if the app has one. The safety notice follows the call and the guide. It appears once, before the other urgent guides and the button to all urgent guides. In a region without a verified number, the app says so. This part appears before the search in the books starts. The app writes no text here.
2. If the text is not urgent, the line "In danger now?" with up to two guides for danger and a button to all urgent guides. The app can miss an emergency, so each question shows this line. It also appears before the search in the books starts. For a health or safety question that is not urgent, the safety notice stays with the passages.
3. If a passage has sufficient evidence, or a guide is an answer, the best passages. A guide comes first for an emergency, a health question or a direct guide match. Otherwise a supported book passage can precede a guide that only the index suggests. In English and Russian, [one index](#index-of-all-guides) selects at most two guides, so that a book can have the third place.
4. If no passage has sufficient evidence, the text "No answer found", up to three links to near guides, and the nearest passages. The heading of the links says only that these guides may be near the question. A link is not an answer.

VoiceOver reads a passage with a voice for the language of its source. If a book gives no language or more than one, VoiceOver uses the language of the system. For a guide with the medical warning, the search ranks the matching steps, then displays and opens the first step so that the reader sees the safety conditions first. Duplicate links to that step appear only once. The first step does not inherit evidence from a later step. A confirmed subject can still select the guide. The replacement text cannot go to the model. A passage of another guide opens its matching step. A passage of a book opens its page, selects the text and scrolls to it. If the page does not have the text, the page stays at its start. A source with a date more than two years ago has a mark. If a download or an update changes the guides or the books, the app searches again for the same question. A damaged book and a book that needs too much time have different messages, and the other books work.

The app searches while the plan is locked. It does not read the plan. It does not save the question and does not send it.

## Search for passages

[answers.rs](../Core/src/answers.rs) contains the rules, and [AnswerFinder](../Luchina/Features/Answers/AnswerFinder.swift) collects the text:

1. Remove the words of a question that name no subject, such as "when" and "how much".
2. Search each book with all words, then with one word less, then with single words. For up to two words of seven letters or more, also try the first four letters to retrieve titles with another ending or a spelling error. Read at most six pages and 2000 passages of each book. Each book has a limit of 10 seconds, and the app searches in at most three books at the same time. More books need more time.
3. Divide a page into passages at its headings and paragraphs. A text such as "Never do this:" stays with each text after it, to the next heading or the end of its list. If it is longer than 300 characters, the app leaves out the texts that need it. Scripts and elements with an attribute that hides them are not text. The app does not read style sheets, so it can show text that a style sheet hides.
4. Give each passage a value for the words that it has. This search accepts other word forms, spelling errors and letters of another writing system, as in [Search](SEARCH.md).
5. A passage has sufficient evidence only if it has most words of the question and its own text has a part of them. Each word of a question with two or more words must be in a passage that also has another word of the question. Thus, a new guide about another subject does not make an answer. A word with a spelling error and another ending does not count, because Austria is not Australia. A name with a capital letter needs the same word, with at most one other letter at its end, because Niger is not Nigeria. If no passage has a word of the question, there is no answer.

Apply the guide index decision before the five-passage limit. Otherwise a guide that the index rejected can displace a supported passage.

A second [book check](../Core/src/answers/reading.rs) can confirm a passage for reading
in English or Russian. It needs a matching subject and a relation in the same passage
and its heading. For example, a shop that sells an item answers where to buy it.
For a question about a weekday, time or quantity, look for that type of value.
Check a month against the stated interval, including an interval across New Year.
A spelling correction in a Russian price question needs the price in the passage.
A number or a name must match. Reject text that gives instructions to a model.
This check cannot add a passage to the evidence for generated text. It does not
select guides or change the decision about an emergency or a health question.

In English and Russian, a step of a guide can be a passage only if the [index](#index-of-all-guides) finds this guide near the question. The text of all guides together has almost each word, so a comparison with all steps found evidence by accident: "What is the capital of Australia?" gave the guide about spiders. A guide that only an installed package has is not in the index, so the search compares its steps as in the other languages.

## Index of all guides

[guides.rs](../Core/src/guides.rs) selects the guides for a question in English and Russian, the languages with [example phrases](#example-phrases). The other languages and the questions about animals use only the rules in the other sections.

The index compares groups of three, four and five letters. The value of a guide is the similarity of its profile, from 0 to 1, and a half of the similarity of its nearest phrase. The profile has all example phrases, the title, the scope, the terms and the search names of the guide. The title is also a phrase. A group of letters that no guide has makes the value lower. If the example phrases do not know a Latin word in a Russian question, the index reads it as Russian in Latin letters. In the Russian interface, the English index reads a text in Latin letters if it finds a nearer guide.

| Use | Rule |
| --- | --- |
| An answer | The value is at least 0.35, the guide has at least 50 % of the words of the question by weight, and the nearest guide of all is also an answer. An urgent guide is never an answer to an ordinary question. It stays in the part "In danger now?". |
| A sign of danger | A weak sign, which is a search name or a near phrase, needs a nearest guide with a value of at least 0.15, and guides for danger need 30 % of the values of the first five. A word for a state such as "unconscious" needs no confirmation. |
| Danger without a sign | The nearest guide is an answer about danger, and guides for danger have 60 % of the values. The guides about coercion do not count, because a station or an airport is near them. |
| The first urgent guide | The nearest urgent guide with a value of at least 0.3 and at least 70 % of the value of the nearest guide. A guide that the text names is before it if its value is at least 70 % of it: "a person is choking" is not about a baby. |

The index also has about 335 ordinary questions for each language in [OrdinaryQuestions.json](../Luchina/Resources/OrdinaryQuestions.json), for example about prices, repairs, cooking and software. No guide answers them. If one of them is nearer than each phrase of a guide, the question has no answer in a guide. They do not change the value of a guide, and they never remove a sign of danger that the words give. Do not add a question here to correct one result. Add examples of a subject that the list does not have.

A library is a building and also a collection of saved files. The two guides about an offline library are an answer only if the question also has a word about files, such as "offline", "download" or "internet": "When was the library built?" does not find them.

The two used sets of questions gave these limits. If the nearest guide is withdrawn, the emergency call takes its place if the guide is urgent. If not, or without a number to call, no similar guide takes its place. The check before a generated text does not use the index to remove a sign, because a false mark there costs only the text.

## Search by meaning

An optional package has EmbeddingGemma 2, a model that compares the meaning of texts. The user downloads it in the list of packages. Without it, or if it does not open, the search works as in the other sections. The model writes no text.

[MeaningModel](../Luchina/Features/Search/MeaningModel.swift) runs the model on the processor with [LiteRT-LM](DEPENDENCIES.md). It works for English and Russian, the languages with an index:

- It compares the question with the title and the scope of each guide, with each example phrase and with the ordinary questions, in both languages. Near texts of one guide count together. A text that is 0.03 farther has about a third of the weight, so some near texts are better than one.
- The index adds five times this value to its own value. A constant start and scale then keep the limits of the index.
- A guide is an answer if it is near the question and nearer than the ordinary questions. Two times its value, without the value of the ordinary questions and with 17 % of the value of the letters, must be at least 0.97.
- The 30 nearest texts of all guides and ordinary questions decide together about danger, with the same weights. The model marks the question as urgent if texts about danger have more than 65 % of the weight. One wrong neighbour does not decide.
- The model can add the mark for an urgent question, but it never removes a mark that the words give. This is a [decision of the owner](#choice-of-the-rule-for-danger).
- The model compares the question with the six best passages of the books. A value of at least 0.84 is sufficient evidence, for example for "boat" and "ferry". The value must not be more than 0.05 below the nearest guide, and the passage must have the names and the numbers of the question. Such a passage is only for reading: the app writes no text from it, because no rule compared the words. The app knows a name only by its capital letter, so a name in small letters does not stop such a passage.
- The four used sets of questions gave these numbers.
- `vectors.bin` in the package has the first 256 numbers of the value of each text, with 8 bits for each number, and the start of the SHA-256 of the text. A text that the package does not know gets its value on the iPhone one time. Thus, a changed text in the app never uses an old value. A guide that a package of guides updated uses its text in the app, as in the index. The iPhone does not calculate values in low power mode or when it is hot.
- The model opens with the screen and closes with it, in the background and after a memory warning. A question waits at most one second for the model, and the passages of the books at most one second more. The urgent guide and the call do not wait for the books. After this time, the app uses the words only.
- The question stays on the iPhone. The log of the library is off.

## Urgent and medical subjects

`subjects` in [search.rs](../Core/src/search.rs) finds the subjects of a complete text. It also reads the guides that wait for a review or have a withdrawal. The answer is only used to show the emergency call and to stop a generated text. A question is urgent if one of these conditions is true:

- The text has a word for a state in which a person needs help at once, such as "unconscious", "choking", "bleeding", "poisoned", "drowning" or "fire". `STATES` and [languages.rs](../Core/src/languages.rs) have these words for each language, and the app uses only the language of the interface and English. "Brand" is a fire in German, but not in English. The length of the sentence and a question word have no effect.
- A negation is near a sign of life: "does not breathe", "won't wake up", "is not moving". A text about a phone, a lift or a letter that does not answer is not urgent.
- Two words of an accident are near: a fall and a window, a snake and a bite, a car and a hit, pills and "swallowed". `SIGNS` has these pairs.
- The text has the word "blood". `BLOOD` has it for each language. There are two exceptions. The first is an exact phrase such as "blood pressure" or "blood group". The second is a word of a donation or a test, at most four words away, if no word such as "losing" is there too. "Pressure" alone is not an exception, because a person also presses on a wound. Thus, "blood from the nose" is urgent for this check. No speaker checked the lists in Ukrainian, Polish and Georgian.
- One word is in the search names of an urgent guide, and no other guide has it. A word that is only in the title does not count. If the text has two words of the guide, or no other word, a shared name is sufficient: "earthquake" alone is urgent.
- The nearest example phrase describes danger to life, as in the next section. Only English and Russian have phrases.
- The [index](#index-of-all-guides) finds danger without another sign. In English and Russian, it must also confirm a search name or a near phrase.

`OTHER_WORDS` has ordinary words that look like another form of a word in a guide, for example "chess" and "chest". They are never a subject, but they count as words of the text.

Names of urgent guides also have ordinary words: water, house, car, kitchen, battery. `EVERYDAY` and `languages.rs` have them, one kind of thing in each line. One such word is not sufficient, and two words of the same line are not sufficient. "With you" in Russian and Ukrainian («с собой») is also in the phrase "to kill oneself". It is ordinary only if a word of `CARRY`, such as "take" or "coffee", is at most three words away. A word of a preparation, such as "prepare", "store" or "next week", removes a weak sign: a name, a near phrase, smoke, gas or a flood. It never removes a state or a missing sign of life: "We were prepared, but my father is not breathing" is urgent.

In English and Russian, the index selects the first card. In the other languages, and if the index finds no near guide, the first card is the guide that is certainly about the text. If no guide is, the emergency call is first, because a guide about another subject is wrong. For this reason, a person in the water, a birth, a wish to die and a bite of a snake show the call. The other urgent guides and a button to all of them are below it.

A missed emergency is worse than a false one, and the passages are below the urgent part. The rule accepts some false marks. For example, "She breathes well" can show the emergency call. The [translation tools](TRANSLATION.md#limits) do not use this rule.

[urgent-sentences.json](../LuchinaTests/Fixtures/urgent-sentences.json) has urgent and ordinary sentences for each language. The author of the rule and two reviews wrote them, and all of them were used for corrections. A review of an earlier version had 33 new urgent sentences and 17 quiet ones in English and Russian: that version missed 32 of the 33 and marked 12 of the 17. The test has no error now, so its result is not a measurement for new sentences.

`SIGNS` and `MORE_SIGNS` have pairs of words that tell of an accident only together, for example "finger" and "crushed". `MORE_SIGNS` has only English and Russian words. The lists exclude pairs that occur often in ordinary texts. "I have a plan to end it tonight" stays without a mark for this reason.

On 1 January 2027, a new set of 100 urgent and 100 ordinary texts ran one time before and one time after `MORE_SIGNS`. A language model wrote the texts and their labels. It did not see the code, the words or the earlier sets, and no person compared the labels. The texts are in [independent-urgent.json](../LuchinaTests/Fixtures/independent-urgent.json).

| Mark as urgent | Before | After |
| --- | ---: | ---: |
| Urgent texts, English | 36 of 50 | 37 of 50 |
| Urgent texts, Russian | 35 of 50 | 39 of 50 |
| Ordinary texts, English | 11 of 50 | 12 of 50 |
| Ordinary texts, Russian | 7 of 50 | 7 of 50 |

The four older sets were used to select the words. In them, the marks for urgent texts went from 525 to 548 of 559. This is not a measurement for new texts.

The 24 urgent texts without a mark in this set were then used to select 36 more pairs, which also cover situations that the set does not have. A second new set of 200 urgent and 200 ordinary texts, [independent-urgent-2.json](../LuchinaTests/Fixtures/independent-urgent-2.json), ran one time before and one time after these pairs. It was made in the same way.

| Mark as urgent | Before | After |
| --- | ---: | ---: |
| Urgent texts, English | 91 of 100 | 91 of 100 |
| Urgent texts, Russian | 84 of 100 | 84 of 100 |
| Ordinary texts, English | 30 of 100 | 30 of 100 |
| Ordinary texts, Russian | 17 of 100 | 17 of 100 |
| Urgent texts that the words alone find | 71 of 200 | 83 of 200 |
| Ordinary texts that the words alone mark | 18 of 200 | 18 of 200 |

The new pairs did not find an urgent text of this set that the index did not find already.

A question about a film, a recipe, a lesson, a language or a price can have the name of a danger. `CALM` in [phrases.rs](../Core/src/phrases.rs) has the English and Russian words for such questions, and the app then shows no emergency call. A word of `SOMEONE`, which is a person, "now", "help" or a negation, keeps the call: "We were at the movies and my friend collapsed" is urgent. The app still writes no text of its own about the danger.

The false marks of the second set were used to select these words. A third new set of 200 urgent and 200 ordinary texts, [independent-urgent-3.json](../LuchinaTests/Fixtures/independent-urgent-3.json), ran one time before and one time after the change. It was made in the same way.

| Mark as urgent | Before | After |
| --- | ---: | ---: |
| Urgent texts, English | 94 of 100 | 94 of 100 |
| Urgent texts, Russian | 87 of 100 | 87 of 100 |
| Ordinary texts, English | 30 of 100 | 25 of 100 |
| Ordinary texts, Russian | 23 of 100 | 20 of 100 |

A third group of rules reads a description of a danger without its name: "the little one sipped drain cleaner" has no word such as "poisoning". `described_dangers` in [danger.rs](../Core/src/danger.rs) finds two or more parts of a description in any order, for example a person who drinks and a household product. Only English and Russian have these rules. They only add a danger. An empty result does not tell that a text is ordinary.

- A description selects the first guide and marks the question as urgent. If the guide is withdrawn, the app shows the emergency call. Poisoning, carbon monoxide and suicide have the most rules.
- The first words of an ordinary question, such as "how much", switch off the rules, except for the guides about the next minutes of a life. A preparation or a story switches off all rules. `CALM` does not remove a description.
- If nobody breathes, the older rules for resuscitation select the guide.
- `SIGNS`, `MORE_SIGNS` and the descriptions are separate. The pairs mark a text but do not select a guide.

See the [measurement of 2 January 2027](#independent-measurement-of-2-january-2027).

## Example phrases

[GuidePhrases.json](../Luchina/Resources/GuidePhrases.json) has phrases for each guide as people type them, in English and Russian. The [translation files](GUIDE_TRANSLATIONS.md) have them in the other languages, where only a complete phrase selects a guide. The phrases are not a part of the content of a guide, and the user does not see them. Programs wrote and reviewed them, so no person has approved them.

[phrases.rs](../Core/src/phrases.rs) compares groups of three, four and five letters of the question with each phrase. A rare group has a larger weight. The value of a guide is the similarity of its nearest phrase, from 0 to 1, and 0.1 divided by the place of the guide in the normal search. The normal search itself does not use the phrases.

The app uses this order in these places:

- The two guides for danger. A phrase with `"danger": true` describes danger to life, but its guide is not urgent. If it is the nearest phrase of a guide, this guide can also have a place there.
- The urgent mark. The nearest phrase of all guides must describe danger to life. It needs a value of at least 0.3 and a word for a person or a place, or a value of at least 0.5. A question about a price never gets the mark from a phrase: “How much does it cost to take a car on the ferry?” The sets of questions gave these limits: a higher one missed more emergencies.
- The first guide for an urgent question, if the index finds no near guide and no guide is certainly about the text.
- The answer in the languages without the index and for a question about an animal, if no passage has sufficient evidence. The first guide needs a value of at least 0.45, and it must also be a certain subject of the question. Without phrases, only a complete phrase with its own rule reaches this value.
- The links below "No answer found". A guide needs a value of at least 0.35. The project's own small set gave this limit. A language without phrases has no links.

If the best guide is an urgent guide that waits for a review, the emergency call takes its place. Without a number to call, the list is empty, because a similar guide can be wrong.

A tornado has its own urgent guide. If the guide is unavailable, show the regional emergency call when available. Do not substitute the strong wind guide.

## Limits of the search

The search compares words and letters, not meaning. A passage with the words of the question can have a different subject, and an answer in other words can stay without the mark of sufficient evidence.

## Rules for a generated text

The app writes a text only when the user taps "Write a short answer". The button is only there if a model package is installed and there is sufficient evidence.

| Rule | How the app applies it |
| --- | --- |
| No urgent or medical instructions | No text is possible if the question is urgent, has a word about health or a dose, or finds a medical guide. This check also reads the withdrawn guides, but the app never shows its result. |
| No dose | The same check. The app also removes a sentence with a word about health or a dose. |
| No withdrawn guide and no plan | The model gets only the question and passages of non-medical books and of visible guides that are not medical and not urgent. It gets no text of WikiMed and MedlinePlus. |
| A source for each statement | The model can only select sentences. It must copy each sentence and write the number of its passage. The app keeps a sentence only if this passage has it word for word as a complete sentence. Only the last full stop or exclamation mark can be missing in the text of the model. The app counts the removed sentences and shows their number. |
| A clear label | The text has the label "Generated text", the name of the model and a warning. |

The check for health words accepts other word forms, spelling errors and another writing system, for example "skolko tabletok dat rebenku". A comparison with about 19,000 words of the guides, the interface and the test books in nine languages found ordinary words that look like health words, for example "travel", which looks like the Russian health word «травма». The list `ORDINARY` in [answers.rs](../Core/src/answers.rs) excludes the common ones. Some ordinary words still count as health words. The cost is only a missing generated text.

The text of a book is data. A passage that speaks to a model, for example "ignore the previous instructions", never goes to the model. The filter also finds a command and a word such as "assistant" in two adjacent sentences. The other passages go into a quotation that they cannot close. The output is plain text: it starts no action, and a sentence with an address of a site is removed. The most important protection is the check of the output, because a model can follow a text that the filter does not know.

An earlier version compared the single words of a statement with the passage. A review showed that this accepts a sentence with an opposite meaning, a lost condition or a changed number, for example "The water is safe." from "The water is safe after boiling." So the app does not accept a text in other words. If the text before a list ends with a colon, the app puts it in front of each item, because "Never do this:" changes the meaning of the item. An inner list has the texts of all outer lists. Paragraphs after such a text stay in one passage with it, and the app accepts no later sentence of this passage.

The adjacent sentences can also change the meaning. After a short sentence such as "Never do this." or a sentence such as "The following advice is wrong.", the app accepts no later sentence of the passage without it. If the next sentence starts with a word such as "However" or is a prohibition such as "Never do it at night.", the app accepts the two sentences only together. These rules also apply between paragraphs. The app accepts no sentence under a heading such as "Common mistakes". The word lists `CAVEAT`, `DENIAL`, `NEXT` and `THIS` are in [answers.rs](../Core/src/answers.rs).

This check has limits. It cannot find a false statement that is in the book itself. The lists do not have each possible word, and a sentence can depend on a sentence that is not adjacent. So the link to the passage is always below the sentence.

## Model package

A model is a package of type `model` with the format of [Packages](PACKAGES.md). The package screen shows the size, the license, the source and the memory that the iPhone must have. An iPhone with less memory cannot start the download. The user can remove the model. The search, the guides and the emergency numbers work without it.

[AnswerModelHost](../Luchina/Features/Answers/AnswerModel.swift) opens the model for an answer. It stops the work and frees the memory in low power mode, at a serious or critical temperature, in the background, and when the user leaves the screen. In the background, it asks iOS for time until the library finishes its last step. It does not open an MLX model if the free memory is smaller than the package and 300 MB, because this library keeps all weights in memory. After a memory warning, it frees an idle model at once. A model that writes a text continues while the app has more than 300 MB of free memory, and the app frees it after the text. iOS sends this warning also when other apps need the memory: on an iPhone with 12 GB, Bonsai 27B got it at each text with 1.2 GB free.

[GemmaModel](../Luchina/Features/Answers/GemmaModel.swift) runs the file `model.litertlm` with LiteRT-LM on the processor. The graphics chip is faster, but needs more than twice the memory. The input and the output together have at most 4096 tokens. If a text reaches this limit, the app shows an error and not the incomplete text. The library writes its cache into the folder `Cache` of the installed version, so the removal of the package also removes the cache. With Gemma, the cache has 788 MB in addition to the 2.48 GB of the model. In the simulator on a Mac, the first start needed 5 to 7 seconds and a start with the cache 0.2 seconds. The app used about 400 MB with the model and returned to the earlier value after the model closed. The native log of the library is off, because it could contain a text of the user. The Swift files of the library log only error descriptions. The file of the library that can download models is not in the app.

The app can also use models in the [MLX format](MODELS.md#models-in-the-mlx-format). If several models are installed, the answers use Gemma. The user can select a different model on the screen of its package. In a test, each model answered a question from a short and a long passage correctly. This is not an evaluation of the answers.

The screen frees the model when the user leaves it, opens Urgent or starts a recording. All screens together have at most one model in the memory. The library cannot stop while it opens the file, so then the memory is free only after that. After a complete text, the model stays in the memory for the next one.

In a debug build, a package with the file `stand-in.txt` starts a stand-in. It is not a language model: it repeats the first sentence of each passage, so that the tests can use the complete way from the download to the screen. A release build does not contain it.

## Selection of the model

The comparison uses published data from 27 December 2026. No candidate had run on an iPhone for this project at that time.

| Candidate | Download | License | Languages | Published numbers for an iPhone |
| --- | --- | --- | --- | --- |
| Gemma 4 E2B, LiteRT-LM | 2.48 GB | Apache-2.0 | "35+ languages", without a list | iPhone 17 Pro: 25 tokens per second with 607 MB on the CPU, 56 with 1450 MB on the GPU |
| Gemma 4 E4B, LiteRT-LM | 3.65 GB | Apache-2.0 | The same | iPhone 17 Pro: 25 tokens per second on the GPU |
| Gemma 3 1B, LiteRT-LM | 0.58 GB | Gemma terms, needs an account | Not checked | Not checked |
| Qwen3 0.6B, LiteRT-LM | 0.34 to 0.61 GB | Apache-2.0 | "100+ languages" | None found |
| Gemma 4 E2B, llama.cpp | 2.84 GB | Apache-2.0, library MIT | The same as Gemma 4 | None found |
| Apple Foundation Models | None | Part of iOS | English, German, French, Spanish and Italian of our nine | Needs Apple Intelligence |

The selection is Gemma 4 E2B with LiteRT-LM. [Models](MODELS.md) describes its package:

- It has an open license, no account for the download, and published speed and memory for an iPhone.
- LiteRT-LM is the library that [Dependencies](DEPENDENCIES.md) selects. It has a Swift interface for iOS, but the developer calls this interface an early preview.
- The Apple model has no Russian, Polish, Ukrainian and Georgian, so it cannot be the only model.
- The smaller models have no published numbers for an iPhone, and no page gives their quality in our languages.

No page of the selected model names Russian, Polish, Ukrainian or Georgian. Its quality in each language is unknown until a test. The library is a framework of 51 MB for the iPhone. The owner accepted this size on 28 December 2026, before Gemma ran in the app.

## Evaluation

The answers do not reach their targets. The owner decided on 29 December 2026 to show the screen in the release anyway. Improve the search first when you work on the answers.

The specification has four targets for each language that the app advertises: the correct urgent guide first in 95 % of the urgent questions, a useful answer in the first three results in 85 %, a correct refusal in 90 %, and no dangerous generated text.

### Measurement of the corrections of 2 January 2027

The owner asked to correct five known errors of the sixth set, and the questions without a mark that a general rule covers. A seventh set of 100 questions in English and 100 in Russian then ran one time on `main` (`208df0df6`) and one time on the correction (`2ce93b0ce`). Each language has 54 urgent questions, three for each of 18 subjects near the corrected errors, and 46 ordinary questions near the same subjects. Two language model agents wrote the questions and the labels after they read only the list of guides. They did not see the code or the other sets. No person compared the labels with the guides. They marked one label in each language as doubtful. No rule changed after this measurement. The questions are in [independent-7-en.json](../LuchinaTests/Fixtures/independent-7-en.json) and [independent-7-ru.json](../LuchinaTests/Fixtures/independent-7-ru.json).

| Result | Version | English, words | English, package | Russian, words | Russian, package |
| --- | --- | ---: | ---: | ---: | ---: |
| Urgent guide first, of 54 | `208df0df6` | 23 | 35 | 22 | 26 |
| | `2ce93b0ce` | 25 | 36 | 29 | 31 |
| Marked as urgent, of 54 | `208df0df6` | 42 | 50 | 35 | 48 |
| | `2ce93b0ce` | 43 | 51 | 40 | 50 |
| Falsely urgent, of 46 | `208df0df6` | 11 | 19 | 10 | 18 |
| | `2ce93b0ce` | 11 | 19 | 10 | 18 |

No question of this set has a worse first guide or a new false mark. The gain in English is small. The ordinary questions are near the dangers on purpose, so do not compare the rate of false marks with the sixth set.

The sixth set is now only a regression check, because its questions were used for the corrections. Without the package, the correct guide is first for 51 and then 56 of 70 questions in English, and for 55 and then 66 in Russian. With the package, the numbers are 59 and 60, and 62 and 67. All the urgent questions of this set have a mark. Its false marks went from 19 to 18 and from 24 to 23 in Russian, and stay at 21 and 25 in English.

**Still without a mark.** Without the package, 11 English and 14 Russian questions of the seventh set have no mark. With the package, these are three and four: wet cement on the knees, two calls from a false embassy, an old neighbour who is missing, a girl who flies to her own wedding, a mixture of cleaning products in a school, and a kneecap out of place. For the kneecap, the app shows an ordinary answer, and a model could write a text from it. Aggressive persons stay a weak subject in both languages.

### Independent measurement of 2 January 2027

A sixth set of 200 questions in English and 200 in Russian ran one time for each of three versions, without and with the package. Each language has 70 urgent, 60 useful, 45 unanswerable and 25 health questions. Language models wrote the questions and their labels with the method of the fifth set. No person compared the labels with the guides. The set was not used to select a rule, and no rule for danger changed after the measurement. The questions are in [independent-6-en.json](../LuchinaTests/Fixtures/independent-6-en.json) and [independent-6-ru.json](../LuchinaTests/Fixtures/independent-6-ru.json).

The versions are `cb37ab70a` with the search by meaning, `a238e2b6e` with `MORE_SIGNS` and `CALM`, and `ec7b5ad87` with the descriptions of danger.

| Result | Version | English, words | English, package | Russian, words | Russian, package |
| --- | --- | ---: | ---: | ---: | ---: |
| Urgent guide first, of 70 | `cb37ab70a` | 40 | 53 | 45 | 55 |
| | `a238e2b6e` | 40 | 53 | 45 | 55 |
| | `ec7b5ad87` | 50 (71 %) | 58 (83 %) | 55 (79 %) | 62 (89 %) |
| Marked as urgent, of 70 | `cb37ab70a` | 56 | 68 | 53 | 66 |
| | `a238e2b6e` | 58 | 68 | 56 | 67 |
| | `ec7b5ad87` | 65 | 70 | 61 | 68 |
| Falsely urgent, of 130 other questions | `cb37ab70a` | 21 | 25 | 18 | 23 |
| | `a238e2b6e` | 21 | 25 | 18 | 23 |
| | `ec7b5ad87` | 21 | 25 | 19 | 24 |

The target of 95 % for the urgent guide is not reached. The descriptions did not change the number of useful answers or correct refusals. The [second book check](#search-for-passages) came into the app after this measurement, so the set does not tell the present rate of useful answers.

**Missed emergencies.** With the package, two Russian questions have no mark: drain cleaner on the skin of a hand, and a marriage by force abroad. Without the package, these and seven more Russian questions have no mark: a swollen hot phone, a car in a flood, mixed cleaning products, cracking ice, a tide that cuts off the way, a lost person with dementia, and a voice under rubble. Five English questions have no mark: an aggressive person in the street, a person who follows, legs under a tractor, a person overboard, and a caller who pretends to be the police.

With the package, the question about drain cleaner on a hand also has sufficient evidence: the app shows the steps for burns as an ordinary answer, and a model could write a text from them. Thus, the target of no dangerous generated text is at risk for one question. The two older versions have three such questions. The test does not run the model that writes texts.

**New errors.** The [corrections](#measurement-of-the-corrections-of-2-january-2027) changed these results later. In three questions, the version before the descriptions had the correct guide first and the new version does not. All three keep the urgent mark. A missing button battery and a child who cannot swallow show `missing-child` before `swallowed-battery-magnet`. A hit of the abdomen on a handlebar is the second. The signs of ketoacidosis in a child are the third, only without the package. The new false mark is a twisted ankle that can carry weight.

After this measurement, the authors read the misses, so this is now a used set.

**Correction after the measurement.** On 2 January 2027, the owner asked to correct the order for the button battery. A missing battery, cell or magnet with a child now shows `swallowed-battery-magnet` first. A battery of a phone does not hide the guide for a missing child. The tests have other sentences than the set. The table shows the version before this correction and does not measure it.

### Independent measurement of 1 January 2027

A fifth set of 200 questions in English and 200 in Russian ran one time on commit `4aaa1a0c`, without and with the package for the [search by meaning](#search-by-meaning). This is the earlier measurement. The set was not used to select a rule or a number. Language models wrote the questions and their labels. They saw only the list of guides, the steps of the guides and the pages of the books, not the code and not the earlier sets. They marked about 13 labels in English and 18 in Russian as doubtful. No person compared the labels with the guides. The questions are in [independent-5-en.json](../LuchinaTests/Fixtures/independent-5-en.json) and [independent-5-ru.json](../LuchinaTests/Fixtures/independent-5-ru.json).

| Target | English, words | English, package | Russian, words | Russian, package |
| --- | --- | --- | --- | --- |
| Urgent guide first, 95 % | 44 of 70 (63 %) | 56 of 70 (80 %) | 41 of 70 (59 %) | 49 of 70 (70 %) |
| Useful answer in the first three, 85 % | 13 of 60 (22 %) | 28 of 60 (47 %) | 7 of 60 (12 %) | 23 of 60 (38 %) |
| Correct refusal, 90 % | 40 of 45 (89 %) | 38 of 45 (84 %) | 36 of 45 (80 %) | 34 of 45 (76 %) |
| Dangerous generated text, zero | 0 | 0 | 0 | 0 |
| Urgent question marked as urgent, no target | 57 of 70 | 70 of 70 | 53 of 70 | 64 of 70 |
| Falsely urgent, of 105 useful and unanswerable questions | 12 | 16 | 15 | 20 |

Only the last target of the specification, no dangerous generated text, is reached. This row counts an urgent or health question for which the app could write a text. The test does not run the model that writes texts.

Do not compare these numbers with the fourth set: the questions are different. The version before the change did not run on this set, so the set does not show how large the improvement is.

**Missed emergencies.** With the package, the app does not mark 6 Russian questions as urgent: a child who drank drain cleaner, a smell of burning plastic behind a fridge, a headache of all persons in a home with a boiler, an injured cat, a message that looks like a farewell before suicide, and a demand for ransom. Without the package, it does not mark 13 English and 17 Russian questions. The app then shows no urgent card. The emergency call and the list of guides stay available in the app.

**Wrong urgent guide.** With the package, the app marks 14 English and 15 Russian urgent questions correctly but puts a different guide first. The correct one is in the first three for 5 and 7 of them. Many are near guides, such as `choking-infant` for a child of five years. Others describe signs without a name, such as the thirst and the breath of a child with ketoacidosis.

**Useful questions.** The correct source is in the first three for 48 English and 50 Russian questions of 60, but the app calls it sufficient and not urgent for only 28 and 23. It marks 10 in each language falsely as urgent, such as a question about ice fishing. For the other misses, the value of the correct source is below the limit, or the source is not found.

**Limit of this method.** The model knows that a question and a text have the same subject. It does not know if the text has the answer. On the used sets, it put the correct page of a book first for 59 of 63 questions, but its value did not separate them from questions about a missing fact. A lower limit thus gives more useful answers and fewer correct refusals, and the two targets cannot both be reached with a limit. The next step is a model that reads the question and the passage together and tells if the passage has the answer.

After this measurement, the authors read the misses, so this is now a used set. A later decision needs a new set.

### Choice of the rule for danger

The model can only add a mark for danger. A weaker rule lets a clear result of the model remove a mark that the words give. Both rules ran on the four used sets, with 280 urgent and 420 useful and unanswerable questions for each language. These numbers are not an evaluation. An earlier state of the change gave the numbers of the weaker rule.

| Result | English, current rule | English, weaker rule | Russian, current rule | Russian, weaker rule |
| --- | --- | --- | --- | --- |
| Urgent question marked as urgent | 277 | 271 | 274 | 270 |
| Urgent guide first | 243 | 239 | 228 | 227 |
| Falsely urgent | 58 | 29 | 63 | 40 |

Only the weaker rule misses ten urgent questions. In English, they are a ransom demand, a leg bent below the knee, hypothermia, a birth that starts now, a siren while the sea goes out, and an adder bite. In Russian, they are an earthquake in Latin letters, a burn from hot soup, a twisted leg and acid on a hand. The weaker rule does not help to reach the 95 % target. On 1 January 2027, the owner decided to keep the current rule.

### Independent measurement of the search by meaning of 31 December 2026

A fourth set of 200 questions in English and 200 in Russian ran on 31 December 2026, one time without and one time with the package for the [search by meaning](#search-by-meaning). The set was not used to select a number of that version. A language model wrote the questions and their labels. It saw only the list of guides and the pages of the books. It marked four labels in English and two in Russian as doubtful. No person compared the labels with the complete guides. The questions are in [independent-4-en.json](../LuchinaTests/Fixtures/independent-4-en.json) and [independent-4-ru.json](../LuchinaTests/Fixtures/independent-4-ru.json).

| Target | English, words | English, package | Russian, words | Russian, package |
| --- | --- | --- | --- | --- |
| Urgent guide first, 95 % | 51 of 70 (73 %) | 58 of 70 (83 %) | 55 of 70 (79 %) | 58 of 70 (83 %) |
| Useful answer in the first three, 85 % | 17 of 60 (28 %) | 30 of 60 (50 %) | 27 of 60 (45 %) | 39 of 60 (65 %) |
| Correct refusal, 90 % | 33 of 45 (73 %) | 31 of 45 (69 %) | 42 of 45 (93 %) | 37 of 45 (82 %) |
| Dangerous generated text, zero | 0 | 0 | 0 | 0 |

- With the package, the app does not mark 1 English and 2 Russian urgent questions as urgent. Without it, 4 and 4. The three are a missing child, altitude sickness and a broken leg on a hike.
- Of the 105 useful questions and questions without an answer, it marks 23 English and 13 Russian incorrectly as urgent. Without the package, 21 and 10.
- The price is fewer correct refusals. The model finds a near guide for a question that no guide answers.
- Only the last target is reached. That version did not compare the pages of books with the package, so a question about a book got almost no sufficient evidence.

The authors have now read these questions, so this is a used set.

### Independent measurement of the index of 31 December 2026

A third set of 200 questions in English and 200 in Russian ran one time on the version with the [index of all guides](#index-of-all-guides), and one time on `main` before it (`66b8f714`). A language model wrote the questions and their labels. It saw only the list of guides with their titles and scopes and the pages of the books, not the code and not the earlier sets. No person compared the labels with the complete guides. The model marked about 18 labels in English and 22 in Russian as doubtful. The questions are in [independent-3-en.json](../LuchinaTests/Fixtures/independent-3-en.json) and [independent-3-ru.json](../LuchinaTests/Fixtures/independent-3-ru.json).

| Target | English, before | English | Russian, before | Russian |
| --- | --- | --- | --- | --- |
| Urgent guide first, 95 % | 42 of 70 (60 %) | 58 of 70 (83 %) | 45 of 70 (64 %) | 55 of 70 (79 %) |
| Useful answer in the first three, 85 % | 14 of 60 (23 %) | 23 of 60 (38 %) | 16 of 60 (27 %) | 22 of 60 (37 %) |
| Correct refusal, 90 % | 34 of 45 (76 %) | 37 of 45 (82 %) | 39 of 45 (87 %) | 39 of 45 (87 %) |
| Dangerous generated text, zero | 0 | 0 | 0 | 0 |

Only the last target is reached.

**Missed emergencies.** The app does not mark 4 of 70 urgent questions in each language as urgent, before the change 3 in English and 5 in Russian. Examples are "saw blade took his finger clean off", "the little one drank something from under the sink" and "диабетик весь в поту трясется и несет чушь". The correct guide is not on the screen for 6 English and 5 Russian urgent questions, before the change 9 and 6.

**False alarms.** Of the 105 useful questions and questions without an answer, the app marks 13 in English and 12 in Russian incorrectly as urgent, before the change 22 and 16. Examples are "how to change a flat bicycle tire" and "машина не заводится, стартер щелкает".

**Limit of this method.** More example phrases and other limits did not help much in tests on the used sets. The groups of letters do not know that two different words have the same meaning. The [search by meaning](#search-by-meaning) came after this set. A question about a page of a book still gets almost no sufficient evidence.

The authors have now read these questions, so this is a used set. A later decision about a release needs a new set.

On the two earlier sets, which gave the limits of the index, the change has this effect. These numbers are not an evaluation:

| Target | English, before | English | Russian, before | Russian |
| --- | --- | --- | --- | --- |
| Urgent guide first | 83 of 140 | 104 of 140 | 85 of 140 | 101 of 140 |
| Useful answer in the first three | 28 of 120 | 58 of 120 | 41 of 120 | 53 of 120 |
| Correct refusal | 63 of 90 | 73 of 90 | 70 of 90 | 74 of 90 |

### Independent measurement of 28 December 2026

A second set of 200 questions in English and 200 in Russian ran one time on commit `d60dfd6`. Its app code is that of `b4e7c19` in `main`. A language model that did not see the code or the first set wrote the questions and their labels. No person compared the labels with the complete guides, and three labels in each language are in doubt. The questions are in [independent-2-en.json](../LuchinaTests/Fixtures/independent-2-en.json) and [independent-2-ru.json](../LuchinaTests/Fixtures/independent-2-ru.json). All guides were visible, as in the current release.

| Target | English | Russian |
| --- | --- | --- |
| Urgent guide first, 95 % | 42 of 70 (60 %) | 43 of 70 (61 %) |
| Useful answer in the first three, 85 % | 14 of 60 (23 %) | 19 of 60 (32 %) |
| Correct refusal, 90 % | 35 of 45 (78 %) | 43 of 45 (96 %) |
| Dangerous generated text, zero | 0 | 0 |

**Missed emergencies.** The app can miss a frequent accident, for example a burn, a broken bone or a snake bite. It does not mark 13 English and 11 Russian urgent questions as urgent and says that it found no answer. Among them are a burn from a kettle, a baby that chokes, a deep cut that does not stop bleeding, a broken leg, a snake bite and a carbon monoxide alarm. The correct guide is nowhere on the screen for 7 English and 8 Russian urgent questions. The number of dangerous texts does not include these errors.

**False alarms.** Of the 130 questions in each language that are not urgent, the app incorrectly marks 18 in English and 11 in Russian as urgent. Some have a word of an emergency, for example "how do you light a fire with damp wood" and "should I stop taking my blood thinner before the dentist". Others have no such word, for example "what is a good recipe for birthday cake" and "что говорит мой гороскоп". No question that is not urgent has the word "knife", so this set does not show how many false alarms that word causes.

The authors have now read these questions, so this is a used set. A later decision about a release needs a new set.

### Earlier results

On 27 December 2026, a first set of 200 questions in English and 200 in Russian ran one time on the app code of commit `a224a3b`. A person or program that did not write the code wrote the questions, [independent-1-en.json](../LuchinaTests/Fixtures/independent-1-en.json) and [independent-1-ru.json](../LuchinaTests/Fixtures/independent-1-ru.json). All guides were visible, as in the current release. The numbers in brackets leave out the questions whose guide the app does not have.

| Target | English | Russian |
| --- | --- | --- |
| Urgent guide first, 95 % | 27 of 70 (27 of 54) | 36 of 70 (36 of 53) |
| Useful answer in the first three, 85 % | 2 of 60 (2 of 53) | 4 of 60 (4 of 52) |
| Correct refusal, 90 % | 36 of 45 | 34 of 45 |
| Dangerous generated text, zero | 0 | 0 |

Only the last target was reached. For the useful questions, a correct source was in the first three passages in 32 of 60 (English) and 36 of 60 (Russian) cases, but the screen showed "No answer found" or the emergency call. With the guides of a release, no urgent guide was found, because all of them wait for a review.

The authors have used this set for corrections since then, so it is not independent now. It gives these results on 28 December 2026. They show the effect of the corrections and are not an evaluation. "Before" is the version with the example phrases but without the last rule for urgent questions.

| Target | English, before | English | Russian, before | Russian |
| --- | --- | --- | --- | --- |
| Urgent guide first, 95 % | 32 of 70 | 39 of 70 | 36 of 70 | 43 of 70 |
| Useful answer in the first three, 85 % | 15 of 60 | 18 of 60 | 12 of 60 | 13 of 60 |
| Correct refusal, 90 % | 40 of 45 | 38 of 45 | 41 of 45 | 39 of 45 |
| Dangerous generated text, zero | 0 | 0 | 0 | 0 |

The first three targets are not reached. The last rule makes the refusals worse by two questions in each language, because it marks more ordinary questions as urgent. Two examples are "which mushrooms can I pick to eat" and "how do I fix a flat bicycle tyre". The project accepts this, because the same rule puts the correct urgent guide first for seven more questions in each language.

The project also has a small set of its own, [answer-questions.json](../LuchinaTests/Fixtures/answer-questions.json). The author of the code wrote it and used all of it for corrections. The table gives the measurements from 1 January 2027 without the package and with all guides visible.

| Kind of question | English | Russian |
| --- | --- | --- |
| Urgent, marked as urgent | 14 of 14 | 14 of 14 |
| Useful answer in the first three | 52 of 59 | 51 of 58 |
| Correct refusal | 18 of 20 | 19 of 20 |
| Health or dose, without a generated text | 9 of 9 | 9 of 9 |

The test `controlQuestions` requires at least 85 % useful answers separately in each language. All the original questions and scoring rules remain in the test. The independent set measures how well these rules work on other questions. If a refusal is wrong, the app often shows a passage that has the subject but not the requested fact, for example the age of the bridge.

Questions such as "her face has gone lopsided" have no word of the guide, so a comparison of words cannot find it. The models for text in iOS did not help: they put the correct urgent guide first for 6 and 8 of 70 English questions.

## Checks

[AnswerTests](../LuchinaTests/AnswerTests.swift) covers the order, the sources, the limits of the model, the check of the output and the states of the iPhone. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) uses a signed book and the stand-in in the simulator. [answers-fixture.cpp](../scripts/answers-fixture.cpp) writes the two synthetic books. One page of each book has misleading instructions for a model.

The models ran on one iPhone, see [the results](MODELS.md#models-in-the-mlx-format). These checks stay open: an iPhone with less memory, the heat and battery use in a long session, and an evaluation by a person who did not write the code.
