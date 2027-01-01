# Turkmen translation checks

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/tk.json`.

This file records how the Turkmen content was translated and checked. The files are in
`Luchina/Resources/GuideTranslations/tk/` and `translation-drafts/tk/`. The rules are in
[Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer or
native speaker read these translations.

## Scope and models

| Item | Value |
| --- | --- |
| Date of the translation and of all checks | 31 December 2026 |
| Source | English text |
| Language | Turkmen of Turkmenistan, Latin letters |
| Files | 492 of 492 guides, the interface, the search words, the test texts and a draft phrasebook |
| Translation and decisions on findings | Claude Opus 5.6 (Anthropic) |
| Language check | Claude Opus 5.6 (Anthropic), in subagents that did not write the text |
| Check by a second vendor | gpt-6.3-astra (OpenAI), high reasoning effort, `codex-cli 0.180.0` in read-only mode |

## Checks

| Part | Reader | Findings |
| --- | --- | --- |
| Glossary and card titles | Second vendor | Not counted |
| Immediate guides, `app.regions`, `app.shelter` | Second vendor | 453 |
| Other guides | Second vendor | 475 |
| Interface | Second vendor | 118 |
| Search words, terms, test texts, phrasebook | Second vendor | 115 |
| 740 guide fields that changed after the first checks | Second vendor | 24 |
| Immediate guides, `app.regions`, `app.shelter` | Subagents | 84 |
| Other guides | Subagents | 117 |
| Interface | Subagent | 54 |
| Search words, terms, test texts, phrasebook | Subagent | 40 |

The translator compared each finding with the English text before a decision. Almost all
findings were accepted.

Both models read all the rows of `language-draft.py around tk` three times, because two rows changed after
the first reading and one row changed after the second. The subagent gave 1, 0 and 0 findings. The second
vendor gave 1 finding each time, always on the sentence about cover in `suspicious-item`. The text
was corrected two times. The last finding was rejected. [reviews/tk.json](reviews/tk.json) has the
third reading.

These parts did not get a second check after their last correction:

- the corrections from the recheck of the 740 fields
- the corrections of the interface and of the search words, except the rows in `review.json`.

The search was tested with an approximate simulation of the matching rules, not with the Rust code.
It found the expected guide for 125 of 125 test queries. No build, simulator or iPhone was used.

## Main corrections

| Problem | Resolution |
| --- | --- |
| "Go for help" and "wait for help" could mean "go to give help" | The text now says to go and call for help |
| "Unless A or B" could mean that one of the two is sufficient | Both conditions now have the negation |
| «galdyryň» can mean "lift" or "leave" | Different verbs are used for the two actions |
| "While" was translated as "until" in some lines | The verb form is changed |
| "Backup power" was «ätiýaçlyk iýmit», which means "reserve food" | «Ätiýaçlyk tok çeşmesi» |
| "Upstream" and "downstream" could mean above and below the water | The text now gives the direction of the flow |
| Gloves came after the pressure on the wound | Gloves come first |
| "Plan for retaliation" could mean "plan a revenge" | The text names the other person as the one who can retaliate |
| Mail forwarding was translated as mail sending | The text now says "to another address" |
| "Bright" was translated as "light-coloured" for signals | A word for a bright colour that is easy to see |
| "Do not mix cleaners" covered only ammonia | The prohibition covers all cleaners |
| `answers.ORDINARY` had words for flu, fever and treatment | The words are removed. The words for fever and treatment are in `answers.HEALTH` |
| `search.SIGNS` did not find usual texts about suicide, a smell of gas and a person under rubble | The missing word forms are added |

## Rejected findings

| Finding | Reason |
| --- | --- |
| Use another word for the collarbone | «Ýaka süňki» is used in all guides |
| Remove "wrong", "false" and "dangerous" from `answers.DENIAL` | The English list has these words |
| Add «dem» (breath) to `search.BREATH` | It is also a usual German word, and the lists apply to all languages |
| Add «derman» (medicine) to `search.SIGNS` | "I took my medicine" is ordinary text. «Köp derman içdi» (took a lot of medicine) is thus not an urgent sign |
| `suspicious-item` 6: say that the person is out of sight, not the item | If the reader cannot see the item, the reader is out of its direct line |
| Accept only one guide for a choking or asthma query | The format has these groups of guides |

## Terms to confirm

The owner can change these terms. They were chosen by a model, and another term is possible.

- Medical: «ýaka süňki» (collarbone), «bürme (stolbnýak)» (tetanus), «harlap dem almak» (gasping),
  «suwçiçek» (chickenpox), «guduzlama» (rabies), «damar çekmesi» (convulsion).
- Immediate danger: «gös-göni howp», «gönüden-göni howp» and «häzir howp abanýan» are all used.
- Mountain and water: «lawina howa ýassygy» (avalanche airbag), «buz dyrnaklary» (crampons), «ýöretgiç»,
  «ajdarha balyk» and «daş balyk» (weever and stonefish), «kubomedýuza» (box jellyfish).
- Technical: «mesh ulgamy», «doly şifrlemek» (end-to-end encryption), «şahsy radiomaýak» (personal locator beacon),
  «retranslýator» (repeater), «inwertor», «septik», «simap şarjagazlary» (mercury beads), «sowadyjy guty» (cooler).
- Trades and objects: «elektrikçi», «fritýur», «duhowka», «göçme jaý» (mobile home).
- Pressure uses the unit symbol hPa. The symbol in Turkmen weather reports was not checked.

## Search limits

- Search folds `ä ç ö ü ý ž`, but not `ň` and `ş`. The lists have both written forms for the most important words.
- "Conscious" (`huşunda`) is similar to the words for "unconscious". The app can show an urgent sign for a conscious person.
- The simulation finds no danger sign in the test sentence about chest pain with sweating. The app can find it
  through the name of the guide. This was not proven.

## Phrasebook

The app has no Turkmen phrasebook. `translation-drafts/tk/phrasebook.json` is a draft.
The owner has not approved it. It is not in `Luchina/Resources/Phrasebook/`.

## Problems in the English source

The translation does not correct these problems.

- `older-weather` 4 and `sudden-confusion` 10 name a card, "Heatstroke and heat exhaustion", that does not exist.
- `lightning` 11 gives a distance only in yards.
- `field-toilet`, `after-flood`, `children-near-water`, `flood-mould` and `camp-site` give distances only in feet.
- `app.regions` 9 is not clear about calls to 112 from landlines in Azerbaijan.
- `debris-flow` 3 and `landslide` 3 say "on a counter", which is not a usual place for the reader.
- `marine-sting` 7 says "Do not cover or close the wound" without a reason or a limit.
- `chemical-release` 11 names the CDC without an explanation.
- `sewer-backup` 7 gives advice for Seattle only.
- `sewage-spill` 17 repeats a sentence.
- `food-dates` and `food-supply` use rules of the United Kingdom. `kitchen-cleaning` and `infant-feeding` use rules of the United States.
- `doxing` and `doxxing` are two almost equal guides.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `carbon-monoxide-prevention/steps/10/text` | "Outlets" (exhaust outlets) is translated as "çykalgalary", which means exits and is used for building exits elsewhere in this set. The instruction to keep exhaust outlets clear of dirt, snow and ice is lost. "Duýduryjy jaň etse" can also be read as the alarm phoning. the rest of the set uses "signal berse". | Updated the translation to match the English source. |
| Anthropic | `carbon-monoxide-prevention/phrase/4` | The translation omits "so no one gets gassed". Only a generic query about preparing a flat for the heating season remains, so the poisoning-prevention search intent is lost. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/terms` | The search terms omit the gas burner, grill and camper, which are distinct equipment and shelter searches. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | The wording for downwind windows and doors is unclear and can be understood as referring to windows below the generator. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/steps/1/text` | Gasping is described as infrequent convulsive breathing. This can make recognition of gasping depend on seizure-like movements. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/14` | The search substitutes confirmed carbon monoxide terminology for unspecified fumes and omits the shared home setting. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/0/text` | Suspected exposure is narrowed to the reader personally inhaling gas. Exposure of another person must also trigger evacuation. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | A general check of alarms and batteries does not clearly require a functional alarm test. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/4/text` | The prohibition on using a cooker or oven for heating is narrowed to warming oneself. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The prohibition on using a gas cooker or oven for heating is narrowed to warming oneself. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | A generic gas detector search is narrowed to a carbon monoxide detector, which detects a different hazard from a combustible gas detector. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The search substitutes a boiler for a heater. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/4` | The search loses the poisoning-prevention intent and becomes a general heating-season preparation query. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The damper is described as a small lid or cap, which can be mistaken for the chimney cap. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/4/text` | The instruction to avoid touching controls is narrowed to stove knobs, excluding other controls. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The absolute prohibition on using water is narrowed to pouring water. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/9/speech` | The spoken warning describes infrequent convulsive breathing instead of gasping, which can delay recognition of cardiac arrest. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/text` | Gasping is described as infrequent convulsive breathing, and the CPR instruction uses only the broader term for resuscitation. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/speech` | The spoken warning describes infrequent convulsive breathing instead of gasping. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | Urgent medical advice after possible exposure is restricted to carbon monoxide, although the source covers possible exposure without that restriction. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/0/text` | The prohibition names electrical sockets instead of plugs, leaving the instruction about handling plugs unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/4` | The search omits the regulator and becomes a generic hose test query. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The search loses the LPG-specific fuel type. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | The prohibition names electrical sockets instead of plugs. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/steps/2/text` | Collapse is narrowed to falling with loss of consciousness, potentially excluding collapse without confirmed unconsciousness. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/6/text` | Gasping is described as infrequent convulsive breathing, which can delay recognition of cardiac arrest. The CPR instruction also uses the broader term for resuscitation. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/6/speech` | The spoken warning describes infrequent convulsive breathing instead of gasping. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/phrase/9` | The search changes a pilot light going out to a boiler flame going out, losing the specific fault and introducing an appliance. | Corrected the search query. |
| OpenAI | `gas-smell/phrase/11` | The distinctive cabbage-like smell is lost from the search. | Corrected the search query. |
| OpenAI | `generator-safety/steps/0/text` | Suspected exposure is narrowed to the reader personally inhaling gas. Exposure of another person must also trigger evacuation. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | The translation does not clearly require functional alarm tests and describes automatic shutdown when carbon monoxide rises rather than when it reaches a high level. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/7/text` | Fuel storage is restricted only in relation to sources of fire, which does not clearly cover all ignition sources. Building openings are also described ambiguously as open areas. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/8` | The search substitutes smoke for engine exhaust, which can be present without visible smoke. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/0/text` | Suspected exposure is narrowed to the reader personally inhaling gas. Exposure of another person must also trigger evacuation. | Updated the translation to match the English source. |
| OpenAI | `light-and-heat-without-power/steps/9/text` | The prohibition on using a cooker or oven for heating is narrowed to warming oneself. | Updated the translation to match the English source. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The oxygen precaution prohibits lighting a fire but does not clearly prohibit existing flames. | Updated the translation to match the English source. |
| OpenAI | `power-cut/steps/2/text` | The prohibition on using a cooker or oven for heating is narrowed to warming oneself. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/3/text` | The flue damper is described as a small cap or lid, which can be mistaken for the chimney cap. | Updated the translation to match the English source. |
| OpenAI | `sudden-confusion/steps/1/speech` | The spoken warning describes infrequent convulsive breathing instead of gasping, which can delay recognition of cardiac arrest. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/1/text` | The instruction does not identify the damper clearly. The word for a small lid can refer to another stove component. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/2/text` | The monthly instruction only says to check both alarm types and does not clearly require testing that they work. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/4/text` | The chimney damper is described as a small cap or lid. Confusing these components makes the opening and closing instructions unsafe. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/6/text` | The final instruction refers to an unspecified small lid immediately after discussing stove doors. This obscures which component must remain open. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/phrase/1` | The search refers to a pipe cap rather than the adjustable flue damper. | Corrected the search query. |
| OpenAI | `gas-cylinder/steps/0/text` | The word “şyşlama” does not clearly convey the hissing sound that must be reported to responders. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/8` | The translation drops the power-generation function and refers to any petrol-powered device. | Corrected the search query. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the formal address, the instruction to take cover without furniture, and the verb for safe movement. The last wording corrections had no second check.
