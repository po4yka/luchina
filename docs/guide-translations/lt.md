# Lithuanian translation: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/lt.json`.

This file records how the Lithuanian translation was made and checked. The guides are in
`Luchina/Resources/GuideTranslations/lt/`. The interface, the search words, the phrasebook and
the test words are in `translation-drafts/lt/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Lithuanian text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first.
2. Claude Opus 5.6 translated the first 457 guide files and the draft. The main session and its
   subagents did the work. A script only assembled the JSON files. No translation service was used.
3. The main session compared the cards `cpr-adult`, `cpr-child`, `choking`, `choking-infant` and
   `recovery-position` sentence by sentence with the English text.
   It also read samples of the guides with the urgency `soon` and `plan`.
4. A script compared the number of sentences, negations and calls for help in each text with
   the English text. The same model read the marked texts.
5. A model from a second vendor compared the 207 guides with `"urgency": "immediate"`,
   `app.regions`, `app.shelter`, five string catalogs and the other files of the draft with the English text.
6. After the corrections, the second vendor compared the 209 guide IDs again.
7. `python3 scripts/guide-translations.py check lt` and `python3 scripts/language-draft.py check lt`
   examined the format, the values and the completeness.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox |
| Date | 2026-12-31 |
| Scope of the guides | 209 of 209 IDs, in 22 packets |
| Scope of the draft | The catalogs `Localizable`, `Visualizations`, `Quake`, `Notice` and `Container`, `terms.json`, `words.json`, `sentences.json`, `queries.json`, `tests.json` and `phrasebook.json`, in 4 packets |
| Findings, guides | 702: 221 high, 288 medium, 193 low |
| Findings, draft | 170: 55 high, 85 medium, 30 low |

The model also reported 207 titles as missing. The packets showed the title in a different
location. This is not a defect of the translation, and the numbers do not include it.

Each finding was compared with the English text. Most findings were accepted and
corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Call emergency services" read as "shout for help" | Corrected to "skambinkite pagalbos numeriu" |
| The doubt in the condition for CPR did not clearly refer to breathing | Corrected to "o kvėpavimas nenormalus arba abejotinas" |
| "Confusion" read as impaired consciousness | Corrected to "sumišimas" and "sumišo" |
| "Alert" was only "conscious" | Corrected to "visiškai sąmoningas" |
| "Fallout" had an everyday word | Corrected to "radioaktyviosios iškritos" |
| "Vehicle" was only a car | Corrected to "transporto priemonė" where the English text is general |
| "Trapped" was only "pinned" | Corrected to "įstrigo" |
| "Jump clear" became "jump as far as possible" | Corrected to a jump without contact with the vehicle |
| "Is anyone missing" read as "is something missing" | Corrected to "kurių žmonių trūksta" |
| The seizure title excluded a seizure without convulsions | Title now "Epilepsijos priepuolis ar traukuliai" |
| Thirteen titles were narrow or not clear | Corrected in the titles and in all texts that name them |
| A batch correction put search words into three texts | The three texts are rewritten |
| Search words had missing forms or unclear forms | Common forms are added |
| Wrong cases, unclear pronouns, lost details in search phrases | Corrected in each location |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use "iškrova" in place of "impulsas" for the AED shock | "Elektros impulsas" is a usual Lithuanian term for an AED |
| Use a different abbreviation in place of "AED" | "AED" is the usual abbreviation on the device |
| Use "atmintinė" in place of "kortelė" | The app uses "kortelė" for a card |
| Change "atrankusis iškvietimas" for DSC | It is the term for this radio function |
| Use the technical term for fallout in search phrases | People type everyday words |
| `armed-attack` is wrong for a stab wound query | The English list has the same two answers |
| `recovery-position` is wrong for "lost consciousness" | The English list has the same answer |
| Add many general words to the danger groups of the search | General words can open a wrong card |

## Second pass

The second pass asked only for findings of high severity, and it told the model which rejected
groups to ignore. It gave 52 findings. The main session compared each one with
the English text. All locations are corrected, some with different words from those that the
model gave. Examples:

- `seizure` and `unresponsive`: a doubt alone could start CPR. Now the doubt refers to breathing.
- `kidnapped`: the condition "if safe" now applies to both actions.
- `after-drowning`: call first, then turn on the speaker.
- `unexploded-device`: the distance limit now includes the limit value.
- `power-line-down`: the text now applies to all vehicles.

These last corrections did not get a third pass.

## Update of 31 December 2026

`main` got 35 new guides, 35 changed guides and 312 new interface strings. The same model
translated them. Only the changed parts of the changed guides were translated again. The draft got
search words for the new guides and the sentence "There is smoke in my kitchen".

### Prohibitions

The main session looked for a prohibition before a list of verbs in all 492 guides. Two scripts
marked the Lithuanian sentences, and a third script marked the English lists with "do not",
"never" and "avoid". The main session read the marked sentences. Most of them were clear, because
Lithuanian joins the negation to each verb. These groups are corrected:

| Before | After | Guides |
| --- | --- | --- |
| One "neleiskite", "nebandykite", "negrįžkite" or "neduokite" for two or more verbs | "nei …, nei …" before each verb | `allergic-reaction`, `amputation`, `animal-bite`, `broken-bone`, `car-in-snow`, `chemical-indoors`, `dislocation`, `gas-cylinder`, `hidden-tracker`, `pet-supplies`, `sexual-coercion`, and all guides that forbid food and drink |
| "Venkite" before a list of verbs | A negation on each verb | `algae-water`, `rib-injury`, `unlawful-confinement` |
| "Niekada –" without a verb | "Niekada" with a negative verb, or "not by lift" | `after-flood`, `app.shelter`, `assisted-evacuation`, `strong-wind` |
| A negative verb, a comma and a positive verb | A colon between the two parts | `rip-current`, `separated-hiker` |
| "Jei jos nevilkite" (if you do not wear it), which also reads as "do not wear it" | "Jei esate be liemenės" | `capsized-boat` |
| One verb for roads, bridges and wires | A separate verb for the wires | `evacuation` |

The main session also looked for "stop" and "avoid" before a list. It found no unclear sentence.
In Lithuanian, the actions to stop are infinitives or nouns, and the next instruction is an imperative.

### Second vendor, update

| Item | Value |
| --- | --- |
| Model and tool | The same as in the first check |
| Scope | All text of the 35 new guides, each changed text of 49 changed guides, all 312 new strings, in 17 packets. This includes each correction of a prohibition |
| Findings | 202: 35 high, 107 medium, 60 low |
| Second pass | 176 corrected texts in 3 packets, only findings of high severity: no defects |

The main session compared each finding with the English text. It rejected 7 findings and
corrected the others, some with different words from those that the model gave. Examples:

- `botulism`: the text told the reader to report symptoms. Now it says "if" the baby has them.
- `dry-food`: "upwind" read as "against the wind". Now the wind must blow from the reader to the boxes.
- `dry-food`: now the reader must stay outside during the ventilation time.
- `travel-food`, `fridge-without-power`: the cold packs must be frozen.
- `known-passcode`, `forced-unlock`: "reset Face ID" read as "restore Face ID".
- Water treatment: the sentence about the faint chlorine smell was not clear.

These findings were rejected:

| Finding | Reason |
| --- | --- |
| `after-flood`: "exposed skin" is all bare skin | The text is about contact with flood water |
| `food-after-power-cut`: "boiling or frying" is narrower than "cooking" | The two words are the usual way to say "cooking" |
| `intimate-images-shared`: the question about age must refer to the reader | The English text does not say who the person is |
| `email-access`: "gyvai" is not clear for "in person" | It is a usual word |

## Language check of 31 December 2026

Subagents that did not write the text and the second vendor read the text again. The main session
compared each finding with the English text and was the only writer. This was a check by language
models. It was not a professional check and not a human review.

| Item | First vendor | Second vendor |
| --- | --- | --- |
| Model | `claude-opus-5-6`, separate read-only subagents | `gpt-6.3-astra`, reasoning effort high, read-only sandbox |
| Guides | All guides of all urgencies | All guides with the urgency `soon` or `plan` |
| Interface | All string catalogs, including the text of the 3D scenes | The catalogs that it did not read before |
| Search words and word lists | All | All |
| Texts near the steps | All 34, see [reviews/lt.json](reviews/lt.json) | All 34, see [reviews/lt.json](reviews/lt.json) |
| Findings | About 160 | 786 in the first pass: 230 high, 419 medium, 137 low |

The two vendors also read the corrected sentences: 657 corrected
texts of the guides and of the interface. The first vendor reported 16 defects and the second vendor
reported 59. The confirmed ones are corrected. A third reading of the last corrections did not take place,
except for the texts near the steps.

Important corrections:

- `sepsis`: the temperature limits for babies now say "or higher" in full.
- `allergic-reaction`: the text now tells the reader to inject adrenaline into the outer thigh.
- `cpr-child`, `choking-infant`: the pad goes next to the breastbone, on the left side of the child.
- `infant-feeding`: "keep cold" is now "keep in the refrigerator", and the ratio of water and powder must not change.
- `finger-injury`: a stiff finger alone is a reason to get care. The "or" was not clear.
- `caregiver-abuse`: the person who refuses to help is the caregiver, not the reader.
- `power-cut`, `local-outage`, `power-restored`: "only if safe and dry" is now clear before the main switch.
- Garage and engine: "do not leave the engine on" is now "do not start the engine and do not let it run".
- "Priedanga" means a protective shelter. For cover from an explosion or an attack, the text is now "tvirta kliūtis" (solid barrier).
- "Pagalbos tarnyba" for a support service read as the emergency services. Now it is "pagalbos nukentėjusiesiems tarnyba".
- `suspicious-item`, `gas-cylinder`, `gas-smell`, `road-crash`: the warnings before a call are clearer.
- "Tik jei" (only if) is now "tik tada, jei" in the middle of a sentence.
- `answers.HEALTH` has more symptoms and forms of medicines. `answers.DENIAL` has all negative
  imperatives of the guides, but not the verbs that tell the reader to act.
- `search.SIGNS` has two new pairs: "does not want to live" and "pressure on the chest".

These groups of findings were rejected:

| Finding | Reason |
| --- | --- |
| `GuideSearch.bites` and `GuideSearch.people` have incomplete words | The code compares the start of the word |
| `GuideSearch` needs forms without diacritics | The code removes the diacritics |
| Joined names such as "pamečiautelefoną" are errors | The search joins two or three words of a question |
| A word is missing in `terms.json` | The search finds the correct card without it |
| "Vienu du", "gyvai" and "mažos energijos režimas" are unusual | They are usual words |
| `after-flood`, `sewage-spill`: "exposed skin" is all bare skin | The text is about contact with dirty water |

## Glossary

| English | Lithuanian |
| --- | --- |
| call emergency services, emergency number | skambinkite pagalbos tarnyboms, pagalbos numeris |
| call an ambulance | kvieskite greitąją pagalbą |
| card, step | kortelė, veiksmas |
| CPR, rescue breaths, compressions | gaivinimas, įpūtimai, krūtinės ląstos paspaudimai |
| recovery position | stabili šoninė padėtis |
| gasping | žiopčiojimas |
| tourniquet | turniketas |
| back blows, abdominal thrusts | smūgiai į tarpumentę, pilvo paspaudimai |
| heatstroke, heat exhaustion | šilumos smūgis, šiluminis išsekimas |
| protective shelter, evacuation shelter | priedanga, laikina evakuotųjų apgyvendinimo vieta |
| cover from an explosion or an attack | tvirta kliūtis |
| support service | pagalbos nukentėjusiesiems tarnyba |
| emergency bag | išvykimo krepšys |
| carbon monoxide | smalkės |
| fallout | radioaktyviosios iškritos |
| wildfire | miško ar žolės gaisras |
| Georgia | Sakartvelas |
| botulism | botulizmas |
| tracker | sekiklis |
| shelter for people who experience violence | prieglauda, krizių centras |
| sign out all sessions | nutraukite visus seansus |

## Risky words in the search

- "be" (without) is not in `search.NOT`, because it is an English verb.
- "man" (to me) is not in `search.STOP`, because it is an English noun.
- "mano" (my) is in `search.PEOPLE`. It is "hand" in Spanish and Italian.
- "po" (after, under) is in `search.SIGNS`. It is also a Polish preposition.
- "ant" (on) is an insect in English. "Kas" and "bet" are also short words in other languages.
- "priepuolis" can be a seizure, a heart attack or an attack of asthma. It is not in `search.STATES`.
- "vos" (hardly) is in `search.SIGNS`, because "vos kvėpuoja" is a danger. It is "your" in French.
- "save" (oneself) is in `search.SIGNS`. It is also an English verb.
- "liga" (illness) is in `answers.HEALTH`. It is a league in other languages.
- "potvynis" is a flood and also the sea tide.
- "trenkė" can refer to lightning, electricity or a blow.
- "kvapas" is a smell and also breath. "Sąmonė" is also a part of "nesąmonė" (nonsense).
- "nugriuvo", "nukrito", "nelaimė", "peiliu" and "mėšlungis" are not in the danger groups,
  because they are too general.

- `search.HERE` contains "mano" (my) and "mama". They are also words of other languages. "Mes" (we) and
  "jam" (to him) are not in it, because "mes" is "month" in Spanish and "jam" is an English word.
- `answers.ORDINARY` has 167 forms. A script compared 18,798 word forms of the guides and the draft
  with the health words, in a Python copy of the rules. The model selected the ordinary words. No word
  for a medicine, a dose or a symptom is in the list. These words stay health words, because they
  can be about health: "chloro" (of chlorine), "peiliu" (with a knife), "randa" (finds, or a scar
  without the diacritic), "viduriu", "patinti", "šoko", "ranka", "vaisius" and "lyga".
- `answers.DENIAL` has the usual complete negative verbs, because the negation is a part of the verb.
  Verbs such as "nelaukite" (do not wait) are not in it, because they tell the reader to act.

## Notes for the integration

- `fold()` in `Core/src/search.rs` changes ą, č, ę, š and ž, but not ė, į, ų and ū. The draft
  gives the words in the two spellings. The change of `fold()` is better.
- Lithuanian joins the negation to the verb: "nekvėpuoja", "nereaguoja". The draft has these
  forms as complete words.
- A date on a Lithuanian label can be "2027 m. balandžio 3 d.". `SupplyLabel` must ignore "m." and
  "d.". The test uses only ISO dates.
- The values of `wholeDays` and `decimalPlaces` in `tests.json` must be a part of the hint text.
  The check script does not examine this. The values were compared with the hints by hand.

## Known limits

- After the last corrections of the word lists, only scripts examined them. The two vendors did not read them again.
- The last corrections of the guides and the interface did not get a check of their own, except for the texts near the steps.
- The two vendors did not read `phrasebook.json` again in the last check.
- "gelbėkite" (help) does not show the card about the emergency call in the first results.
- No app build and no simulator run took place. The search queries ran only against a copy of the search
  rules in Python, not against the Rust code. The length of the text on the screen is not checked.
- No person who speaks Lithuanian read the phrasebook. The owner did not approve it.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist. The Lithuanian text names the two cards "Šilumos smūgis" and
  "Šiluminis išsekimas".
- The labels of the iPhone settings in `hidden-tracker`, `forced-crime`, `unlawful-confinement`,
  `sexual-exploitation`, `phone-surveillance` and `ransom-demand` come from the model. They were
  not compared with an iPhone in Lithuanian.
- `lightning`: the distance in yards stays as in the English text. Some distances are only in feet.

## Doubts

- `tsunami`: "advisory" is "žemesnio lygio pranešimas". Lithuania has no official term for this level.
- `algae-water`, `marine-sting`: some names of species and places are not usual in Lithuanian.
- `swallowed-battery-magnet`: "button battery" is "diskinis elementas". People also say "plokščia baterija".
- `whiteout`: "visiškas nematomumas" is a description, not a fixed term.
- `electric-shock`, `power-line-down`: the description of the shuffle needs a check by a Lithuanian speaker.
- `communication-kit`: "Be Ready Utah" stays in English, because it is the name of the source.
- `radio-procedure`: "M as in Mike" is "M kaip Marija".
- `river-crossing`: the words for the leader and the person who is the anchor need a check by a person
  who knows the technique.
- `unsafe-cans`: "slėginis konservavimo puodas" (pressure canner) is not a common product in Lithuania.
- `tick-bite`: "eterio purškalas" is for the ether spray that pharmacies in Australia sell.
- `after-flood`, `strong-wind`, `field-toilet`, `flood-mould`: distances are only in feet, as in the English text.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `cook-without-power/steps/5/text` | "Report missing people" is rendered as "Praneškite, ko trūksta", which most naturally reads as "report what is missing". Unlike the other cards, nothing here clarifies that people are meant, so the instruction to report missing people is unclear. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/5/text` | The charcoal prohibition is limited to glazed balconies, excluding balconies enclosed by other means. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/scope` | Suspected exposure is limited to the reader, excluding suspected exposure of another person. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/terms` | The chemical abbreviation CO is missing from the search terms. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/steps/1/text` | The wording presents gasping as an alternative CPR trigger without clearly retaining the requirement that the person be unresponsive. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/0/text` | The evacuation trigger and medical advice are restricted to the reader's own suspected exposure. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The prohibition on cooking is narrowed to boiling, leaving other cooking methods unclear. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/7` | The search query substitutes a gas boiler for any gas appliance and inspection for servicing. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/4/text` | The instruction to avoid touching controls covers only knobs, excluding other controls such as buttons and switches. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The requirement for urgent medical advice after possible exposure is narrowed to carbon monoxide, although the guide also covers gas and smoke alarms. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The LPG abbreviation is missing from the search terms. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/1/text` | The prohibition on starting a vehicle is narrowed to a car. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The search query loses the specific reference to LPG. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/13` | The unfinished expression describing the leak does not identify what is escaping. | Corrected the search query. |
| OpenAI | `gas-cylinder-safety/steps/2/text` | The valve being accessible is less restrictive than being within immediate reach during the routine test. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/0/text` | The evacuation trigger and medical advice are restricted to the reader's own suspected exposure. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/8` | The search query omits the petrol fuel type. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/0/text` | The evacuation trigger and medical advice are restricted to the reader's own suspected exposure. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | The shared-flue prohibition covers connecting another appliance but does not clearly prohibit using an existing shared flue. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The prohibition on using water is narrowed to pouring water. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the verb for taking off clothing and the name of the emergency number. The last wording corrections had no second check.
