# Phrasebook

The phrasebook has 34 quick phrases and 490 travel cards in each of 31 languages. It works offline and with a locked plan in Now → Tools → Phrasebook. Its languages are separate from the interface and guide languages. For the 34 quick phrases, models from two vendors checked all languages, and the owner approved 22 languages on 2026-12-28 and nine languages on 2027-01-01, and the app shows all phrases. The new travel packs have separate records. Their checks and owner decisions are pending.

## Languages

The first 22 languages are those of the [language rollout](ROADMAP.md#language-rollout), in the same order: English, Russian, German, French, Spanish, Italian, Polish, Ukrainian, Georgian, Portuguese, Dutch, Romanian, Czech, Greek, Bulgarian, Hungarian, Kazakh, Armenian, Azerbaijani, Belarusian, Uzbek and Kyrgyz. After them come the other languages of the interface: Lithuanian, Latvian, Estonian, Swedish, Danish, Finnish, Slovenian, Tajik and Turkmen. Portuguese uses the European form. Uzbek and Turkmen use the Latin script. Tajik uses the Cyrillic script.

The current country suggests a language. The user can select another one, and the app keeps this choice in its preferences.

## Travel packs

Open Topics to search in either language. Select a topic and use the first row to change the place or task. The first line on a card names the subject. The second line is a complete question or request. This keeps the name out of a sentence that could require another case, article or gender. Each topic has three places and four tasks. Each place has five questions about access and directions. Each task has five requests about help, requirements and steps. The 14 topics give 490 distinct cards per language. The time, price and body controls are additional.

Open Show and point for pictures, yes and no, drawing, time, price, body and the offline map. The drawing is temporary. The app clears it in the background. A time is a local clock reading in 24-hour format. No time zone conversion occurs. Both people see the same amount and currency code. A trip sets the initial currency and language for this visit. The main phrasebook keeps its own preference. A missing map or voice does not prevent the use of the cards.

The [travel index](../Luchina/Resources/Phrasebook/Travel/index.json) defines which questions go with a subject. Each language file contains the subjects, questions, interface labels and templates. Only the price and time templates take one `{value}` field. The app inserts the formatted value at the position that the language specifies. Check the words in context, including the subject and question together. Check the result on both sides of the card.

## Selection of quick phrases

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

The project has no external specialists or native speakers. The app shows all phrases of each valid language file. CI runs `python3 scripts/verify-phrases.py` to check the data, review records and current content codes. It reports pending decisions. Before the merge, run `python3 scripts/verify-phrases.py --require-approval` to require these conditions for both sets in each language.

- Models from two or more vendors checked this exact content.
- Each finding in the record has a resolution, also a finding on an earlier text.
- The owner's decision is `approved` for this exact content.

The content code covers the index and the language file in the same folder. Travel records are in `Luchina/Resources/Phrasebook/Travel/Reviews/`. A quick phrase decision never applies to a travel pack. After a change of one of them, the script fails until the record is current. A warning in the app says that no person has checked the translation, because this is a true and important limit. Only the English phrases in the English interface have no warning, because English is the source.

1. Give a model the phrases of one language without the source text, in a mixed order. Ask for a back translation and each doubt. Then compare the back translation with the English phrase.
2. Do the same with a model of another vendor. Do not show it the first answer.
3. Correct the language file, and increase `version` if the earlier version was released. If the text changed, both vendors check it again. For English, ask for phrases that a reader can understand in two ways.
4. Run `python3 scripts/verify-phrases.py`. It gives the new content code. Put it in `content`. Add only checks that took place.
5. The owner records the decision. Never record a decision that the owner did not make:

```json
"decision": { "result": "approved", "by": "owner", "date": "2026-12-28", "content": "Content code" }
```

In the first check of each language, the vendor was Anthropic for the translations and for the back translation. Some wordings changed after it. Thus the record gives `earlier text` as its content, and it does not count for the current text.

## Text and speech

The card uses the direction and the typesetting rules of the language. VoiceOver reads the phrase with a voice for this language if one is installed. For Georgian, the app includes synthetic audio for the quick phrases, all fixed travel cards and the body controls. It plays the segments for the exact text in order. These recordings do not cover variable times or prices. For other text the play button uses only an installed voice for the same language. If there is none, the card says so. Select Slow speech before playback for a lower speed. The user can add voices in the iPhone settings, but the app cannot promise a voice for a language. The sound also plays in silent mode. It stops when the user leaves the card, opens Urgent or puts the app in the background.

To replace the Georgian audio, install `espeakng-loader==0.2.4` in a separate Python environment on macOS. Run `python3 scripts/build-phrase-audio.py` from the root. The [generator](../scripts/build-phrase-audio.py) uses the Georgian voice of eSpeak NG and Apple `afconvert`. The app includes only the AAC recording and the frame ranges. Check the audio after each change to Georgian text. Test the start and end of each clip, the pause between lines, interruption, silent mode and both playback speeds on an iPhone. Synthetic pronunciation can contain errors.
