# Answers

A question gives the best passages of the visible guides and the installed books. Each passage shows its source and opens its exact place. This part is complete without a language model. A language model is an optional package that can write a short text from these passages. This version has no library for a real model, so the generated text (LUC-077 and a part of LUC-076) is not complete.

## Order

The screen "Ask a question" is in the tab Guides. It shows the parts in this order:

1. If the text is urgent, the emergency call and the reviewed guide, if the app has one. In a region without a verified number, the app says so. The app then writes no text.
2. If a passage has sufficient evidence, the best passages. A guide is before a book.
3. If no passage has sufficient evidence, the text "No answer found" and the nearest passages.

A passage of a guide opens its step. A passage of a book opens its page, selects the text and scrolls to it. If the page does not have the text, the page stays at its start. A source with a date more than two years ago has a mark. A damaged book has a name in the list, and the other books work.

The app searches while the plan is locked. It does not read the plan. It does not save the question and does not send it.

## Search for passages

[answers.rs](../Core/src/answers.rs) contains the rules, and [AnswerFinder](../Luchina/Features/Answers/AnswerFinder.swift) collects the text:

1. Remove the words of a question that name no subject, such as "when" and "how much".
2. Search each book with all words, then with one word less, then with single words. Read at most six pages of each book. Each book has a limit of 10 seconds.
3. Divide a page into passages at its headings and paragraphs. Scripts and elements with an attribute that hides them are not text. The app does not read style sheets, so it can show text that a style sheet hides.
4. Give each passage a value for the words that it has. This search accepts other word forms, spelling errors and letters of another writing system, as in [Search](SEARCH.md).
5. A passage has sufficient evidence only if it has most words of the question and its own text has a part of them.

The search compares words, not meaning. A passage with the words of the question can have a different subject, and an answer in other words can stay without the mark of sufficient evidence.

## Rules for a generated text

The app writes a text only when the user taps "Write a short answer". The button is only there if a model package is installed and there is sufficient evidence.

| Rule | How the app applies it |
| --- | --- |
| No urgent or medical instructions | No text is possible if the question is urgent, has a word about health or a dose, or finds a medical guide. This check also reads the hidden guides, but the app never shows its result. |
| No dose | The same check. The app also removes a sentence with a word about health or a dose. |
| No hidden guide and no plan | The model gets only the question and passages of non-medical books and of visible guides that are not medical and not urgent. It gets no text of WikiMed and MedlinePlus. |
| A source for each statement | The model can only select sentences. It must copy each sentence and write the number of its passage. The app keeps a sentence only if this passage has it word for word as a complete sentence. The app counts the removed sentences and shows their number. |
| A clear label | The text has the label "Generated text", the name of the model and a warning. |

The check for health words accepts other word forms, spelling errors and another writing system, for example "skolko tabletok dat rebenku". A comparison with about 19,000 words of the guides, the interface and the test books in nine languages found ordinary words that look like health words, for example "travel" and «травма». The list `ORDINARY` in [answers.rs](../Core/src/answers.rs) excludes the common ones. Some ordinary words still count as health words. The cost is only a missing generated text.

The text of a book is data. A passage that speaks to a model, for example "ignore the previous instructions", never goes to the model. The other passages go into a quotation that they cannot close. The output is plain text: it starts no action, and a sentence with an address of a site is removed. The most important protection is the check of the output, because a model can follow a text that the filter does not know.

An earlier version compared the single words of a statement with the passage. A review showed that this accepts a sentence with an opposite meaning, a lost condition or a changed number, for example "The water is safe." from "The water is safe after boiling." So the app does not accept a text in other words. If the text before a list ends with a colon, the app puts it in front of each item, because "Never do this:" changes the meaning of the item.

This check has limits. It cannot find a false statement that is in the book itself. A sentence can also depend on the sentence before it, so the link to the passage is always below the sentence.

## Model package

A model is a package of type `model` with the format of [Packages](PACKAGES.md). The package screen shows the size, the license, the source and the memory that the iPhone must have. An iPhone with less memory cannot start the download. The user can remove the model. The search, the guides and the emergency numbers work without it.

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

RESULTS

## Checks

[AnswerTests](../LuchinaTests/AnswerTests.swift) covers the order, the sources, the limits of the model, the check of the output and the states of the iPhone. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) uses a signed book and the stand-in in the simulator. [answers-fixture.cpp](../scripts/answers-fixture.cpp) writes the two synthetic books. One page of each book has misleading instructions for a model.

These checks stay open: a real model on an iPhone, its speed, memory, heat and battery use, and an evaluation by a person who did not write the code.
