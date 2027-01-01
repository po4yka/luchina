# Uzbek guide translation

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This record is for the 492 files in `Luchina/Resources/GuideTranslations/uz/` and the draft in `translation-drafts/uz/`. The text is in the Latin script, for Uzbekistan. The rules are in [Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer, translator or native speaker read this text.

## Models and dates

| Work | Model | Date |
| --- | --- | --- |
| Translation, first check against the English text, and corrections | Claude Opus 5.6 (`claude-opus-5-6`), with subagents, at most two at a time | 2026-12-31 |
| Second check, from a different vendor | OpenAI `gpt-6.3-astra` through Codex CLI 0.180.0, in read-only mode | 2026-12-31 |

The second model received the English text and the Uzbek text. It did not receive the opinion of the first model.

## Glossary

| English | Uzbek |
| --- | --- |
| CPR | yurak-o‘pka reanimatsiyasi, then reanimatsiya |
| rescue breaths | sun’iy nafas |
| chest compressions | ko‘krakni bosish |
| AED, shock, pads | avtomatik defibrillyator (AED), razryad, elektrodlar |
| gasping | og‘iz ochib uzuq-yuluq havo yutish |
| choking | tiqilib qolish |
| tourniquet | jgut |
| seizure | tutqanoq |
| stroke | insult |
| carbon monoxide | is gazi |
| fumes | zararli gaz va bug‘lar |
| operator, dispatcher | dispetcher |
| emergency number, emergency services | favqulodda raqam, favqulodda xizmatlar |
| emergency department | kasalxonaning shoshilinch yordam bo‘limi |
| avalanche, landslide | qor ko‘chkisi, ko‘chki |
| card, guide | karta, qo‘llanma |
| household, section “Family” | xonadon, Oila |

The letters oʻ and gʻ always use the character `‘` (U+2018), the same as `Phrasebook/uz.json`. All other apostrophes use `’` (U+2019).

## Scope of the second check

This section is about the first translation. The second model read all 457 guide files of that version. This number includes the 207 guides with `"urgency": "immediate"`, `app.regions` and `app.shelter`. It also read the catalogs `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`, and the search words of the draft.

## Results of the second check

The numbers are the severities that the second model gave.

| Text | High | Medium | Low |
| --- | --- | --- | --- |
| Immediate guides, `app.regions`, `app.shelter` | 291 | 144 | 12 |
| Other guides | 184 | 132 | 20 |
| `Visualizations` | 48 | 56 | 10 |
| `Localizable` | 1 | 10 | 3 |
| `Quake`, `Notice`, `Container` | 0 | 1 | 4 |
| Search words | 72 | 21 | 0 |
| Recheck 1: corrected steps of the immediate guides (372 steps) | 48 | 28 | 7 |
| Recheck 2: the next corrected steps (423 steps) | 38 | 32 | 4 |
| Recheck 3: the last corrected steps (87 steps) | 5 | 12 | 6 |

The first model compared each finding with the English text and then decided. Most findings caused a correction. A correction does not always use the words that the second model proposed. The table "Findings without a correction" gives the groups that did not cause a correction.

## Update with the new guides from `main`

This update has 35 new guides about food and digital safety, 35 changed guides, 312 interface strings, the search terms of 44 guides and the sentence "There is smoke in my kitchen". The same two models did the work on 2026-12-31.

- The second model read all the new guides, all the changed texts of the changed guides, the 312 strings and the search terms of the 44 guides. This includes the new immediate guides `botulism` and `wild-food` and the changed immediate guide `forced-unlock`. In the immediate guide `battery-warning` only the search phrases changed.
- The first model looked for prohibitions in lists of verbs in all 492 files. Uzbek puts the negation on each verb, and the text does this. The risk was in sentences with one verb form that has no negation of its own, for example "look for the leak, do not delay". These sentences are now in a clear form in `gas-smell`, `flash-flood`, `forced-crime`, `forced-unlock`, `unlawful-confinement`, `separated-hiker`, `nuclear-blast`, `rip-current`, `drought`, `travel-food`, `mercury-spill`, `tick-bite`, `abuse-warning-signs` and `app.shelter`. The second model read each of these corrections.

| Text | High | Medium | Low |
| --- | --- | --- | --- |
| New and changed guides and the corrected prohibitions (532 texts) | 35 | 37 | 17 |
| Interface strings (312) | 3 | 6 | 3 |
| Search terms (44 guides) | 1 | 1 | 0 |
| Recheck of the corrections (95 steps and 12 strings) | 6 | 4 | 3 |

| Subject | Correction in the update |
| --- | --- |
| Private way back into an account | «O‘zingizga ma’lum» means "known to you". The text now says that only the user can use the method. |
| Infant formula | The text now says not to dilute the formula, and not only to add no water. |
| Opened or prepared formula in a fridge without power | The time limit and the temperature limit are now two separate sentences. |
| Frozen packs | The text now says «muzlatilgan sovituvchi paketlar», because «paket» alone can mean a bag. |
| Bleach | «Hidsiz» means "without a smell". The text now says that the bleach has no added fragrance. |

One proposal had no correction: the button group "My updates" is «Mening xabarlarim» in the app, so the guide `trusted-iphones` uses the same words.

## Language check with subagents

This check took place on 2026-12-31, after the update. The subagents (`claude-opus-5-6`) did not write the text and only read it. They read all 492 guide files, all interface strings, all search words and the test texts. The first model compared each finding with the English text before a change. The second model then read the corrections.

| Reader and text | High | Medium | Low |
| --- | --- | --- | --- |
| Subagents: immediate guides, `app.regions`, `app.shelter` | 0 | 11 | 37 |
| Subagents: other guides | 2 | 11 | 35 |
| Subagents: interface strings | 0 | 11 | 34 |
| Subagents: search words and test texts | 17 | 22 | 11 |
| Second model: corrections, first reading (160 steps, 81 strings) | 18 | 11 | 1 |
| Second model: corrections, second reading | 6 | 3 | 0 |
| Second model: corrections, third reading (6 texts) | 1 | 2 | 0 |
| Second model: search words after the corrections | 24 | 4 | 0 |

The 34 texts near the steps have their own record in [review.json](reviews/uz.json). Two vendors read all 34 rows of the final text.

| Important correction | Problem before |
| --- | --- |
| `infant-feeding` 7: the time limit for opened formula | The condition could be read as "if it is not {off} hours or more". |
| `insulin-outage` 0: the pump loses its power | A user could think that no call is necessary while the pump runs on backup power. |
| `tourniquet` 0 and 1: failed pressure is a condition | Training alone could look like a sufficient reason for a tourniquet. |
| `sewage-spill` 7 and 10: never mix cleaners | The prohibition was only about ammonia. |
| `child-fever` 11: the limits for ibuprofen | "Without medical advice" could apply to all the exclusions and not only to asthma. |
| `suspicious-item`: get out of sight before a call | The text said that the item must be out of sight. |
| `answers.HEALTH` | The words for an injection, a syrup, a capsule and many forms of "medicine" were missing. German "ich" was equal to an Uzbek word. |
| `answers.DENIAL` | The list now has the negative imperatives that the guides use. |
| `search.SIGNS`, `search.STATES`, `search.BLOOD` | Usual forms were missing for a fire, an overdose, a detergent, a wish to die and a hanging. Ordinary questions about a doorbell or blood pressure looked like an emergency. |

These findings had no correction:

- «Tiqilib qoldi» (choking) also means "stuck". «O‘lgim kelyapti» (I want to die) is equal to «olgim kelyapti» (I want to buy) without the apostrophe. «Bosib» (run over), «zinadan tushib» (down the stairs), «tug‘ruq» (birth) and «gaz» with a room can also be in ordinary questions. A false alarm is better than a missed emergency.
- `sudden-confusion` keeps the names of two cards, because one card with both names does not exist.
- `insulin-outage` 0 keeps «zaxira quvvatda ishlayotgan bo‘lsa ham». The two models did not agree, and this text asks for a call in both cases.
- `avalanche` keeps the short explanation of the word "transceiver", because the Uzbek word is not well known.

## Checks that did not take place

- The second model did not read the last changes to the search words and the last wording of `infant-feeding` 11 to 14.
- The item texts in `Luchina/Resources/Checklists.json` are only in English and Russian. The draft has no place for them.

- The second model did not read the corrections that came after recheck 3. These corrections are in steps of `unresponsive`, `severe-bleeding`, `child-fever`, `after-drowning`, `broken-bone`, `radiation-emergency` and some other guides. The CPR conditions use the wording that the second model proposed, with small changes.
- The second model did not read the corrections in the draft catalogs and in the search words a second time.
- In the update, the second model did not read the last corrections after the recheck. Most of them use the wording that the second model proposed. They are in `botulism`, `food-poisoning`, `forced-unlock`, `lost-phone`, `hidden-camera`, `hidden-tracker`, `kitchen-cleaning`, `thawed-food`, `unsafe-cans` and in one string of `Departure`.
- The second model did not read the new search phrases of the guides or the new sentence.
- `phrasebook.json` did not change, and this work did not check it.
- No app build, simulator or iPhone showed this text. No person listened to the speech.
- No doctor, rescuer, lawyer, translator or native speaker read the text.

## Main corrections

| Subject | Correction |
| --- | --- |
| Conditions with "unless" | "Stay, unless A or B" could read as "stay if one of the two is absent". The text now gives the two cases in two sentences (`radiation-emergency`). |
| Chest compressions | "Start compressions" now always says «ko‘krakni bosishni boshlang». The word «bosish» alone means only "to press". |
| Who must not notice | «Politsiyaga sezdirmasdan» can mean "without the police noticing". The text now says that the person who makes the demand must not notice. |
| Evacuate | «Evakuatsiya qiling» can mean "evacuate other persons". Instructions to the reader now say «chiqib keting». |
| Warm door | «Issiq» means "hot". The text now says «hatto biroz iliq». |
| Infant airway | The text now says to tilt the head of the infant only slightly. |
| Overdose | The text now includes medicines and other substances, and not only medicines that a person swallows. |
| Smoke | «Pastda turing» can mean "stand below". The text now says to keep the body low. |
| Seizure | The text now says to measure how long the seizure lasts, and not to mark its time. |
| Tsunami | A vertical evacuation site is not always a building. The condition "if safe" now includes the way to the shore. |
| Mines | The text now says to go away along the known safe route, and not away from that route. |
| Snow squall | «Qor quyuni» means a snow whirlwind. The text now says «to‘satdan kuchli qor bo‘roni». |

## Findings without a correction

| Reason | Example |
| --- | --- |
| The proposal used a card that does not exist. | “Heatstroke and heat exhaustion” (`sudden-confusion`). The Uzbek text names the two real cards. |
| Two proposals disagreed. The text keeps the safer meaning. | A device that the person "never could access", and not only "never accessed" (`partner-stalking`) |
| The word is correct in Uzbek. | «Momaqaldiroq» for a thunderstorm |
| The full term is in the text before the short heading. | «Defibrillyator» without "AED" in the headings of `hypothermia` |
| The word is a common search word in other languages. | «it» (dog) is not in the list of animals, because it is an English word. Forms such as «itim» are in the list. |

## Search words

- `words.json` and `terms.json` use the ASCII apostrophe. The function `words()` in `Core/src/search.rs` removes `'`, `’`, `ʼ`, the grave accent and `´` in a word. But `‘` (U+2018) divides the word, and `ʻ` (U+02BB) stays as a letter. The integration must make the two characters equal to the other apostrophes.
- `fold()` has no rules for the Cyrillic letters ў, қ, ғ and ҳ. Cyrillic «ж» becomes "z", but Latin "j" becomes "i". Cyrillic «ё» becomes "e", but Latin "yo" becomes "io". Thus, a query in Cyrillic does not find the Latin word. The word lists contain the most important Cyrillic forms.
- Without the apostrophe, some words are equal: «o‘lish» (to die) and «olish» (to take), «o‘lgim» and «olgim», «o‘t» (fire, grass) and «ot» (horse).
- «El», «ich», «is», «it» and «ot» are also words in the stop lists of other languages.
- Risky words that have more than one meaning: «ko‘chki» (landslide or avalanche), «quyun» (whirlwind or tornado), «signal» (alarm, horn or mobile signal), «bosdi» (pressed, ran over or flooded), «tushdi» (fell or got off), «jonim» (my life or my dear).

### Lists that keep a warning in a generated answer

This update of 2026-12-31 adds `answers.ORDINARY`, `answers.CAVEAT`, `answers.DENIAL`, `answers.NEXT`, `answers.THIS`, `answers.ABBREVIATIONS` and `search.HERE`, and the words for "kitchen" in the smoke pair of `search.SIGNS`.

- `answers.ORDINARY` comes from a comparison of 16,141 written forms in the Uzbek guides, strings and phrasebook with the health words. A script outside the repository repeated the rules of `search.rs` for this comparison. The Rust code did not run with these lists.
- Uzbek puts the negation on the verb, so `answers.DENIAL` cannot have all forms. The list has 83 words. A sentence with a different negative verb and without «hech», «emas» or «yo‘q» has no word of denial.
- «Man» (forbidden, in «man etiladi») is not in the list, because it is an English word.
- «Faqat» (only) is in `answers.CAVEAT`. It can keep more text than necessary, but it does not lose a condition.
- «Hech» is also in «hech bo‘lmasa» (at least). «Yo‘q» without the apostrophe is equal to «yoq» (turn on). «Aks» alone can mean "reflection". These errors only make an answer more careful.
- «Vil» is also a Ukrainian word form, «asta», «pasti» and «tartar» are also Italian words, and «kanal» is a word of four other languages. Their other meanings are also not about health.
- The second model read the seven lists before the last changes and gave 24 findings: 11 high, 11 medium and 2 low. The changes add or remove words that it proposed, but some proposals had no change, for example the pronoun «u» and «man etiladi». It did not read the final lists again.
- The search for "stop" and "avoid" before a list found no sentence that tells the reader to stop a necessary action. Only a space before a comma in `battery-warning` changed.

## Doubts about the English text

The English text did not change. The Uzbek text follows it, unless the table gives an exception.

| Guide | Doubt |
| --- | --- |
| `sudden-confusion`, `older-weather` | The text names the card “Heatstroke and heat exhaustion”. This card does not exist. The Uzbek text names two cards. |
| `sewer-backup` | The text names Seattle. |
| `local-outage` | One sentence is only for Georgia. |
| `wilderness-no-signal` | "Never leave someone with suspected hypothermia alone" and the exception for a sole companion can conflict. |
| `smoke-inhalation`, `unresponsive`, `recovery-position` | The rules for continuous compressions and for 30 to 2 are dense and hard to follow. |
| `clothes-on-fire` | The CPR text does not mention rescue breaths. |
| `evacuation-plan` | The value for half a tank shows as 0.5. |
| `camp-site`, `children-near-water`, `after-flood`, `field-toilet`, `flood-mould`, `generator-fuel`, `unsafe-cans`, `lightning` | Some distances or altitudes are only in feet or yards. |
| `medicine-shortage`, `infant-feeding`, `intimate-image-threats`, `road-breakdown`, `pet-lost`, `tick-bite`, `snake-bite`, `marine-sting`, `marine-injury` | Some steps are only for the United States, the United Kingdom, Russia or Australia. |
| `water-supply` | It is not clear if "outage" is about water or power. |
| `no-running-water`, `older-fall`, `dislocation`, `power-line-down`, `radiation-emergency` | One step can be read in two ways. |
| `finger-injury` | The names of the cards are not exact. |
| `sewage-spill` | One step repeats the instruction about a flooded motor. |
| `food-dates`, `leftovers`, `cooking-temperatures`, `food-supply` | Some limits and labels are only for the United Kingdom or the United States. The labels "use by" and "best before" are not used in Uzbekistan. |
| `unsafe-cans` | One step names traditional Alaska Native foods. |
| `radio-procedure` | “M as in Mike” does not work in Uzbek. The Uzbek text uses «Malika so‘zidagi M». |

## Open doubts about the Uzbek text

- The text gives Apple names in English with a short explanation. They are not checked on an iPhone.
- No person checked the layout, the plural forms on the screen or the speech of the Uzbek text in the app.
- These technical words are borrowed or not common, and a specialist can prefer other words: «transiver», «zond», «qor karnizi», «ko‘chki havo yostig‘i», «muz bigizlari», «portugal kemachasi», «kub meduza», «dengiz ajdarchasi», «vityajka», «shchit», «avtoklav», «subkod», «yuritma turi», «bivuak xaltasi», «himoya orderi», «ko‘chma uy», «mesh-tarmoq».
- «Bilakuzuk bo‘g‘imi» (wrist), «chanoq-son bo‘g‘imi» (hip joint) and «inqillab nafas olish» (grunting) are clear to a doctor, but a reader can need more time.
- «Pastroq darajadagi tsunami xabarnomasi» translates "tsunami advisory". This wording is not compared with an official Uzbek term.
- «Aralashma» translates "infant formula". It is a general word, so the text adds «chaqaloq» where the meaning is not clear.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `camping-carbon-monoxide/phrase/5` | Search intent is distorted. Without punctuation, "kecha sovuq cho‘g‘ni" reads as "yesterday ... cold embers", not "cold night, can I bring the coals inside". "Kecha" usually means "yesterday", and "sovuq" attaches to "cho‘g‘", so the query seems to be about cold coals. | Corrected the search query. |
| OpenAI | `after-earthquake/steps/5/text` | The restriction on appliances is narrowed to electrical appliances, excluding gas appliances. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/terms` | The explicit CO abbreviation is missing, which can prevent searches using the chemical abbreviation from matching. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/10` | The wording says that two things are visible without clearly expressing double vision. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/14` | The search phrase narrows unspecified fumes to carbon monoxide, losing the original uncertainty about the source. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/20` | The translation specifies a gas lamp although the source does not identify the lantern fuel, and the flu-like symptoms are unclear. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/0/text` | The suspected exposure trigger uses generic gas wording that can be understood as a fuel gas leak instead of carbon monoxide exposure. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/4/text` | The prohibition on touching controls is narrowed to stove screws or knobs, leaving other controls unclear. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The absolute prohibition on using water is expressed only as a prohibition on splashing or spraying water. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The requirement for urgent medical advice after possible exposure is restricted to carbon monoxide, although the source covers possible exposure generally. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The LPG abbreviation is missing from the search terms, and an explosion term has been introduced without a corresponding source term. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/0/text` | The source prohibits using plugs, but the translation names sockets only. The prohibition on connecting or disconnecting plugs is unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase loses the specific LPG cylinder reference. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | The source prohibits using plugs, but the translation names sockets only. The prohibition on connecting or disconnecting plugs is unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder-safety/steps/1/text` | The requirement to keep cylinders away from drains is narrowed to wastewater wells, excluding other drain openings. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder-safety/steps/3/text` | The translation adds an absolute instruction to travel without stopping. The source requires going directly to the destination and does not prohibit necessary stops. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/phrase/9` | The translation describes a boiler wick going out instead of a pilot flame and introduces a specific appliance absent from the source. | Corrected the search query. |
| OpenAI | `generator-safety/steps/0/text` | The suspected exposure trigger uses generic gas wording that can be understood as a fuel gas leak instead of carbon monoxide exposure. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | Automatic shutdown is described as occurring when carbon monoxide levels increase, which implies any increase rather than a high concentration. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/8` | The search phrase changes exhaust gases to smoke and places the engine itself near the window. Exhaust can be present without visible smoke. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/0/text` | The suspected exposure trigger uses generic gas wording that can be understood as a fuel gas leak instead of carbon monoxide exposure. | Updated the translation to match the English source. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The blanket prohibition on flames when oxygen is in use is narrowed to lighting a fire, leaving existing flames unaddressed. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/0/text` | The final medical advice instruction refers to generic gas exposure, which can obscure the carbon monoxide hazard from a wood stove. | Updated the translation to match the English source. |
| Anthropic | `gas-cylinder-safety/steps/3/text` | "Go directly to your destination" is rendered as "To‘g‘ri manzilga boring", which reads most naturally as "go to the correct address", so the instruction to travel directly is lost. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the instruction to take cover without furniture and the verb for safe movement. The last wording corrections had no second check.
