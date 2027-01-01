# Finnish translation: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/fi.json`.

This file records how the Finnish translation was made and checked. The guides are in
`Luchina/Resources/GuideTranslations/fi/`. The other parts are in `translation-drafts/fi/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer, lawyer or native speaker read the text. The check compared the
Finnish text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first.
2. Claude Opus 5.6 translated all texts on 2026-12-31. The main session and its subagents did
   the work, with at most two subagents at a time. A script only assembled the JSON files and
   replaced fixed terms after the check. No translation service was used.
3. After the first corrections, new subagents of the same model compared all 457 guides and the five
   catalogs with the English text again.
4. A model from a second vendor compared the texts with the English text. The section
   "Second vendor" gives the scope.
5. `python3 scripts/guide-translations.py check fi` and `python3 scripts/language-draft.py check fi`
   examined the format, the values and the completeness.
6. After each script that edited many files, a comparison with the English text examined the length
   and the number of sentences. Three steps of `clothes-on-fire` have one sentence less, because two
   sentences are joined. No text is missing there.

## Glossary

| English | Finnish |
| --- | --- |
| emergency number, emergency services (call) | hätänumero, "soita hätänumeroon" |
| dispatcher | hätäkeskuspäivystäjä |
| official danger warning | vaaratiedote, varoitus |
| does not respond | ei reagoi. "Tajuton" is only for "unconscious" |
| gasps | haukkovat hengenvedot |
| CPR, chest compressions | elvytys, rintakehän painelu |
| lower half of the breastbone | rintalastan alempi puolisko |
| defibrillator, pads | defibrillaattori, elektrodit |
| recovery position | kylkiasento |
| tourniquet | kiristysside |
| stroke | aivoverenkierron häiriö |
| seizure | epilepsia- tai kouristuskohtaus |
| heatstroke, heat exhaustion | lämpöhalvaus, lämpöuupumus |
| carbon monoxide | häkä |
| wildfire | maastopalo |
| rip current | ulospäin vetävä virtaus |
| phone signal | kuuluvuus |
| evacuation shelter | evakuointikeskus |
| abuse | väkivalta. For children and neglect: kaltoinkohtelu |
| meeting point | kokoontumispaikka |
| Urgent, Now, Family, Supplies (buttons) | Hätä, Nyt, Perhe, Kotivara |

The address is the singular "sinä". The phrasebook uses the polite plural. A text uses the
plural when a group does the action together.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Guides | All 457: the 207 guides with `"urgency": "immediate"`, `app.regions`, `app.shelter` and the 248 other guides |
| Catalogs | `Visualizations`, `Localizable`, `Quake`, `Notice`, `Container`: all strings |
| Draft | `words.json`, `terms.json`, `queries.json`, `sentences.json`, `tests.json`, `phrasebook.json` |
| Findings | First pass: 1243 (344 high, 600 medium, 299 low) |

Each packet ended with a list of the compared IDs. Each finding was compared with the English
text. Most findings were accepted and corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Yksittäiset haukkovat hengenvedot" allowed repeated gasps | Corrected to "haukkovat hengenvedot" |
| "Epävarma hengitys" described the breathing and not the doubt of the helper | Corrected to "et ole varma siitä" |
| "Rintalastan alaosa" was less exact than "lower half" | Corrected to "alempi puolisko" |
| "Virkeä" means "energetic" and not "alert" | Corrected to "täysin hereillä" |
| "Siirrä" was only for a move to a different place | Corrected to "liikuta" |
| "Avoin vatsahaava" can mean a stomach ulcer | Corrected to "vatsan avoin haava" |
| "Verkkoyhteys" can mean an internet connection | Corrected to "kuuluvuus" |
| "Veden varaan joutunut" was wider than a drowned person | Corrected to "hukuksiin joutunut" |
| "Hakeudu hoitoon" sent the helper to the doctor and not the injured person | Corrected to "hanki hänelle hoitoa" |
| "Laskeudu" was not clear for "drop" | Corrected to "laskeudu maahan" |
| A condition at the end of a sentence seemed to apply to only one of two actions | Divided into two sentences or moved |
| "Olet välittömässä vaarassa" excluded other persons | Corrected to "joku on välittömässä vaarassa" |
| "Haastaa" means "challenge" or "sue" and not "confront" | Corrected to "mennä vaatimaan selitystä" |
| "Olet yksin" was used for "in private" | Corrected to "kukaan ei näe tai kuule" |
| The seizure titles excluded a seizure without convulsions | Titles now say "Epilepsia- tai kouristuskohtaus" |
| "Poreilee kunnolla" was weaker than a rolling boil | Corrected to "kiehuu voimakkaasti" |
| Titles that were too narrow | "Ihmissuhteet", "kaltoinkohtelu", "todistaja", "helteellä tai kylmällä" |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use the singular in place of "sopikaa", "pysykää yhdessä", "kokoontukaa" | The group or the family does the action. The plural is natural Finnish. |
| "Aivoverenkierron häiriö" is wider than "stroke" | It is the usual name in Finnish first aid advice. The search words also have "aivohalvaus". |
| "Porraskäytävä" is not "entrance" in the lift card | The card is about the common stairs of a block of flats. |
| "Savupelti" is not "flue" | The reader can only keep the damper open. The flue then stays open. |
| "Hätävaroitus" must be "vaaratiedote" in one title | The card is also about warnings that are not official. |
| Words such as "Hätä" for the button "Urgent" | The short word is clear in the app. |
| A word in the danger lists can also have an innocent meaning | The error is in the safe direction. |

## Second pass

The later passes asked only for defects that can cause a wrong action, and for sentences that a
correction broke.

| Pass | Scope | Findings |
| --- | --- | --- |
| Second | The immediate guides of batches 1 to 12, `app.shelter` and `Visualizations` | 15 |
| Third | The 555 texts in 261 guides and the catalogs that changed after their last comparison | 14 |
| Fourth | The 13 texts that changed after the third pass | 2 |

The main results:

- "Jos ihminen ei reagoi ja hengitys on poikkeavaa tai et ole varma siitä" could tell the helper to start
  CPR on a person who responds. The condition "does not respond" now applies to each case.
- "Kiristysside": the text could tell the helper to remove the first pad. It now names only the top bandage.
- The last correction, "hypännyt pää edellä veteen" for "dive" in `after-drowning` and `cpr-adult`, uses the
  proposed words of the fourth pass. It did not get a fifth pass.

## Reread by the first model

The reread found defects that the second vendor did not report:

- In a list after one "älä", the next verb reads as an order: "Älä viillä haavaa, ime myrkkyä pois". The texts now
  repeat "älä". This was in `snake-bite`, `battery-warning`, `sewer-backup`, `storage-fire` and other guides.
- "Appi" for "app" also means "father-in-law". All texts now use "sovellus".
- "Vie kaikki ulos" can mean "take everything out". It is now "vie kaikki ihmiset ulos".
- "Ihminen palaa" can mean "the person is on fire". It is now "palaa takaisin".
- In `chemical-water` and `forced-marriage`, a condition or a pronoun pointed to the wrong thing.

## Update for the new guides

On 2026-12-31 the translation got 35 new guides, the changes of 35 guides, 312 interface strings, the search words
of these guides and the sentence about smoke in a kitchen. The total is now 492 guides. In 21 of the 35 changed guides, only
the example queries changed.

Two subagents translated the new guides. The main session translated the changed parts and the strings. It compared
`botulism`, `wild-food` and `food-poisoning` with the English text again.

The same second model, tool and settings examined these texts:

| Pass | Scope | Findings |
| --- | --- | --- |
| First | All texts of the new guides, the changed texts, the 312 strings, the search words and queries | 94 (18 high, 53 medium, 23 low) |
| Second | The 83 texts that changed after the first pass | 1 |

The immediate guides in this scope are `botulism` and `wild-food` (new) and `forced-unlock` (changed). `battery-warning`
got one new query. The proposed words from the second pass are in `sim-takeover`. They did not get a third pass.

Main corrections:

- "Ota yhteyttä numerosta" told the reader to call from a number. It is now "soita numeroon".
- "Äyriäiset" does not include molluscs. The food guides now also name "simpukat" or "muut merenelävät".
- "Tämän päivän jälkeen" can mean "after today". It is now "viimeisen käyttöpäivän jälkeen".
- "Pullovesi, joka on ollut kosketuksissa tulvaveteen" could mean only the water. The text now names the bottle.
- "Säilykepussi" did not say that the pouch is heat-processed. It now does.
- "Ruokaohjeet" means recipes. The button is now "Ruokaturvallisuuden ohjeet".
- The name of Safety Check was wrong in the first translation. Apple uses "Turvatarkastus". "Tilanteentarkistus" is the
  name of Check In.

Rejected: the singular in `nearby-messengers`, `phone-preparation` and `shared-offline-library`, because a group does
the action together.

The search for prohibitions in the new and changed guides found two lists in `battery-warning`, one in
`dry-food` and one in `food-hygiene`. They are corrected. The second model compared these corrections.

The names of the menus of WhatsApp, Signal and Telegram in `messenger-access` come from the model. No Finnish help
page was found.

## Known limits

- The sites `112.fi`, `pelastustoimi.fi` and `stuk.fi` refused automatic access (HTTP 403).
  These terms come from the model and were not compared with these sites: kiristysside,
  kylkiasento, sammutuspeite, lämpöuupumus, myrkytystietokeskus, äkkitulva, myrskytulva.
- `Hätätila SOS`, `Turvatarkastus`, `Etsi`, `Kadonnut-tila` and the labels in `hidden-tracker`
  come from Finnish pages of Apple Support. Other iOS names come from the model: Lääkinnällinen ID,
  lentotila, Oma hotspot, Hätänollaus, Pidä ladattuna. No name was compared with an iPhone in Finnish.
- The Briar button in `nearby-messengers` stays in English. The Meshtastic terms in `radio-mesh`
  come from the model.
- These terms are doubtful: portugalinsotalaiva, kuutiomeduusa, kivikala, piippari and sondi (avalanche),
  karhusumute, ajolevyt (animals), suoja-asento (aircraft), taajuuspaikka (radio), and the name of the
  Red Cross service in `family-tracing`.
- "Lähestymiskielto" is the translation of both "protection order" and "restraining order".
  "Hätävarjelu" is the translation of "necessary defence". The laws of other countries were not checked.
- Distances in feet and references to the United States stay as in the English text.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion", which
  does not exist. The Finnish text names "Lämpöhalvaus" and, in `older-weather`, also "Lämpöuupumus".

## Search and danger words

The Rust tests and the app tests did not run. A copy of the search rules in Python gave the
expected guide first for all 231 queries. This copy is not exact.

- The search core removes the dots of ä and ö and joins double letters. Different words become the
  same: tuuli and tuli, hakkaa and häkä, palaa and päällä, väri and vaari, iski and yskii. "Itse" becomes the
  English "ice". "Minne" is the same as the English "mine".
- The shared lists for negations do not contain "en", "et", "älä", "alla", "mutta", "minä" and "voi", because
  they are frequent words in other languages. Finnish sentences with these words need a test in the app.
- `search.CAN` is empty on purpose.
- The sentence about the father with chest pain in `sentences.json` is not urgent by the danger lists.
  It must become urgent by the names of `heart-attack`. Only the app test can show this.

## Word lists for answers

On 2026-12-31 the draft got `answers.ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS`, `ABBREVIATIONS` and `search.HERE`.
The first model wrote them. "Language check with subagents" gives the check of the lists by the second model. A Python
copy of the rules tested them with the words of the translation and with sample sentences. The Rust tests did not run.

- `ORDINARY` has no word for a medicine, a dose or a symptom. These words are not in it: "päin" (it becomes the English
  "pain"), "lähti" (it becomes the Georgian word for a tourniquet), "rotta" ("broken" in Italian), "rasva" (also an
  ointment) and "lakkaa" (also "the breathing stops").
- The test showed that "annoksen", "kuumetta" and "oireita" were not health words. `HEALTH` now has these forms, and
  words for vomiting, diarrhoea, fractures, stroke, seizures, resuscitation and other subjects of the English list.
- `DENIAL` has the forms of the negative verb with "-kä" and the prohibitive forms. "en" and "et" are not in it, because
  they are frequent words in French and Spanish.
- "se", "ne", "os", "tri" and "mm" are not in the lists, because they are words or units in other languages.
- `HERE` does not have "käytävä", because the app reads "käytä" ("use") as a form of it. For the same reason, "huone",
  "keittiö", "poika", "puoliso" and some other basic forms are not in it. Their usual case forms are in it.
- Risks: "ei" is also "ей" in Russian, "hän" is also "han" in Spanish, "sen" is a Polish word, and "ala" ("älä") is a
  word in Spanish and Italian. The app can then reject a correct sentence.

The search for "lopeta", "vältä" and "keskeytä" before lists in all guides and strings found no sentence that a reader
can take for an instruction to do the prohibited action.

## Language check with subagents

On 2026-12-31 models did a check of all Finnish text. This was not a check by a person.

| Material | Model | Findings |
| --- | --- | --- |
| All 492 guides and all interface strings, in 11 parts | `claude-opus-5-6` subagents that did not write the text | 118 |
| Word lists, search terms and test texts | `claude-opus-5-6` subagent | 24 |
| Word lists, `Checklists` and test texts | `gpt-6.3-astra` | 96 |
| 151 changed texts, then 18 texts that changed again | `gpt-6.3-astra` | 28 |
| Changes to the word lists | `gpt-6.3-astra` | 21 |
| 34 texts near the steps | The two models | 7 |

The author compared each finding with the English text. [reviews/fi.json](reviews/fi.json) has the checks of the 34
texts near the steps. The two models read the final version of these texts and had no findings.

Important corrections:

- One "älä" for two actions can make the second action look permitted. About 20 sentences now repeat the prohibition or
  are two sentences. Examples are the tourniquet, snake bite, battery fire and evacuation guides.
- `severe-bleeding`: the text now says on which side of the wound the tourniquet goes.
- `smoke-inhalation`: the exception for signs of life applied only to a child. It now applies to each person.
- `heat-exhaustion`: the emergency call again applies only to possible heatstroke.
- `dry-food`: each type of damage to a pack is now a sufficient reason to discard it.
- `sinking-car` and `rail-crossing`: the warnings now tell the person to get clear first and to call after that.
- Quick close: the text now says that it does not stop monitoring ("ei lopeta").
- New titles: "Jää halkeilee allasi" (`cracking-ice`) and "En voi puhua, kun soitan apua" (`silent-help`).
- Search: "valita" is not a preparation word, because "valittaa" (to complain of pain) has the same key. The danger
  pairs now include "ei saa henkeä", "en saa hereille", "jään alla" and "on tulessa" with a building or a car.
  `absentBreathing` also has forms without accents, because the app removes accents from the query.
- Search terms: "talo on tulessa", "auto on tulessa", "lapsi on jään alla" and "lapsi jäi auton alle" did not find
  the correct guide. They now find `home-fire`, `vehicle-fire`, `fell-through-ice` and `road-crash`.

Findings that did not cause a change:

- `Family` "Status": the string is also the key for the state of a message draft.
- "home" stays in the mould guides, because it is the usual Finnish word for mould.
- "oheinen" stays in `NEXT`, and the forms of "tuo" stay in `THIS`. They only make the app reject more answers.

Known risks:

- The search removes the dots of "ä" and "ö" and joins double letters. Thus "vasta" (only) is the same as "vastaa"
  (answers), and "älä", "älkää" and "väärä" are the same as "ala", "alkaa" and "vaara".
- These harmless questions become urgent: "Milloin lämpö palaa asuntoon?", "Miten pääsen junalla Kolariin?",
  "Löytyykö hyvä auto alle 5000 eurolla?", "Miten voin liikkua ilman autoa?" and "En voi elää ilman kahvia". The
  opposite error, a missed danger, is worse.
- "Isäni valittaa kovaa rintakipua" finds the correct guide by its name, but it is not in the danger pairs.
- "alla" and "tuo" are not in the answer lists, because they are frequent Italian words.
- No model did a check of the last corrections to the word lists and search terms, which followed the 21
  findings. The Python copy of the search rules tested them.

## Remarks about the English source

- `trapped-under-rubble`: step 1 prohibits a phone if gas may leak. The call warning prohibits only a phone nearby.
- `ORDINARY` in `Core/src/answers.rs` has "droop" and "droops", but a drooping face is a sign of a stroke.
- The list of steps for an update in `docs/LANGUAGE_DRAFTS.md` does not name `search.SIGNS` in `words.json`. The word
  "kitchen" is new in the English list. Without it, "There is smoke in my kitchen" is not urgent in the
  Python copy of the search rules.
- `clothes-on-fire`, steps 2 to 4: the text uses `{trained}` compressions but not `{pair}`.
- `chemical-decontamination` gives a different minimum time for the wash than the other chemical cards.
- `witness-attack`, step 2: there is no tourniquet advice. `robbery` has it in the same text.
- `robbery` and `witness-attack`: "Press only on local bleeding there" is not clear.
- `family-abduction`, step 3: "each country of nationality" does not say whose nationality.
- `electricity-water`, step 0: the text does not say who gets the report about a gas leak.
- `local-outage`, step 3, has a sentence only for Georgia in the general text. `dementia-missing`, step 2, has
  guidance from the United States in the general text.
- `cook-without-power`, step 2: "Do not use a barbecue in a power cut" has no exception for outdoor use.
- `cup-feeding`, step 1: "This is the safest formula option" does not say which option.
- `known-passcode`, step 2, and other digital guides: "the person" has no earlier mention.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `camping-carbon-monoxide/steps/3/text` | Scope narrowed: "Keep fumes out of tents, awnings, caravans and cabins" covers fumes from stoves, heaters, lamps and barbecues as well as generators, but "pakokaasujen" means engine exhaust only. Use "palamiskaasujen" (combustion gases), as in step 5 and the "Häkä" card. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/5/text` | The charcoal restriction covers only glazed balconies, whereas the source covers all enclosed balconies. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/terms` | The search term for combustion fumes is replaced with generic gas, losing the distinction between fumes and fuel gas. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/2/text` | The source compares symptoms to influenza. Finnish flunssa normally means the common cold. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | Pakokaasut narrows the instruction to exhaust gases, although the source also covers fumes from other fuel-burning equipment. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/terms` | The explicit CO search abbreviation is missing. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/2` | The translation loses the important clue that everyone experiences the same change in symptoms. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/4` | The Finnish wording can mean that the stove itself burned rather than that a fire was burning in it overnight. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/13` | The translation adds that the fireplace was lit just now and loses the link between lighting it and the onset of symptoms. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/14` | The search query substitutes a common cold for influenza and specifically identifies carbon monoxide where the source refers more broadly to fumes. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/17` | The translation loses the shared headache affecting multiple people. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/5/text` | The Finnish conjunction can limit closure to openings that are both nearby and downwind. The source requires closing both groups. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The restriction on cooking or burning anything on an unvented stove is translated as applying to an oven or fireplace, leaving a cooking stove outside the explicit restriction. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | The search query changes a gas detector into a carbon monoxide alarm. These detect different hazards. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/1` | The translation narrows an unspecified combustion-fume poisoning query to carbon monoxide poisoning. | Corrected the search query. |
| OpenAI | `chimney-fire/scope` | Humina alone can describe an ordinary low humming sound and loses the intensity of the roaring warning sign. | Updated the translation to match the English source. |
| OpenAI | `chimney-fire/phrase/0` | The search phrase loses the intensity of the roaring sound associated with a chimney fire. | Corrected the search query. |
| OpenAI | `chimney-fire/phrase/3` | The search phrase reduces a roar in the flue to an unspecified humming sound. | Corrected the search query. |
| OpenAI | `gas-appliance-fault/steps/2/text` | The source explicitly requires a registered gas professional. The translation substitutes an authorized installer without preserving the registration requirement. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/0` | The specific propane search term is broadened to LPG, which can also mean butane. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The explicit LPG search term is lost in the generic gas-cylinder wording. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | Vararikaasupulloja is malformed and the translation also loses the explicit reference to propane. | Corrected the search query. |
| OpenAI | `gas-leak-outside/steps/2/text` | Collapse is narrowed to loss of consciousness. A person can collapse while remaining conscious. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/2/text` | The Finnish conjunction can limit closure to openings that are both nearby and downwind. The source requires closing both groups. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/4/text` | The final pronoun can refer to the electrical grid instead of the building, making the required direction of backup power ambiguous. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | The translation prohibits connecting another appliance but does not prohibit using an already shared flue. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/2/text` | An unspecified chimney hum replaces the roaring sound that triggers immediate evacuation in the source. | Updated the translation to match the English source. |
| OpenAI | `stove-smoke/steps/1/text` | The translation loses the intensity of the roaring sound that should be reported to responders. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/1/text` | An unspecified chimney hum replaces the roaring sound that triggers immediate evacuation in the source. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/2/text` | The final instruction restricts medical advice to symptoms in the reader, excluding another affected person. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check proposed a different word for contaminated clothing. The translation keeps “likaantunut”, because the full card uses this word. The last wording corrections had no second check.
