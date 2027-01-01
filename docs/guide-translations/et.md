# Estonian guide translations: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/et.json`.

This file records how the Estonian translation was made and checked.
The guides are in `Luchina/Resources/GuideTranslations/et/`. The strings, the search words
and the phrasebook are in `translation-drafts/et/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Estonian text with the English text. It did not check if the advice is correct for Estonia.

## Method

1. The titles of all cards and a glossary came first. The titles are unique.
2. Claude Opus 5.6 (`claude-opus-5-6`) wrote all 457 guide files and all files of the draft on
   2026-12-31. The main session and at most two subagents at a time did the work. A script only
   assembled the JSON files. No translation service was used.
3. The same model compared the translations with the English text again. The main session compared
   the guides that are not immediate. The subagents compared the guides that they wrote.
4. A model from a second vendor compared the 207 guides with `"urgency": "immediate"`,
   `app.regions`, `app.shelter`, five string catalogs, the words of the draft and the phrasebook
   with the English text.
5. `python3 scripts/guide-translations.py check et` examined the format, the values and the
   completeness. `python3 scripts/language-draft.py check et` did the same for the draft.

The 248 guides that are not immediate did not get the full check from the second vendor.
Later, subagents read all guides. Refer to "Language check with subagents".

## Glossary

| English | Estonian |
| --- | --- |
| Urgent, Now (sections) | Hädaolukord, Praegu |
| guide, card | juhis |
| meeting point, contact time, check-in | kohtumispaik, ühendusaeg, ühendusevõtt |
| receipt, acknowledgement | kättesaamisteade, teadmiseks võtmine |
| Connect nearby, Phrasebook | Lähiühendus, Vestmik |
| CPR, compressions, rescue breaths | elustamine, rindkere surumine, sissepuhumised |
| heel of the hand | käekand (peopesa randmepoolne osa) |
| breastbone, pads | rinnak, elektroodid |
| gasping, ineffective cough | õhu ahmimine, ebatõhus köha |
| recovery position | stabiilne küliliasend |
| tourniquet | žgutt |
| dispatcher | hädaabikõne vastuvõtja |
| thermal burn | kuumuspõletus |
| clammy, alert | külmhigine, täie teadvuse juures |
| ribs | ribid |
| evacuation shelter | evakuatsioonikoht |
| float | hõljuma |
| abnormal or uncertain breathing | hingamine on ebanormaalne või tekitab kahtlust |
| fumes, embers | gaasid ja aurud, hõõguvad söed |
| rip current | rannast eemale kandev hoovus |
| beacon, avalanche transceiver | hädasaatja, laviinipiiper |
| ground floor | esimene korrus |
| sexual assault centre | seksuaalvägivalla kriisiabikeskus |
| domestic abuse service | lähisuhtevägivalla ohvrite tugiteenus |

The form of address is „sina“. The plural is for actions of a group. The phrasebook uses „teie“.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Scope of the guides | 209 of 209 IDs, in 20 packets. Each packet ended with a list of the compared IDs. |
| Findings in the guides | 532: 236 high, 222 medium, 74 low |
| Findings in the strings | `Visualizations` 108, `Localizable` 7, `Notice` 1, `Container` 1, `Quake` 0 |
| Findings in the words, the sentences, the queries and the phrasebook | 104: 45 high, 56 medium, 3 low |

The other string catalogs did not get this check. Each finding was compared with the English text.
Most findings were accepted and corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Never go back, fight the fire or open the bonnet" had the form „ära X, Y ega Z“, in which Y reads as an order | Corrected to „ära X, ära Y ega Z“. A search found and corrected the same form in the other guides. |
| Lists of danger signs had a form that needs all signs together | Corrected to separate conditions |
| "Unsure" had no object and could apply to a different condition | Corrected to „või sa pole hingamises kindel“ |
| "Keep the neck aligned" did not say with what | Corrected to „pea, kael ja keha ühel joonel“ |
| "In one piece" read as "not broken" | Corrected to „nii, et pea, kael ja keha liiguvad koos“ |
| "Uppunu" means a dead person | Corrected to „uppumisohver“ or „inimene, kes oli uppumas“ |
| "Smoke or fumes" needed gases and vapours together | Corrected to „suitsu, gaase või aure“ |
| "Little to burn" read as "little burns now", and "nonburning car" as "fireproof car" | Corrected to „vähe põlevmaterjali“ and „auto, mis ei põle“ |
| "Embers" were "sparks" | Corrected to „hõõguvad söed“ |
| "Mobile home" was only a caravan | Corrected to „haagissuvila või teisaldatav maja“ in the storm and shelter guides |
| "Change floors" read as "go to the second floor" | Corrected to „korrust vahetada“ |
| "Choking" in the pet guide depended on the object, not on the blocked airway | Corrected to „kui hingamisteed on ikka suletud“ |
| "Swollen throat" was only the larynx | Corrected to „kurk“ |
| Grammar errors in lists, wrong cases, unclear pronouns | Corrected in each location |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use the singular in place of „kogunege“, „leppige kokku“ and similar forms | The whole group does the action. |
| „Lööve, mis vajutamisel ei kao“ must be "does not fade" | It is the usual wording of the glass test in Estonian, and the sign is the same. |
| `sudden-confusion` must name one card "Heatstroke and heat exhaustion" | This card does not exist. The text names „Kuumarabandus“ and „Kuumakurnatus“. |
| "Tsunami advisory" is not „nõrgem tsunamiteade“ | The word shows that the level is lower than a warning. The instruction is the same. |
| Some test queries are ambiguous | A short query of a frightened person can have more than one meaning. The guide in the file is one of the correct answers. |

## Second pass

After the corrections, the same model with the same settings compared the guides again on 2026-12-31.
This pass asked only for defects of high severity.

| Scope | High findings | Resolution |
| --- | --- | --- |
| All 209 IDs of the first pass, in 13 packets | 13 | All accepted and corrected |
| `Visualizations`, all 1490 texts | 0 | None |
| Words, sentences, queries and phrasebook | 29 | 7 accepted in full or in part, 22 rejected |
| 11 guides that changed last | 1 (`crush-injury`, condition for a tourniquet) | Accepted and corrected |
| `crush-injury` and the changed words after that | 2, both about the words | Rejected |

Accepted findings in the words:

| Finding | Resolution |
| --- | --- |
| Common phrases for stopped breathing and a stopped heart were missing | Added to `GuideSearch.absentBreathing` and to the terms of `cpr-adult` |
| „põlema“ was missing in the words of a fire | Added |
| „tahan endalt elu võtta“ was not a sign of a wish to die | „endalt“ added to the pair |
| „mind rööviti“ also means "I was robbed" (two findings) | The phrase and the query are now „mind võeti pantvangi“ |
| „kägistab“ is an attack that occurs now | Moved from `after-strangulation` to `under-attack` and `violence-at-home-now` |

Rejected findings in the words:

| Finding | Reason |
| --- | --- |
| Queries such as „laps kukkus“, „noahoop“, „mesilane nõelas“, „läks kurku“, „mind lüüakse“ expect a different guide | The German and English parts of the fixture expect the same guides. |
| „väikelaps“, „nädal“, „telefon“, „teadvusel“ and "pulse" are in the wrong list | The lists in the code have the same words for the other languages. |
| „põleb“, „lõi“, „tappa“ and „võttis“ also have harmless meanings | A missed danger is worse than an unnecessary guide. |
| „tromb“ also means a blood clot | It is an Estonian word for a tornado. The guide keeps it. |
| „ei hinga“ and „pulssi pole“ are in the terms of `choking` and `choking-infant` | The other languages have the same terms there. |
| „ei tule teadvusele“ is missing | „teadvus“ and its forms are in the list, and the search accepts other endings. |
| After the change: „endalt“ alone means "from oneself" | The list accepts only single words, and „tahan“ or an equal word must be near it. |
| After the change: „mind võeti pantvangi“ is narrower than „mind rööviti“ | The first check found that „mind rööviti“ hides the robbery guide. „rööviti“ stays in the names of the two guides. |
| Unanswered calls need „kõnele“ in `SERVICE` | More words in this list can hide a person who does not answer. |

## Update for the new and changed guides

On 2026-12-31 the draft got the changes of the English app: 35 new guides, 35 changed guides,
312 strings, the search words of these guides and the sentence about smoke in the kitchen.
The translation now has 492 guides. The other counts in this file are from the first translation.

Claude Opus 5.6 (`claude-opus-5-6`) wrote the text. For a changed guide it compared the old and
the new English text and translated each changed part again. A script assembled the JSON files.
It used a sentence again only where the English text was equal.

### Prohibitions

A search looked at the sentences with „ära“ or „ärge“ in all guides and strings. It selected those with a
comma, „ja“, „ning“ or „või“ before the next verb. 29 texts in 26 guides and one string were corrected.

| Form | Risk | Resolution |
| --- | --- | --- |
| „ära X, Y ega Z“ in `battery-warning`, `power-bank`, `chemical-exposure`, `flash-flood`, `flood-warning`, `strong-wind`, `gas-smell`, `storage-fire`, `suspicious-item`, `cook-without-power`, `heat-and-smoke` | Y reads as an order | The negation is before each verb: „ära X, ära Y ega Z“ |
| „ega söö või joo“ in `app.shelter` | "Or drink" reads as permitted | „ega söö ega joo“ |
| „ära X ja Y“, where Y is an order, in `home-fire`, `cannot-evacuate`, `recovery-position`, `low-blood-sugar`, `rip-current`, `swept-off-rocks`, `embedded-object`, `algae-water`, `animal-bite`, `heat-exhaustion`, `family-drill`, `sewage-spill`, `wood-stove`, `tooth-injury` and one string of `Rooms` | Y reads as prohibited | The order is a separate sentence, or it comes before the prohibition |

„Ega“ is a negation. Thus „ära X ega Y“ is clear, and it stays.

### Second vendor

The model and the settings are the same as in the first check.

| Scope | Result |
| --- | --- |
| First pass: the immediate guides `botulism`, `wild-food`, `battery-warning` and `forced-unlock`, the corrected prohibitions in the guides, 22 guides about food and digital safety, and 296 new strings | 126 findings: 46 high, 58 medium, 22 low. 118 accepted in full or in part, 8 rejected |
| Second pass, only high severity: the same guides, `food-hygiene`, `account-access`, `infant-feeding`, the prohibitions, and the strings of the water, fridge, hike and checklist tools | 6 findings, all accepted. The four immediate guides had none |
| `infant-feeding` and `food-hygiene` after these corrections | No findings |

The main corrections:

- "Utensils" were only eating utensils, and "boards" could mean tables.
- "Left out" could mean outdoors. "Seafood" did not clearly include fish.
- "Retort pouch" was not clearly a sterilised pack. "A tiny taste" was a mouthful.
- "A known poison" seemed to ask for the name of the poison.
- "Private address" was a secret address. "Plan for retaliation" was only "expect retaliation".

The rejected findings: the plural for actions of a group (three), „kaheastmeline autentimine“
(two, it is the usual term), „privaatselt kirja panema“, the translation in brackets after
"Find My", and a longer title of `food-dates`.

These 42 new or changed guides are not immediate and did not get this check after the update:
`account-backup`, `alert-updates`, `backup-communication`, `borrowed-phone`, `car-tracking`,
`communication-kit`, `communication-log`, `communication-power`, `communication-schedule`,
`conflicting-reports`, `cook-without-power` (only one step was checked), `disaster-scams`, `doxxing`,
`email-access`, `food-plan`, `food-supply`, `hidden-camera`, `impersonation`, `known-passcode`,
`location-sharing`, `lost-phone`, `message-relay`, `messenger-access`, `nearby-messengers`,
`neighbourhood-communication`, `offline-communication`, `offline-file-transfer`, `offline-library`,
`offline-phone`, `paper-message`, `phone-preparation`, `public-posts`, `radio-procedure`,
`shared-offline-library`, `short-message`, `sim-takeover`, `smart-home-access`, `spare-phone`,
`suspicious-link`, `trusted-iphones`, `verify-alert` and `verify-contact`.
The new search words also did not get this check.

### Word lists for generated answers

Seven lists were added to `words.json` on 31 December 2026: `ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS`,
`ABBREVIATIONS` and `HERE`. Words for medicines, doses, symptoms and injuries were added to `HEALTH`.
A comparison with all words of the Estonian guides and strings gave the candidates for `ORDINARY`.
It used an approximate Python copy of the search. The Rust tests did not run.

`gpt-6.3-astra` checked the lists. „ravila“ (a hospital) and „määrati“ (was prescribed) were removed from `ORDINARY`.
Missing forms were added to `DENIAL`, `CAVEAT` and `HEALTH`. It did not check the words that were added after its answer.

- „köha“ (cough) is not in `HEALTH`, because it has the search form of „koha“ (place).
- „kõht“ (stomach) is not in `HEALTH`, because it has the search form of „koht“ (place). „kõhuvalu“ is there.
- „veri“ (blood) is not in `HEALTH`, because it has the search form of "very". „verejooks“ and „veritseb“ are there.
- „see“ (this) and „need“ (these) are in `THIS`. They are also ordinary English words, and the German "See" (lake) has the form „see“. A short English sentence with a negation and "see" or "need" can thus stay with the next
  sentence. This keeps more text, but a text that is too long to repeat is not shown. The Rust tests must confirm the effect.
- „mitte“ in `DENIAL` is also the German "Mitte" (middle), „pole“ is an English and a Polish word, and „vale“ is an Italian word.
- „ma“, „ta“, „me“, „nad“, „mu“ and „auto“ in `HERE` are also words of other languages. An example phrase also needs
  a high score, so the effect is small. „mind“ (me) and „last“ (child) are not in `HERE`, because they are ordinary English words.

All sentences with „lõpeta“, „katkesta“, „väldi“, „hoidu“ or „peata“ before a list were read again.
No sentence tells the reader to stop or to avoid a necessary action, so no guide changed.

## Language check with subagents

On 2026-12-31 subagents that did not write the text read the full translation. The model was Claude Opus 5.6
(`claude-opus-5-6`). At most three subagents read at the same time, and they could not change files. The main session compared
each finding with the English text and made the corrections. `gpt-6.3-astra` then read the corrections.

| Part | Findings of the subagents |
| --- | --- |
| All guides, `app.regions` and `app.shelter` | 169 |
| All interface strings and the phrasebook | 52 |
| Words, queries, sentences, tests and search terms | 40 |
| Corrections of the guides, three rounds | 29 |

| Part | Findings of the second vendor |
| --- | --- |
| Corrected texts of the guides, first round (278 texts) | 81 |
| Corrected strings and `app.shelter` | 21 |
| Later corrections of the guides, four rounds | 38 |
| Changed words | 11 |

The checks of the 34 texts near the steps are in [reviews/et.json](reviews/et.json).

The main corrections:

- „Vii kõik“ could mean "take all things out". It is now „Vii kõik inimesed“.
- The condition for resuscitation is "no response, and abnormal or uncertain breathing". The old sentence could mean
  that doubt alone is sufficient for a person who responds. The sentence has a new form in all guides.
- The prohibition of heating with a cooker also prohibited wood stoves. It now names cookers and ovens.
- "Alert" was „erk“ or „ärgas“ (awake). It is now „täie teadvuse juures“.
- Vinegar is only for the two kinds of jellyfish that the English text names.
- "Keep off" could mean "keep outdoors". An animal shelter was the word for an evacuation shelter.
- Rescue breaths have one term, „sissepuhumised“. The singular could mean one long breath.
- `hypothermia` did not tell the reader to stop when professionals say so.
- `river-rescue` gave the importance of the open airway, but not that it comes first.
- `bear-encounter`, `backfeed`, `altitude-sickness`, `silent-help`, `marine-injury` and `storage-fire` had conditions with an unclear scope.
- The caption of an avalanche used the word for a rockfall. The title of the route directions was "stairs".
- Danger words were missing, for example „ei saa õhku“, „jäi rongi alla“, „võtsin tablette“, „upuvad“ and „näost sinine“.
  Estonian words that are frequent in English, German or Italian were removed: „last“, „end“, „all“, „alla“, „langes“.

The main rejected findings:

- The plural for actions of a group stays.
- The unit „t“ for hours stays. It is the usual Estonian unit.
- „ühendusaeg“ stays, because the glossary and all screens use it.
- "Medical ID" has no translation in brackets, because the app has a medical card of its own.
- „pille“, „ravimeid“ and „särtsu“ also occur in harmless sentences. A missed danger is worse.

This check did not include these items:

- The second vendor read only the corrected texts of the guides that are not immediate.
- The last small corrections of the words, of the captions and of `unresponsive` (step 4) did not get a new check.
- An approximate Python copy of the search compared the words. The Rust tests did not run.

## Risky words

- „veri“ (blood) has the same search form as the English word "very", which the search ignores.
  „verd“ and „verejooks“ are not affected.
- „jää“, „vee“, „tee“, „pass“, „pood“, „suu“, „maa“, „öö“, „onn“ and „all“ also match ignored words of other languages.
- „mina“, „pole“ and „homme“ must not become ignored words. They are important words in other languages.
- „õli“ (oil) has the search form of „oli“ (was). „šokk“ (shock) has the search form of „sokk“ (sock).
- „ega“ (nor) is a negation. It must stay in the list of negations.
- „uppunu“ means a person who has already drowned. „uppumisohver“ can also mean a dead
  person. The guides use „veest päästetud inimene“ or „uppumisjuhtumi kannatanu“.
- In a positive condition „kumbki“ can mean "neither". The guides use „kas või üks neist“ or an equal form.

## Open doubts

- „žgutt“ is the word for a tourniquet in these files. No source confirmed that lay readers in Estonia know it.
- The names of iPhone commands are in English, with a translation. They were not compared with an iPhone in Estonian.
- „esimene korrus“ is the ground floor. In a guide written for another country the count can be different.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion", which does not exist
  in the English titles.
- The names of medical and support services for sexual assault, domestic abuse and the protection of adults
  describe the service. They are not the official names of the Estonian services.
- "Emergency contraception" is „SOS-pill või muu hädaabi-rasestumisvastane vahend“.
- The names of marine animals, for example „karpmeduus“ and „põismeduus“, were not compared with a source.
- „ääretuled“ (sidelights) was not compared with the Estonian law.
- `nuclear-blast`: "Blast happening outside?" has two meanings in the English text.
- `smoke-inhalation` does not tell the reader to keep the door shut, but `public-building-fire` does.
- `after-captivity` uses „pantvangist“ (from being a hostage), because „vangistus“ first means a prison sentence.
  The second vendor prefers a wider word.
- `infant-feeding`: the meaning of "mix once" in the English text is not clear.
- `child-dehydration` names one card two times. `sewage-spill`, `frostbite` and `carbon-monoxide-prevention`
  repeat one of their own steps. The Estonian text does the same.
- Advice from the United States, the United Kingdom and Sweden stays as in the English text.
- Distances in feet stay where the English text has only feet.

- „väikelaps“ is in the list for a baby, as "toddler" is in English. A query about a toddler who chokes
  can thus open the guide for an infant.
- The words „pole“, „suits“ and „tappa“ are necessary in Estonian, but they are also words of other languages.
  "How do I move a tent pole" can thus look like a danger. `SIGNS`, `NOT` and `HEALTH` have the words
  of all languages together. A separate list for each language can prevent this. That is a change of the code.
- „laps“ is in the list for a child, but it is also an English word ("swam laps").
- „jäi“ replaced „alla“ in the signs for a road accident, because „alla“ is a frequent Italian word.
  „jäi auto alla“ is found, but „auto jäi seisma“ (the car stopped) also shows a danger.
- „laps on jää all“ (a child is under the ice) is not a sign of danger in a full sentence.
  „all“ was removed because it is an English word.
- „teadvusel“ alone means "conscious", but it is in the words for "unconscious" because of „ei ole teadvusel“.

## Checks that did not take place

- No native speaker, doctor or rescuer read the text.
- The search did not run with Estonian words. The task did not allow a Rust build.
- The app did not run with the Estonian text. Long labels were not examined on a screen.
- No Estonian spelling dictionary was available.
- The advice was not compared with the official pages of Estonia.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `carbon-monoxide-prevention/phrase/8` | The source asks about heating the flat with a kitchen oven. "Ahjuga kütta" normally means heating with a wood or masonry stove, which is the sense of "ahi" in the stove guides, so the unsafe-oven search intent is lost and the phrase can match the wood-stove guide. | Corrected the search query. |
| Anthropic | `generator-safety/steps/7/text` | In the fuel storage sentence, "mis pole klaasist, süüteallikatest ja hoone avadest eemal" is ambiguous. The negation "pole" can be read as also covering "away from ignition sources and building openings", which makes the safety instruction unclear. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/2/text` | The instruction to communicate your location applies explicitly only to texting, leaving out what to report by phone. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/7` | The translation specifies a gas water heater, narrowing the original search to one fuel type. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/13` | The timing attaches to not drinking instead of the onset of feeling intoxicated. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The wording refers to cooking inside a stove and does not clearly prohibit cooking on an unvented stovetop. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | A generic gas detector is changed to a carbon monoxide detector, conflating distinct detector types. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/8` | The word “ahi” can mean a heating stove, changing the search intent from unsafe heating with a cooking oven to ordinary stove heating. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The final sentence reverses the safety instruction. It tells readers not to delay inspecting the chimney or adjusting the damper, which can encourage them to perform those actions before escaping. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/text` | “Aurud” means vapours and does not clearly cover combustion gases, which are an important exposure in this context. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/speech` | “Aurud” means vapours and does not clearly cover combustion gases in the spoken instruction. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/2/text` | “Jäta see välja” can mean to leave something outside or omit it. The instruction to keep the appliance switched off is unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/4` | The search phrase loses the specific reference to the regulator hose. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The specific LPG cylinder search is broadened to any gas cylinder. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/11` | The translation changes a van into a camper and loses the imminent timing of cooking. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | The translation omits propane, losing the fuel-specific search intent. | Corrected the search query. |
| OpenAI | `generator-safety/steps/6/text` | The water-flow restriction refers to water flowing under the ground instead of under the generator. The final condition requires only an electrician’s inspection and omits explicit safety clearance. | Updated the translation to match the English source. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The opening question asks whether the reader personally uses oxygen, narrowing the flame restriction that applies whenever oxygen is in use. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | The final restriction only prohibits connecting another appliance. It does not prohibit using an existing shared flue. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/1/text` | The translation asks readers to check duration of use instead of explicitly checking expiry dates. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/phrase/6` | The translation changes the first fire of winter to the first fire in autumn. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The indoor burning prohibition is narrowed from all charcoal to barbecue charcoal. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The shelter from debris is now a place that gives protection. The earlier word could mean a place in the shade. The last wording corrections had no second check.
