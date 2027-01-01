# French guide translations: check record

This file records how the French guide text was made and checked. It is a record of model checks. It is not a professional review and not a human review. No doctor, rescuer, lawyer or native speaker read this text.

## Scope

- The folder [fr](../../Luchina/Resources/GuideTranslations/fr/) has one file for each of the 457 IDs. The IDs include `app.regions`, `app.shelter` and `call.birth`.
- The translation is from English. The Russian text was used to resolve ambiguous English.
- `call.birth` has only search phrases. It has no instructions to check.

## Models

| Work | Model | Vendor | Date |
| --- | --- | --- | --- |
| Translation and first comparison with English | Claude Opus 5.6 and its subagents | Anthropic | 2026-12-31 |
| Second-vendor check | `gpt-6.3-astra` through `codex-cli` 0.180.0, read-only sandbox | OpenAI | 2026-12-31 |

The second model received the English and French lines side by side. It did not see the Russian text, the explanations of the translator or the app. It did not receive the search phrases or the lines where the speech is the same as the text.

## Coverage and findings

| Pass | Cards | High | Medium | Low |
| --- | --- | --- | --- | --- |
| First pass, `immediate` guides, `app.regions` and `app.shelter` | 209 | 96 | 240 | 37 |
| First pass, all other cards with text | 215 | 57 | 251 | 58 |
| Second pass, only the lines that changed after the first pass | 300 | 22 | 111 | 15 |
| Third pass, only the changed lines of `immediate` guides, `app.regions` and `app.shelter` | 69 | 18 | 31 | 1 |
| First pass, 32 new guides about communication | 32 | 2 | 20 | 7 |
| Fourth pass, only the lines of `immediate` guides that changed after the third pass | 33 | 12 | 7 | 1 |
| Fifth pass, only the lines that changed after the fourth pass | 13 | 7 | 1 | 2 |
| Sixth pass, only the lines that changed after the fifth pass | 4 | 0 | 0 | 0 |

The first pass covered all 207 `immediate` guides, `app.regions` and `app.shelter`. The severity is the opinion of the checking model. One defect in a sentence that several cards use is counted for each card.

Each finding was compared with the English line before a change. Most findings were accepted, often with different French words. The passes after the third pass continued until a pass had no findings. All lines of the `immediate` guides that changed after a finding were thus checked again by the second model. In the other cards, the changes after the second pass, and the changes in the 32 new guides, were compared with English by the translating model only. The new guides have the urgency `soon` or `plan`.

## Main types of defects and their resolution

| Type | Example card | Resolution |
| --- | --- | --- |
| The words for gasps were not clear or named another sound | `after-drowning`, `cpr-adult` | «inspirations brusques et irrégulières (gasps)» |
| “Get someone to call” could mean “have a person called” | `cpr-child`, `unresponsive` | «demandez à quelqu’un d’appeler» |
| “Or” became “and” or “neither … nor” | `unresponsive`, `tsunami` | «sans téléphone ou sans réseau», «ou dans une zone de tsunami» |
| A condition was lost or too narrow | `strong-wind`, `wildfire-near-home`, `power-line-down` | The full condition was put back |
| A rule for adult defibrillator pads applied only if there were no other pads | `cpr-child`, `lightning-strike`, `hypothermia` | «et que vous utilisez des électrodes pour adulte» |
| “Otherwise” before the ratio of compressions and breaths could apply to an untrained reader | `clothes-on-fire`, `smoke-inhalation` | «si vous n’êtes pas formé aux insufflations, appuyez sans interruption. Dans les autres cas, alternez …» |
| “Cover the mouth” did not say with what | `after-drowning`, `marine-injury` | «avec votre bouche», «avec la vôtre» |
| “Otherwise” pointed to the wrong condition for a neck injury | `marine-injury`, `after-drowning`, `cpr-child` | «Si vous ne soupçonnez pas de blessure au cou», «Sans plongeon ni blessure possible au cou» |
| “Alert” became only “conscious” | `snake-bite`, `abdominal-injury` | «bien éveillée» |
| “Crawl low” lost the word “low” | `stairwell-smoke`, `home-fire` | «à quatre pattes, près du sol, sous la fumée» |
| A sealed bag inside a second sealed bag was not clear | `chemical-decontamination`, `chemical-indoors` | Two separate sentences |
| “Plugs” became sockets | `medical-devices-without-power` | «fiches électriques» |
| “Wildfire” became only a forest fire | `campfire`, `campfire-out` | «feu de forêt ou de végétation» |
| “Turn off power” could mean the power of the building | `communication-power`, `spare-phone` | «Débranchez l’appareil» |
| Grammar and spacing errors | `face-injury`, `water-restored`, `cpr-child` | Corrected |

Some card titles changed after findings, for example `crash-occupant`, `hot-car` and `help-someone-abused`. All references to these titles were changed at the same time.

## Findings that were not adopted

| Card | Finding | Reason |
| --- | --- | --- |
| `sudden-confusion`, `older-weather` | One reference to “Heatstroke and heat exhaustion” became two references | No card has that title. The French text names the two real cards. |
| `low-blood-sugar` | Change «et si du glucagon est disponible» to «ou» | The reader must tell the dispatcher both facts: alcohol and available glucagon. |
| `no-running-water` | Use «lait infantile» | «préparation pour nourrisson» is correct and is used in all cards. |
| `child-danger`, `child-fever`, `sepsis` | Add «à l’expiration» to the grunting sign | The English text does not have this limit. |
| `child-dehydration` | Add «à la pression» to the rash sign | The English text does not have these words in this line. |
| `heat-exhaustion` | Address the ill person and not the helper | The other steps of the card speak to a helper. |
| `separated-hiker` | Remove «du groupe» from the title | The card is for a group that lost one person. |
| `smoke-inhalation` | Remove «irrégulières» from the words for gasps | All cards use the same words, and the term «gasps» follows them. |
| `avalanche` | Use «secours» for the people who search | The instruction is for all persons who search, not only for the professional teams. |
| `whiteout` | Use a plural verb after «ou» | The singular verb is correct French. |

In some lines, two passes asked for opposite changes, for example in `difficulty-breathing` and `drowning-symptoms`. The English line decided the final text.

## Open points in the French text

- `safer-water` gives drops for bleach of the strength in the English text. Household bleach in France is often weaker. The card tells the reader to use only the stated strength.
- `after-sexual-assault` and `assault-medical-follow-up` add the French abbreviation TPE to the name of the treatment after HIV exposure.
- The names of Apple settings in `hidden-tracker`, `stolen-phone`, `offline-phone` and `offline-file-transfer` were compared with the French text of macOS on 2026-12-31. No match was found for «Notifications de suivi» and for the eSIM transfer. Compare these two names with an iPhone in French.
- `nearby-messengers` quotes the Briar command «Se connecter via Bluetooth». The French manual of Briar does not show this name. Compare it with the app.
- `snake-bite` quotes the name of the bandage section. The interface has no French string for this name. Compare it with the screen.
- `dehydration`, `evacuation-plan` and `wildfire-preparation` have decimal values. The app must show a decimal comma in French.
- The text addresses the reader with «vous» and uses the masculine form where French needs a gender.

## Points in the English source

These points were not changed. The source text is not in the scope of a translation.

- `clothes-on-fire`: the instruction about rescue breaths is ambiguous in lines 12 to 14.
- `sudden-confusion` and `older-weather`: the card “Heatstroke and heat exhaustion” does not exist.
- `after-flood`, `flood-mould`, `field-toilet`, `generator-fuel`, `light-and-heat-without-power` and `power-cut` give some distances only in feet. `lightning` gives one distance only in yards. `camp-site` mixes feet and metres.
- `after-earthquake`, `after-assault`, `animal-bite` and `food-supply` contain rules for one country.
- `chemical-release` lists signs and then says not to wait for symptoms.
- `sewage-spill` repeats an instruction in line 17.
- The meaning is not clear in `avalanche` line 8, `after-drowning` line 10 and `outage-plan` line 5.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

The wild-food keywords named one genus. The corrected search terms cover poisonous mushrooms in general.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Steps 8 and 9 now specify email to prevent confusion with chat or voicemail.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The passcode menu now names both biometric options. The bank query specifies the PIN. The instruction gives the time of the action outside the button name. The previous passcode action uses the [Apple label](https://support.apple.com/fr-fr/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `phone-surveillance`.
The eSIM text no longer gives the carrier a duty.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the range, the choice of the user, the relay wording, the uncertain delivery and one search phrase. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `camping-carbon-monoxide/steps/3/text` | Scope narrowed: 'Keep fumes out of tents...' covers fumes from all the listed equipment (stoves, heaters, lamps, barbecues, generators). 'Gaz d’échappement' means engine exhaust, so the instruction reads as generator-only. | Updated the translation. |
| OpenAI | `camping-carbon-monoxide/phrase/6` | The translation says the friend is not waking up but omits the failed attempt to wake them, an important sign of unresponsiveness. | Updated the translation. |
| OpenAI | `carbon-monoxide/phrase/5` | Unusual drowsiness is translated as abnormal sleeping, which changes the symptom and excludes people or animals who are still awake. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The French prohibition refers to cooking inside a stove, leaving cooking on its surface unclear. It also broadens oil heaters and lamps to all liquid-fuel equipment. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/8` | The specific LPG search term is lost in the generic reference to gas. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/11` | The translation omits the gas tank as the suspected source of the smell, losing the cylinder-specific search intent. | Updated the translation. |
| OpenAI | `generator-safety/phrase/8` | The translation omits petrol as the generator’s fuel, losing a specific search detail. | Updated the translation. |
| OpenAI | `stove-season-preparation/terms` | The explicit chimney search term is missing. The French terms cover chimney sweeping but omit the chimney itself. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/11` | The term for a cylinder excluded a fixed tank. | Used the term for a gas tank and made the plan to cook imminent. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it. The displayed and spoken instructions now cover gasping without a frequency limit.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check removed a repeated phrase about the removal of dry chemicals. The last wording corrections had no second check.
