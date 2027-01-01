# Kazakh guide translation checks

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Kazakh content was translated and checked. The script is Cyrillic and
the country is Kazakhstan. The guides are in `Luchina/Resources/GuideTranslations/kk/`. The interface
text, the search words and the test sentences are in `translation-drafts/kk/`. The rules are in
[Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer or
native speaker read these translations.

The step numbers in this file are the numbers in the paths of the source, such as `/steps/3/text`. The first step is 0.

## Scope and models

| Item | Value |
| --- | --- |
| Date of the last corrections and checks | 31 December 2026 |
| Source | English text |
| Files | 492 of 492 guides, and the draft of the interface: 457 in the first set, then 35 new and 35 changed guides in the update |
| Translation and decisions on findings | Claude Opus 5.6 (Anthropic). Subagents of the same model translated a part of the guides, at most two at a time |
| Check by a second vendor | gpt-6.3-astra (OpenAI), `codex-cli 0.180.0` in read-only mode. The commands did not set the reasoning effort |
| Format checks | `python3 scripts/guide-translations.py check kk` gives `kk: correct`. `python3 scripts/language-draft.py check kk` gives `kk: the draft is correct` |

The second model compared the Kazakh text with the English text, line by line. It read:

- all 207 guides with `"urgency": "immediate"`
- `app.regions` and `app.shelter`
- all the other guides
- the catalogs `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`
- the words, the test texts, the sentences, the queries and the search terms of the draft.

`Luchina/Resources/Phrasebook/kk.json` was there before this work. It did not change.

## Passes

1. **Self-check.** The first model compared its text with the English text. This check was not equal for all
   batches. See "Checks that did not take place".
2. **First pass of the second model.** It read all the guides and the parts of the draft in the list above.
   It gave 1342 findings: 544 high, 600 medium and 198 low.
3. **Check of the corrections.** It read again 902 lines that had findings in the first pass. It gave 159 findings.
4. **Second check of the corrections.** It read again 180 lines from the last parts of the first pass and
   from pass 3. It gave 35 findings. It also read again 100 lines of the catalogs and gave 10 findings.
5. **Last check.** It read again 124 lines of the guides that had findings in passes 3 and 4, and 8 captions of the
   catalogs. It gave 40 findings in the guides and none in the captions. It also read again the words, the sentences and
   the test texts, and the search terms of the guides that had findings. It gave 47 findings.

The first model compared each finding with the English text before it made a decision.

### Findings of the first pass

The guides were translated in 18 batches. The second model read them in 8 groups.

| Group | Guides | Findings in immediate guides | Findings in other guides |
| --- | --- | --- | --- |
| 1 | 106 | 157 | 167 |
| 2 | 55 | 82 | 83 |
| 3 | 56 | 69 | 93 |
| 4 | 50 | 53 | 56 |
| 5 | 61 | 52 | 73 |
| 6 | 51 | 82 | 52 |
| 7 | 68 | 69 | 54 |
| 8 | 10 | 18 | 10 |

The findings of `app.regions` and `app.shelter` are in group 8. The catalogs had 101 findings: 85 in
`Visualizations` and 16 in the other four. The words, the sentences, the queries and the test texts had 48.
The search terms had 23.

## Update with the new guides

On 31 December 2026 the branch got 35 new guides about food and digital safety, 35 changed guides and 312 new interface strings.

- Two subagents of the first model translated the 35 new guides. The first model translated the changed parts and the interface strings.
  Each subagent compared its text with the English text once.
- The text of 21 changed guides did not change, because only search phrases were added.
- The new immediate guides are `botulism` and `wild-food`. The changed immediate guides are `battery-warning` and `forced-unlock`.
- The second model read all the new guides, all the changed parts, the new phrases and the new interface strings, not only the immediate guides.
  It gave 133 findings: 48 high, 74 medium and 11 low.
- It then read again 110 lines of the guides and 13 interface strings that had findings. It gave 17 findings. 11 were accepted. The others are
  the terms «mesh-желі» and «жарықсыз» again, and one search phrase.
- The second model did not read the lines that changed after this second check: 11 lines, the word «қайта бағыттау» (forwarding) in 11 guides
  and «қауіпсіз қоғамдық орын» (safe public place) in `phone-surveillance`.

### Prohibitions in lists of verbs

After one "do not", a reader can take the next verb of a list for an instruction. In Kazakh, a sentence such as
«жапқышты жауып, каминді жақпаңыз» can mean "close the damper and do not light the fireplace" or
"do not close the damper and do not light the fireplace".

- A search in all the guides and in the interface strings found 75 different sentences with a verb in the form «-ып/-іп» before a verb with a negation.
  The first model read them all. A second search compared the English lists after "do not", "never" and "avoid" with the
  Kazakh sentences and gave 64 sentences. The first model read these also.
- 35 different sentences were changed. The instruction and the prohibition are now in separate sentences, or each forbidden verb has its own negation.
  The other sentences have one clear meaning.
- The second model read the changed lines. Some of its findings showed that a correction had moved an exception or added an instruction,
  for example in `cannot-evacuate` 3, `cpr-child` 3 and `kidnapped` 9. These lines were corrected again.
- The search uses word forms. A list with another form can remain.

### Word lists for the generated answers

On 31 December 2026 the draft got `answers.ORDINARY`, `answers.CAVEAT`, `answers.DENIAL`, `answers.NEXT`, `answers.THIS`,
`answers.ABBREVIATIONS` and `search.HERE`, and the words for "kitchen" in the smoke pair.

- `ORDINARY` has Kazakh words that the comparison takes for a health word, for example «шықты», «шақыру» and «сияқты» near «шақты» (bit).
  A script outside the repository copied the rule of `answers.rs` and compared all the words of the guides and the interface.
  The first model selected the ordinary words by hand. The Rust code did not run.
- Words that can also be about health stay out of `ORDINARY`, for example «белгілер» (signs, symptoms), «микроб» and «соққы» (blow).
- `HERE` does not have «мен» and «ол», because «мен» is also "and" or "with" and «ол» is also "that".
- `CAVEAT` has «ал» ("but" at the start of a sentence). The same word is also "take". The code looks only at the first three words.
- A search for "stop" and "avoid" before a list found 198 English sentences, and 135 Kazakh sentences with «тоқтатыңыз», «аулақ болыңыз» or «сақтаныңыз».
  The first model read the Kazakh sentences and a part of the English list. No sentence needed a change, because each noun of a Kazakh list has its own case ending.
- The second model read these lists later. See "Language check with subagents".

## Language check with subagents

On 31 December 2026 subagents of the first model that did not write the text read the complete draft, and the second model read parts of it.
The first model compared each finding with the English text before a change. The versions are `claude-opus-5-6` and `gpt-6.3-astra`.

- Eight subagents read the 492 guides and gave 87 findings. Three subagents read the interface strings and gave about 41 findings. One subagent read the word lists,
  the search terms, the sentences and the queries.
- The second model read the word lists two times. It gave 63 and 30 findings. Most of them are missing word forms.
- The second model read 236 corrected texts and gave 33 findings. It read the 40 texts that changed again, in 33 groups, and gave 5 findings.
- A last check of the second model read the corrections of this last group and the changes in the word lists. It gave 5 findings. Two were accepted.
  «Дауыс зорайтқышты қосып, қоңырау шалыңыз» (call on speaker) stays, and «шықты» and «тырысу» stay in `HEALTH`. No model read the text after these two changes.
- The 34 texts near the steps have a separate record in [reviews/kk.json](reviews/kk.json). Both models read the last version and gave no findings.

| Problem | Resolution |
| --- | --- |
| `cook-without-power` 1 had lost "with soap and safe water" and two sentences about contaminated water | The text is back |
| `drowning-symptoms` 0 did not say that any breathing trouble of a child is a reason to call | Each sign is now a separate reason |
| "Otherwise" had an unclear condition in `trapped-by-fire`, `public-building-fire`, `oven-fire`, `power-cut`, `power-restored` and `marine-injury` | The text names the condition |
| `cpr-child` 8 could mean "as many breaths as compressions" for a trained person | The same breaths, after the other number of compressions |
| `power-saving` did not keep "do not switch off a required device" | The prohibition is back |
| "Loose clothing" was «бос тұрған» | «Кең, салбырап тұрған» |
| "Neutral" for the head of an infant was «бейтарап» | «Шалқайтпай, түзу» |
| Three captions put the scalp and not the head in the position | «Басын» |
| "Spyware search, a block" could mean "block the spyware" | «Бұғаттау» is the first word of the list |
| `swept-downstream` 1 asked for the lowest point | "A low point" |
| "Shutoffs" could mean ordinary taps | «Газ бен суды жабатын шүмектер» |

Rejected findings: the button «PDF басып шығару немесе бөлісу» stays, because `meeting-point` names it. The title «Өрт түтінімен тыныс алу» stays.

### Word lists after this check

- Short words that are ordinary in another language are not in the lists now: «у», «шагу» and «ем» in `HEALTH`, «қой» and «мал» in `GuideSearch.animals`,
  «соғысы» in `BREATH`, «талды» in `STATES`, «қойды» in `STOPPED` and «ашық» and «алдын» in `PREPARATION`.
- «Дари», «жара» and «ауру» stay in `HEALTH`, although they are "give" and "heat" in Russian and almost "aura" in French.
  A question that has them gets no generated answer. This is the safe side. «Ал» stays in `CAVEAT` for the same reason, although `al` is a Spanish word.
- The two models did not agree about «дари» and «ал». The owner can change this.
- `ORDINARY` has some Russian, English and Spanish words that a Kazakh health word matches, for example «заранее» and «жараны».

These problems need a change of the code. The draft cannot correct them:

- `has_no_breath` looks at two words. The usual form «тыныс алып жатқан жоқ» has the negation in the third place.
- `starts_with_denial` and the check for a caveat read the first words. A Kazakh negation is at the end of the sentence.
- The comparison of long words takes «Алматы» for «алмай», «тыныш» (quiet) for «тыныс», «сәбіз» (carrot) for «сәбиім», «қызыл» and «қызып» for «қызым»
  and «ұстамаңыз» (do not hold) for «ұстама» (seizure). A list of exceptions is necessary.
- The lists have no language. A pair of signs can thus match with a word of another language.

## Glossary

| English | Kazakh |
| --- | --- |
| emergency services, emergency number | шұғыл қызметтер, шұғыл қызмет нөмірі |
| ambulance | жедел жәрдем |
| CPR, chest compressions | ЖӨР, кеудені басу |
| rescue breaths | жасанды дем беру |
| defibrillator | дефибриллятор |
| unresponsive | жауап бермейді |
| not breathing normally | қалыпты тыныс алмайды |
| recovery position | тұрақты бүйірлік қалып |
| seizure | құрысу ұстамасы, or ұстама where the text includes seizures without convulsions |
| tourniquet | бұрау (жгут) |
| hypothermia, frostbite | гипотермия (қатты тоңу), үсік |
| heatstroke, heat exhaustion | ыстық өту, ыстықтан әлсіреу |
| carbon monoxide, its alarm | иіс газы, иіс газының датчигі |
| smoke alarm | түтін датчигі |
| power | электр қуаты |
| storm, thunderstorm | дауыл, найзағай |
| debris flow, landslide, avalanche | сел, жер көшкіні, қар көшкіні |
| evacuation shelter | уақытша орналастыру пункті |
| take shelter | паналаңыз |
| drain | кәріз жүйесі, су ағатын тесік |
| go-bag | дабыл сөмкесі |
| check-in | хабарласу |
| mesh network | mesh-желі |
| card | карточка |

The reader is always «сіз». Values such as `{cooling}` have no case ending.

## Main corrections

| Problem | Resolution |
| --- | --- |
| "Seal your mouth over" was «аузын жабыңыз» (close the mouth of the person) | «Өз аузыңызбен қамтыңыз» |
| Some conditions let a doubt about breathing start CPR without a check of the response | Each condition now requires no response and also absent, abnormal or doubtful breathing |
| "Send for the defibrillator" could mean that the helper goes to it and stays there | The helper brings the device |
| «Көмекке біреуді жіберіңіз» could mean "send a person to assist" | "Send a person to get help" |
| "Until it is safe" and "while it is safe" were not different in some lines | Each line has the correct limit |
| A shuffle away from a power line did not say that the feet stay on the ground | «Табаныңызды жерден көтермей» |
| "Do not start the engine" let an engine that runs continue | The engine must not start and must not stay on |
| "Do not light a flame" near gas did not include a flame that burns already | No flame near the gas |
| «Жарық» for "power" can mean only light | «Электр қуаты» |
| `virtual-kidnapping` could mean "without telling the police" | "Tell the police without other people noticing" |
| `tick-bite` asked about an allergy of the reader | The allergy of the person with the bite |
| `eye-injury`, `face-injury` and `finger-injury` included only objects that pierce the tissue | Also objects that are stuck |
| `tsunami` could let the reader stop on high ground in the hazard zone | The reader must leave the hazard zone |
| `nosebleed` could join the head injury and the other signs into one condition | Each sign is sufficient |
| "Drain" was «суағар», which can mean a rain gutter | «Кәріз жүйесі» or «су ағатын тесік» |
| "Hornet" had a word that means a mouse | «Есек ара (шершень)» or «есек ара» |
| «Барлығына жіберу» in AirDrop could mean "send to everyone" | "Let any person send a file to you" |

## Rejected findings

| Part | Finding | Reason |
| --- | --- | --- |
| Guides about LoRa and messengers | Replace "mesh" with «торлы» | «Mesh-желі» is one term in all the text. A user sees "mesh" in the applications and on the devices |
| `older-weather`, `sudden-confusion` | Name one card "Heatstroke and heat exhaustion" | The card does not exist. The text names the two cards that exist |
| `strong-wind` | Replace «ураган» | It is a usual word in Kazakh speech, and it is different from «дауыл» |
| `light-and-heat-without-power` | Replace «духовка» with «тұмшапеш» | «Духовка» is more usual and the glossary uses it |
| `frostbite` | Replace «грелка» with «жылытқы» | «Жылытқы» also means a heater |
| `eye-injury`, `/phrases/5` | Name both an older and a younger sister | A user does not type such a phrase |
| Guides about alarms | Add "audible" to each alarm | One term for the alarm. Lines where the sound is important say it |
| `Visualizations`, "Two separate pads" | Write "two pads" | The next caption tells that one pad dries and the other is a dressing |
| `Visualizations`, "Suspected bite" | Do not name a snake | The caption is a part of the snake bite scene |
| `words.json` | Remove words that are also ordinary words, such as «түссіз», «жанып», «батып», «жұмсау» and «дәрі» | Without them, the search does not find usual sentences about danger. See the list below |
| `words.json` | Add phrases to a list of single words, or add new pairs of signs | The format does not permit it. See the list below |
| `words.json` | Add «соғады» to the verbs of a blow and «мл» to the health words | «Соғады» is also the usual word for a heartbeat. «Мл» is also usual for water |

| `febrile-seizure`, `severe-bleeding` | Put the call before the loudspeaker in «дауыс зорайтқышты қосып, қоңырау шалыңыз» | The form means "call on the loudspeaker" and not two steps |
| `nearby-messengers` | Replace «өтпелі шифрлау» | It is the usual term for end-to-end encryption |
| `Fridge` and `System`, "Fridge without power" | Replace «жарықсыз» | The title of the card has the same word. In speech, «жарық» is the usual word for electricity |

## Risky words for the integration

`fold` in [search.rs](../../Core/src/search.rs) changes the Russian letters and «і» to Latin letters. It does not
change ә, ғ, қ, ң, ө, ұ, ү and һ. The draft thus gives both spellings, for example «қан» and «кан». The integration
can add these letters to `fold`. Then examine the words again, because more words become equal.

After `fold`, some short words of the draft are ordinary words of another language, or almost the same:

| Draft word | Meaning | After `fold` | Risk |
| --- | --- | --- | --- |
| «орт» | fire, Russian letters | `ort` | "Place" in German |
| «кан» | blood, Russian letters | `kan` | "Can" in Dutch and in the Scandinavian languages |
| «дем» | breath | `dem` | An article in German |
| «ит» | dog | `it` | English pronoun |
| «ток» | electric current | `tok` | The same word in Russian and Ukrainian, with the same meaning |
| «емес» | not | `emes` | Only a risk if a list matches the first letters |
| «жок» | no, not | `zok` | Only a risk if a list matches the first letters |
| «су» | water | `su` | "His" or "her" in Spanish, "on" in Italian |
| «муз» | ice, Russian letters | `muz` | The first letters of "music" in some languages |
| «кар» | snow, Russian letters | `kar` | The first letters of many words |
| «сон» | after, Russian letters | `son` | "Dream" or "sleep" in Russian, "his" in French |
| «бар» | there is | `bar` | "Bar" in many languages |
| «кус» | bird, Russian letters | `kus` | "Kiss" in Dutch, "piece" in Czech |
| «май» | oil, fat | `mai` | The month of May |
| «газ» | gas | `gaz` | The same meaning |
| «дари» | medicine, Russian letters | `dari` | "Give" in Russian |
| «кеп» | cough or "came", Russian letters | `kep` | The first letters of other words |
| «ай», «жыл», «апта» | month, year, week on a label | not folded in the label code | Short words on labels in other languages |

These words also have an ordinary meaning in Kazakh, so a false alarm is possible:

- «түссіз» is a part of «ес-түссіз» (unconscious), but alone it means "without colour".
- «жанып» also describes a lamp that is on. «Батып» also describes the sunset. «Атып» is also in «таң атып» (dawn).
- «Өзіме … жұмсау» is about suicide with «қол», but about money without it.
- «Түсіп» with «баспалдақтан» can mean to go down the stairs and not to fall.
- «Дәрі іштім» is also the usual sentence for a normal dose of a medicine.
- «Толды» with «үй» can mean that a house is full of people and not of water.
- A room and «газ» make a gas sign, also in «үйде газ жоқ» (there is no gas at home).

The language check added pairs for «ауа жетпей жатыр» (not enough air), «сәбиім көгеріп барады» (my baby turns blue),
«суға кетті» (went under water) and «өмір сүргім келмейді» (I do not want to live) in places that were empty for Kazakh.

## Checks that did not take place

- No person who speaks Kazakh, no doctor and no rescuer read the text.
- The first model did not print the English and the Kazakh text side by side for batches 09 and 10. For batches 07, 08, 11
  and 12 it made this comparison only for a part of the text. The second model read all these guides.
- The second model did not read again the lines that changed after the last check: the lines in the findings of pass 5
  and the words that were added after it. Some of these lines have a new meaning, for example the position of the head in `eye-injury` 0
  and the mouth seal for an infant in `marine-injury` 3. The first model compared them with the English text.
- The second model did not read again the corrected queries in `queries.json`.
- The catalogs that are not in the list above had only the check of the first model.
- The interface was not opened in a simulator or on an iPhone. The length of labels, VoiceOver and the speech were not checked.
- The search did not run with the Kazakh words, because the words are not in the code.
- A subagent read `terms.json`, the queries and the sentences. The second model did not read all the search terms.
- The second model did not read all the guides and interface strings again in the language check. It read only the corrected texts.
- The word lists did not run in the Rust or Swift code. A script outside the repository copied a part of the rules.
- The regional facts for Kazakhstan were translated from the English text. They were not compared with Kazakh sources.

## Terms and lines to confirm

The owner can change these terms.

- Mesh network: «mesh-желі». Evacuation shelter: «уақытша орналастыру пункті». Go-bag: «дабыл сөмкесі».
- Stonefish: «тас балық». Weever: «теңіз айдаһары балығы». Menstrual cup: «менструалдық тостаған».
- «Радиоактивті жауын-шашын» is the usual term for fallout, but it can also suggest rain. `app.shelter` adds «шаң мен бөлшектер».
- `radio-procedure` uses a Kazakh example, «М — Марат».
- `threats-family` uses «әпке» (older sister), because Kazakh has no word for a sister without the age.
- `child-separated` uses «сіз» for a child.
- `cooking-fire` 5 and `electrical-fire` 5 compare a burn with a palm for "larger than the hand".
- The names of Apple features, such as «Локатор» and «Басқару орталығы», were not compared with an iPhone in Kazakh.
  They are in `hidden-tracker`, `forced-crime`, `forced-labour`, `phone-surveillance`, `offline-phone`, `offline-communication`,
  `share-status`, `sexual-exploitation`, `satellite-communication`, `stolen-phone` and `unlawful-confinement`.
- The Kazakh names of settings of the iPhone, for example in `phone-surveillance`, `hidden-tracker`, `known-passcode` and `forced-unlock`, and of
  the menus of WhatsApp, Signal and Telegram in `messenger-access` are translations. The English name is in brackets.
- `food-dates` keeps the English label words "use by" and "best before" with a Kazakh explanation.
- `trusted-iphones` names buttons of the interface. `food-dates` and `food-plan` name the section «Қорлар». Keep them the same as the interface.
- `meeting-point` and `share-status` name buttons of the interface. If the owner changes the buttons, change these guides.
- `food-supply` has the targets of the United Kingdom. `family-abduction` 4 has the short name of the Hague Convention.
- `broken-bone` 1, `wound-infection` 1 and `wildfire-smoke` 5 follow the most careful meaning of an unclear English line.

## Problems in the English source

The translation does not correct these problems.

- `lightning` gives the distance from the shore in yards.
- `older-weather` and `sudden-confusion` name a card, "Heatstroke and heat exhaustion", that does not exist.
- `child-danger` 4 and `child-dehydration` 2 give two levels of urgency for red vomit.
- `camp-site` 7 has 200 feet and 100 metres for one distance. `light-and-heat-without-power` 6 and 7 have 1 metre and 3 feet.
- `cook-without-power` 2, `power-cut`, `power-line-down`, `strong-wind`, `after-storm` 5 and `extreme-cold` 12 mix units of
  different systems. `tsunami`, `unsafe-cans` 7 and `after-flood` 6 and 10 give only feet for some values.
- Some guides use standards of the United States only, such as NIOSH.
- `medical-devices-without-power` repeats "call emergency services".
- `marine-injury` 3 has a very short line, "Stop attempts at the initial total", that is difficult to understand.
- `sewer-backup` 4 names Seattle, `road-breakdown` 2 names Great Britain and `communication-kit` 5 names Be Ready Utah
  in the general text.
- `safer-water` 9 and 11 give different information about the strength of bleach.
- `finger-injury` 0 and `broken-bone` 5 refer to other guides without the exact title.
- In `app.regions`, it is not clear what "it" is in the `silentHelp` text for Georgia.
- `intimate-images-shared` and `intimate-image-threats`: one tool is for a person under the age limit at capture, and the other tool is for a person over it now.
  A person who is exactly at the limit is in neither group.
- `bank-fraud`, `child-blackmail` and `intimate-image-threats` name services of the United States without a local alternative.
- `food-supply` 3 gives a planning figure of the United Kingdom in the general text. `unsafe-cans` 5 names foods of Alaska Native people.
- `botulism` 1, `wild-food` 1 and `food-poisoning` 2 say "put on their side" without the exception for an injury that `heat-exhaustion` has.
- `kitchen-cleaning` 1 names "the flood food guide" without its exact title. The Kazakh text gives the exact title.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `camping-carbon-monoxide/terms` | The search term «бу» means steam or vapour and does not adequately represent combustion fumes. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | The indoor-use warning refers only to lighting equipment, and the window instruction uses «and» instead of «or», potentially restricting which windows and doors must be closed. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/terms` | The explicit CO abbreviation and combustion-fumes search terms are missing. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/12` | The translation omits the carbon monoxide identifier, making the search phrase applicable to any detector. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The final prohibition covers starting an unvented appliance but does not clearly prohibit keeping one running while someone sleeps. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/7/text` | «Қоспаңыз» prohibits starting the engine but does not clearly prohibit leaving it running in an enclosed space. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The urgent medical advice requirement is narrowed to possible carbon monoxide inhalation, although the source covers possible exposure across the alarm types. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/2/text` | «Желдеткіш» refers to a fan or ventilator, narrowing the required inspection of ventilation as a whole. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The LPG search term and its localized equivalent are missing. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder-fire/title` | «Отқа шалынған» suggests the cylinder itself has caught fire, narrowing the guide's scope, which also includes exposure to a nearby fire. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/steps/2/text` | The translation restricts collapse to falling unconscious, potentially excluding a collapse without loss of consciousness. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | The shutdown condition is described as rising carbon monoxide levels rather than high levels, which can create an incorrect expectation about when shutdown occurs. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover gas in addition to vapor, irritation in place of stinging, all types of eye drops, and the instruction to take cover without furniture. The last wording corrections had no second check.
