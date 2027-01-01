# Hungarian translation: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Hungarian translation of the app was made and checked. The
guides are in `Luchina/Resources/GuideTranslations/hu/`. The other texts are in
`translation-drafts/hu/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Hungarian text with the English text. It did not check if the advice is correct.

## Method

1. The glossary and the titles of all cards came first. The glossary used the terms of
   `Luchina/Resources/Phrasebook/hu.json`.
2. Claude Opus 5.6 translated the catalogs, the first 457 guides and the other draft files. The
   main session and its subagents did the work, with two subagents at most at one time.
   Scripts only assembled JSON files and replaced one fixed term with another. No
   translation service was used.
3. The same model compared the guides with the English text again. It looked at the order of
   actions, negations, limits and conditions.
4. A model from a second vendor compared the texts in the section "Second vendor" with the
   English text.
5. The same model from the second vendor compared the corrected urgent guides again.
6. These commands examined the format, the values and the completeness:

   ```bash
   python3 scripts/guide-translations.py check hu
   python3 scripts/language-draft.py check hu
   ```

## Glossary

The texts use the formal address (`Ön`) in all cards, also in the cards for children.
Quotation marks are „…”. Values such as `{cooling}` stand without a case ending. If a
value needs an ending, the sentence has a noun after the value or a different structure.

| English | Hungarian |
| --- | --- |
| call emergency services | hívja a segélyhívót |
| emergency number | segélyhívó szám |
| call an ambulance | hívjon mentőt |
| operator, dispatcher | diszpécser |
| rescuers, responders | mentőegységek, a mentésben dolgozók |
| emergency department | sürgősségi osztály |
| CPR | újraélesztés |
| chest compressions | mellkaskompresszió |
| rescue breaths | befúvás |
| AED, shock from an AED | defibrillátor (AED), sokk leadása |
| does not respond | nem reagál |
| responds poorly or not at all | a szokásosnál gyengébben vagy egyáltalán nem reagál |
| gasps at a breathing check | kapkodó vagy hörgő légvétel |
| airway | légutak |
| recovery position | stabil oldalfekvés |
| seizure | görcsroham |
| stroke, heart attack | stroke, szívinfarktus |
| heatstroke, heat exhaustion | hőguta, hőkimerülés |
| hypothermia, frostbite | kihűlés, fagyási sérülés |
| tourniquet | érszorító |
| dressing, bandage | kötés, pólya |
| embedded object | a sebbe fúródott tárgy |
| choking (object in the airway) | fulladás idegen testtől |
| drowning (in resuscitation steps) | vízbefúlás |
| evacuate | hagyja el a területet, evakuálás |
| shelter in place | elzárkózás |
| the casualty | az illető, a sérült, a beteg |
| shelter (evacuation, attack, other) | befogadóhely, óvóhely, menedék |
| warning, alert | figyelmeztetés, riasztás |
| drop, cover, hold on | ereszkedjen négykézlábra, menjen fedezékbe, kapaszkodjon |
| fumes | gáz vagy gőz |
| carbon monoxide alarm | szén-monoxid-érzékelő |
| power line | villanyvezeték |
| jump clear (of a vehicle) | ugorjon el a járműtől |
| generator, power bank | áramfejlesztő, külső akkumulátor |
| wildfire | erdő- vagy bozóttűz |
| flash flood, storm surge | villámárvíz, vihardagály |
| bleach | fehérítő (hipó) |
| signal, text message | térerő, SMS |
| walkie-talkie | adóvevő |
| abuse, abuser | bántalmazás, bántalmazó |
| sexual assault | szexuális erőszak |
| Emergency SOS (iPhone) | Vészhelyzeti SOS |
| Personal Hotspot, airplane mode | Személyes hotspot, Repülőgép mód |
| Significant Locations | Jelentős helyek |
| Low Power Mode | Alacsony töltöttségű mód |
| call history | hívásnapló |
| home preserves | házilag tartósított élelmiszer |
| perishable food | romlandó élelmiszer |
| cooler, ice pack | hűtőtáska vagy hűtőláda, jégakku |
| poison centre | toxikológiai központ |
| tracker | nyomkövető |
| passcode | jelkód |
| two-factor authentication | kétfaktoros hitelesítés |
| private way back into an account | a fiókhoz való hozzáférés visszaszerzésének módja |
| support service | segítő szolgálat |

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Guides | All 207 guides with `"urgency": "immediate"`, `app.regions` and `app.shelter`: 209 of 209 IDs, in 45 packets |
| Catalogs | `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`, in 5 packets |
| Draft words | The words, terms, queries and test sentences of the draft, in 2 packets |
| Findings, guides | 594: 214 high, 314 medium, 66 low |
| Findings, catalogs | 133: 41 high, 82 medium, 10 low |
| Findings, draft words | 194: 106 high, 76 medium, 12 low |

Each packet ended with a list of the compared IDs. Each finding was compared with the
English text. Most findings were accepted and corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| Terms for gasps could also mean fast breathing | "kapkodó vagy hörgő légvétel" at each breathing check |
| "Responds poorly" was "alig reagál" (barely) | "a szokásosnál gyengébben". "Alig" stays only where the English text says "barely". |
| "Or" let abnormal breathing alone start CPR | Rewritten: no response and abnormal breathing are both necessary |
| The condition "no injury suspected" was not clear | "ha nem merül fel sérülés gyanúja" and equal forms |
| "Keep in sight" could mean "keep in mind" | "ne tévessze szem elől" |
| "Swim clear" did not say of what | The text now names the current |
| "Report the location" could mean the location of the fire | The text now says the location of the person |
| "Fully recovered" was only "conscious" | Corrected |
| "Fire emergency plan" was a plan of the building | Corrected |
| In a dog CPR step the rescuer could be the one on the side | The dog is now the subject |
| "Stay low under the smoke" was "stay low in the smoke" | "a füst alatt" |
| An exit "I can use" was only "a usable exit" | The text now names the person |
| Feet together near a fallen line was not clear | The two feet of each person touch, and the soles stay on the ground |
| Details added to or lost from search phrases | Corrected in each location |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use "roham" in place of "görcsroham" for a seizure | "Görcsroham" is the usual Hungarian name. The scope says that a seizure can occur without shaking. |
| Use "autósegély-szolgálat" for roadside assistance | "Autós segélyszolgálat" has the same meaning. |
| Use the term for agonal gasps also for a conscious swimmer | The person is conscious and controls the breathing. The term for a breathing check would be wrong. |
| The title "Fojtogatás, a nyak elszorítása" is too wide | The two terms together agree with the English title and scope. |
| "Sugárveszély" is not exact for a radiation emergency | It is the usual Hungarian name of the hazard. |
| Findings about draft words that ignored the context, the units dkg and dl, or the fixed test sentences | The words are correct for their function, or the English fixture sets the text. |

## Second pass

After the corrections, the same model with the same settings compared all 209 IDs again on
2026-12-31, in 48 packets. This pass asked only for serious defects. It gave 20 findings: 17 high
and 3 medium. Seventeen were accepted as proposed or with small changes. Examples:

- `hypothermia`: initial breaths applied to each person from the water. Now they apply after drowning.
- `drowning-symptoms`: the call for a child did not include a child who does not respond at all.
- `earthquake`, Kyrgyzstan: "leave the ground floor" is now "leave the building".
- `leave-now`: the warning near a gas leak named only light switches. Now it names all electrical switches.
- `after-drowning`: the instruction to tilt the head could apply after a possible neck injury.
- `seizure`: one label still had "barely" for a poor response.

One finding about `storm-surge`, step 5, got a different correction. Two findings about
`swept-off-rocks` were rejected, because the swimmer is conscious.

Then the model compared 16 guides again, because they changed after the second pass or during it, in 6 packets. This gave no findings. The last correction in `storm-surge` did not get
another check.

## Update for the food and digital safety guides

On 2026-12-31, the translation got 35 new guides and the changed parts of 35 other guides.
It also got 312 interface strings, the search terms of the new guides and one test sentence.
Two strings that are not in the app now were removed. The same model did the translation in
the main session. There are now 492 guides.

### Prohibitions in lists of verbs

After one "do not", a reader can take the next verb of a list for an instruction. A script
selected the sentences of all guides and interface strings that have a prohibition and a
second verb without a negation. The model read these 261 sentences of the guides and 6 of the
strings. These texts changed:

| Text | Change |
| --- | --- |
| `gas-smell`, `missing-child`, `rockfall`, `broken-bone`, `child-fever`, `spare-phone`, `app.shelter` | The negation is now before each verb |
| `storm-surge`, `swept-away`, `child-blackmail` | The instruction after the prohibition is now apart from it |
| `cpr-child` and the related string | The position of the arm is now clearly an instruction |
| `Water`, the string about plain bleach | The storage condition is now a sentence of its own |

The script finds verbs by their endings. Thus it can miss a sentence.

### Check by the second vendor

The model, the tool and the settings were the same as in the section "Second vendor".

| Item | Value |
| --- | --- |
| Guides | 60 of 60 IDs, in 8 packets: the 35 new guides, 14 guides with changed text, `battery-warning` and 10 other guides with a changed prohibition |
| Strings | All 312 new strings, in 1 packet |
| Findings, guides | 146: 53 high, 54 medium, 39 low |
| Findings, strings | 17: 3 high, 8 medium, 6 low |
| Final pass, serious defects only | The same guides and strings, in 9 packets: 2 findings. Both were corrected. |
| Last check | `child-blackmail`, `email-access`, `messenger-access` and `thawed-food`: no findings |

A first run had no instructions because of a wrong file path. It does not count as a check.
Some of its suggestions for the strings were useful and were accepted.

Most findings were accepted. The main groups are:

| Finding | Resolution |
| --- | --- |
| `fridge-without-power`: the reader, not the dry ice, must not touch the food | Corrected |
| "Visszalépési mód" did not mean a way to get back into an account | Rewritten in each guide |
| "Befőtt" usually means preserved fruit | "házilag tartósított élelmiszer" |
| "Evőeszköz" means only cutlery | "konyhai eszköz" |
| `food-poisoning`: a delay of the call to a doctor was not clear | Rewritten |
| `thawed-food`: temperature and time both had to be unknown | One unknown value is now sufficient |
| "Tiszta" for clear water can mean safe water | "Átlátszó, színtelen" |
| A temperature before "hőmérsékleten" had no correct ending in speech | "legfeljebb … Celsius-fokos hőmérsékleten" |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| "A szokásosnál gyengébben" for a poor response | This is a decision from the first check |
| The titles of `backup-communication` and `food-supply` are too short | The scope below the title gives the purpose |
| "Viber" is not in the English search terms of `messenger-access` | The word helps the search in Hungary |

### Names of iPhone functions

The Hungarian support pages of Apple confirmed these names: "Vészhelyzeti SOS", "Személyes
hotspot", "Repülőgép mód", "Jelentős helyek", "Követési értesítések", "Keresés a közelben",
"Talált tárgy azonosítása", "Ellopott eszköz védelme" and "Biztonsági ellenőrzés". The first
four replaced incorrect names in the full translation.

## Language check with subagents

On 2026-12-31, subagents and the second vendor compared the full Hungarian text with the English
text. The procedure is in `docs/LANGUAGE_DRAFTS.md`. The subagents used `claude-opus-5-6`. They only
read files, and they did not write the translation. The second vendor used the model and the settings
from the section "Second vendor". One session made all changes, after it compared each finding with
the English text. Before the check, 11 new strings of `Checklists` were translated.

| Part | Subagents, findings | Second vendor, findings |
| --- | --- | --- |
| 280 guides that are not immediate | 85 | 500: 152 high, 258 medium, 90 low |
| 207 immediate guides, `app.regions`, `app.shelter` | 97 | Compared before, see the sections above |
| The same 207 guides, only the person in each step | 85 | - |
| All strings of the interface | 19 | 94: 7 high, 41 medium, 46 low |
| Search and answer words | 29 | 20, only the changed lists: 10 high, 10 medium |
| The 34 texts of `language-draft.py around hu` | 2 | 1 |
| Corrected texts: 435 texts of guides that are not immediate | 19 | - |
| Corrected texts: 166 texts of immediate guides | - | 52: 28 high, 23 medium, 1 low |
| Last pass: 85 guide texts changed after that, and 71 changed strings | - | 21: 15 high, 6 medium |

The 20 guide texts and the string that changed because of the last pass did not get another check. The
session compared these corrections with the English text, and the format checks report no error.

The record of the 34 texts near the steps is [reviews/hu.json](reviews/hu.json). Each vendor read
all 34 rows of the final text.

### Main corrections

| Finding | Resolution |
| --- | --- |
| With the formal address, a clause without a named person reads as "you" or "your". Examples: "pinch your nose", "if you cannot swallow", "if you are no better". | The step now names the casualty, the child or the animal. This is the largest group. It includes resuscitation, `seizure`, `low-blood-sugar`, `child-danger` and `heatstroke`. |
| "Above the object" for a tourniquet could mean on the object | "a tárgytól is a törzs felé" |
| "Record privately" was "record secretly" | "úgy, hogy más ne láthassa" |
| "Someone who lives outside the area" for a contact who is outside the area | "a területen kívül tartózkodó" |
| "Ha evakuálnia kell" can mean that the reader must evacuate other people | "ha el kell hagynia a területet" |
| `tooth-injury`: a dry container could be sufficient | The container now has milk or saliva |
| `kitchen-cleaning`: the reader used the bleach before the check of the label | The check of the label is now first |
| `neighbourhood-communication`: a sentence could mean "stay, and ignore the instructions" | Rewritten |
| `exposed-heat`: only a person other than the reader had to stop and cool down | The text now names the person who has the signs |
| `kidnap-travel`: the traveller, not the contact, had to call the consulate | Corrected |
| "Low Power Mode" had a name that iPhone does not use | "Alacsony töltöttségű mód", from the support pages of Apple |
| "Óvóhely" for each place of shelter | "Védett hely" where the English text does not mean an official shelter |
| "Szövet" near a burn can mean body tissue | "Ruhaanyag" |

Some titles changed. No text gives an old title.

### Changed word lists

- `SIGNS`, `STATES`, `BLOOD` and `DENIAL` have more forms, for example "vajúdik" (is in labour).
- `HEALTH` now has "fájdalomcsillapító", "lázcsillapító", "kapszula", "szirup" and more names of
  medicines and illnesses. Some of them look like usual words. Thus `ORDINARY` has approximately 60
  more words, for example "szolgáltató", "állat", "kimaradás", "kolléga", "nyugta" and "gomb".
- "Kúp" (suppository) is also "cone". "Gomba" (mushroom) is near "gomb" (button).
- `SupplyLabel` now has the usual short forms "felh" and "lej". "Lej" is also the currency of Romania.
- "Betört" (broke in) is not a sign of a flood, because a window can also break.
- "Folyik" (flows) is not a sign of bleeding, because water also flows from a tap.
- "Szülök!" (I am giving birth) alone gives no match, because it is the same as "szülők" (parents)
  in a search without `ő`.
- "Epilepsziás rohama van" gives no match.
- "Vajúdok" (I am in labour) alone gives no match. The pair needs a second word.
- "Lángra" (to a flame) and "bevett gyógyszert" (took a medicine) can open an emergency card for a
  usual question. They stay, because "lángra kapott" and a child who took a medicine are more important.
- "Nem akarok élni" (I do not want to live) is only an exact phrase. A longer sentence can miss it.

### Rejected findings

| Finding | Reason |
| --- | --- |
| `suspicious-item`: the item, not the person, must be out of sight | The line of sight is equal in both directions. The Russian source and step 1 say the same. |
| Remove the English names of iPhone functions in brackets | The Hungarian names were not confirmed on an iPhone. The English name helps to find the function. |
| Remove synonyms from the search terms, for example "ampulla", "node", "viber" and "sextortion" | They help the search |
| "Egészségügyi hatóság" for a health service, `flooded-well` | In Hungary, an authority does this work |
| Use the names of two cards in one title, `sudden-confusion` | The card with that title does not exist |
| "Gyengén" for a poor response | "A szokásosnál gyengébben" is a decision from the first check |
| "Orca" for a cheek, `recovery-position` | The word is old. "Az arca közelebbi fele" is clear. |

## Search

The search folds the text of the person and the terms of the cards. These facts are
important for Hungarian:

- `fold` in `Core/src/search.rs` does not change `ő` and `ű`. A person who writes "tuz" does
  not find "tűz". The draft has ASCII forms of the most important words, but not of all words.
  This is a gap in the shared code. If `ő` becomes `o`, then "nő" (woman) becomes "no".
- "No" is not a Hungarian negation in the draft. "Nő" (woman, also "grows") is a word for a person,
  but only with the letter `ő`. The form "no" is not in the lists.
- The search was not run with these words in the Rust and Swift tests, because this task did not
  permit a build.

These words of Hungarian are also usual words, or words of another language:

| Hungarian word | Other meaning |
| --- | --- |
| vér (blood) | after folding "ver" = beats |
| vért (blood, object) | after folding "vert" = green in French, "beaten" in Hungarian |
| sokk (shock) | near "sok" = many |
| lövés (shot) | after folding "loves" in English |
| férj (husband) | near "ferry" in English. The bare word is not in the list of partners. |
| fel (up) | near "fell" in English |
| már (already) | after folding "mar" = bites, and "sea" in Spanish |
| fog (tooth) | "will" in Hungarian, and mist in English |
| por (dust) | "for" in Spanish |
| lóg (hangs) | after folding "log" in English |
| orr (nose) | near "or" in English |
| levél (letter, leaf) | after folding "level" in English |
| ló (horse) | after folding "lo" in Spanish and Italian |
| pince (cellar) | "pince" in French |
| most (now) | "bridge" in Polish, and "most" in English |
| bőr (skin) | near "bor" = wine |
| út (road) | after folding the same as "üt" = hits |
| hét | "week" and "seven" in Hungarian |
| labor (laboratory) | "labor" in English. The word is not in the list for blood. |
| fuldoklik | "chokes" and "drowns" in Hungarian |
| nem kap levegőt | The person can be conscious, so it is not a sign for CPR in the draft. |
| szül (gives birth) | near "szülő" = parent |

### Word lists for warnings in answers

`main` added seven lists that keep a warning or a prohibition in an answer. The draft has them:
`answers.ORDINARY`, `answers.CAVEAT`, `answers.DENIAL`, `answers.NEXT`, `answers.THIS`,
`answers.ABBREVIATIONS` and `search.HERE`. The smoke pair of `search.SIGNS` had the words for
"kitchen". It now also has forms such as "konyhámban" (in my kitchen).

For `answers.ORDINARY`, a script outside the repository copied the comparison of `is_health_word`.
It listed the words of the Hungarian texts that look like a health word. The list has only ordinary
words from that output and some usual words of a home. A form of an illness, a wound or a medicine
is not in the list.

These decisions and risks are important:

| Word | Decision |
| --- | --- |
| de, ám (but) | Not in `CAVEAT`. "De" and "am" are very frequent in other languages. A sentence that starts with "De" does not keep the sentence before it. |
| bár (although) | In `CAVEAT`. After folding it is the same as "bar" in other languages. The result is only a longer answer. |
| ne (do not) | In `DENIAL`. It is also a usual word in French and Italian. The result is only a longer answer. |
| az (that) | Not in `THIS`, because it is also the article. "Azt" and "azokat" are in the list. |
| lent (below) | In `NEXT`. It is also an English word. |
| máj. (May) | In `ABBREVIATIONS`. "Máj" is also "liver". A sentence that ends with this word joins the next one. |
| old., ill., min. | Not in `ABBREVIATIONS`, because they are words of other languages. |
| én, mi, rám | Not in `HERE`. "Mi" is also "what". |
| ház, autó | Not in `HERE` without an ending, because they are usual in questions about preparation. |
| hányas, lazán | Not in `ORDINARY`. After folding they are the same as "hányás" (vomiting) and "lázán" (on the fever of a person). |
| harapós, sebes, verés, szúró | Not in `ORDINARY`, because they can tell about an injury. |

The second vendor examined the seven lists. It found the errors "hányas" and "lazán", which are now
corrected, and missing forms, which are now in the lists. It did not examine the lists again after
these corrections.

### "Stop" and "avoid" before a list

A script listed the Hungarian sentences with "hagyja abba", "kerülje", "állítsa le", "fejezze be" and
similar verbs near a list. The model read 231 sentences. One sentence changed: `rip-current`, step 3.
It is now "Ha elfárad, hagyja abba az úszást. Lebegjen a vízen, és jelezzen segítségért." The full stop
separates "stop swimming" from "float and signal". The second vendor compared this guide with the
English text after the change and reported no error.

## Known limits and doubts

- Distances in feet, yards and pounds, and temperatures in °F, stay as in the English text. These
  units are not usual in Hungary. The cards about generators, cooking and heating without power,
  and some cards about storms, have them.
- `NIOSH` and `N{mask}` are American marks. The mark that is usual in Hungary is `FFP`.
- The supply labels have no unit for 10 g or 1 dl. Hungarian labels often use `dkg`, `dag` and `dl`.
- The names of the iPhone settings and buttons come from the model. They were not compared
  with an iPhone in Hungarian. The section "Names of iPhone functions" lists the names that
  Apple confirmed. Examples of names without a confirmation are "Elveszett mód",
  "Vezérlőközpont", "A megosztás és a hozzáférés kezelése", "vészhelyzeti visszaállítás" and
  the command to make the previous passcode expire. The
  Briar button in `nearby-messengers` was not compared with the app.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist. `older-weather` names the two cards "Hőguta" and "Hőkimerülés".
  `sudden-confusion` names only "Hőguta", because the sentence is about suspected heatstroke.
- `tick-bite` gives advice for the United States, the United Kingdom, Moscow and Australia. It has no
  advice for Hungary.
- `cannot-call-safely`: this check did not examine how 112 in Hungary answers a silent call.
- `family-tracing`: the official Hungarian name of the Red Cross service was not examined.
- `app.regions` has digits and place names of other countries. The Hungarian forms of the names come
  from the model.
- `storm-surge`, step 5: the English sentence about staying outside the zones can be read in two
  ways. The Hungarian text says to stay outside the zones, but only if that place is safe and there
  are no other instructions.
- `trip-plan`, step 3: the contact is the person who raises the alarm.
- `unexploded-device`: "or if unsure" became "also not if you are not sure".
- The cards for children use the formal address, as the other cards do. An informal address can be
  more natural for a child. The owner can decide.
- These terms are correct in meaning, but a reader may not know them: "tűzfront", "tűzfészek",
  "hópárkány", "iszapár", "lajtoskocsi", "dobozventilátor", "személyi helymeghatározó jeladó (PLB)".
- "Hiszek Önnek" and "Engedjen el!" are correct, but they can sound stiff.

## Checks that did not take place

- No person who speaks Hungarian read the text.
- The last corrections of some texts did not get another check. The section "Language check with
  subagents" gives the numbers.
- The second vendor did not compare the test sentences again.
- No one ran the app, the Rust tests or the Swift tests with the Hungarian text.
- No one examined the length of the texts on a screen or the speech of the Hungarian voice.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `gas-cylinder/steps/2/text` | "gázszolgáltatóját" normally means the piped-gas utility, so the user may notify the wrong company. The source means the cylinder's supplier, which the other cylinder strings call "forgalmazó". | Updated the translation to match the English source. |
| Anthropic | `generator-safety/steps/0/text` | "tüzelőberendezés" means heating or combustion equipment such as stoves and boilers, and does not naturally include a generator. In the generator guide this narrows the trigger "anyone feels ill near a fuel appliance" so that it seems to exclude the generator itself. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/steps/1/text` | The recovery-position instruction refers only to someone who responds weakly, excluding someone who does not respond at all but breathes normally. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/14` | The translation substitutes generic gas for combustion fumes, which can redirect the search toward a fuel gas leak. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The final sentence can be understood as an instruction to inspect the chimney or adjust the damper without delay, reversing the warning against delaying evacuation. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The translation restricts urgent medical advice after possible exposure to carbon monoxide alone, although the source covers possible exposure in this multi-hazard alarm guide. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/1/text` | The exception for flueless appliances is broadened to all appliances without a chimney, including appliances with another means of exhausting combustion gases. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/1/text` | The prohibition on returning to operate a valve is narrowed to returning to close it. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/5/text` | The translation limits feeling sick to nausea, potentially excluding other forms of illness that warrant assistance and an immediate ambulance call. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/9/text` | The translation names the main switch instead of the main circuit breaker. These can be separate electrical devices. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The age limit in `sepsis` now means younger than the given age. A weak response is now a sign without a comparison with the usual response. The last wording corrections had no second check.
