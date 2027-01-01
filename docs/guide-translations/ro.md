# Romanian guide translations: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Romanian translation of the app was made and checked.
The guides are in `Luchina/Resources/GuideTranslations/ro/`. The draft with the interface
strings, the search words and the test queries is in `translation-drafts/ro/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Romanian text with the English text. It did not check if the advice is correct.

## Method

1. The glossary and the titles of all cards came first. The glossary used the terms in
   `Luchina/Resources/Phrasebook/ro.json`. That file did not change.
2. Claude Opus 5.6 translated the interface strings, the 457 guides and the other draft
   files on 2026-12-31. The main session and its subagents did the work. A script only
   assembled the JSON files. No translation service was used.
3. The same model compared each translation with the English text again.
4. A model from a second vendor compared the Romanian text with the English text.
5. `python3 scripts/guide-translations.py check ro` and
   `python3 scripts/language-draft.py check ro` examined the format, the values and the
   completeness.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox |
| Date | 2026-12-31 |
| Immediate guides | 207 of 207, and `app.regions` and `app.shelter`: 1082 findings (310 high, 548 medium, 222 low) |
| Other guides | 248 of 248: 1029 findings (214 high, 557 medium, 258 low) |
| Catalogs | `Visualizations`, `Localizable`, `Quake`, `Notice`, `Container`, all items |
| Draft files | `words.json`, `queries.json` and `terms.json`, all items |
| Findings in the catalogs and the draft files | 359 findings (90 high, 178 medium, 90 low) |

Each packet ended with a list of the items that the model compared. Each finding was
compared with the English text. Most findings were accepted and corrected. The table
gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Uncertain breathing" read as unsafe breathing | Corrected to "nu sunteți sigur că respiră normal" |
| A list of conditions with "or" read as if all must be true | Corrected in each location |
| A short sentence did not name the affected part, person or object | The sentence now names the object |
| "Injury" was only a wound ("rană", "rănire") | Corrected to "leziune" where a closed injury counts |
| "Alert" was only awake or conscious | Corrected to "trează și lucidă" |
| "Until help takes over" did not say what they take over | Corrected to "până când salvatorii preiau resuscitarea" |
| "Do not run a generator" was only "do not start" | Corrected to "nu folosiți" |
| Smoke through a door read as any smoke in the room | Corrected to smoke at the door |
| "Lowest floor" excluded the ground floor ("etaj") | Corrected to "nivel" |
| "Adult without drowning" read as a person who did not die in water | Corrected to "nu este victimă a înecului" |
| "Say who is missing" read as "say if someone is missing" | Corrected to "spuneți cine lipsește" |
| "Signal" was only a movement of the hand | Corrected to "dați semnale" |
| "Local police" is the name of one municipal service in Romania | Corrected to "poliția din zona dumneavoastră" |
| "Report to police" was only a formal complaint | Corrected to "a sesiza poliția" or "a raporta" |
| "Take shelter nearby from wind and snow" read as "near the wind" | Corrected in `whiteout` |
| "Pet" was any animal at the first mention | Corrected to "animal de companie" |
| Search phrases lost a detail | Corrected if the detail changes the search |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| "Apă rece" is cold, not cool | It is the usual Romanian term for water from the tap in first aid. See "Doubts". |
| A search phrase is not a literal translation | A person types natural words. The meaning is the same. |
| "Salt în apă" is any jump into water | The guide is about a dive or jump into water. |
| Two card titles in place of "Heatstroke and heat exhaustion" | The app has two cards. No card has the combined title. |
| "Polei" is only ice on the ground | It is the word of the official Romanian warnings. |
| The title of the seizure card must not name epilepsy | The card also covers a seizure without convulsions. |

## Second pass

The same model compared all 207 immediate guides, `app.regions` and `app.shelter` again
after the corrections. This time it looked only for defects of high severity. It reported
64 defects in 42 packets. All were corrected, some with other words than the
proposal. The same wording was then corrected in guides that the model did not name.

- "Injuries" was still "răni" in the cards about violence and accidents. It is now "leziuni".
- "Fumes" was only gas or only vapour. It is now "gaze" and "vapori".
- "Not fully alert" was "nu este pe deplin conștient". It is now "treaz și lucid".
- Some conditions for resuscitation did not clearly include a person who does not breathe.
- "Rescue breaths" for babies was "gură la gură". It is now "respirații artificiale", because
  the mouth and the nose of a baby are covered together.

The model then compared the 72 corrected texts. It reported 4 more defects, and these were
corrected. In `after-strangulation` the two answers of the model contradicted each other. The
Romanian text now tells both the patient and the trusted adult to learn when to get help.
The last 4 corrections did not get another check by the second vendor.

## Update of 31 December 2026

The first version had 457 guides. `feat/more-languages` then brought the changes from `main`. The
translation now has 492 guides.

| Part | Work |
| --- | --- |
| New guides | 35, about food and digital safety |
| Guides with a changed source | 35. Each changed part was translated again from the new English text. |
| Interface strings | 312 new strings. Two strings that the app does not use now were removed. |
| Search terms | The new guides and the changed lists of older guides |
| Test sentences | "Este fum în bucătăria mea" in the urgent group |

**Prohibitions.** A script found each sentence with a negation in all Romanian guides and
interface strings. The model that translated read the 142 sentences that contained more than
one action. No later verb of a prohibition was without its own negation. Four sentences put a
prohibition and an action together. They are now separate sentences: `embedded-object` step 0,
`animal-bite` step 5, `mercury-spill` step 0 and `heat-exhaustion` step 1.

**Second vendor.** `gpt-6.3-astra` (effort high, 2026-12-31) compared all new guides, all changed
texts, the 312 strings and the four sentences above. It reported 298 findings: 44 high,
163 medium, 90 low and 1 about the English source. 275 were accepted, some with other words
than the proposal, and 23 were rejected or were the same as an accepted one.

| Finding | Resolution |
| --- | --- |
| A cooking temperature read as the temperature of the oven | Corrected to the temperature inside the food |
| "Closed" packs in place of sealed packs after a flood | Corrected to "sigilate" or "închise etanș" |
| "A baby feeds poorly" was only difficulty with feeding | Corrected to "se hrănește greu sau mănâncă prea puțin" |
| "Unknown" described only the last item of a list, so the reader could remove all forwarding rules | The word now stands with each item |
| "Record privately" was "in a private place" | Corrected to "în mod privat" |
| "Do not recover the phone yourself" read as "do not do it alone" | Corrected to "dumneavoastră" |
| "Erase from Find My" read as "remove from Find My" | Corrected to "șterge datele de pe telefon" |
| "Keep the gloves on" read as "keep the gloves" | Corrected in `dry-food` and `kitchen-cleaning` |
| "Bleach" was only "clor" in the water calculator | Corrected to "clor de rufe" |
| "Questionable preserves" was only homemade preserves | Corrected in `food-supply` and `unsafe-cans` |
| "Slimy" was "sticky" | Corrected to "un strat vâscos și alunecos" |
| "Cool water" must be "apă răcoroasă" | Rejected. See "Doubts". |
| The button "Scan Their Code" has another Romanian label | Rejected. The text must be the same as the interface. |

The same model then compared the 218 corrected texts and looked only for defects of high severity.
It reported 7 defects in 6 guides: `cooking-temperatures`, `food-hygiene`, `food-poisoning`,
`phone-surveillance`, `thawed-food` and `wild-food`. All were corrected.

### Word lists for warnings in answers

The draft now has the seven lists `answers.ORDINARY`, `answers.CAVEAT`, `answers.DENIAL`,
`answers.NEXT`, `answers.THIS`, `answers.ABBREVIATIONS` and `search.HERE`. The smoke pair of
`search.SIGNS` now has the words for "kitchen".

For `ORDINARY`, a script outside the repository repeated the comparison of
`is_health_word` for the 12,186 different words of the Romanian guides, strings and tests.
It found 403 words that the code takes for a health word. The model read them and put the
ordinary ones in the list, for example "doar", "unde", "hrană", "pâine" and "sticlă". Words that can also
describe an illness stay out, for example "răcit", "aspirat", "tratat" and "treaz".

**"Stop" or "avoid" before a list.** The model read each sentence with "opriți", "evitați", "încetați",
"întrerupeți" or "nu mai" before a list, and compared each English list after "stop" or "avoid". In six
sentences, "nu mai" could also cover the next action, for example "do not try to swim, float and signal"
in `rip-current` step 2. The action is now a separate sentence. The other five are `avalanche-self` step 3,
`break-free` step 2, `child-blackmail` step 4, `water-restored` step 3 and `wood-stove` step 1.

`gpt-6.3-astra` (effort high) compared the six sentences, the corrections in the six guides of the last
recheck, and the six `answers` lists. It looked only for defects of high severity. It reported one: "mit" is missing
from `DENIAL`. This was rejected because of the German word. It did not examine `search.HERE` and the words for
"kitchen". The Rust tests did not run with the new lists.

## Language check with subagents of 31 December 2026

The owner asked for this check. The 11 new strings of `Checklists` were added first.

| Part | Reader | Findings |
| --- | --- | --- |
| 491 guide texts and tables, all lines without search phrases | 12 read-only subagents, `claude-opus-5-6` | 97 |
| All interface tables, with `Visualizations` | 3 read-only subagents, `claude-opus-5-6` | 65 |
| `words.json`, `terms.json`, `queries.json`, `sentences.json`, `tests.json` | 1 read-only subagent, `claude-opus-5-6` | 62 |
| 34 texts near the steps | `claude-opus-5-6` and `gpt-6.3-astra`, three times each | 10, in [review.json](reviews/ro.json) |
| Texts that changed after the reports | `gpt-6.3-astra`, effort high | 77 in three rounds |

No subagent wrote the translation. The session that wrote it compared each finding with the
English text and made all the corrections.

| Finding | Resolution |
| --- | --- |
| `find-water` step 0 and `camp-hygiene` step 5 did not have the first sentences | Added. A script then compared the number of sentences in all guides and found no other loss. |
| "Lapte praf obișnuit" can be ordinary milk powder, not infant formula | Corrected to "lapte praf standard pentru sugari" in `infant-feeding` |
| "Podurile închise" for closed attics reads as "closed bridges" in a flood | The text now names the building |
| "Al doilea garou deasupra primului" can mean on top of the first tourniquet | Corrected to "mai sus de primul, spre trunchi" in all guides |
| "Surse izolate" for isolated power means insulated | Corrected to "deconectate" |
| The prohibition to reach into the bath with an object had no verb | Corrected in `electricity-water` step 1 |
| "Nu porniți motorul" did not include an engine that runs | Corrected in `radio-news` |
| Four translations of one warning about a gas leak | One text now |
| Permission texts told the user to transcribe speech and to start the alarm | They now say what the app does |

**Word lists.** The lists now have more words for medicines, a birth, a suicide and other
dangers. "Bancă" is not a service word now, because it also means "bench". A script compared
the new words with the words of all other languages in the guides. These words were left out
or removed, because the lists do not know the language of the query: "tras" (Spanish),
"mal" (German), "ma" (French), "traiesc" (similar to "trains"), "capăt" (French "capot"),
"sărit" (German "Schritt"), "benzina", "motorina", "domestos" and "pute".

**Rejected findings.** "Formulă" for "lapte praf", because the glossary selects "lapte praf".
"Redați sunet" for "Redați un sunet", because iOS has both. A new title for
`dementia-missing`. "S-a înecat în piscină" as a sign of a rescue, because the person can
still be in the water.

## Glossary

| English | Romanian |
| --- | --- |
| emergency services, emergency number | serviciile de urgență, numărul de urgență |
| dispatcher, operator | dispecer |
| CPR; chest compressions; rescue breaths | resuscitare (RCP); compresii toracice; respirații artificiale, respirații gură la gură |
| gasping, agonal breathing | gâfâituri rare (respirații agonice) |
| AED | defibrilator (DEA) |
| recovery position; airway | poziția laterală de siguranță; căile aeriene |
| unresponsive; alert | nu răspunde; trează și lucidă |
| injury; wound | leziune; rană |
| back blows; abdominal thrusts | lovituri între omoplați; compresii abdominale (manevra Heimlich) |
| seizure; stroke; heart attack | criză convulsivă; AVC; infarct |
| heatstroke; heat exhaustion; hypothermia; frostbite | șoc termic; epuizare termică; hipotermie; degerături |
| tourniquet; dressing; bandage; splint | garou; pansament; bandaj; atelă |
| infant; toddler; child | sugar, bebeluș; copil mic; copil |
| formula; ready-to-feed formula | formulă pentru sugari, lapte praf (powder); formulă lichidă gata de consum |
| flood; flash flood; floodwater | inundație; viitură rapidă; apa inundației |
| landslide; debris flow; wildfire | alunecare de teren; torent de noroi sau de pietre; incendiu de vegetație |
| rip current; avalanche transceiver | curent de rupere; detector de avalanșă (DVA) |
| shelter in place; shelter; evacuation shelter | adăpostiți-vă pe loc; adăpost; centru de cazare pentru evacuați |
| go-bag; emergency kit; meeting point | rucsac de urgență; trusă de urgență; punct de întâlnire |
| carbon monoxide; gas leak; power cut | monoxid de carbon; scurgere de gaz; pană de curent |
| fumes | gaze și vapori |
| lifeguard; mountain rescue; poison centre | salvamar; salvamont; centrul de informare toxicologică |
| domestic abuse; stalking; sexual assault | violență în familie; urmărire obsesivă, hărțuire prin urmărire; agresiune sexuală |
| tracker; spyware; Find My | dispozitiv de urmărire; program spion; Găsire |
| card; guide; step | fișă; ghid; pas |

The text uses the polite plural, the letters ș and ț with a comma below, and the quotation
marks „ ”. A number from 20 to 99 and a round hundred need "de" before the noun.

## Search words

The search was not run with these words. No Rust, Swift or simulator check took place.
Reading `Core/src/search.rs` and `GuideSearch.swift` shows these risks:

- `fold` changes â and î to Latin letters, but not ă, ș and ț. A person who types without
  diacritics gives other stems. The lists contain both forms of many words, but not of all. The
  integrator can add ă, ș, ş, ț and ţ to `fold`.
- Words that sound the same in Romanian: "se îneacă" is both to choke and to drown. It is only in the
  drowning group.
- "fața" (the face) and "fata" (the girl) are the same without diacritics.
- "vinete" is blue skin and also aubergines. "șoc termic" is heatstroke and also thermal shock.
- "curent" is electric current and also water current and draught. "curentat", "naștere" and
  "naște" are not in the word states because they gave false groups. If "curentat"
  returns, `OTHER_WORDS` needs "curent".
- "luat" (took) is near a medicine and also near a battery. A false alarm is possible.
- "cunoștință" is consciousness and also an acquaintance. "dor" is "they hurt" and also longing.
- Lists that all languages share can collide: "copil" and English "copies", "mai" (more) and the
  month, "vite" (cattle) and French "vite". "zahăr" is therefore not in a shared list.
- "dar" (but) is "to give" in Spanish. "evita" and "false" are also words of other languages. The effect is only
  that a sentence stays together with the sentence near it.
- "mit" (myth) is not in `DENIAL`, because it is "with" in German. The other forms are in the list. "El" (he) is an
  article in Spanish, "ei" is an egg in German and "mele" is apples in Italian, so they are not in `HERE`.
- "o" and "îl" (it) are not in `THIS`, because they are short words in many languages. A short warning such as
  "Nu o faceți niciodată" is therefore not found with this list.
- "ferite" (protected) is not in `ORDINARY`, because it is "wounds" in Italian.
- Moldova also uses the spelling with "î" in the middle of a word, for example "sînge".

## Remarks on the English text

The English text did not change. These places need a decision from the owner:

- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist.
- `Notice` 39 calls the characters of Hindi and Chinese "letters".
- `car-in-flood` steps 1 and 2, `chemical-exposure` step 6 and `battery-fire` step 1 are difficult to follow.
- `dehydration` step 5 and `campfire` step 6 repeat an earlier text.
- `cpr-adult` and `cpr-child` use different conditions for "will not give breaths".
- `forced-crime` and `forced-labour` say "do not approach either person" without naming the two persons.
- `flooded-well` says "at least 7 to 10 days".
- `power-cut`, `ice-storm` and `generator-fuel` give some distances only in feet. In
  `light-and-heat-without-power`, 1 metre and more than 3 feet are not the same limit.
- `river-rescue` tells the reader to use an AED but does not mention the pads.
- `safer-water` gives a range of 5–9 % but the doses are for 6 % and 8.25 %.
- `sewer-backup` gives advice from Seattle in the general text.
- `wound-infection` lists the signs of shock without "and" or "or".
- `tick-bite` step 4 ends with "or getting worse". It is not clear what gets worse. The Romanian text says that the condition gets worse.
- Some general texts name services that exist only in the United States, for example EPA, NIOSH and CyberTipline.
- `leaving-safely-online` step 6 says "that device" but the text before it names only the new device.
  The Romanian text says "a device that can have spyware".

## Doubts

A person who speaks Romanian must decide these items:

- "Apă rece" for cool water in burns and heatstroke. The alternative is "apă răcoroasă".
- The names of rare objects: "sac cu coardă de salvare" (throw bag), "țepușe de gheață" (ice picks),
  "acumulatoare frigorifice" (ice packs), "aparat de conservare sub presiune" (pressure canner), "răcitor prin
  evaporare" (evaporative cooler), "torent vulcanic de noroi" (lahar).
- "Alertă de tsunami de nivel mai mic" for a tsunami advisory. No fixed term was found.
- "Vizibilitate aproape zero" for a whiteout.
- The names of sea animals in `marine-sting`: physalia, cubomeduză, dragon de mare.
- The polite plural in the cards for children.
- "Text necriptat" for "plain text" in `share-status`. The English can mean a text without formatting.
- Labels of other apps and systems. No Romanian document confirmed them, so they stay in English with an
  explanation in Romanian: "Linked Devices", "Settings", "Privacy and Security", "Two-Step Verification",
  "Devices" and "Change Number" in the messenger guides, "Remote Lock" on Android and "iPhone Handoff".
- The two actions for a found item in `hidden-tracker` step 8 are descriptions, not labels.
- "Caserole" for casseroles in `cooking-temperatures`. The text adds an explanation.
- Labels in `hidden-tracker` and in the cards about Safety Check: "Redați un sunet",
  "Transfer rapid eSIM" and "Notificări de urmărire". A part came from Apple documents and
  a part from the model. They were not compared with an iPhone in Romanian. The labels of Briar
  and Meshtastic stay in English or come from the model.

- "Cronometru" for the timer. iOS calls a countdown "Temporizator". The word has more than 35 uses.
- "Invalidați acum codul anterior" for "Expire Previous Passcode Now". No Apple document confirmed the label.
- Words that the lists share between languages. "Copii" has the same key as "copy", "copil" is similar to
  "copies", "baut" is a German word and "durere" is similar to French "durer". Only a language filter in the code corrects this.
- `fold` in `Core/src/search.rs` does not change the old letters "ş" and "ţ" to "ș" and "ț".
- "I s-a rupt apa" and "a dat mașina peste" need new pairs in `search.SIGNS`.

## Checks that did not take place

- No professional, native speaker or user read the text.
- No app build, simulator, speech or layout check took place. Long Romanian labels can be clipped.
- The search tests did not run with the new lists.
- The subagents did not read the search phrases of the guides. The second vendor read them before.
- The last six corrections, in `electricity-water`, `older-weather`, `unresponsive`, `wildfire-smoke` and
  `answers.ORDINARY`, use the words of the second vendor. They did not get another check.
- The phrasebook was not compared again.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/5/text` | The generator restriction applies only to starting it, while the source requires outdoor operation at the specified distances throughout use. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | The specified generator clearances are expressed as requirements for starting the generators rather than operating them. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/phrase/2` | The tent porch is reduced to the entrance, losing the enclosed vestibule cooking scenario. | Corrected the search query. |
| OpenAI | `carbon-monoxide/steps/1/text` | The recovery-position instruction describes only a weak response and can exclude an unresponsive person who is breathing normally. | Updated the translation to match the English source. |
| OpenAI | `chimney-fire/phrase/4` | The translation adds the chimney as the confirmed source of the flames. The search phrase only reports flames above the roof. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/4/text` | The prohibition on touching controls is narrowed to buttons or knobs, potentially excluding other controls. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/3` | The search phrase omits the specified fuel, butane. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/7` | The portable stove associated with the cylinder is omitted from the search scenario. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The LPG qualifier is missing, losing a specific fuel search term. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/11` | The translation changes an imminent intention to cook into a past intention, losing the immediate timing of the hazard. | Corrected the search query. |
| OpenAI | `gas-cylinder-safety/steps/1/text` | The pressure relief valve instruction narrows combustible items to flammable items, potentially excluding materials that burn less readily. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/scope` | The scope is narrowed from anywhere outside a flat to its doorway. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/5/text` | Feeling sick is narrowed to nausea, potentially excluding other symptoms of illness during a gas leak. | Updated the translation to match the English source. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The heater clearance applies to all combustible materials. The translation narrows it to flammable materials. | Updated the translation to match the English source. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The prohibition covers starting a generator indoors but does not explicitly prohibit operating an already running generator there. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | The translation prohibits connecting another appliance but does not cover using an existing shared flue. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/1/text` | The clearance requirement is narrowed from all combustible materials to flammable materials. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/4/text` | The prohibition on any liquid that burns is narrowed to flammable liquids, potentially excluding less readily ignitable combustible liquids. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/7/text` | A nonflammable surface is not necessarily noncombustible. The source requires a surface that cannot burn. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The water is now cool and not cold. The phrase for changes in vision is natural. The last wording corrections had no second check.
