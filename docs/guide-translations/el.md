# Greek guide translations: check record

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Greek guide text and the draft of the Greek interface text were made and checked. It is a record of model checks. It is not a professional review and not a human review. No doctor, rescuer, lawyer or native speaker read this text.

## Scope

- The folder [el](../../Luchina/Resources/GuideTranslations/el/) has one file for each of the 492 IDs. The first translation had 457 IDs, and the update below added 35. The IDs include `app.regions`, `app.shelter` and `call.birth`.
- The folder `translation-drafts/el/` has the interface strings and the words for search.
- The translation is from English. The Russian text was used to resolve ambiguous English.
- `call.birth` has only search phrases. It has no instructions to check.
- The text is modern Greek with the monotonic accents. It is for Greece and Cyprus.
- The text addresses the reader in the polite plural. The cards `child-separated`, `lost-child`, `lost-child-outdoors` and `unsafe-at-home-child` speak to a child in the singular.

## Models

| Work | Model | Vendor | Date |
| --- | --- | --- | --- |
| Translation and first comparison with English | Claude Opus 5.6 and its subagents | Anthropic | 2026-12-31 |
| Second-vendor check | `gpt-6.3-astra` through `codex-cli` 0.180.0, read-only sandbox | OpenAI | 2026-12-31 |

The second model received the English and Greek lines side by side, with the search phrases and a list of terms that were already decided. It did not see the Russian text or the app. It did not receive the lines where the speech is the same as the text.

## Coverage and findings of the first translation

| Pass | Cards | High | Medium | Low |
| --- | --- | --- | --- | --- |
| First pass, `immediate` guides, `app.regions` and `app.shelter` | 209 | 167 | 209 | 79 |
| Second pass, only the lines that changed after the first pass | 105 | 26 | 24 | 16 |
| Third pass, only the lines that changed after the second pass, and changed lines of the later groups | 73 | 3 | 12 | 7 |
| Fourth pass, only the lines that changed after an earlier pass | 47 | 10 | 5 | 3 |
| Fifth pass, only the lines that changed after an earlier pass | 29 | 4 | 9 | 1 |
| First pass, all other cards with text | 247 | 99 | 141 | 52 |
| Second pass of all cards, only the lines that changed after an earlier pass | 197 | 23 | 34 | 9 |
| Last pass, only the lines that changed after that pass | 49 | 3 | 6 | 1 |

| Pass, interface text | High | Medium | Low |
| --- | --- | --- | --- |
| First pass, all 48 catalogs | 27 | 111 | 36 |
| Later passes, only the changed strings | 5 | 14 | 3 |

The first pass covered all 207 `immediate` guides, `app.regions` and `app.shelter`. The numbers were counted by a script from the reports, and some reports use free text, so a number can be wrong by a few. The severity is the opinion of the checking model. One defect in a sentence that several cards use is counted for each card or once, as the report gives it.

The second model also read the words of the draft: `terms.json`, `queries.json` and `words.json`. These reports have no severity. Missing forms of words were added. Remarks about the order of the lists were not adopted, because the lists follow the English and German lists.

Each finding was compared with the English line before a change. Most findings were accepted, often with different Greek words. The changes after the last pass are in nine cards: `after-flood`, `ice-safety`, `face-injury`, `infant-sleep`, `emergency-shelter`, `toilet-without-water`, `camp-hygiene`, `animal-bite` and `exposed-heat`. Only the translating model compared them with English. None of these nine cards has the urgency `immediate`. Two interface strings also changed after their last pass.

## Update for the new guides

On 2026-12-31 `feat/more-languages` brought 35 new guides about food and digital safety, 35 changed guides and 312 new interface strings. The same two models did the work and the check. In this update the second model received only English and Greek text, and it ran in a read-only sandbox without web search.

- The 35 new guides were translated. In the 35 changed guides, each changed part was translated again.
- The draft has the 312 new strings, the search terms of the new guides, new terms for the changed guides and the sentence about smoke in the kitchen. The Greek word for kitchen was also added to the places of smoke in `words.json`.
- These titles changed: `hidden-tracker`, `intimate-image-threats`, `phone-surveillance` and `unsafe-cans`.
- `wholeDays` and `decimalPlaces` in `tests.json` are exact parts of the interface strings.

### Prohibitions in lists of verbs

A script listed the sentences with a prohibition and a second verb in all guides, and it compared the number of negations with the English text. The translating model read the listed sentences. The text already repeated the negation before each verb. One line was not clear and was corrected: `child-fever` line 21, about too many clothes and covers. The script finds only verbs in the usual forms, so a rare form can be missed. The second model checked the 71 cards in the table below for negations. It did not read the other cards again for this check.

### Second-vendor check of the update

| Pass | Cards | High | Medium | Low |
| --- | --- | --- | --- | --- |
| `botulism`, `wild-food`, `battery-warning`, `forced-unlock` and `child-fever`, all lines | 5 | 3 | 6 | 1 |
| The other new and changed guides, only the new or changed lines | 66 | 47 | 52 | 16 |
| Second pass, only the lines that changed after the first pass | 40 | 3 | 24 | 4 |
| Third pass, only the lines that changed after the second pass | 25 | 1 | 3 | 2 |
| Fourth pass, only the lines that changed after the third pass | 5 | 0 | 0 | 1 |
| Interface strings, the 312 new strings | – | 5 | 18 | 2 |
| Interface strings, two later passes of the changed strings | – | 0 | 4 | 0 |

The numbers were counted by hand from the reports. One finding can be about more than one line. The four `immediate` guides had no finding in `wild-food` and `battery-warning`, one in `botulism` and several in `forced-unlock`. All these findings were resolved. The last two changes were not sent for another check: the word order in `unsafe-cans` line 9, and the names of the two states in one string of `Checklists`.

Main types of corrections:

| Type | Example card | Resolution |
| --- | --- | --- |
| “Erase the phone” could mean “switch it off” | `lost-phone`, `phone-surveillance`, `forced-unlock` | «διαγράψτε τα δεδομένα» |
| “Close all connections” was not clear for “sign out all sessions” | `doxxing`, `impersonation` | «αποσυνδέστε … από όλες τις συσκευές» |
| “Codes” became only verification codes | `account-access`, `sim-takeover`, `forced-unlock` | «οποιονδήποτε άλλον κωδικό» |
| The temperature could be the temperature of the oven | `cooking-temperatures` | «μέχρι το εσωτερικό τους να φτάσει …» |
| «θαλασσινά» does not include fish for many readers | `food-hygiene`, `thawed-food` | «ψάρι ή θαλασσινά» |
| “Shelf-stable” became “long life” | `food-plan`, `travel-food` | «που διατηρούνται εκτός ψυγείου» |
| “Keep gloves on” could mean “keep the gloves” | `dry-food`, `kitchen-cleaning` | «Μη βγάλετε …» |
| A height above sea level in place of the total climb | Strings of `Departure` | «συνολική ανάβαση», «συνολική κατάβαση» |

These findings were not adopted:

| Card | Finding | Reason |
| --- | --- | --- |
| `child-fever` | Use “cold and damp” for clammy skin | The source does not say that the skin is cold. Other cards use the same Greek words. |
| `food-allergies` | Replace «άτονο παιδί» | It is the decided term for a limp child. |
| `unsafe-cans` | A longer title for “home preserves” | «σπιτικά τρόφιμα σε βάζα» is the common name. The text of the card names other preserved food. |
| `messenger-access` | Remove `viber` from the search words | Many people in Greece use this app, and the first steps of the card also help them. |
| `cooking-temperatures` | A narrower name for casseroles | The wider Greek name asks for the higher temperature for more dishes. |
| Strings of `Departure` | “Half of the breaks” is a number of breaks and not their time | The screen uses the time of the breaks. |

### Word lists for warnings in answers

The draft has the seven lists `ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS`, `ABBREVIATIONS` and `HERE`. The words for “kitchen” were already in the smoke pair.

- `ORDINARY` comes from a comparison of the 13,654 different words in the Greek guides and strings with the health words of all languages. A script outside the repository copied the comparison of the app and used the letters in “Work for the integration”. The most important result is «στην» (“in the”), which looks like the English “sting”. Forms of «δίνω» (“give”) are not in the list, because they are usual in a question about a dose. «ταμπλέτα» is a pill, so its forms are in `HEALTH`. Only «τάμπλετ», the device, is in `ORDINARY`. The words for “stiff” and “confused” are not in the list, because they describe symptoms. Add a test to the Rust code that «Πόσες ταμπλέτες να πάρω;» is about health.
- `THIS` contains «το» and «τα». They are also articles, but «Μην το κάνετε ποτέ» is the usual form of “Never do this”. The app thus keeps more sentences together than necessary.
- `NEXT` does not contain «κάτω», because «κάτω από» (“under”) is frequent in the guides.
- `HERE` does not contain «του», «της», «τον» and «την», because they are also articles, and «αυτός», because it also means “this”.
- The Rust code did not run with these words, and the second model did not check them.

A script also listed the sentences with “stop” or “avoid” before a list in all guides. The translating model read them. Greek has nouns in these lists or repeats «να» before each verb, so no correction was necessary.

### Open points of the update

- These names were not found in the Greek strings of macOS or of the iOS 26.5 simulator runtime: «Λήξη προηγούμενου κωδικού τώρα», «Οδηγίες απενεργοποίησης» and «Αναγνώριση αντικειμένου που βρέθηκε». Compare them with an iPhone in Greek.
- The names «Συνδεδεμένες συσκευές» and «Αλλαγή αριθμού» in WhatsApp and Signal were not compared with the apps.
- No official Greek interface of Telegram was found. The text gives a Greek name and the English name in brackets.
- The shared string “Done” is a state in the checklists and a button that closes a screen. Its text is now «Έγινε», which is correct for the state. On the button, «Τέλος» is more natural. The app needs two strings.

## Language check with subagents

This check took place on 2026-12-31, after the update for the new guides. The subagents did not write the text and could only read. Their model was `claude-opus-5-6`. The translating model compared each finding with the English text and was the only writer.

| Part | Read | HIGH | MEDIUM | LOW and doubts |
| --- | --- | --- | --- | --- |
| Guides with the urgency `immediate`, `app.regions`, `app.shelter` | All | 1 | 9 | 58 |
| Other guides | All | 0 | 8 | 55 |
| Interface strings | All | 1 | 9 | 27 |
| Example phrases and search terms | All | 5 | 20 | 16 |
| Words in the code, sentences and queries | All, but seven lists without a detailed check | 7 | 7 | 2, and lists of missing forms |
| Corrected lines (306) | All | 0 | 2 | 24 |

The numbers were counted by hand from the reports. The lists without a detailed check are `COMMAND`, `MACHINE`, `ANSWER`, `QUESTION`, `SERVICE`, `STOP` and `ADULT`.

Two models read all 34 texts that stand near the steps. The record is in [review.json](reviews/el.json). After four corrections, the two models read the new text and had no findings. The second model did not read the other corrections of this check.

### Main corrections

- `suicidal-thoughts`: «Πάρτε μαζί τα φάρμακα» could be read as “swallow the medicines”. The text now tells the reader to bring them to the emergency department.
- Air openings of a building are «ανοίγματα αερισμού». «Αεραγωγός» is the airway of a person, a flue or a vent of a car.
- A limp body is «χαλαρό σαν πάνινη κούκλα» in the text. «Πλαδαρό» is only a search word.
- `debris-flow`: a closed road became a curfew. The text now names the closed roads.
- `unexploded-device` scene: “The call goes out” was a telephone call, but the guide forbids a phone. It is now a voice.
- `tsunami` scene: a boat at sea goes to deep water. The old words could mean “towards the land”.
- `suspicious-item`: the reader must not be visible from the item. The old words were only about what the reader sees.
- The shelter is «καταφύγιο» and not «κατάλυμα».
- Five titles changed: `emergency-shelter`, `pet-injury`, `ice-fishing`, `older-weather` and `shared-offline-library`.

### Corrections of the words

- Joined search names with more than three words, or with a word of one letter, can never match. The names of `lost-child`, `cracking-ice` and `difficulty-breathing` were of this type. They now have short names and separate terms. Some names of this type stay on cards that have other names.
- «Έπεσε» (fell) was a name of `no-communication`, and «σβήνω φωτιά» led to a campfire. These words moved or were removed.
- `answers.HEALTH` did not have many medicines, dose forms and symptoms, for example the words for syrup, painkiller, vomiting, fracture and iodine. They are now in the list. Common words that look like them are in `ORDINARY`. The words for “broken” and “burn” are not in `ORDINARY`, because they describe an injury.
- `search.PREPARATION` had words that also occur in an emergency, for example «ανοιχτό» and «εβδομάδα». They were removed.
- `search.SIGNS` has new forms for a stroke, self-harm, a fall, the smell of gas, a trapped person and flood water. «Τραβάει» is not in the pair for a water current, because «τραβάει ρεύμα» is the usual phrase for power consumption.
- `SupplyLabel` has more phrases for the expiry and the production, for example «ημ/νία συσκευασίας».
- In `queries.json`, three words of the group `none` changed, because they are in Greek guides. One sentence about a car in water is shorter.

### Findings that were not adopted in this check

| Item | Finding | Reason |
| --- | --- | --- |
| `REACTION` | Add “speaks” and “hears” | “My father does not hear well” would become an unconscious person. |
| `SIGNS` | Add «έσπασαν» with «νερά» for a birth | A burst pipe has the same words. The terms of the call contain the phrase. |
| `SIGNS` 9 | Add «πετρέλαιο» and «οινόπνευμα» | «Πήρα πετρέλαιο» usually means “I bought heating oil”. |
| `NEXT`, `THIS` | Add «κάτω», «την», «τις», «τον» | They are too frequent in the guides. |
| `DENIAL` | Add «αποφυγή» | “To avoid” is usually the purpose and not a prohibition. |
| `STATES` | Add “dies” | “I am dying of the heat” is a usual figure of speech. |
| Cards that say «φέρτε μαζί σας» | Use «πάρτε μαζί σας» | The present words cannot mean “swallow”. |

## Sources for the terms

- First-aid terms come from the [first-aid manual of EKAB](https://www.ekab.gr/files/entypa/EKAB-protes-voithies.pdf), the ambulance service of Greece, from the pages of the Hellenic Red Cross and from the phrasebook in this repository.
- The names of iPhone settings were compared with the Greek pages of Apple Support and with the Greek strings of macOS. This check changed five names: «Χρήση σε πτήση», «Επείγον SOS», «Ιατρικό ID», «Κίνηση και άθληση» and «Γνωστοποιήσεις παρακολούθησης». The language check changed the last name to «Γνωστοποιήσεις Ανίχνευσης», which is in the strings of iOS 26.5.
- These official pages did not open on 2026-12-31: `civilprotection.gov.gr`, `eody.gov.gr` and the civil defence pages of Cyprus (HTTP 403), `112.gov.gr` (certificate error) and one page of `oasp.gr` (HTTP 404). The terms for alerts, evacuation and earthquakes were thus not compared with these pages.

## Glossary

| English | Greek |
| --- | --- |
| emergency services | υπηρεσίες έκτακτης ανάγκης |
| dispatcher, operator | τηλεφωνητής |
| CPR | ΚΑΡΠΑ |
| chest compressions, rescue breaths | θωρακικές συμπιέσεις, εμφυσήσεις |
| gasps | σπασμωδικές ανάσες |
| does not respond and breathing is not normal, or you are unsure | δεν αντιδρά και είτε η αναπνοή δεν είναι φυσιολογική είτε δεν είστε βέβαιοι γι’ αυτήν |
| recovery position | θέση ανάνηψης |
| defibrillator (AED) | απινιδωτής (AED) |
| drowning | πνιγμός στο νερό |
| choking | πνιγμονή |
| dressing | επίθεμα (γάζα only for gauze) |
| tourniquet | τουρνικέ |
| adrenaline auto-injector | πένα αδρεναλίνης, αυτοενιέμενη αδρεναλίνη |
| seizure as a warning sign | σπασμοί ή επιληπτική κρίση |
| slurred speech | ομιλία που δεν είναι καθαρή |
| limp | άτονος |
| emergency kit | σακίδιο έκτακτης ανάγκης |
| evacuation | απομάκρυνση, εκκένωση |
| wildfire | δασική πυρκαγιά, πυρκαγιά |
| fallout | ραδιενεργή σκόνη |
| fight back | αντεπιτεθείτε |
| respirator | μάσκα αναπνευστικής προστασίας |
| smoke alarm | ανιχνευτής καπνού |
| medicines that thin the blood | φάρμακα που αραιώνουν το αίμα |

## Main types of defects and their resolution

| Type | Example card | Resolution |
| --- | --- | --- |
| Uncertainty about breathing could be a reason for CPR on a person who responds | `clothes-on-fire`, `seizure`, `difficulty-breathing` | «δεν αντιδρά και είτε … είτε …» |
| «Μην οδηγήσετε μόνοι σας» means “do not drive alone” | `sprain` and other cards | «Μην οδηγήσετε εσείς» |
| “Only one object” in place of “only if you see it” | `marine-injury`, `pet-breathing` | «Βγάλτε το … μόνο αν το βλέπετε» |
| A third-person verb where the reader can be the ill person | `difficulty-breathing` | Second person |
| “Crouch” or “drop” became “bend forward” | `lightning`, `tornado` | «χαμηλώστε με λυγισμένα γόνατα», «χαμηλώστε στο έδαφος» |
| “Within reach” became “near” | `older-fall` and other cards | «μπορείτε να φτάσετε» |
| A prohibition became narrower | `seizure`, `febrile-seizure`, `burns` | The added words, for example «με τη βία», were removed |
| “Alert the family” became “cause suspicion” | `forced-marriage`, `forced-travel` | «Μην ειδοποιήσετε … και μην τους κινήσετε υποψίες» |
| “In private” became “when nobody sees you” | `forced-crime`, `forced-marriage` | «όταν μπορείτε να μιλήσετε ιδιαιτέρως» |
| “Stalking” by a bear became hidden observation | `bear-encounter` | «σας ακολουθεί σαν να είστε το θήραμά της» |
| Shuffling away from a power line could mean crawling | `power-line-down`, `electric-shock` | «με μικρά συρτά βήματα» |
| “New” symptoms became symptoms that started a moment ago | `after-strangulation` | «που δεν υπήρχαν πριν» |

Some card titles changed after findings, for example `seizure`, `water-seizure`, `battery-warning`, `cracking-ice`, `separated-hiker`, `cable-car`, `electric-vehicle-crash` and `public-harassment`. All references to these titles changed at the same time.

## Findings that were not adopted

| Card | Finding | Reason |
| --- | --- | --- |
| Many cards | Use another word in place of «τηλεφωνητής», because it can mean an answering machine | The context is always an emergency call, and the phrasebook of the app uses this word. In the cards for a silent call and for a child, the text names the person who answers. |
| `sudden-confusion` | One reference to “Heatstroke and heat exhaustion” became two references | No card has that title. The Greek text names the two real cards. |
| `avalanche` | Use «λαιμό» for the neck | The instruction is about the cervical spine. |
| `pet-injury` | Use «ορθό» for the rectum | Visible blood comes from the anus, and «πρωκτός» is the common word. |
| `whiteout` | Use «μηδενική ορατότητα» in the title | It does not name the cause. |
| `hypothermia` | Write «αυτόματος εξωτερικός απινιδωτής» | «απινιδωτής» is the common word, and other lines give «AED». |
| Interface string “Individual rates” | Remove “per day” | The rates on that screen are for one day. |
| Search words | Add the accents, correct the errors | The queries copy how people type. |

In the cards of the urgency `soon` and `plan`, these findings were also not adopted: another word for «ανιχνευτής καπνού» (it is the common name of a smoke alarm), and a shorter text without «Τμήμα Επειγόντων» in `sprain` and `finger-injury` (the words separate emergency care from care on the same day).

In some lines, two passes asked for opposite changes, for example in `aircraft-emergency`, `bear-encounter` and `emergency-shelter`. The English line decided the final text.

## Words that need care when languages are searched together

- «δεν» (not) becomes `den`, the German article. «δε» and «μη» become `de` and `mi`. Use the Greek list of negations only for a Greek query. The search compares also if a word has Latin letters, so `search.NOT` can contain «δε». `answers.DENIAL` contains «δε» and «μη», because «μη» starts many prohibitions.
- «νερό» becomes `nero`, «μάτι» `mati`, «πλάτη» `plati`, «πάρα» `para`, «ρεύμα» `reuma`, «αλλά» `ala`, «χάπι» `hapi`, «όλα» `ola`, «τα» and «θα» can both become `ta`.
- «κλήση» (call) and «κλίση» (slope) sound the same and get the same key.
- «Παρασκευή» is Friday. Without a capital letter it also means preparation.
- «πνίγομαι» means both “I am choking” and “I am drowning”. It is in the two groups of states.
- «ρεύμα» is electricity and also a water current. «φωτιά» is a fire and also the heat of a cooker.

## Work for the integration

- `fold()` in [search.rs](../../Core/src/search.rs) has no Greek letters. Accents, the final «ς» and Greek typed in Latin letters thus do not match. Map the vowels with and without the accent to one key, «ς» to `s`, «η», «ι», «υ», «ει» and «οι» to `i`, «ω» to `o`, «αι» to `e`, «ου» to `u`, «μπ» to `b`, «ντ» to `d` and «γκ» to `g`. Some people also type `w` for «ω», `h` for «η», `8` for «θ» and `x` for «χ».
- The lists `OTHER_WORDS`, `ONESELF` and `CARRY` have no place in the format of the draft. `OTHER_WORDS` needs «σπασμένο», «σπασμένη», «σπασμένα» and «σπασμένοι» (broken), because the search finds «σπασμοί» (seizure) in them. It also needs «τροχαία» and «τροχαίας» (traffic police), and «φωτίζω», «φωτίζει», «φωτεινό» and «φωτεινή» (light).
- Pair 18 of `SIGNS` finds «αυτοκίνητο» and «νερό» only if they are near. «Το αυτοκίνητό μας είναι μέσα στο νερό» has one word too many and finds nothing.
- The lists `ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT` and `THIS` compare the written form of a word. Remove the accents from this form, but keep the Greek letters. If the form becomes Latin, «δε» is equal to the French and Spanish `de`, «δεν» to the German `den`, «αλλά» to the Italian `alla`, and «το» and «τα» to the Polish `to` and `ta`. The app then finds a prohibition or a limit in almost every text of these languages.
- `HERE` has «μας», which can become the Spanish `mas`. Do not compare these two.
- `sentences()` in [answers.rs](../../Core/src/answers.rs) does not know that «;» is the Greek question mark. A question thus stays together with the next sentence. This is safe, but the app shows fewer answers.
- Make sure that a label in capital letters does not change the final «ς» in search.

## Open points in the Greek text

- The names «Χρήση μόνο χαρτών εκτός σύνδεσης» and «Λειτουργία απώλειας» agree with macOS or iCloud. They and «Να διατηρείται στα Ληφθέντα» are also in the strings of iOS 26.5.
- The option below the power slider in the cards about lost and hidden phones is described in words. Its label was not found.
- Some values can be one, for example `{alone}`, `{breath}`, `{rinse}` and `{hour}`. The Greek noun is written for the value in the source. If a value changes, the noun must change.
- `evacuation-plan` and `dehydration` have decimal values. The app must show a decimal comma in Greek.
- The name «ΔΕΗ» in the search words is only for Greece. The switch on a wall socket in `electric-shock` is usual in Cyprus and not in Greece.
- `abduction-attempt` speaks to a child in one step. It keeps the polite plural because the rest of the card is for adults.
- The terms for avalanche equipment (πομποδέκτης, κοντάρι ανίχνευσης, αερόσακος χιονοστιβάδας), for law (αναγκαία άμυνα, εύλογη βία, διακινητής) and for sea animals (φυσαλία, κυβομέδουσα, πετρόψαρο) were not compared with a Greek specialist source.
- The text uses the masculine form where Greek needs a gender.

## Points in the English source

These points were not changed. The source text is not in the scope of a translation.

- `sudden-confusion` and `older-weather`: the card “Heatstroke and heat exhaustion” does not exist.
- `older-weather`: one line forbids direct heat, and another line tells the reader to warm the trunk gently.
- `severe-bleeding` line 9 and `tourniquet` line 7 give different exclusions for wound packing.
- `car-in-flood` and `sinking-car` give a different order for the window and the children. Lines 5 and 6 of `car-in-flood` differ about seat belts.
- `poisoning` line 11 names the throat, and `swallowed-battery-magnet` line 7 names the oesophagus.
- `altitude-sickness` lines 4 and 7 have different times.
- `after-drowning`: in “No response and no normal breathing, or unsure?” it is not clear what the reader is unsure about.
- `evacuate-or-shelter` line 4: it is not clear if the vents or only the gaps around them must be sealed.
- `after-strangulation` line 10: it is not clear who must learn when to get help.
- `unlawful-confinement` line 5: it is not clear if “Do not try to disarm captors” is only for hostages.
- `after-flood`, `flood-mould`, `children-near-water`, `strong-wind` and `field-toilet` give some distances only in feet, and `lightning` only in yards. `camp-site` mixes feet and metres.
- `sewer-backup` line 8 is only for Seattle. `wildfire-near-home` line 14 names Georgia.
- `sewage-spill` repeats an instruction in line 18.
- The meaning is not clear in `water-uses` line 4, `toilet-without-water` line 4, `infant-feeding` lines 4 and 21, `power-cut` line 10, `accessible-alerts` line 4, `missing-child` line 8 and `child-abducted` line 4.

- `fridge-without-power` lines 9 and 10: it is not clear if the temperature limit is also for thawed food.
- `contact-plan` line 9: “in advance” can be about the check or about the permission.
- `school-pickup` line 4 and `school-reunification` line 5: one uses “or” and the other uses “and” for the conditions of the pickup.
- `after-violence-support` line 8: “non-prescription drugs” can mean medicines or illegal drugs.
- `local-outage` line 7, `radio-mesh` line 6 and `satellite-communication` line 11 name Georgia.

## Checks that did not take place

- No human read the text, and no native speaker read it.
- The app was not built. The length of the labels, the speech and the search were not tried on a simulator or an iPhone.
- The official pages in the section about sources were not read, because they did not open.
- The Rust code did not run with the Greek words. A script outside the repository copied a part of its comparison and tried the test sentences.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `camping-carbon-monoxide/phrase/2` | The front part of a tent does not specifically identify the tent porch or vestibule. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/7` | The translation adds a gas-only restriction to the water heater search. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/20` | The translation omits using the lantern and leaves the timing unclear. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | The masculine pronoun limits replacement to detectors and excludes batteries from the manufacturer's replacement instructions. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/4/text` | The prohibition on indoor use is narrowed to use inside the home. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/10/text` | The translation restricts outlets to those of the chimneys, potentially excluding other exhaust outlets. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/4` | The search loses both the heating-season context and the specific concern about poisoning by gas. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/7` | A gas appliance becomes a boiler of unspecified fuel type, changing the search scope. | Corrected the search query. |
| OpenAI | `gas-cylinder/steps/0/text` | The prohibition on going back for someone is narrowed to re-entering a building to bring them out. A cylinder leak can also occur outdoors. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/3` | The search omits butane, the specific gas identified in the source. | Corrected the search query. |
| OpenAI | `gas-leak-outside/steps/2/text` | Collapse is narrowed to fainting, which can exclude a person who collapses without losing consciousness. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/5/text` | Feeling sick is narrowed to nausea. The instructions also restrict the prohibition on returning and the location report to people left indoors, although the guide covers outdoor leaks. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | The masculine pronoun limits replacement to detectors and excludes batteries from the manufacturer's replacement instructions. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/0` | The Greek search can mean placing the generator in the garage without operating it, losing the specific running hazard. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/8` | The translation describes a generic petrol engine and loses the power-generation context. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/9/text` | The prohibition on indoor use is narrowed to use inside the home. | Updated the translation to match the English source. |
| OpenAI | `power-cut/steps/2/text` | The prohibition on indoor use is narrowed to use inside the home. | Updated the translation to match the English source. |
| OpenAI | `stove-smoke/phrase/4` | The Greek says fumes descend behind the chimney, changing the location and losing the reverse-flow hazard. | Corrected the search query. |
| OpenAI | `interface/stove-smoke.names` | The search terms describe a smoking stove but omit the specific backdraft concept. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check found no error.
