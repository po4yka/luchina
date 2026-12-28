# Phrasebook

The phrasebook has 34 phrases for an emergency abroad in 22 languages. It works offline and with a locked plan in Now → Tools → Phrasebook. Its languages are separate from the interface and guide languages. Models from two vendors checked all languages, and the owner approved them on 2026-12-28, so the urgent phrases are visible.

## Languages

These are the first 22 languages of the [language rollout](ROADMAP.md#language-rollout), in the same order: English, Russian, German, French, Spanish, Italian, Polish, Ukrainian, Georgian, Portuguese, Dutch, Romanian, Czech, Greek, Bulgarian, Hungarian, Kazakh, Armenian, Azerbaijani, Belarusian, Uzbek and Kyrgyz. Portuguese uses the European form. Uzbek uses the Latin script.

The current country suggests a language. The user can select another one, and the app keeps this choice in its preferences.

## Selection of phrases

A phrase is in the list if it meets all these criteria:

- It gets help, prevents harm, finds a place or keeps a contact, or it makes the other phrases usable.
- A stranger can answer it with a gesture, a direction, yes or no, or in writing.
- It is one short sentence without a number, a name, a diagnosis or a dose. The speaker can point at an object, a package, a map or a telephone number.
- It is correct for any speaker as far as the language permits. One phrase for a son and one for a daughter replace a phrase for both, because the combined form was not clear in some languages.

A phrase is urgent if a wrong translation can delay help or cause harm. The mark is for each phrase and not for each topic. For example, "Where can I get water?" is not urgent, and "Is this water safe to drink?" is urgent. "Yes" and "No" are urgent because they can answer a question about health or danger. The phrases for a pharmacy, a telephone and a call to a number are urgent because the speaker can need them to get help.

## Files

| File | Content |
| --- | --- |
| [index.json](../Luchina/Resources/Phrasebook/index.json) | ID, topic, urgency and context of each phrase, in the order of the screen |
| `Luchina/Resources/Phrasebook/<code>.json` | The phrases of one language |
| `Luchina/Resources/Phrasebook/Reviews/<code>.json` | The review record of one language |

The meaning on the screen is the same phrase in the interface language. Xcode copies the folder, so a new file does not change the project. [Phrasebook](../Luchina/Features/Tools/Phrasebook.swift) leaves out an invalid language file.

## Checks and approval

The project has no external specialists or native speakers. The app shows the urgent phrases of a language only if the review record meets all these conditions, the same as for a [guide](GUIDES.md#approval-gate):

- Models from two or more vendors checked this exact content.
- Each finding in the record has a resolution, also a finding on an earlier text.
- The owner's decision is `approved` for this exact content.

The content code covers the index and the language file. A change of one of them hides the urgent phrases again. After the approval, a warning still says that no person has checked the translation, because this is a true and important limit. Only the English phrases in the English interface have no warning, because English is the source.

1. Give a model the phrases of one language without the source text, in a mixed order. Ask for a back translation and each doubt. Then compare the back translation with the English phrase.
2. Do the same with a model of another vendor. Do not show it the first answer.
3. Correct the language file, and increase `version` if the earlier version was released. If the text changed, both vendors check it again. For English, ask for phrases that a reader can understand in two ways.
4. Run `python3 scripts/verify-phrases.py`. It gives the new content code. Put it in `content`. Add only checks that took place.
5. The owner records the decision. Never record a decision that the owner did not make:

```json
"decision": { "result": "approved", "by": "owner", "date": "2026-12-28", "content": "Content code" }
```

In the first check of each language, the vendor was Anthropic for the translations and for the back translation. Some wordings changed after it. Thus the record gives `earlier text` as its content, and it does not count for the current text.

A development build shows the hidden phrases with the launch argument `-showHiddenPhrases`. A release build ignores it.

## Text and speech

The card uses the direction and the typesetting rules of the language. VoiceOver reads the phrase with a voice for this language if one is installed. The play button uses only an installed voice for the same language. If there is none, the card says so. The user can add voices in the iPhone settings, but the app cannot promise a voice for a language. The sound also plays in silent mode. It stops when the user leaves the card, opens Urgent or puts the app in the background.
