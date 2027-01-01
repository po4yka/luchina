# Italian guide translations

This file records how the Italian guide text was made and checked.
All checks in this file are model checks. No professional, native speaker or other person reviewed the text.

## Scope

- Language: Italian (`it`).
- Files: 457 of 457 in `Luchina/Resources/GuideTranslations/it/`. This includes the search phrases, `app.regions` and `app.shelter`.
- Source: the English text on the branch `feat/guide-translations` at `aadd57c8` for the first 425 files, and at `7ed72e90` for the 32 communication guides added later. The Russian text was used only when the English text was not clear.
- Date of the translation and of all checks: 2026-12-31.

## Models

| Work | Model | Method |
| --- | --- | --- |
| Translation | `claude-opus-5-6` | The model read the English text and wrote the Italian text. No machine-translation service was used. |
| Reread against English | `claude-opus-5-6` | The translator compared each batch with the source. A separate run that did not write the text compared all guides that are not urgent, and some of the urgent guides, again. |
| Second-vendor check | `gpt-6.3-astra` (OpenAI) | `codex` CLI 0.180.0, read-only sandbox, high reasoning effort. |

The saved logs show the second-vendor model name for 28 of the 36 runs of round 1 and for all runs of round 2.
The other 8 runs used the same command and configuration.

## Second-vendor check

Round 1 covered all 207 guides with `"urgency": "immediate"`, plus `app.regions` and `app.shelter`.
The model compared each item of these 209 files with the English text. It did not check the search terms and search phrases.
It reported 401 findings. For 63 files it reported no defect.

| Type of finding | Number |
| --- | --- |
| Meaning | 203 |
| Ambiguity | 123 |
| Term | 28 |
| Grammar | 26 |
| English source | 21 |

Round 2 covered only the 337 items, in 149 of these files, that changed after round 1. It reported 86 findings.
The corrections after round 2 were written from the English text. No model checked these corrections again.

## Communication guides added later

The 32 guides about communication came after the two rounds above. They are the guides from `account-backup` to `walkie-talkies` in the commit that added them.
None of them has `"urgency": "immediate"`: 8 are `soon` and 24 are `plan`. Thus, no second-vendor check was necessary, and none was done.

Two separate runs of `claude-opus-5-6` that did not write the text compared all 32 guides with the English text. They reported 20 defects, and all were corrected.
They found no lost negation and no changed order of actions. No model checked the corrections again. The main corrections:

- `communication-drill`: the old sentence could mean that the medical equipment was in the refrigerator. The instruction not to turn it off is now separate.
- `walkie-talkies`: "if the battery is low" is now «quasi scarica». The word «scarica» means that the battery is empty.
- `verify-contact`: "a familiar account" is now «un account che conosci». The word «familiare» could mean "of the family".
- `communication-log`: "passed on" is now «inoltrato». The word «trasmesso» could mean "sent by radio".

The Italian labels for "Keep Downloaded" and "Only Use Offline Maps" come from the system files of macOS 27.3. The label for "Connect via Bluetooth" comes from the Italian text file of Briar.

## Main corrections

Each finding was compared with the English text. Most findings were accepted. These corrections occur in more than one guide:

- A door that is "warm" is now «anche solo tiepida». The word «calda» could permit a warm door to be opened.
- "Leave by a safe route" is now «seguendo un percorso sicuro». The words «da un percorso» could mean "leave the route".
- In CPR text, a baby is «lattante». The word «neonato» means only a baby in the first weeks of life.
- For rescue breaths, the text now tells the reader to make a seal with the mouth: «fai aderire bene la tua bocca alla sua».
- "Otherwise" after a possible neck injury now gives the condition again. Thus, the reader does not tilt the head by mistake.
- The second tourniquet goes «più in alto del primo, verso il tronco». The word «sopra» could mean "on top of the first one".
- "Have someone call" is now «chiedi a un’altra persona di chiamare». The old words could mean "call another person".
- "If … may" does not use «se … potrebbe».
- "High ground" is «un terreno più alto». The words «verso l’alto» could mean "go upstairs".
- «Lesioni» replaces «ferite» where the English text means all injuries.
- «Non è necessario» or «non è obbligatorio» replaces «non devi» where the English text means "you do not have to".
- The titles of six guides changed: `crush-injury`, `chemical-exposure`, `chemical-indoors`, `storm-surge`, `strong-wind` and `camping-carbon-monoxide`.

## Findings that were not accepted

- «Crisi convulsiva» and «crisi convulsive» stay for "seizure". They are usual words in Italian first-aid text. The seizure guide also describes a seizure without shaking. The model asked for «crisi epilettica», but not all seizures come from epilepsy.
- «Laccio emostatico» stays for "tourniquet". It is the usual Italian term.
- «Mareggiata con innalzamento del mare» stays as the title for "storm surge". Italian has no short common term for it.
- Fixed interface labels and the title of `suicide-risk` did not change.
- Findings of the type "English source" did not change the Italian text, unless a clearer Italian sentence kept the same meaning. They are in the next section.

## Open questions about the English source

The Italian text follows the English text in these places.

- `choking-infant` 14 and 15: the label says "Child", but the guide is for infants.
- `difficulty-breathing` 3 and 14, `cpr-child` 12: compressions start after the initial breaths. The exception for clear signs of life is not given.
- `river-rescue` 7: "continue until signs of life" can stop the rescue breaths too early.
- `recovery-position` 5 and 23: a person who goes for help cannot also watch the breathing.
- `severe-bleeding` 13: the range of "or you are unsure" is not clear.
- `unresponsive` 14: infants are not named.
- `suicide-risk` 4: absent breathing is not named in the CPR condition.
- `seizure` 4 and 6: one item says that the time limit is reached, and the other says that it is exceeded.
- `electricity-water` 3 and 4: "never touch" and "never reach in" conflict with the later instruction to remove the person.
- `gas-smell` 3 and 6: the two items give different numbers to call for a strong smell.
- `car-in-flood` 4 and 5: the two items give different conditions to release the seat belt.
- `after-earthquake` 5: the instructions conflict for a person on an upper floor of a private house.
- `chemical-release` 10 and `radiation-emergency` 6: only one of them warns about a fire that burns when you close the damper.
- `oven-fire` 3: the order "leave, then turn off" can send a person back.
- `public-building-fire` 3 and 9: the two items give different instructions about the shout and the alarm.
- `avalanche` 10: the text does not say what to do at exactly the limit depth.
- `app.shelter` 12: the condition to leave differs from items 0 to 2.
- `being-followed` 1: the scope is for pedestrians, but some items are for drivers.
- `sudden-confusion` 10: the quoted card title "Heatstroke and heat exhaustion" does not exist.
- `flood-mould` 11: "Stop the leak" does not say which leak. The same guide also speaks about gas.
- `power-line-down` 15, `wilderness-no-signal` 7, `tick-bite` 10, `meningitis` 5 and `forced-crime` 3: the English sentence has more than one possible meaning.
- `after-flood` 10, 11 and 15, `field-toilet` 5, `flood-mould` 6, `children-near-water` 7 and `lightning` 11: the distance is only in feet or yards. `hot-weather` 14 is only in degrees Fahrenheit.

## Known limits

- The label for the iPhone power-off option and the name of the Find My functions were not compared with an iPhone in Italian.
- The labels «Conserva scaricato» and «Usa solo mappe offline» were not compared with an iPhone in Italian.
- Some search phrases use a masculine or feminine speaker, as a user can type them.
- `rip-current` uses «corrente di risacca» in the title and «corrente di ritorno» in the text. Both terms are in use.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

The instructions now exclude driving in all cases, refer to wild berries explicitly and tell the reader to ask responders what to do about samples.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Step 7 now covers the possibility that another person added biometric data. Step 8 makes clear that the reader must use a safer device to secure email.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The warning covers a block of any type. The step on passwords covers both compromised passwords and reused passwords. The payment query includes transfers other than bank transfers. The previous passcode action uses the [Apple label](https://support.apple.com/it-it/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `child-blackmail`, `intimate-image-threats`, `intimate-images-shared`.
“Public services” now means services that are open to the public. The warning about captures includes screen recordings.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the waiting message, the end of the scan, the uncertain delivery and the name of the team. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/5/text` | “Elettrodomestici” narrows the restriction to household appliances and may exclude other equipment that could ignite leaking gas. | Updated the translation. |
| OpenAI | `carbon-monoxide/steps/1/text` | “Risponde poco” implies some response and can exclude an unresponsive person who is breathing normally from the positioning instruction. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/4` | The search phrase loses both the heating-season context and the specific risk of gas poisoning. | Updated the translation. |
| OpenAI | `chimney-fire/steps/2/text` | The inspection and repair requirement is tied only to reusing the stove, leaving reuse of the flue itself unclear. | Updated the translation. |
| OpenAI | `gas-leak-outside/steps/2/text` | “Svenimenti” limits collapse to fainting, which can exclude collapse without loss of consciousness. | Updated the translation. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it. The text now says to leave the area immediately without touching the controls.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check found no error.
