# Slovenian guide translations: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/sl.json`.

This file records how the Slovenian translation was made and checked.
The guides are in `Luchina/Resources/GuideTranslations/sl/`.
The other texts are a draft in `translation-drafts/sl/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Slovenian text with the English text. It did not check if the advice is correct.

## Method

1. The rules, the glossary and the titles of all cards came first. The glossary uses words
   of Slovenian public services, for example "toplotni udar", "drobirski tok" and "zbirno mesto".
2. Claude Opus 5.6 translated all texts on 2026-12-31. The main session and its subagents did
   the work, at most two subagents at a time. A script only assembled the JSON files.
   No translation service was used.
3. The same model compared its translations with the English text while it worked.
   It did not make a second complete comparison of all lines.
4. A model from a second vendor compared the guides with `"urgency": "immediate"`,
   `app.regions`, `app.shelter`, five string catalogs, the words of the draft and the phrasebook.
5. After the corrections, the second model compared the immediate guides again.
6. `python3 scripts/guide-translations.py check sl` and
   `python3 scripts/language-draft.py check sl` examined the format and the completeness.

## Glossary

| English | Slovenian |
| --- | --- |
| Emergency services | službe za nujno pomoč |
| Emergency number | številka za klic v sili |
| Ambulance | reševalci |
| Resuscitation, CPR | oživljanje |
| Chest compressions | stisi prsnega koša |
| Rescue breaths | umetni vpihi |
| Recovery position | stabilni bočni položaj |
| Jaw thrust | potisnite spodnjo čeljust naprej in navzgor |
| Unresponsive | se ne odziva |
| Alert | povsem pri zavesti |
| Seizure | epileptični napad ali napad krčev |
| Heatstroke | toplotni udar |
| Hypothermia | podhladitev |
| Tourniquet | podveza (turniket) |
| Wildfire | požar v naravi |
| Fallen power line | padel električni vod |
| Carbon monoxide alarm | javljalnik ogljikovega monoksida |
| Gas emergency service | dežurna služba za plin |
| Emergency kit, go-bag | komplet za nujne primere, nahrbtnik za nujne primere |
| Meeting point | zbirno mesto |
| Power bank | prenosna baterija |
| Walkie-talkie | ročna radijska postaja |
| Call for rescue (not only an ambulance) | pokličite službe za nujno pomoč |
| Numbness | odrevenelost |
| Frostbite, chilblains | omrzline, ozebline |
| Main gas or water shutoff, main switch | glavni ventil, glavno stikalo |
| Clinic (small, outpatient) | ambulanta |

The text uses the polite plural form. A quoted sentence to a child or a close person uses "ti".

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only, in an empty folder |
| Date | 2026-12-31 |
| Guides | 207 immediate guides, `app.regions` and `app.shelter` |
| Draft | the catalogs `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`, the words of the draft, and `phrasebook.json` |

| Scope | High | Medium | Low |
| --- | --- | --- | --- |
| Guides | 183 | 214 | 131 |
| Five catalogs | 21 | 62 | 27 |
| Words and phrasebook | 80 | 97 | 38 |

Each finding was compared with the English text before a correction. Most findings were
correct. If a wording was also in other guides, all of them were corrected. The table gives the
main groups.

| Finding | Resolution |
| --- | --- |
| "Ne vozite sami" can mean "do not drive alone" | Corrected to "Ne sedajte za volan" |
| Seizure texts excluded a seizure without convulsions, or a seizure that is not epilepsy | Corrected to "epileptični napad ali napad krčev" |
| The jaw thrust was not clear | Corrected to "potisnite spodnjo čeljust naprej in navzgor", with a warning about the neck |
| "Nog ne dvigujte" after "po poškodbi" read as "after a leg injury" | Corrected to "Po poškodbi osebi ne dvigujte nog" |
| "Clammy" skin was only sticky | Corrected to "vlažna in lepljiva koža" |
| "Najnižje nadstropje" can exclude the ground floor | Corrected to "najnižja etaža" |
| "Majhni ognji" did not exclude the edge of the main wildfire | Corrected to "majhna, posamezna žarišča" |
| "Se držite" (hold on) can read as encouragement | Corrected to "se česa trdno oprimite" |
| A total of rescue breaths did not include the attempts of the reader | Corrected to "vštejte vse prejšnje poskuse" |
| Smoke at a door was only "smoke comes" | Corrected to smoke that comes through the door |
| "Načrt stavbe" is a construction drawing | Corrected to "načrt evakuacije stavbe" |
| Missing word forms in the search lists | Most forms were added |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| "Padel električni vod" must be "padli" | "Padel" is the correct indefinite form in a title. "Padli" is also the plural "the fallen". |
| "Toplotni udar" and "Toplotna izčrpanost" must be one card name | The English card name does not exist. The Slovenian text names the two real cards. |
| "Neeksplodirano strelivo" must be "granata" | The card is about all unexploded ammunition. |
| The title of `confined-space` | The title has the same meaning as the English title. |
| One-word queries and typing errors in the search tests | They are tests of short queries and of typing errors. |

## Second pass

After the corrections, the same model with the same settings compared all 209 IDs again on
2026-12-31, in 35 packets. This pass asked only for defects of high severity. It gave
4 findings in 3 guides. All were accepted:

- `forced-marriage`: "avoid helping with replacement passports" read as "refuse the help that
  other people offer". Now it says not to help to get the passports.
- `unexploded-device`: a correction had limited the ban on telephones to mines and ammunition.
  Now it says "neeksplodirano ubojno sredstvo", which includes bombs.
- `unsafe-at-home-child`: a correction had removed the case in which another person is scared.
  The case is back.

These three guides were compared a third time, with no finding.

Some repeated wordings, for example "hold on" in an earthquake and a breathing check in the
recovery position, were corrected in other guides after their second pass. These sentences were
not compared again. The catalogs did not get a second pass.

## Update for the new guides

On 2026-12-31 the draft got the changes of the base branch: 35 new guides, 35 changed guides and
312 new interface strings. There are now 492 guide files.

- The search words of the new guides, new words for the changed guides, and the sentence
  "V moji kuhinji je dim" were added.
- `wholeDays` in `tests.json` was "celi dnevi". The interface says "cele dni". It was corrected.
- An approximate copy of the search code, not the app, ran the Slovenian queries. 32 of 196
  queries did not give the expected card first, before and after the update. The sentence about the
  father with chest pain in `sentences.json` was not found as urgent by this copy.

### Prohibitions in lists of verbs

A script searched the guides and the interface strings for a sentence with "ne", "nikoli" or
a similar word and a second command without it. It gave 93 sentences. A second search for "naj ne",
"ne sme", "ne poskušajte" and similar forms gave 89. The first model read all of them, the immediate guides
first. It corrected 38 wordings in 35 guides and two string catalogs. Examples:

| Before | After |
| --- | --- |
| "Nikoli ne hodite, plavajte ali vozite v poplavno vodo" | "V poplavno vodo nikoli ne hodite, v njej ne plavajte in vanjo ne vozite" |
| "nikoli ne odpirajte, popravljajte, znova uporabljajte ali polnite" | "nikoli ne odpirajte, ne popravljajte, ne uporabljajte znova in ne polnite" |
| "se ne približujte in pokličite" | "se ne približujte, temveč pokličite" |

The search can miss a sentence with an unusual form.

A second script searched for "nehajte", "prenehajte", "izogibajte se", "prekinite", "ustavite"
and similar words before a list. The first model read the 131 sentences. No correction was necessary:
an infinitive comes after "nehajte" and a dative noun after "izogibajte se", so the next command is clear.

### Second vendor

The model and the settings were the same as in the first check. It compared the immediate guides
`botulism`, `wild-food`, `battery-warning` and `forced-unlock`, all other new guides, the texts
that changed in the other guides, each corrected prohibition, and the new interface strings.

| Scope | High | Medium | Low |
| --- | --- | --- | --- |
| Four immediate guides | 3 | 7 | 5 |
| Other new and changed guides | 33 | 48 | 29 |
| Corrected prohibitions, with the full text around them | 6 | 4 | 0 |
| New interface strings | 1 | 6 | 8 |

Most findings were accepted. If a wording was also in other guides, all of them were corrected.
The main groups were seafood without fish, "zunaj" for food out of the refrigerator, "paket" for a can,
"okužba" for pests, and "slabo" for all illness.

These findings were rejected:

- "Dvostopenjsko preverjanje" for two-factor authentication. It is the usual word, and all guides use it.
- Titles with "I": the Slovenian past tense shows the gender of the speaker.
- Commas in example queries, because persons type them without commas.
- "Do katere nikoli ni imela dostopa" for a device that the person never accessed. It is more careful.
- "Pregreta" in the title of `battery-warning`, the title of `shared-offline-library`, and "samo, če".

The model then compared the 147 corrected texts again and gave 28 findings. The accepted ones changed 13 guides
and one string. A third comparison of these texts gave 4 findings. Two of them were corrected, in `food-poisoning` and
`recovery-position`. These two sentences were not compared again.

## Language check with subagents

The check took place on 2026-12-31. Read-only subagents with the model `claude-opus-5-6` read all guides,
all strings of the catalogs and all lists of words. They did not write the text. Each finding was compared with
the English text before a correction. The second vendor used the model `gpt-6.3-astra`.

| Part | Reader | Findings |
| --- | --- | --- |
| Immediate guides | subagents | 85 |
| Other guides | subagents | 100 |
| Strings of the catalogs | subagents | 65 |
| Lists of words, terms and queries | subagent | 53 |
| 34 texts near the steps, three readings | subagents | 4 |
| Texts that were corrected | second vendor | 74 |
| Lists of words for the search, the labels and the answers | second vendor | 137 |
| 34 texts near the steps, three readings | second vendor | 4 |

Important corrections:

- The guide about frostbite had the title "Ozebline" (chilblains). The title is now "Omrzline".
  Slovenian medical sources use "omrzline" for damage with blisters and dead tissue.
- "Call for rescue" was "pokličite reševalce" (an ambulance). It is now "pokličite službe za nujno pomoč".
- After a fire or a gas leak, the permission to go back came from an ambulance crew. It now comes from firefighters
  or rescue services.
- "Never enter floodwater" was a prohibition only for a person on foot.
- Numbness was "otrplost" (stiffness). It is now "odrevenelost".
- The label for the main meeting point was "Glavno mesto" (capital city).
- The labels for the main valves and the main switch read as an interrupted supply.
- "A newer plan replaced this one" could be read in the opposite direction.
- The shelter timer named a purpose-built shelter. A person in a usual building could think that it does not apply.
- The lists of words did not have many dual, feminine and plural forms.

Findings that did not change the text:

- `suspicious-item`: the second vendor asked two times for "you cannot be seen". The English step says that
  the person must not see the item. The text stays.
- `power-cut` and `lightning`: a distance in metres was requested. The English text has only feet or yards.
- `backfeed`, `danger-at-home`, `ice-safety`, `abuse-warning-signs` and `after-leaving-abuse`: the text already has the English meaning.
- Lists of words: ordinary words such as "gori", "davi", "duši" and "potaplja" stay, because a false alarm is
  better than a missed one. "Stran" (page, side) is not in `search.SERVICE`, because it stopped the alarm for
  "leži na strani in se ne odziva" (lies on the side and does not respond).
- `CAVEAT` has no word for "if" or "only". The lists of the other languages do not have them.

The file [reviews/sl.json](reviews/sl.json) records the readings of the 34 texts near the steps.

## Checks that did not take place

- No native speaker, doctor or rescuer read the text.
- The second model did not compare most of the guides that are not immediate. It compared the texts
  of the section "Update" and the texts that the language check corrected.
- It did not compare all strings of the catalogs that are not in the list above.
- It did not compare the last 10 corrected sentences of guides, the title "Omrzline" and the words that were added after its findings.
- The language check did not include the phrasebook.
- The search was examined with a copy of the rules in a script. The code did not run with these words.
- The app was not built with this language. No screen was examined in Slovenian.
- The names of iOS settings were not compared with an iPhone in Slovenian.

## Doubts about the wording

- "Podveza (turniket)" is the usual word. Some public sources use "Esmarchova preveza".
- The iOS labels come from the model: "SOS v sili", "nadzorni center", "Varnostno preverjanje
  (Safety Check)", "Kompas", "Lokacijske storitve" and "zdravstvena izkaznica (Medical ID)".
  "Zaupanja vredni iPhoni" and the other labels of this app come from the draft of the app strings.
  The guides `hidden-tracker`, `offline-file-transfer`, `offline-phone`, `offline-communication` and
  `nearby-messengers` keep most English labels.
- `112Georgia`: the name of the chat button, "klepet (Chat)", was not compared with the app.
- `meeting-point` and `share-status` name buttons from the draft of the app strings.
  If a string changes, change these guides too.
- `older-weather` and `sudden-confusion` name one card that does not exist in English.
  The Slovenian text uses the names of the real cards, "Toplotni udar" and "Toplotna izčrpanost".
- Names of sea animals: "portugalska ladjica" (bluebottle), "kockasta meduza" (box jellyfish),
  "riba kamen", "morski bič" and "morski zmaj".
- `lost-child`: the shout to an attacker is "Na pomoč! Pusti me!".
- `person-in-water`: "both grips are firm" can have two meanings. The text says that the two persons hold the rope firmly.
- "Danger at home" uses "varna hiša". An evacuation shelter is "evakuacijski center" or "zavetišče".
- `radio-procedure` uses "M kot Maribor" for "M as in Mike".

## Placeholders

Slovenian has one form for one, one for two, one for three and four, and one for five or more.
The text agrees with the present values. If a value in a guide changes, examine the word after it.
Examples are `after-drowning`, `altitude-sickness`, `avalanche`, `bereavement`, `amateur-radio`,
`water-supply`, `unsafe-cans` and the guides with `{boil}` or `{fridge}`.

## Words in the code

- The function `fold()` removes the marks from "č", "š" and "ž".
- These words also have an ordinary meaning: "gori" (burns, up there), "davi" (chokes, this morning),
  "kap" (stroke, heat stroke), "vročina" (fever, hot weather), "plaz" (avalanche, landslide),
  "stresla" (electric shock, earthquake), "more" (can), "med" (honey, between), "kadi" (smokes),
  "vod" (power line, military unit), "odgovori" (answer, answers) and "stran" (page, away).
- The lists for warnings in generated answers (`ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS`,
  `ABBREVIATIONS`) and `search.HERE` were added after the first check of the second vendor. That model
  read them in the language check. The code did not run with them.
- `ORDINARY` has 148 words. A copy of the comparison in the code found the candidates in the Slovenian texts.
  Words with a relation to health were left out, for example "glavo", "modre", "bitje", "razbija", "piska" and
  "sladkor". "Bil" and "biti" are not there, because they agree with words for pain and for a blow in Ukrainian and Russian.
- The words of one language do not affect another language. Thus these words are now in the lists: "a", "mit",
  "take", "on", "soba", "sobi", "naše", "našo", "možu" and "sin". "Me" stays out.
  On this branch, some lists of the code are still common to all languages. Integrate the draft only with separate lists.
- These questions give a false danger, because one word looks like a word of danger: "gorivo" (fuel), "Bled",
  "stroj" (machine), "stres" (stress), "zavese" (curtains) and "Krvavec". The words must go into `OTHER_WORDS` in
  `Core/src/search.rs`. The draft has no key for that list.
- "Tone" is a first name and also "sinks". It stays in the lists.
- `CAN` and `NOT_AFTER` are empty. In Slovenian the negation is before the verb.
- Two pairs of `SIGNS` are empty, because they exist only for English.
- "Hočem živeti" gives no sign of a wish to die. "Nočem živeti" gives it.
- "Končati življenje" is not in `SIGNS`, because "se" is near "končati" in many ordinary sentences.

## Defects in the English source

These defects were not changed.

- Distances only in feet or yards: `after-flood`, `camp-site`, `children-near-water`, `field-toilet`,
  `flood-mould`, `generator-fuel`, `generator-safety`, `light-and-heat-without-power`, `lightning`
  and `power-cut`. `after-storm` and `power-cut` use metres and feet together.
- References only for the United States: NIOSH and N95, UL and ETL, MERV, EPA, FDA and CDC.
- `after-earthquake`, steps for an upper floor of a private house: the text says both to leave and to stay.
- `car-in-flood`: one step says to release the belt when the car stops. The next step gives a condition for it.
- `marine-injury`: "do not repeat the initial breaths" comes before a total number of initial breaths.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion", which does not exist.
- `carbon-monoxide-prevention`, `distress-signals`, `frostbite` and `flood-at-home` repeat a step.
- `local-outage` has a sentence only for Georgia in the text for all regions.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/4/text` | The translation can narrow serious illness to feeling very nauseated or unwell, potentially excluding other serious illnesses. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/13` | The search phrase omits the absence of alcohol consumption, a distinguishing clue for possible poisoning. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/14` | The translation substitutes generic gas for combustion fumes, which can shift search intent toward a fuel gas leak. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/20` | The translation asserts that the lantern caused the symptoms, whereas the source only establishes that symptoms followed its use. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | The wording for every level can exclude the ground floor and basement. The replacement instruction also refers only to alarms, omitting batteries. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/8` | The search phrase changes the oven to a cooker, losing the specific appliance in the source. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/4/text` | The instruction to turn off the heat can be understood as switching off space heating rather than the cooking heat source. The prohibition on touching controls is also narrowed to buttons or knobs. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/2/text` | The feminine pronoun can refer to the replacement battery rather than the alarm, leaving it unclear which device must be tested. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The search terms omit LPG and its Slovenian equivalent UNP, losing a specific fuel identifier. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/0/text` | The translation names electrical sockets instead of plugs, obscuring the prohibition on handling plugs near the leak. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/3` | The search phrase omits butane, the specific fuel identified in the source. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/4` | The source asks about testing the regulator hose. The translation expands the test to the regulator itself. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase loses the explicit LPG identifier. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | The translation replaces propane with generic gas, losing the fuel-specific search intent. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | The translation substitutes sockets for plugs, obscuring the restriction on handling electrical plugs near the cylinder. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/2/text` | The extraneous reflexive particle makes the prohibition on adjusting appliance and thermostat settings grammatically unclear. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | The wording for every level can exclude the ground floor and basement. The replacement instruction also refers only to alarms, omitting batteries. | Updated the translation to match the English source. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The wording for every level can exclude the ground floor and basement from the required carbon monoxide alarm checks. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/2/text` | The wording for every level can exclude the ground floor and basement from the required smoke alarm coverage. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check corrected the ambulance sentence of `sepsis`: temperature, touch and shivering are now three separate signs. The last wording corrections had no second check.
