# Tajik guide translation checks

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/tg.json`.

This file records how the Tajik content was translated and checked. The language is Tajik of Tajikistan in
Cyrillic script. The guides are in `Luchina/Resources/GuideTranslations/tg/`. The interface text, the search
words, the test texts and a draft of the phrasebook are in `translation-drafts/tg/`. The rules are in
[Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer or native speaker read these
translations. The owner has not approved the phrasebook.

The step numbers in this file are the numbers in the paths of the source, such as `/steps/3/text`. The first step is 0.

## Scope and models

| Item | Value |
| --- | --- |
| Date of the translation and the checks | 31 December 2026 |
| Source | English text. The Russian text helped where the English text has two meanings |
| Files | 492 of 492 guides, and the complete draft |
| Translation and decisions on findings | `claude-opus-5-6` (Anthropic). Subagents of the same model translated a part of the guides, at most three at a time |
| Language check by readers that did not write the text | Subagents, `claude-opus-5-6` (Anthropic), at most three at a time |
| Check by a second vendor | `gpt-6.3-astra` (OpenAI), `codex-cli 0.180.0` in read-only mode, reasoning effort high, with no access to the repository |

## Passes

1. **Self-check.** The first model compared its text with the English text. A script compared the number of sentences
   and the length of each text, and the first model read each difference.
2. **First pass of the second model.** It compared these parts with the English text, line by line:

   | Part | Findings | High | Medium | Low |
   | --- | --- | --- | --- | --- |
   | 209 guides with `"urgency": "immediate"`, `app.regions`, `app.shelter` | 945 | 562 | 289 | 94 |
   | The other 283 guides | 1240 | 658 | 457 | 125 |
   | `Visualizations` | 158 | 80 | 59 | 19 |
   | `Localizable`, `Quake`, `Notice`, `Container` | 32 | 4 | 16 | 12 |

   The first model compared each finding with the English text before it made a decision. It rejected 489 of the 2375
   findings and corrected the text for the others. In many cases it used a shorter wording than the proposal.
3. **Language check with subagents.** They read the text again after the corrections of pass 2.
   They made these corrections, and the first model read each of them:

   | Part | Corrections | High | Medium | Low |
   | --- | --- | --- | --- | --- |
   | Immediate guides, `app.regions`, `app.shelter` | 123 | 4 | 34 | 85 |
   | The other guides | 159 | 4 | 40 | 115 |
   | Interface tables, without `Visualizations` | 33 | 0 | 14 | 19 |
   | `Visualizations` | 40 | 2 | 20 | 18 |

4. **Second pass of the second model.** It read again all 209 immediate guides, `app.regions` and `app.shelter` after the
   corrections of passes 2 and 3. It also read the corrected passages of
   the other guides and all interface tables without `Visualizations`, and the corrected captions of `Visualizations`.

   | Part | Findings |
   | --- | --- |
   | The immediate guides, `app.regions`, `app.shelter` | 72 |
   | A third check of 30 corrected texts of the immediate guides | 5 |
   | 704 corrected passages in 233 other guides | 56 |
   | The interface tables without `Visualizations` | 30 |
   | 47 corrected captions of `Visualizations` | 2 |
   | The later corrections in the guides, in three rounds | 4, 4, 0 |
   | The later corrections in 30 interface tables, 107 texts with `Visualizations` | 0 |

   The first model accepted most of these findings, often with a shorter wording. It did not take four findings about the
   interface: "redirect", "signing key", "expected people" and "batch".
5. **Words and test texts.** A subagent compared the lists with a copy of the matching rules in Python and reported 72 problems. After
   the corrections it ran the copy again and reported 15. The second model reported 40 problems, then 22, then 12 in the
   lists that changed last. Most were corrected. The last small changes after these 12 findings were tested only with the
   Python copy. These findings were not taken:
   - Phrases in place of single words in `search.STATES`, `search.SIGNS` and `answers`. The code compares single words there.
   - The removal of «нест», «хона» with «газ», and «шуд» with «кабуд». The real sentence is more important than the false alarm.
   - The removal of «кӯдак афтод» from `older-fall`. The German queries have the same pair, "Kind gestürzt".
6. **Text near the steps of the guides.** Both models read all 34 rows of `language-draft.py around tg` more than one time. They
   had 7 findings in total, and all were corrected. After the last correction both models read all rows again and had no
   finding. The codes and the findings are in [review.json](reviews/tg.json).

## Glossary

| English | Tajik |
| --- | --- |
| CPR | эҳёи дилу шуш |
| heart attack, stroke | сактаи дил, сактаи мағзи сар |
| seizure | ташаннуҷ |
| bleeding, tourniquet | хунравӣ, жгут |
| infant, child | тифл, кӯдак |
| slow, laboured breathing, panting | нафаси оҳиста ва вазнин, ҳансосзанӣ |
| carbon monoxide | гази ис |
| avalanche, landslide, mudflow, flood | тарма, ярч, сел, обхезӣ |
| earthquake, storm | заминларза, тӯфон |
| firefighters, rescuer | оташнишонон, наҷотдиҳанда |
| ambulance | ёрии таъҷилӣ |
| police | милитсия |
| shelter | паноҳгоҳ |
| tap, plug, stove, freezer | ҷумак, душоха, бухорӣ, яхкунак |
| account, session, forwarding | ҳисоб, сеанс, фиристодани худкор |
| confront (a violent person) | рӯ ба рӯ шудан, ҷанҷол кардан |

The form of address is «шумо». The spelling «муҳлат», «суҳбат», «муҳтоҷ» has «у» before «ҳ» and «ъ».

The Tajik site khf.tj of the emergency committee confirmed «тарма», «яхбандӣ», «заминларза», «тӯфон», «наҷотдиҳанда» and
the number 112. A PDF of the Russian emergency ministry with first aid in Tajik could not be read. Thus an official
source does not confirm most first-aid terms.

## Main corrections

- `car-in-snow`, step 0: a negation was lost.
- `infant-feeding`, step 12: "Skip the next two steps" was wrong.
- `out-of-water`, steps 0 and 1: «ҳеҷ чиз нӯшонед» became «ҳеҷ чиз нанӯшонед» ("give nothing to drink").
- `return-home`, step 4: a list of verbs had a negation only at the last verb.
- `electricity-water`, step 1: a prohibition had a positive verb.
- `crush-injury`, step 2: the verb for the tourniquet can also mean "take off". It is now «сахт кунед».
- `power-line-down`, step 0: the text told the reader to make small steps. It now says that the feet stay together and on the ground.
- `missing-child`, step 2: an automatic replacement had destroyed a word.
- `wildfire-near-home`, `wildfire-trapped`: "use the stairs" could be read as "climb the stairs".
- `tick-bite`, `wet-clothes`, `out-of-water`: "slurred speech" was «гапи ноаён» ("invisible speech"). It is now «гапи норавшан».
- Toilets: "do not flush" was "do not wash". It is now «об сар надиҳед».
- `washing-without-shower`, `water-uses`: "sewage" was the word for the sewer system.
- Conditions such as "if an injury is possible" had a form that means "can get an injury in future".
- `no-running-water`, `wound-infection`, `power-cut`: a condition with "suspected" had become a condition with "is".

After the corrections, a script looked for «ҳеҷ» without a negated verb, and for "do not" and "never" at the start of an
English sentence without a negated verb in the Tajik sentence. The first model read all results.

## Rejected findings

- Technical words that people in Tajikistan use from Russian: «разряд», «датчик», «шприс-ручка», «зарядка», «салфетка», «сантехник».
- «тасдиқи дуқадама» for two-factor authentication. Large services use this name.
- Longer or more formal text where the present text was clear.
- «телефони хонагӣ» for a landline, and «лагер», «подгузник», «бипер».

## Words for the search

`fold` in [search.rs](../../Core/src/search.rs) does not change ғ, ӣ, қ, ӯ, ҳ and ҷ. The draft thus gives both spellings, for
example «хунравӣ» and «хунрави». The integration can add these letters to `fold`. Then examine the words again, because
more words become equal.

| Word | Risk |
| --- | --- |
| «ман» | "Man" in English after `fold` |
| «об» (water) | A preposition in Russian |
| «сел» (mudflow) | "Sat down" in Russian |
| «дари» (of the door) | "Give" in Russian |
| «хуш» | The usual typed form of «ҳуш» (consciousness), but also "good" |
| «хурд» | The usual typed form of «хӯрд» (ate), but also "small". It is not in the list for swallowed objects |
| «кай» | The usual typed form of «қай» (vomit), but also "when". It is not in the list for blood |
| «корд» (knife) | Usual in the kitchen. It is not in the list of states |
| «таваллуд» (birth) | Also a birthday. With «истодааст» it gives a danger, so a sentence about a birthday can be a false alarm |
| «месӯзад» (burns) | Also used for burning eyes or a burning stomach. It gives a danger |
| «сӯхта» (burnt) | Matches «сӯхтор» (fire) by its form |
| «мебарад» with «баҳр» | "Which bus goes to the sea" can give a danger |
| «газ» with «хона» | "There is no gas at home" gives a danger |
| «дору» (medicine) | Usual for a normal dose. It is not in the list for swallowed objects |
| «сактаи» | The first word of both "heart attack" and "stroke" |

In Tajik the negation is a part of the verb. `search.NOT` and `answers.DENIAL` thus have complete verb forms and not one word for "not".

## Checks that did not take place

- No native speaker, doctor or rescuer read the text.
- The search and the generated answers did not run with the Tajik words. This task had no Rust or Xcode build.
- The text was not seen on a screen. Long labels can be cut.
- The second model did not read the last few words of the search lists again.
- The phrasebook had one check by a subagent and one by the second model. Both had no finding. No native speaker read it.

## Terms and lines to confirm

- Names of jellyfish in `marine-sting`, «картплоттер», and «лағжонаки хомӯшкунӣ» for a switch.
- `radio-procedure`: the example «М мисли Муҳаммад» for the spelling of names.
- `food-dates`: «use by» and «best before» stay in English with an explanation.
- `radio-mesh`: «слот» for a frequency slot. `map-compass`: «майли магнитӣ» for declination.
- «паноҳгоҳ» and «нуқтаи ҷойгиркунии муваққатӣ» are both in use for an evacuation shelter.
- «ваксина» and «эмкунӣ», «боғча» and «кӯдакистон» are both in use.
- `forced-crime`, step 3: «полис» for the police in other countries.
- Some guides copy labels of the app, such as «Ҳозир», «Хабарҳои ман», «iPhone-ҳои боваринок» and «Скани код». If a label
  changes, correct `meeting-point`, `share-status` and `trusted-iphones` too.

## Problems in the English source

The source did not change. These lines can be read in two ways or are not consistent:

- `sudden-confusion`, step 3, and `older-weather` name a card "Heatstroke and heat exhaustion". There are two cards. The Tajik text names both.
- `radiation-emergency`, step 0: "Take cover now and lie face down outside" can be read as an instruction to go outside.
- `power-line-down`, step 0: "Shuffle away, feet together" does not say that the feet must stay on the ground.
- `chemical-release`, step 5: the text explains "upwind" but gives no instruction.
- `chemical-decontamination`, step 5: "Get medical help after cleaning, for symptoms or if any chemical remains" has two possible meanings.
- `cook-without-power`, step 2, gives two different limits. `power-cut` and `light-and-heat-without-power` mix metres and feet. `lightning`, step 4, uses yards.
- `water-containers`, step 9: "Pour the water out" can mean to use it or to throw it away.
- `generator-fuel`, step 2: "Keep everyone away from the spill and any ignition sources" has two possible meanings.
- `poisoning`, step 7: it is not clear that "at once" is for both actions.
- `dehydration`, step 5, `child-dehydration`, step 1, `frostbite`, steps 2 and 9, and `fainting`, steps 1 and 2, say the same thing two times.
- `asthma-attack`, step 1, identifies the inhaler by its blue colour. The colour can be different in other countries.
- `sewer-backup`, step 4, is only for Seattle.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `exact/2` | The exact search term for carbon monoxide is translated as "гази ғубор" (literally "dust/haze gas"), which is not a Tajik term for carbon monoxide. It does not match the glossary term "Гази ис" used in every guide, so the exact search intent for the carbon monoxide emergency route is lost. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/phrase/0` | The translation asks about placing a gas stove in the tent rather than using it. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/phrase/3` | The final words can be read as an instruction to light the stove instead of stating that it is already on. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/phrase/4` | The search phrase omits that the burner uses gas. | Corrected the search query. |
| OpenAI | `carbon-monoxide/terms` | The search terms omit the alarm and confusion, both important indicators of carbon monoxide exposure. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/1` | The search phrase omits feeling sick alongside the headache. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/9` | Placing a grill indoors replaces the important fact that the neighbour lit it. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/12` | The translation loses the identification of the alarm as a carbon monoxide alarm. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/13` | The search phrase omits that the person has not consumed alcohol, a distinguishing feature of the symptom. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/16` | The translation changes the fireplace to a stove. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The translation narrows a heater to a boiler. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/7` | The translation narrows the gas appliance to a cooker and changes the question about what to check into a general question about what to do. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The word for a cover or lid does not clearly identify the adjustable flue damper. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/4/text` | The prohibition on touching controls is narrowed to screws or knobs, potentially excluding switches and other controls. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The prohibition on using water is narrowed to splashing or spraying water, leaving other ways of applying water unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/2/text` | Air purification replaces ventilation in the required professional inspection. The translation also substitutes licensing for registration. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The search terms omit both LPG and the explicit term for a leak. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase omits that the burning cylinder contains LPG. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | The translation says the fire has come close to the spare cylinders but omits that it is heating them. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/scope` | The translation describes fire near the cylinder, hose or valve in both clauses and loses the distinction between equipment on fire and a nearby fire. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/phrase/9` | The pilot light is replaced by the boiler flame, losing the specific fault in the search query. | Corrected the search query. |
| OpenAI | `gas-smell/phrase/11` | The search phrase omits the distinctive cabbage-like smell. | Corrected the search query. |
| OpenAI | `generator-safety/steps/2/text` | The downwind window and door restriction is expressed in terms of smoke travelling toward them. Generator exhaust can be invisible, so the instruction must depend on wind direction. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/2` | The translation describes pouring petrol into a hot engine rather than refuelling while the engine is still hot. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/7` | The search phrase omits the power outage and asks about placing the generator instead of using it. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/8` | Exhaust near a window becomes smoke entering through the window, changing the exposure scenario and losing the petrol generator reference. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The instruction to ventilate becomes an instruction to clean the air, which could be understood as using an air purifier without exchanging air. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/3/text` | The word for a chimney cover can be mistaken for a cap rather than the adjustable flue damper that must remain open. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/1/text` | The prohibition refers to an unspecified cover or lid rather than the flue damper. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/4/text` | The chimney cover can be mistaken for a cap rather than the flue damper whose premature closure can cause carbon monoxide exposure. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/6/text` | The final instruction refers to an unspecified lid or cover, making it unclear which part must remain open while the embers cool. | Updated the translation to match the English source. |
| OpenAI | `exact/2` | The exact search term incorrectly refers to dust instead of carbon monoxide. | Corrected the search query. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check corrected the ambulance sentence of `sepsis`: temperature, touch and shivering are now three separate signs. Liquid is now absorbed with a cloth. The last wording corrections had no second check.
