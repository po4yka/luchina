# Phrasebook

The phrasebook has 34 phrases for an emergency abroad in 22 languages. It works offline and with a locked plan in Now → Tools → Phrasebook. Its languages are separate from the interface and guide languages. No person has checked a translation yet, so the urgent phrases of all languages are hidden.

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
| [docs/phrasebook](phrasebook) | One table for each language that a reviewer can use without the app |

The meaning on the screen is the same phrase in the interface language. Xcode copies the folder, so a new file does not change the project. [Phrasebook](../Luchina/Features/Tools/Phrasebook.swift) leaves out an invalid language file.

## Checks and approval

A back translation is done for each language except English, which is the source. A model translated the mixed and numbered phrases into English without the source text and marked each doubt. The record names the vendor and the model and keeps each finding with its resolution. The model that made the translations and the model that checked them are the same, so this check is weak. A second review by the same model corrected phrases in French, Italian, Russian, Belarusian, Kazakh and Uzbek. The last wording for an injured person in Russian, Belarusian and Kazakh has no second check. This is not a human review.

The phrases `followed`, `stay-with-me` and `woman-help` came later. `claude-sonnet-5-6` made the first two, and `claude-opus-5-6` made `woman-help` and compared the texts of `followed` again in eight languages. `claude-sonnet-5-6` made all back translations of the three phrases, so the check of `woman-help` used a different model. Most changed texts had a second back translation. The last wording of `followed` in Kazakh and of `woman-help` in Polish and Georgian has no further check. The records name the open doubts for the reviewer. The date in the record is the date of the latest check.

The app shows an urgent phrase only if the record has the decision of a person for this exact content. The content code covers the index and the language file. A change of one of them hides the urgent phrases again. The screen shows a warning with all other phrases until the same review is complete. The warning also stays if no person has checked the interface language, because its phrases show the meaning. English is the source and does not need this check.

1. Send `docs/phrasebook/<code>.md` to a person who has the language as a first language or uses it at the level of a professional.
2. Put the corrections in the language file and increase `version` if the earlier version was released. Run `python3 scripts/verify-phrases.py`. It gives the new content code. Put it in `content`, then run the script again with `--write`.
3. If the text changed, ask the reviewer to confirm the new table.
4. The owner records the decision. Never record a decision that a person did not make. Describe the reviewer without a name:

```json
"review": { "result": "approved", "by": "human", "reviewer": "Native speaker, nurse", "date": "2026-12-26", "content": "Content code" }
```

A development build shows the hidden phrases with the launch argument `-showHiddenPhrases`. A release build ignores it.

## Text and speech

The card uses the direction and the typesetting rules of the language. VoiceOver reads the phrase with a voice for this language if one is installed. The play button uses only an installed voice for the same language. If there is none, the card says so. The user can add voices in the iPhone settings, but the app cannot promise a voice for a language. The sound also plays in silent mode. It stops when the user leaves the card, opens Urgent or puts the app in the background.
