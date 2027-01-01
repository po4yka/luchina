# Polish guide translations: record of the check

This file records how the Polish translation of the guides was made and checked.
The files are in `Luchina/Resources/GuideTranslations/pl/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Polish text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first. The glossary used the Polish
   strings that the app already had.
2. Claude Opus 5.6 translated the first 425 files. The main session and its subagents did
   the work. A script only assembled the JSON files. No translation service was used.
3. The same model compared the translations with the English text again.
4. A model from a second vendor compared the 207 guides with `"urgency": "immediate"`,
   and `app.regions` and `app.shelter`, with the English text.
5. `python3 scripts/guide-translations.py check pl` examined the format, the values
   and the completeness.

The other guides in these 425 files did not get the check from the second vendor.
The section "Communication guides" records the guides that came later.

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

## Communication guides

Claude Opus 5.6 translated 32 more guides on 2026-12-31, from `account-backup` to
`walkie-talkies`. The total is now 457 files. None of the 32 guides is immediate, so the check
from the second vendor was not mandatory. The same model with the same settings compared
all 32 guides with the English text on the same day, in 3 packets.

It gave 65 findings: 1 high, 22 medium and 42 low.

Most findings were accepted. Examples:

- `offline-file-transfer`: the condition for Bluetooth also applied to nearby sharing. Now it
  applies only to Bluetooth.
- `communication-power`: the text said to check the charge after use. Now it says after charging.
- `offline-communication`: "cannot use a voice call" was only "cannot speak". Now it covers all reasons.

Rejected: the singular in place of the plural for the actions of a group, and an imperative
in titles that name a kit, a log or a network. Short titles are easier to find in a list.
The corrections did not get a second pass.

The names of the iOS commands in `offline-file-transfer` and `offline-phone`, and the Briar
button in `nearby-messengers`, come from the model. They were not compared with the apps in Polish.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

The text now distinguishes poor feeding in an infant from food quality. It specifies driving. Search phrases now refer to home preserves and poisonous mushrooms.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Step 2 now separates the safe device from the warning about microphones. Step 4 distinguishes a remote phone lock from a SIM suspension. A search phrase now refers to a partner without specifying gender.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The text now distinguishes recovery contacts from other account details. The banking PIN query has the correct case. The previous passcode action uses the [Apple label](https://support.apple.com/pl-pl/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `hidden-tracker`, `location-sharing`, `phone-surveillance`.
The names of Airplane Mode and of the Location switch in Photos agree with the iOS files.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the plural after “około”, the two connections of the carrier, the uncertain delivery and one search phrase. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check corrected the ambulance sentence of `sepsis`: temperature, touch and shivering are now three separate signs. The call for help now names the emergency services. The translation keeps the instruction to obey, because the cited BKA page tells hostages to follow instructions. The last wording corrections had no second check.
