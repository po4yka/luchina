# Polish guide translations: record of the check

This file records how the Polish translation of the guides was made and checked.
The files are in `Luchina/Resources/GuideTranslations/pl/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Polish text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first. The glossary used the Polish
   strings that the app already had.
2. Claude Opus 5.6 translated all 425 files. The main session and its subagents did
   the work. A script only assembled the JSON files. No translation service was used.
3. The same model compared the translations with the English text again.
4. A model from a second vendor compared the 207 guides with `"urgency": "immediate"`,
   and `app.regions` and `app.shelter`, with the English text.
5. `python3 scripts/guide-translations.py check pl` examined the format, the values
   and the completeness.

The guides that are not immediate did not get the check from the second vendor.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Scope | 209 of 209 IDs, in 32 packets. Each packet ended with a list of the compared IDs. |
| Findings | 527: 86 high, 295 medium, 146 low |

Each finding was compared with the English text. Most findings were accepted and
corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "No phone or signal" read as if both must be absent | Corrected to "telefonu lub zasięgu" |
| "Ask them to call" read as "ask for a phone" | Corrected to "żeby zadzwoniła po pomoc" |
| "Collapse" included a fall | Corrected to "zasłabnięcie" |
| "Do not climb down" was only for a wall | Corrected to all descents from a height |
| "Persistent heat" read as "becomes hotter" | Corrected to "utrzymujące się gorąco" |
| "Fallen wires" were only "torn" wires | Corrected to "zerwane lub leżące przewody" |
| "Jump clear" became "jump as far as possible" | Corrected to a jump away from the vehicle |
| A time limit applied only after it had passed | Corrected to "limit czasu już osiągnięto" |
| Seizure titles excluded a seizure without convulsions | Titles now say "Napad padaczkowy lub drgawki" |
| Wildfire titles excluded grass fires | Titles of the three urgent cards now say "pożar lasu lub traw" |
| A suicide threat counted only if the person spoke about it | Corrected to "jeśli istnieje konkretna groźba lub plan" |
| Unclear pronouns, gendered forms, lost details in search phrases | Corrected in each location |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use the singular in place of "zbierzcie się", "ustalcie" and similar forms | The whole group does the action. The plural is natural Polish. |
| "Nie prowadź samochodu" is only for cars | This is the usual Polish form of "do not drive". |
| "Potrzebna jest pomoc medyczna" is not an imperative | The meaning and the strength are the same. |
| "Klatka schodowa" is not "entrance" in the lift card | The card is about the common entrance and stairs of a block of flats. |
| "Pożar lasu" in the text of a guide is only for forests | The titles and the scope name grass. The short form is usual Polish. |
| "Napad drgawkowy" in lists of signs excludes some seizures | It is the common name of the sign. The seizure cards and the calls that depend on it were made wider. |

## Second pass

After the corrections, the same model with the same settings compared all 209 IDs
again on 2026-12-31, in 30 packets. This pass asked only for defects of high severity,
and it told the model which rejected groups to ignore. It gave 5 findings in 3 guides.
All were accepted:

- `bus-emergency`: the text asked if there were injuries. Now it says to report them.
- `violence-at-home-now`, United Kingdom: a correction had changed "can leave traces"
  to "can be traced". The original meaning is back.
- `wildfire-near-home`: one sentence was not grammatical, in two texts. One label
  was ambiguous. All three are rewritten.

These last corrections did not get a third pass.

## Known limits

- Distances in feet or yards stay as in the English text.
- The labels of the iPhone settings in `hidden-tracker` and in the cards about Safety
  Check come from the model. They were not compared with an iPhone in Polish.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist. The Polish text names the two cards "Udar cieplny" and
  "Wyczerpanie cieplne".
