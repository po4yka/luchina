# Swedish translation: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/sv.json`.

This file records how the Swedish text for Sweden was made and checked.
The guides are in `Luchina/Resources/GuideTranslations/sv/`. The interface and the
search words are in `translation-drafts/sv/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer, lawyer or native speaker read the text. The check compared
the Swedish text with the English text. It did not check if the advice is correct.

## Method

1. The glossary and the titles of all cards came first. Then came the interface,
   the guides, and the search words, test queries and phrasebook.
2. Claude Opus 5.6 wrote the text. The main session and its subagents did the work.
   At most two subagents worked at the same time. A script only assembled the JSON files.
   No translation service was used.
3. The same model compared the translations with the English text again. For parts 1 to 6 of the guides
   (of 20), this second comparison covered only the `immediate` guides.
   For the other parts it did not always cover search words and phrases.
4. A model from a second vendor compared the text with the English text.
5. The findings were compared with the English text one by one. Then the text was corrected.
6. More passes sent the corrected guide text and interface text to the same second vendor.
7. A script compared the number of sentences and the length of each step with the English
   text. It found no missing sentence.

## Models

| Work | Model | Tool | Date |
| --- | --- | --- | --- |
| Translation, comparison, resolution of findings | Claude Opus 5.6 (`claude-opus-5-6`) | Claude Code | 2026-12-31 |
| Second-vendor check | `gpt-6.3-astra`, reasoning effort high | `codex-cli` 0.180.0, read-only sandbox, empty working folder | 2026-12-31 |

## Coverage and findings

The severity is the opinion of the checking model. One defect in a sentence that several
cards use is counted for each card.

| Pass | Scope | High | Medium | Low |
| --- | --- | --- | --- | --- |
| First | 207 `immediate` guides, `app.regions` and `app.shelter` | 133 | 186 | 84 |
| First | the other 250 guides | 104 | 224 | 82 |
| First | the catalogs of the interface | 24 | 67 | 37 |
| First | search words and phrasebook | 154 | 66 | 9 |
| Second | corrected lines of 130 guides, `immediate` guides and `app.` files | 38 | 27 | 12 |
| Second | corrected interface strings | 5 | 6 | 3 |
| Second | all search words and phrasebook | 50 | 18 | 6 |
| Third | all guide lines changed after their last check (248 guides) | 19 | 22 | 7 |
| Third | interface strings changed after the second pass | 0 | 2 | 1 |
| Fourth | guide lines changed after the third pass (46 guides) | 3 | 3 | 0 |
| Fifth | guide lines changed after the fourth pass (5 guides) | 2 | 0 | 0 |

The first pass covered all 207 guides with `"urgency": "immediate"`, `app.regions`,
`app.shelter`, all other guides, the catalogs `Visualizations`, `Localizable`, `Quake`,
`Notice` and `Container`, the search words and the phrasebook.
Most findings were accepted, often with other Swedish words.

## Main groups of findings and their resolution

| Finding | Resolution |
| --- | --- |
| "Alert" was only "vaken" (awake) | "vaken och klar" |
| "Unsure" could mean unsure about anything, and could start CPR on a person who responds | "Om personen inte reagerar och andningen är onormal eller svår att bedöma" |
| "Drowned" ("har drunknat") means that the person is dead | "drunkningsolycka" |
| Facial droop "på ena sidan" was a limit that the English text does not have | "om ansiktet hänger" |
| "Trauma" was only "skada" (any injury) | "skada av yttre våld" where the English text has "trauma". "Skada" stays where it has "injury" |
| "Ringer efter hjälp" excluded a radio or satellite call | "larmar" where the text covers all methods |
| "Lossa" can mean only "make looser" for a rucksack belt | "knäpp upp" |
| "Kontrollera andningen" can mean "check" where the text means "control your breathing" | "få kontroll över andningen" |
| "Kör av vägen" can mean an accident | "kör åt sidan" |
| "Stanna om inte A eller B" was ambiguous | "stanna, utom vid A eller om B" |
| "Hög höjd" allowed a jump from a small height | "från höjd", but "hög höjd" where the English text has "high fall" |
| "Rescuers take over" replaced "medical help takes over" for rinsing of eyes and skin | "tills vårdpersonal tar över" |
| "Skogsbrand" excluded grass fires | The titles and scopes of the urgent cards say "skogs- eller gräsbrand" |
| "Motorstopp" excluded other breakdowns | "fordonshaveri" |
| "Apotekspersonal" is wider than "pharmacist" | "farmaceut" |
| "Should" became "ska" | "bör" |
| "Clammy" was "cold and damp" | "kallsvettig" |
| "Gasleverantörens jour" can be a different service from the gas emergency service | "gasjouren" where the English text has "gas service" or "gas emergency service" |
| "In private" was "ostörd" (undisturbed) | "ingen kan se eller höra dig", or "i enrum" |
| "Accessible transport" was "tillgänglig" (also "available") | "tillgänglighetsanpassad" |
| Seizure titles excluded a seizure without convulsions | "Anfall med eller utan kramper" |
| "Child protection" had no clear Swedish service | "socialtjänsten" |

## Findings that were not accepted

| Finding | Reason |
| --- | --- |
| `insulin-outage`: call only if the backup also fails | "Even on backup" means that the call is necessary while the backup operates. `power-saving` says the same. |
| Use one card name "Värmeslag och värmeutmattning" | This card does not exist. The text names the two real cards. |
| Use "krampanfall" in no list of signs | It is the usual name of the sign. The seizure cards were made wider. |
| Use "Ägare" for the owner of a medicine | "För vem" is the usual question for a medicine. |
| `separated-hiker`: use the singular | The guide speaks to a group. |
| Remove general words, such as "vatten" or "familj", from the names of the search | The English and German lists use the same types of words. The words that could select a wrong urgent card, such as "lågt", "gått" and "rök", were removed. |
| Use "kan", "om", "ni", "barn", "son", "man" and "andas" only for Swedish text | The format has one common list for all languages. The words are in the table of risks below. |
| Add "rök" and "ont" to the lists for danger and pain | See "Search words with a risk". |
| `infant-feeding`: remove "välling" | Parents in Sweden use this word for the feeding of a small child. |

## Update for the new guides

This section records the update of 31 December 2026. The branch received 35 new guides, 35 changed
guides and about 312 interface strings from `main`. The models and the tools are the same as in "Models".

### Text

- The 35 new guides have Swedish text. The changed parts of the 35 changed guides have new text.
- The interface strings, the search words of the new guides and the sentence "Det ryker i mitt kök" are in the draft.
- Four titles changed with the English titles: `hidden-tracker`, `intimate-image-threats`, `phone-surveillance`
  and `unsafe-cans`. The title of `verify-contact` and of `offline-library` changed after the check.
- `wholeDays` ("hela dagar") and `decimalPlaces` ("decimaler") are exact parts of the strings.

### Prohibitions in lists of verbs

A script found the sentences with a negation and more than one verb, in all guides and in the interface draft.
The first model read these sentences. It repeated the negation, or changed the sentence, in 41 guides and in one string.
The two main patterns were:

| Before | After |
| --- | --- |
| "Gå eller kör inte genom översvämningsvatten" | "Gå inte och kör inte genom översvämningsvatten" |
| "Öppna, reparera, återanvänd eller ladda inte" | "Öppna inte, reparera inte, återanvänd inte och ladda inte" |

In `wood-stove` `/steps/1`, the instruction to open the window is now before the prohibition. The English order is different.

### Second-vendor check

| Pass | Scope | High | Medium | Low |
| --- | --- | --- | --- | --- |
| First | the new and changed `immediate` guides: `botulism`, `wild-food`, `battery-warning`, `forced-unlock` | 3 | 4 | 1 |
| First | the other 66 new and changed guides | 22 | 67 | 19 |
| First | the corrected prohibitions in 41 guides | 1 | 3 | 3 |
| First | the interface strings of the update | 0 | 5 | 5 |
| Second | the guide text and strings corrected after the first pass | 3 | 5 | 1 |
| Third | the guide steps corrected after the second pass (9 guides) | 0 | 0 | 0 |

The first pass read the new and changed guides completely. The other passes read only the changed steps, titles and phrases.
The same vendor also read the changed search words, one time. The words that changed after that did not get a new check.

These findings were not accepted:

| Finding | Reason |
| --- | --- |
| "Markera som förlorad" for a lost iPhone | The Swedish support page of Apple has "markera som borttappad". |
| "Nollställ Face ID" | The pages of Apple did not settle the label. The text keeps "Återställ Face ID". See "Open points of the update". |
| Translate "Connect via Bluetooth" | The button of the other app stays in English. |
| Use a word other than "klorin" for bleach | All the guides use this word. |
| Put a subject into "Reagerar inte och andas inte normalt?" | The question is the same in all the guides, and the English text also has no subject. |
| `verify-alert`: a longer title | The scope of the guide tells which alerts it covers. |
| Remove general words from the search names | The English and German lists use the same types of words. Only "hem" was removed from `smart-home-access`. |

### Word lists for generated answers

The seven new word lists are in `words.json`. The words "kök" and "köket" are in the smoke pair of `search.SIGNS`.

- For `answers.ORDINARY`, a script copied the comparison of `is_health_word`. It compared all words of the Swedish guides
  and the draft, and some common words, with the health words. The Rust code did not run.
- These words look like a health word, and they were not in the list. The language check later added "bil", "svänger", "målade"
  and "ränna". A question with one of the other words gets no generated answer:
  - "bil" was not in the list, because it is the same as the Ukrainian word for pain after the change of the letters.
  - "smarta" is the same as "smärta" (pain), and "målade" is the same as a French word for "ill".
  - "ränna" is almost the same as a word for a wound. "Svänger" becomes "svanger" (pregnant in Danish).
  - "Blockera" is in the list, but "blockerad" and "blockerat" can describe an airway. "Skaka", "geting" and "fästing"
    can also be part of a health question.
- Risks with other languages: "men" (but) is an English word, "den" and "dem" are German articles, "så" becomes "sa", and
  "dock" is an English word. In these cases the app can treat a sentence as a limit without a reason.
- "Vår", "man" and "vän" are not in `search.HERE`. They become "var" (where), are a general pronoun, or become "van".
- "Fast" (but) is not in `answers.CAVEAT`, because it also means "firm". The lists cannot contain phrases, for example "om inte"
  and "låt bli".

The lines with "sluta", "undvik" or "avbryt" before a list were read in all guides and in the draft. One was not clear:
`avalanche-self` `/steps/3` said "sluta kämpa och spara på krafterna". It is now "avbryt försöken och spara på krafterna".

The second vendor read the seven lists one time and this sentence two times. The first two corrections of the sentence were not
good: "sluta kämpa" can mean "give up", and "kämpa inte emot" means "do not resist". The present words are the proposal of the
second vendor. "När snön har stannat" could mean snowfall. It is now "När snömassorna har stannat".

"Smart", "läckage", "läckan", "kap" and "mitt" were removed from the lists, and more forms were added to `DENIAL`, `THIS`, `NEXT`
and `CAVEAT`. These findings were not accepted:

- Remove the words for "dangerous" and "mistake": the present languages have the same words.
- Remove "så", "den" and "det": without them, the app can lose a prohibition such as "Gör aldrig så."
- Remove "min" and "någon" from `HERE`: these are the usual words for "my" and "someone". "Min" can also mean "minutes".
- Remove "ex", "ang" and "forts": a sentence that is too long is safe, and the code compares these words with their diacritics.
- Add complete dotted abbreviations: the code compares only the letters after the last point.

The changed lists did not get a new check.

### Open points of the update

- No build, no simulator and no search test ran for this update.
- These labels were not confirmed in Swedish: "Återställ Face ID", and "Länkade enheter", "Byt nummer", "Enheter" and
  "tvåstegsverifiering" in WhatsApp, Signal and Telegram.
- `cook-without-power` and other food guides use the methods and limits of the English source. The check did not
  examine if these limits agree with Swedish advice.

## Language check with subagents

The owner asked for this check. It took place on 2026-12-31, after the text was complete. Subagents that did not write
the text read it against the English text. They could only read. One session checked each finding and made the corrections.

| Part | Model | High | Medium | Low |
| --- | --- | --- | --- | --- |
| 209 `immediate` guides, `app.regions` and `app.shelter` | `claude-opus-5-6` | 0 | 15 | 26 |
| The other guides | `claude-opus-5-6` | 2 | 14 | 38 |
| The catalogs of the interface | `claude-opus-5-6` | 0 | 14 | 20 |
| Search words, terms, queries and test texts | `claude-opus-5-6` | 10 | 10 | 1 |
| The 34 texts near the steps, two passes | `claude-opus-5-6` | 0 | 0 | 0 |

The subagents reported 150 findings. The subagents read all the parts completely, but not `phrasebook.json`. The 11 new strings
of `Checklists` were read as a part of the interface.

The second vendor (`gpt-6.3-astra`) read the 34 texts near the steps two times and found two small errors. Both were corrected, and
the two vendors then read the new text. See [reviews/sv.json](reviews/sv.json). The second vendor also read the guide steps, the
interface strings and the word lists that changed in this check. After its findings, it read the corrected guide steps again.

### Important corrections

- Prohibitions that could look like a command now repeat the negation: `extreme-cold` (do not rub or walk on frozen feet),
  `older-fall` (do not help the person to stand), `snake-bite`, `stuck-in-lift`, `after-strangulation` and others.
- "Safely can" was "säkert kan", which can mean "certainly can". It is now "på ett säkert sätt".
- "Need not" was "måste inte", which can mean "must not". It is now "behöver inte".
- "Control" was "kontrollera", which means "check". It is now "ha kontroll över".
- "Trauma" keeps the exact term "skada av yttre våld". Most places now also give a fall and a blow as examples.
- `cpr-child`: "benet" (the bone or the leg) is now "käkbenet". `heat-exhaustion` and `hot-weather`: the condition "if care is
  difficult" had the sense "if the health service is difficult".
- `after-drowning`: the question about the first breaths now has the words of the second vendor, which include all rescuers.
- "Privately" was "utan insyn", which means "without supervision". It is now "i hemlighet".
- The fixed word for a tornado is now "tornado".
- Interface: "Essential" of an appliance, "What to do" in the shelter, the shut-off valves, and "no signs of life" for a
  relative who did not call.

### Search words

The words of one language no longer change the results of another language. These changes followed a check with a copy of the
comparison in Python. The Rust code did not run.

- New danger pairs: "satt i halsen", "ta sitt liv", "rök" with a room, "få luft", "fått i sig" with a chemical or tablets,
  "påkörd", "överkörd", "tak" and "vattennivån". `search.SIGNS[4]` is `["vill önskar", "dö"]`.
- "Ont" is now a word for pain. The words for a cardiac arrest and a heart attack are no longer in the group for a stroke.
- "Dos", "piller", "panodil", "smärtstillande" and "ont" are health words. "Bil", "svänger", "målat" and "ränna" are ordinary words.
- "Livet", "öppna", "steg", "väcker" and "granat" were removed, because they made ordinary questions urgent. `terms.json` now has
  "handgranat", so that "granne" (neighbour) does not find the guide.

### Findings that were not accepted in this check

| Finding | Reason |
| --- | --- |
| "Nollställ Face ID" | No page of Apple that was opened shows the label. See "Open points of the update". |
| "Om det kan finnas en gasläcka" for "Om gas kan läcka" | The checking model said that a change is not necessary. |
| "Hålla dig säker" is a literal form | Kept in the guides about self-harm and violence. It is clear, and the other form is long. |
| Put "steg" and "väcker" back into the danger words | "Steg för steg" and "vacker" are more frequent. "Stiger", "stigit" and "väcka" stay. |
| Remove "luft", "rök", "tak", "gravid" and similar words, because an ordinary question can match | A missed emergency is worse than an urgent guide that shows too often. |
| "Nödtjänster" for "Emergency services" | The label is above telephone numbers. It is now "Nödnummer". |
| "Hemplan" is a word from sport | It is the fixed name of the function in the app. |

### Open points of this check

- `olika` (different) matches "olycka" (accident), and "kväve" (nitrogen) matches "kväver" (suffocates). Many ordinary questions
  with "olika" thus look urgent. The words "olika" and "kväve" must be added to `OTHER_WORDS` in `Core/src/search.rs`. The draft has no
  place for them.
- "Jag skulle vilja dö" and "Jag önskar att jag var död" do not match `search.SIGNS[4]`. "Vilja", "ville" and "död" could be added there.
- "Min fru är i vecka 38 och har värkar" does not look urgent, because "vecka" is a word of preparation.
- `GuideSearch.people` has "man" (husband), which also means "one", and `GuideSearch.bites` has "bet", which also starts "beter".
- The changed strings and word pairs did not get a new check after the last findings of the second vendor.

## Glossary

| English | Swedish |
| --- | --- |
| emergency number, dispatcher | nödnumret, larmoperatören |
| rescuers; professionals | räddningspersonalen; räddnings- eller vårdpersonal |
| CPR, compressions, rescue breaths | HLR, bröstkompressioner, inblåsningar |
| defibrillator, recovery position | hjärtstartare, stabilt sidoläge |
| gasps | kippande andetag |
| choking | luftvägsstopp (sätta i halsen) |
| tourniquet, dressing, bandage | tourniquet, förband, bandage |
| hypothermia, frostbite | nedkylning, förfrysning |
| poison centre | giftinformationscentral |
| evacuation shelter; public shelter | evakueringsboende; skyddsrum |
| generator, power station, power bank | elverk, portabel kraftstation, powerbank |
| flash flood, storm surge, rip current | störtflod, stormflod, utåtgående ström |
| debris flow, mudflow | slamström, lerström |
| tornado | tornado (the search words also have "tromb") |
| unexploded device | blindgångare |
| domestic abuse, protective order | våld i nära relation, kontaktförbud |
| go bag | krisväska |

The text uses "du" and the neutral word "personen".

These Apple names were compared with the Swedish support pages of Apple: "Fortsätt",
"Spela ljud", "Spårningsnotiser", "Platstjänster", "Systemtjänster", "Flygplansläge",
"Internetdelning" and "strömsparläge".

## Checks that did not take place

- No person who speaks Swedish read the text.
- No build and no simulator ran. The layout of the text on the screen, large text and the
  spoken text were not examined.
- The test queries did not run in the search. Only their format was checked.
- The passes after the first pass did not include the changed spoken lines (`speech`) and search words (`terms`) of
  the guides, or the changed search phrases of the guides.
- These changes have no second-vendor check of their own: a phrase in `older-fall` (`/steps/3` and `/steps/9`)
  after the fifth pass, three interface strings after the third pass, and the changed search words after the second pass.
- The names of these controls were not found on a Swedish page of Apple: "Hitta min iPhone",
  "Behåll hämtad", "Använd endast offlinekartor", "Acceptera" in AirDrop, "Förlorat läge" and
  the transfer of an eSIM. The button "Connect via Bluetooth" of another app stays in English.
- The names "Tyst SOS" and "Chat" were not compared with the 112 app of Georgia.

## Open doubts

- `tsunami`: Swedish has no fixed term for "tsunami advisory". The text has "den lägre varningsnivån
  för tsunami".
- `tap-water-notice`, `food-after-flood`: the text describes the notices. Swedish has no fixed names.
  The term "kokningsrekommendation" is official but not known to all people.
- `flooded-well`: "the local health service" is "den lokala hälsovården". In Sweden, the municipality answers
  questions about wells.
- "The local health authority" is "den lokala hälsomyndigheten". Sweden has no service with this name.
- "Local animal services" is "den lokala tjänst som ansvarar för djur". Sweden has no single service.
- `dam-danger`: "överfallsdamm" is a weir. "Överfall" also means "assault".
- `marine-sting`, `marine-injury`: the names "kubmanet", "stenfisk" and "blåsmanet" need a check.
- `wildfire-smoke`: "box fan" has no common Swedish name. The text gives the English name in brackets.
- `self-defence-law`: the text for Germany says "pågående eller omedelbart förestående" for "present".
- `app.shelter`: "villavagn" is a mobile home. The word "husvagn" is a smaller caravan.
- `unexploded-device`, `radio-procedure`, `distress-signals`: words for a call sign and for foreign
  services stay near the English text.

## Search words with a risk

The search changes å and ä to a, and ö to o. The lists of words are common to all languages.
These Swedish words are the same as words of other languages, or have two meanings:

| Word | Other meaning |
| --- | --- |
| barn | "building for animals" in English |
| man, bad, gift, bett, hot, fall, brand | usual words in German or English |
| son, ont, sin | usual words in French or Spanish |
| kan | "blood" in Turkish (the search ignores this word) |
| om | "person" in Romanian (the search ignores this word) |
| ni | "nor" in French and Spanish (the search ignores this word) |
| andas | "you walk" in Spanish |
| maken | "to make" in Dutch |
| svalt | "swallowed" and "cool" (for a battery: storage in a cool place) |
| rök | "year" (rok) in Polish and Czech |
| dö, dog | "do" and "dog" in English |
| båt, vän | "bat" and "van" in English |
| bil | "beat" in Russian with Latin letters |
| tak | "yes" in Polish |
| åska | the same letters as "aska" (ash) after the change |
| gift | "poison" and "married" |
| vind | "wind" and "attic" |
| tromb | "tornado" and "blood clot" |
| ström | "electricity" and "current" |
| utslagen | "unconscious" and "the rash" |
| överfall | "assault" and "weir" |

Words that were too dangerous are not in the lists: "far" (father, but also "får"), "mor" ("mår"), "tåg",
"häst", "faster", "testa", and "sin" and "svårt" in the list of words that the search ignores.
"Rök" and "ont" were not in the lists at first, because of other languages. They were added in the language check.

## Points in the English source

These points were not changed:

- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion". This card does
  not exist.
- `difficulty-breathing` changes from "the person" to "you" in one step.
- `dehydration`, `child-dehydration`, `expressed-milk`, `frostbite` and `sewage-spill` repeat an
  instruction. For example, `sewage-spill` tells about the check of motors in `/steps/3`, `/steps/12` and `/steps/14`.
- `dislocation` `/steps/1` has "before that" without a clear event. `chemical-release` `/steps/6` has a
  short "If ready".
- `lightning` `/steps/4` has only yards.
- One search phrase of `altitude-sickness` has digits.
- `marine-injury` `/steps/1` has "degrees Celsius" in the written text.

The numbers of the steps start at 0, as in the files.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `interface/scene12` | "går bort" used alone is the common Swedish euphemism for "pass away/die", so the caption can read as "Both people die before they call" instead of saying that they move away from the gas before calling. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/5/text` | The translation restricts the appliance warning to electrical appliances and the enclosed-balcony prohibition to glazed balconies. Both restrictions are broader in the source. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/text` | “Ångor” means vapours and does not clearly cover combustion gases, including carbon monoxide, in the instruction to seek medical care. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/10/speech` | “Ångor” means vapours and does not clearly cover combustion gases, including carbon monoxide, in the spoken instruction to seek medical care. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/4` | The search phrase loses the specific reference to the regulator hose. | Corrected the search query. |
| OpenAI | `stove-season-preparation/steps/0/text` | The Swedish instruction only prohibits connecting another appliance. It does not prohibit using an existing shared flue. | Updated the translation to match the English source. |
| OpenAI | `sudden-confusion/steps/0/text` | “Kör inte bil” limits the driving prohibition to cars, while the source prohibits driving generally. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/6/text` | “Går hemifrån” limits the requirement to extinguish the fire to leaving home. The source also covers leaving the fire unattended without leaving home. | Updated the translation to match the English source. |
| OpenAI | `interface/scene12` | “Går bort” is also a common Swedish expression for dying, making the safety-critical movement before the call ambiguous. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The request for emergency help no longer requires a telephone call. The last wording corrections had no second check.
