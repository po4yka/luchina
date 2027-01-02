# Guide translations

The guide files hold the English and Russian text. The text of the other 26 interface languages is in `Luchina/Resources/GuideTranslations/<language>/`. One folder holds one language, so a translation does not change a guide file, its content code or its review.

The [translation tool](../scripts/guide-translations.py) shows the text to translate and checks the result:

- `python3 scripts/guide-translations.py list` shows the IDs.
- `python3 scripts/guide-translations.py source burns` shows the English text, the Russian text, the search phrases and the source code of a guide.
- `python3 scripts/guide-translations.py check de burns` checks one file. Without an ID, it also finds missing files.

## File format

The file `<id>.json` has three fields:

| Field | Content |
| --- | --- |
| `source` | The source code from the tool. It changes when the English words change. Then translate the text again. Markup in a text without line breaks does not change it. For other texts, `python3 scripts/guide-format.py refresh` writes the new code if the words are the same. |
| `text` | One translation for each path from the tool. |
| `phrases` | Search phrases in the order of the English phrases. Write what a person in that situation would type. |

`app.regions` holds the emergency instructions from [Regions.json](../Luchina/Resources/Regions.json). `app.shelter` holds the cards from [ShelterGuide.swift](../Luchina/Features/Tools/ShelterGuide.swift).

## Rules

1. Translate from English. Use the Russian text to resolve an ambiguity. Keep the order of actions, limits, negations and conditions. Do not add or remove advice.
2. Keep each value name, such as `{cooling}`, without changes. Do not write a digit in a guide. Text and speech must have the same values in the same order.
3. To name a card, use its exact translated title in the quotation marks of the language: „ “ for German, Georgian, Czech, Lithuanian, Estonian and Slovenian, „ ” for Polish, Romanian and Hungarian, “ ” for Uzbek, Latvian and Turkmen, ” ” for Swedish, Danish and Finnish, and « » without inner spaces for the other languages.
4. Keep the [markup](TEXT_FORMAT.md) of each step: the same blocks in the same order, and the same number of bold, italic and underlined parts, pictures and symbols as in English. All other texts have no markup. Put the emphasis on the same meaning, not on the same position in the sentence. When you add markup, do not change a word. `python3 scripts/guide-format.py compare` shows each language with changed words and fails if one text has new markup and new words.
5. Use the words that emergency services in countries with that language use. Address the reader in the same form as the interface.
6. Check every translation of an `immediate` guide, `app.regions` and `app.shelter` with models from two vendors. Record the models, the dates, the findings and the resolutions in `docs/guide-translations/<language>.md`. A model check is not a professional or human review.
7. The warnings and buttons near the steps can be as dangerous as a step. The content code of each guide covers them in the first nine languages. Each other language has a record in `docs/guide-translations/reviews/<language>.json`. Models from two vendors must check the current text. `python3 scripts/verify-guides.py` fails if the text changes or a check is missing. It prints the new content code. Never put a new code in an old check.

## In the app

[GuideTranslations.swift](../Luchina/App/GuideTranslations.swift) reads one language when a screen needs it. A translation applies only to a bundled guide. An update package can bring a different edition, so the app shows and reads that guide in English.

Search uses the translated titles, terms and steps. A complete search phrase selects its guide. If the phrase tells about a danger to life and its guide is not urgent, it selects the emergency call. [SEARCH.md](SEARCH.md) tells how much a translated word counts. The [index for answers](ANSWERS.md) and its danger limits stay in English and Russian, because no test set confirms the limits for the other languages.

If you change a guide, translate its changed words in all 26 languages in the same pull request. The script test in CI fails until the source codes agree.
