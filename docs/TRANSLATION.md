# Translation

The tool Translation changes a text of the user into another language on the iPhone. It uses the Translation framework of iOS and, for other pairs, an installed language model. LUC-078 is partial: no iPhone translated a text yet, see [Tested pairs](#tested-pairs).

## Behavior

The user selects two languages. The app then asks iOS for the state of this pair:

| State | Screen |
| --- | --- |
| The languages are on the iPhone | A field and the button "Translate" |
| iOS supports the pair, but the languages are not on the iPhone | A button that starts the download. iOS shows its own question first. |
| iOS does not support the pair, and an installed [language model](ANSWERS.md#model-package) can run on this iPhone | The same field, with the name of the model and a warning that nobody tested its quality in these languages |
| iOS does not support the pair, and there is no such model | A message with both languages and a link to the phrasebook |

After the download, the translation works without internet. The result is in large text for another person. If the iPhone has a voice for the language, the app can speak it. Each result has a label: it is a machine translation, no person checked it, and it can contain errors. The app does not save the text. It translates at most 1000 characters. If the user changes the text or the languages, a result or a download for the old ones has no effect on the screen.

The user can also [speak](SPEECH.md) the text. The iPhone writes it into the field, and the user checks it before the translation.

## Limits

An error in an urgent text is dangerous. If the text matches an urgent subject, the app does not translate it. It shows the emergency call and the phrasebook. This check uses the words of [Search](SEARCH.md) in the language of the text, in the language of the interface and in English. The words exist only for the nine languages of the interface. A text in another language, or with words that the search does not know, can pass. Thus the screen always says that it is not for urgent help. No guide and no urgent screen has a link to this tool. It does not use the example phrases of [Answers](ANSWERS.md), because they also mark some ordinary texts, and a mark stops the translation completely.

iOS does not support Georgian. The phrasebook has Georgian phrases.

## Pairs without iOS

If iOS does not support a pair, Gemma 4 E2B can translate the text, but not into Georgian. For Georgian as the target, the screen offers the phrasebook. iOS always has priority, because its languages are smaller and faster. The model gets only the text and the two languages. The check for urgent texts comes first, as with iOS.

- The quality is not sufficient into Georgian, so the app does not use the model for it. On 28 December 2026, Gemma translated short texts in the simulator, and no speaker of Georgian checked them. From Georgian, the meaning was correct in most texts, but "the bus leaves in 15 minutes" became "passes in 15 minutes". Into Georgian, the words for "boil" and "tap" were wrong, and one text had words in the Tamil and Burmese scripts. This includes the safety text "Do not drink water from the tap". The [model card](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm) has no list of languages.
- The [models in the MLX format](MODELS.md#models-in-the-mlx-format) do not translate in the app. On 29 December 2026, each model translated "Boil the water before you drink it" into Russian. Bonsai 8B wrote a word that does not exist, and LFM3-Omni wrote "prepare the water". Bonsai 27B was correct on the iPhone, but wrote a wrong form of "boil" for a different prompt. It did not translate a question into Georgian. The other two models wrote Georgian or Greek letters without a meaning. The owner decided that only Gemma translates.
- The model can add, lose or change information. The app cannot find such an error, so the label "Machine translation" is always there.
- The translation needs an iPhone with sufficient memory. It is off in low power mode and if the iPhone is too warm. The user can stop it.
- A text can contain an instruction for the model. Gemma followed one such text when the task was only in the system message, so the task is now also next to the text. This is not a guarantee. The output is only text on the screen and starts no action.

## Tested pairs

On 27 December 2026, a Mac with macOS 27.3 translated one text of two sentences in each of the 56 directions between English, Russian, German, French, Spanish, Italian, Polish and Ukrainian. Each direction gave a complete text. The first use of a pair needed up to 5 seconds, and most others about 1 second. No script or log of this test is in the repository. This is a test of the function, not of the quality: no speaker of the languages checked the results. All 16 directions with Georgian have the state "not supported".

The iOS 27.3 simulator (iPhone 18 Pro) cannot translate. It reports Russian to English as not supported, although the same pair works on the Mac. The app then shows "No translation for this pair" and the phrasebook, which is the correct result for this state. The language download, the translation, large text with a real translation and the speech need a check on a physical iPhone. This check is open.

A physical iPhone, the download of a language, and the translation in airplane mode are not tested.

## Checks

[TranslationTests](../LuchinaTests/TranslationTests.swift) covers the states, the urgent texts and the errors with a replacement for iOS. One test asks iOS about Georgian. The simulator supports no pair, so the test does not run there. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) opens the screen for an unsupported pair and in Russian. A stand-in in debug builds shows the screen of a result with its label, and an urgent text on this screen.
