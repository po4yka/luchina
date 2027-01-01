# Ukrainian guide translation checks

This file records how the Ukrainian guide content was translated and checked.
The files are in `Luchina/Resources/GuideTranslations/uk/`. The rules are in
[Guide translations](../GUIDE_TRANSLATIONS.md).

A model check is not a professional or human review. No doctor, rescuer, lawyer or
native speaker read these translations.

## Scope and models

| Item | Value |
| --- | --- |
| Date of the translation and of all checks | 31 December 2026 |
| Source | English text. The Russian text was used only when the English text was ambiguous |
| Files | 457 of 457: 425 in the first set and 32 communication guides in batch 14 |
| Translation and decisions on findings | Claude Opus 5.6 (Anthropic) |
| Check by a second vendor | gpt-6.3-astra (OpenAI), high reasoning effort, `codex-cli 0.180.0` in read-only mode |
| Format check | `python3 scripts/guide-translations.py check uk` gives `uk: correct` |

The second model compared the Ukrainian text with the English text, line by line.
It read:

- all 207 guides with `"urgency": "immediate"`
- `app.regions` and `app.shelter`
- all the other guides with text.

`call.birth` has only search phrases. The second model did not read it.

## Passes

1. **First pass.** The second model read all the guides and gave 663 findings.
2. **Second pass.** It read again 535 lines that had findings in the first pass. It gave 63 findings.
3. **Third pass.** It read 158 lines: lines with findings from batch 12, from the last 6 guides of
   batch 01 and from the second pass, and other lines that changed after the second pass. It gave 21 findings.

4. **Batch 14, first pass.** The second model read the 32 communication guides. None of them is
   `immediate`. It gave 29 findings. 28 were accepted.
5. **Batch 14, second pass.** It read again the 28 lines that had findings. It gave 4 findings.
   2 were accepted.

The first model compared each finding with the English text before it made a decision.
The second model did not read the 14 lines that changed after the third pass, and the 2 lines
that changed after the second pass of batch 14.

### Findings of the first pass

| Batch | Guides that the second model read | Findings |
| --- | --- | --- |
| 01 | Immediate guides | 44 |
| 01 | Other guides | 12 |
| 02 | All | 48 |
| 03 | All | 38 |
| 04 | All | 57 |
| 05 | All | 30 |
| 06 | All | 65 |
| 07 | All | 56 |
| 08 | All | 50 |
| 09 | All | 75 |
| 10 | All | 55 |
| 11 | All | 49 |
| 12 | All | 44 |
| 13 | Immediate guides and `app.regions` | 17 |
| 13 | Other guides | 23 |
| 14 | All | 29 |

## Main corrections

| Problem | Resolution |
| --- | --- |
| Some conditions let a doubt about breathing start CPR without a check of the response | Each condition now requires no response and also absent, abnormal or doubtful breathing |
| "Hip" was «стегно» (thigh) in `broken-bone` and `older-fall` | «Кульшовий суглоб» |
| A "fallen" power line was «обірвана» (broken). A line that fell but did not break was not included | «Лінія, що впала», also in the title of `power-line-down` |
| "Land feet together" was «на обидві стопи разом» (on both feet at the same time) | «Тримаючи стопи впритул одна до одної» |
| `tourniquet` had an exception for a fracture that the English text does not have | The exception is removed |
| `finger-injury` used «посинів» (became blue) for a bruise | «Має синець» |
| `poisoning` let "if possible" apply to the removal of clothing | "If possible" applies only to gloves |
| `chemical-release` did not tell the reader to move away from the release | The instruction is added |
| "Swelling" of a battery was «здувається», which can mean that it becomes smaller | «Роздувається» |
| "Pull over" was only "stop" in `vehicle-charging` | «З’їдьте на узбіччя й зупиніться» |
| "Never run an engine in a garage" was only "do not start" | The text also forbids an engine that continues to run |
| A warning about damaged batteries in `communication-kit` and `communication-power` named only rechargeable batteries | The warning names both types of battery |
| `radio-news` told the reader to leave by vehicle | The text tells the reader to leave the area |
| `offline-phone` told the reader to download only a section of the route | The text names the area along the full route |
| Some titles were narrower or wider than the English titles | The titles and all references to them are corrected |

## Rejected findings

| Guide and line | Finding | Reason |
| --- | --- | --- |
| `ice-storm` 7, `generator-safety` 8, `extreme-cold` 14, `after-storm` 7, `light-and-heat-without-power` 9 | Use «сигналізатор» for an alarm | One term, «датчик чадного газу», is used in all guides. Some lines now also say that the alarm gives a sound |
| `communication-power` 7, `spare-phone` 6 | Use «сигналізатор» for a smoke alarm | One term, «датчик диму», is used in all guides |
| `fell-through-ice` 7 | Use the first person | The button has the same words as the title of the card |
| `sudden-confusion` 10 | Name one card for heatstroke and heat exhaustion | The card does not exist. The text names the two real cards |
| `accessible-alerts` 3 | Make "a backup" a second helper | The English word is ambiguous. The text uses a neutral word |

## Terms to confirm

The owner can change these terms. They are correct in format, but another term is possible.

- Rip current: «розривна течія».
- Carbon monoxide alarm: «датчик чадного газу».
- Tsunami advisory: «нижчий рівень небезпеки цунамі (tsunami advisory)».
- Avalanche transceiver: «лавинний датчик», as in the interface.
- Evacuation shelter: «пункт тимчасового розміщення».
- Walkie-talkie: «рація». Mesh network: «mesh-мережа». Check-in: «вихід на зв’язок» or «сеанс зв’язку».
- `offline-phone` 5 describes the command "Keep Downloaded" and keeps its English name, because the Ukrainian name
  was not found in the Apple documentation. `nearby-messengers` 5 keeps the English name of a Briar command.
- `radio-procedure` 5 uses a Ukrainian example, «М — Микола», for "M as in Mike".
- The names of Apple apps and features, «Локатор» and «Знайти iPhone», were not compared with an iPhone in Ukrainian.

## Problems in the English source

The translation does not correct these problems. It follows the English text, except where the table
of rejected findings gives a reason.

- `older-weather` and `sudden-confusion` name a card, "Heatstroke and heat exhaustion", that does not exist.
- `tourniquet` 6 permits wound packing without the exception for a fracture or a stuck object that `severe-bleeding` 8 has.
- `febrile-seizure` 3 says "more than" the limit, but the timer says to call when the limit is reached.
- `car-in-flood` 4 and 5 give different conditions for when to unbuckle.
- `distress-signals` 7, 10 and 11 give different conditions for when to leave the place.
- `eye-injury` 3 tells the reader to rinse for a different time than other guides do.
- The distance from a power line is "more than" the value in `electric-shock`, but "at least" the value in
  `power-line-down`, `strong-wind` and `power-cut`.
- `lightning-strike` 4 has no exception for a danger that continues.
- `light-and-heat-without-power` 9 and 10 give two limits for one distance.
- `sewer-backup` 7, `local-outage` 6 and `tick-bite` 7–9 give local rules of one place in the general text.
- Some guides use units and standards of the United States only, such as feet, MERV and UL.
- `communication-kit` 8 gives a charge interval from one organization in the United States, Be Ready Utah.
- `sewage-spill` 17 repeats an instruction.
- `recovery-position` 22 has an age limit in Russian that the English button does not have.
- `spiked-drink` 14 addresses the reader and a helper in the same text.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

The corrected text describes a loss of muscle tone in an infant and includes wild berries outside forests. The berry search phrase uses the same scope.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Step 4 now covers accounts at risk and distinguishes the phone lock from the SIM suspension. The text also clarifies the contact details for Lost Mode. A search phrase now refers to a bank PIN without limiting it to a card.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The first step makes clear when to leave. The instruction gives the time of the action outside the button name. A query now specifies unlocking the phone. The previous passcode action uses the [Apple label](https://support.apple.com/uk-ua/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `account-access`, `email-access`, `hidden-tracker`, `leaving-safely-online`, `location-sharing`, `messenger-access`, `sim-takeover`.
The password steps apply to each affected account. The names of Find My iPhone and of the Location switch in Photos agree with the iOS files.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the range, the subject of step 3, a sentence that could read as a ban on meeting, and one search phrase. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/5/text` | The generator restriction covers starting rather than all operation. The charcoal prohibition is narrowed to glazed balconies and cars instead of all enclosed balconies and vehicles. | Updated the translation. |
| OpenAI | `camping-carbon-monoxide/terms` | The search terms omit fumes, which users may search for without knowing the gas involved. | Updated the translation. |
| OpenAI | `carbon-monoxide/terms` | The chemical abbreviation CO is written with Cyrillic letters, which can prevent matching Latin CO queries. The fumes search term is also missing. | Updated the translation. |
| OpenAI | `carbon-monoxide/phrase/20` | The translation specifies a gas lamp and body aches, narrowing the original search for flu-like illness after using a lantern. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | Alarm placement is limited to bedroom entrances, excluding other areas where people sleep. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/4/text` | The engine prohibition covers starting but misses keeping an engine running. The vehicle restrictions are narrowed to cars. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The final prohibition only forbids switching on an unvented appliance while someone is sleeping. It also needs to prohibit continued operation during sleep. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The search query substitutes a boiler for a heater, excluding other types of heaters. | Updated the translation. |
| OpenAI | `gas-alarm/steps/1/text` | The translation limits urgent medical advice after possible exposure to carbon monoxide alone. The source leaves exposure unrestricted in this multi-hazard guide. | Updated the translation. |
| OpenAI | `gas-cylinder/steps/0/text` | The translation names electrical outlets instead of plugs, leaving the prohibition on handling plugs unclear. | Updated the translation. |
| OpenAI | `gas-cylinder/steps/1/text` | The prohibition on starting a vehicle is narrowed to cars, excluding other vehicles that can ignite leaking gas. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/2` | The query omits gas, making the camping canister ambiguous. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/3` | The specific butane search term is lost. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/8` | The query omits LPG, losing the specific fuel and leaving the type of burning cylinder unspecified. | Updated the translation. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | The translation names electrical outlets instead of plugs, leaving the prohibition on handling plugs unclear. | Updated the translation. |
| OpenAI | `generator-safety/steps/1/text` | The explicit prohibition for enclosed locations covers starting the generator rather than all operation and narrows vehicles to cars. | Updated the translation. |
| OpenAI | `generator-safety/steps/5/text` | Alarm placement is limited to bedroom entrances, excluding other areas where people sleep. | Updated the translation. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The required alarm checks are limited to bedroom entrances, excluding other areas where people sleep. | Updated the translation. |
| OpenAI | `light-and-heat-without-power/steps/9/text` | The engine prohibition covers starting but misses keeping an engine running. The vehicle restrictions are narrowed to cars. | Updated the translation. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The explicit prohibition on generator use in enclosed and partly enclosed spaces is translated as a prohibition on starting it there. | Updated the translation. |
| OpenAI | `power-cut/steps/2/text` | The engine prohibition covers starting but misses keeping an engine running. The vehicle restrictions are narrowed to cars. | Updated the translation. |
| OpenAI | `stove-season-preparation/steps/0/text` | The translation forbids connecting another appliance but does not prohibit using an existing shared flue. | Updated the translation. |
| OpenAI | `wood-stove/steps/2/text` | The smoke alarm requirement outside sleeping areas is narrowed to locations outside bedrooms. | Updated the translation. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check corrected the phrase about secrecy and isolation and named identity documents. The translation keeps the instruction to obey, because the cited BKA page tells hostages to follow instructions. The last wording corrections had no second check.
