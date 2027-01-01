# Kyrgyz guide translation checks

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Kyrgyz content was translated and checked. The script is Cyrillic and
the country is Kyrgyzstan. The guides are in `Luchina/Resources/GuideTranslations/ky/`. The interface
text, the search words and the test sentences are in `translation-drafts/ky/`. The rules are in
[Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer or
native speaker read these translations.

The step numbers in this file are the numbers in the paths of the source, such as `/steps/3/text`. The first step is 0.

## Scope and models

| Item | Value |
| --- | --- |
| Date of the last corrections and checks | 31 December 2026 |
| Source | English text. The Russian text helped only to understand a short English string |
| Files | 492 of 492 guides, and the complete draft of the interface: 4158 strings, the search terms, the queries, the sentences, the words and the test texts |
| Translation and decisions on findings | Claude Opus 5.6 (Anthropic) in the main session and in subagents |
| Check by a second vendor | gpt-6.3-astra (OpenAI), `codex-cli 0.180.0` in read-only mode. The commands did not set the reasoning effort |
| Format checks | `python3 scripts/guide-translations.py check ky` gives `ky: correct`. `python3 scripts/language-draft.py check ky` gives `ky: the draft is correct`. `python3 scripts/language-draft.py review ky` gives a correct result |

The second model compared the Kyrgyz text with the English text of all 492 guides, all the interface strings,
the search terms, the words, the queries and the sentences.

`Luchina/Resources/Phrasebook/ky.json` was there before this work. It did not change.

## Passes

1. **Translation.** The guides were translated in 18 batches and the interface in 7 batches. Subagents of the first model
   wrote a part of the text. At most three subagents ran at the same time, with one writer for each file.
2. **First pass of the second model.** It read all the batches and gave 2518 findings: 2185 in the guides and 333 in the interface.
3. **Corrections.** For each batch, a subagent that did not write the text compared each finding and the whole batch with
   the English text. It accepted 419 findings, corrected 1320 with other words and rejected 779. It also made 337 corrections of its own.
4. **Second pass of the second model.** It read again the 1124 corrected guide rows and 320 corrected interface rows.
   It gave 174 findings in the guides and 20 in the interface. In the guides, 25 were accepted, 114 changed and 35 rejected.
   In the interface, 18 were changed and 2 rejected.
5. **Third pass of the second model.** It read again 157 changed guide rows and gave 27 findings. 12 led to a change.
6. **Prohibitions.** See the next section.
7. **Last pass of the second model.** It read again 90 guide rows that changed in passes 5 and 6. It gave 6 findings, and 5 led to a change.
8. **Warnings and buttons near the steps.** Models from the two vendors read all 34 rows of `around ky`. The last checks used
   the same final text. The findings are in [reviews/ky.json](reviews/ky.json).

## Prohibitions

In Kyrgyz the negation is a part of the verb. A sentence such as «жапкычты жаап, отту жакпаңыз» can mean
"close the damper and do not light the fire" or "do not close the damper and do not light the fire".

- A search in all the guides found 533 different sentences with a verb in the form «-ып» or «-й» before a verb with a negation.
  A subagent that did not write the text read them all and found 10 sentences to correct. The second model also read them all.
  It gave 40 findings, and 29 led to a change.
- An instruction and a prohibition are now in separate sentences, or each forbidden verb has its own negation.
  Examples are `app.shelter` 9, `snake-bite` 2, `cup-feeding` 3 and `forced-unlock` 0.
- "Do not delay a call to find another phone" now has «издейм деп». The form «издеп» could be read as an instruction to look for a phone.
- "Never sweep blindly" now has the condition «нерсе көрүнбөсө» (if the object is not visible). The earlier text spoke about the mouth.
- The first model read 60 sentences with "stop", "stay away" or "avoid" after a list. No sentence covers an action that the reader must do.
- The search uses word forms. A list with another form can remain.

## Words for the search and the answers

- The second model read the search terms of all the guides, the words, the queries and the sentences. It gave 389 findings:
  264 were accepted, 109 changed and 16 rejected. A subagent that did not write the words tried about 300 queries and gave 38 findings. All of them led to a change.
- A danger word is in `names` of one urgent guide, for example "unconscious" only in `recovery-position` and "wasp sting" only in `allergic-reaction`.
  5 words are in `cpr-adult` and in `cpr-child`. `emergency-call` repeats danger words by design.
- The second model then read the new search words of 285 guides and looked only for words that open the wrong card in an emergency.
  It gave 26 findings. 21 led to a change and 5 were rejected. For example, «майга күйүп калдым» (burned by oil) now opens `burns`.
  It did not read the words that changed after this pass.

- `answers.ORDINARY` has no word for a medicine, a dose or a symptom. `answers.DENIAL` has the full forms of the negated verbs that the guides use.
- The function `fold` of the search does not change «ө», «ү» and «ң». The lists have both spellings, for example «өрт» and «орт».
- The usual Russian words for a danger are in the search terms.
- A Python copy of the search rules outside the repository ran the queries of the draft. The result was 0 wrong cards from 200.
  It does not copy all the rules. The Rust tests did not run.

## Glossary

| English | Kyrgyz |
| --- | --- |
| emergency services, emergency number | шашылыш кызматтар, шашылыш кызматтын номери |
| ambulance | тез жардам |
| dispatcher | диспетчер |
| CPR | ЖӨР |
| chest compressions | көкүрөктү басуу |
| rescue breaths | жасалма дем берүү |
| gasping | аба жуткандай үзүл-кесил дем алуу |
| embedded object | кадалып калган нерсе |
| immediate danger | түздөн-түз коркунуч |
| shelter (a building for support) | баш калкалоочу жай (кризистик борбор) |
| avalanche, landslide | кар көчкү, жер көчкү (card titles) |
| avalanche transceiver | көчкү датчиги |
| fallout | радиоактивдүү чаң |
| ordnance | ок-дары |
| go-bag | шашылыш баштык |
| ice picks | муз илгичтер |
| headlamp | маңдай чырак |
| tetanus | селейме (столбняк) |
| location sharing | жайгашкан жерди бөлүшүү |
| quick close | тез жабуу |

The reader is always «сиз», also in the guides for children. Values such as `{cooling}` have no case ending.

## Main corrections

- The condition for CPR is now «жооп бербесе жана кадимкидей дем албаса» (does not respond and does not breathe normally).
  The earlier text could let abnormal breathing alone start CPR.
- Breath attempts and given breaths are different in the guides for drowning.
- An infant is held in the arms with the head supported and a little lower than the body. Before, the object of the sentence was not clear.
- A possible injury is an injury that is already there («жаракат алган болушу мүмкүн»), not a future one.
- "Keep the ventilation off" is «өчүк турсун», not only «күйгүзбөңүз» (do not switch on).
- About 35 card titles were changed, and all the quotes of these titles.

## Rejected findings

Most of the rejected findings asked for a rare Kyrgyz word in place of a word in daily use, for example
for «щиток», «аптечка», «фонарик», «запас», «вилка», «чердак» and «предохранитель».
The expression «{phone} метрден жакын» (nearer than) stays for "within". The difference is only the limit itself.

## Checks that did not take place

- No professional, rescuer or native speaker read the text.
- The second model did not read the 5 guide sentences that changed after pass 7, or the interface strings that changed after pass 4.
  The exception is the 34 rows of `around ky`.
- The terms were not confirmed with a Kyrgyz source. A web search did not find a usable page of the emergency ministry.
- The Rust and Swift tests did not run, and the app was not built. Nobody looked at the text in the simulator or on an iPhone.

## Doubts

- iOS has no Kyrgyz interface. The names of Apple functions and settings stay in English.
- The guides use «милиция» in Kyrgyzstan and «полиция» in other countries.
- «көчкү датчиги» (avalanche transceiver) is near the usual Russian name «лавинный датчик». It is not a sensor that detects avalanches.
- «радиоактивдүү чаң» is a simple name for fallout. Fallout can also be other particles.
- These words are less common: «жылдырма илгич» (door bolt), «чылапчын» (basin), «эмизик» (teat), «муз илгичтер» (ice picks).
- In `chemical-decontamination` 5, the English text does not show if "after cleaning" has a condition. The Kyrgyz text always tells the reader to get help after cleaning.
- «инсулин» and «инсульт», «карышкыр» (wolf) and «карышуу» (cramp) are similar for the search.
- «көчкү» without another word can be snow or earth. The search shows the two cards.
- In the Python copy, some queries still open a wrong card first, for example «кан басымы 200» (blood pressure 200) and «зым» (wire).
  One sentence about a heart attack was not marked as danger. Check them in the app tests.

## Problems in the English source

- `sudden-confusion` 3 and `older-weather` 1 name the card “Heatstroke and heat exhaustion”, which does not exist. The Kyrgyz text names «Ысык өтүү».
- `lightning` 4 gives {shore} in yards. `strong-wind` 7, `tsunami` 5 (United States), `field-toilet`, `flood-mould` and `generator-fuel` give only feet.
- `generator-safety` 2 has "more than" and `ice-storm` 5 has "at least" for the same distance.
- `campfire` 5 and 6 use the same value {size} for two different things.
- `burns` 0 has "at once" and "within {window} hours" for the same action.
- `doxing` and `doxxing` are almost the same card.
- `child-dehydration` names the same card two times.
- `power-line-down` 8 is different in English and in Russian.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `camping-carbon-monoxide/steps/3/text` | The source says to close windows and doors nearest to OR downwind of the generator. The Kyrgyz joins both conditions with "жана" in one modifier, so it can be read as only openings that are both nearest and downwind. That narrows the instruction and could leave a nearby window open. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/5/text` | The prohibition on lighting a fire is narrower than avoiding flames altogether until a gas leak is ruled out. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | The conjunction can restrict closure to windows and doors that are both nearest to the generator and downwind. Either condition requires closure. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/terms` | The chemical abbreviation CO is missing, which loses the explicit search term used on detectors. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/14` | The translation substitutes a specific diagnosis of carbon monoxide exposure for unspecified fumes and omits the simultaneous onset of illness. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/4/text` | The prohibition refers only to control knobs, which can leave buttons and other appliance controls outside its scope. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The translation prohibits pouring water, while the source prohibits using water in any way. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/2/text` | The source specifically requires a registered gas professional. The translation substitutes a professional with official permission, which does not explicitly require registration. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/terms` | The LPG search term is missing. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/0/text` | Sockets replace plugs in the prohibition, leaving the instruction against handling electrical plugs unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The translation drops the specific LPG cylinder search intent. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | Sockets replace plugs in the prohibition near the heated cylinder. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/terms` | The specific natural gas search term is missing. | Updated the translation to match the English source. |
| OpenAI | `medical-devices-without-power/steps/2/text` | The oxygen warning only prohibits lighting a flame. The source excludes existing flames as well. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | The translation only prohibits connecting another appliance to the flue. It does not prohibit using a flue that is already shared. | Updated the translation to match the English source. |
| Anthropic | `gas-cylinder/steps/0/text` | The opening sentence "Баарын дароо алыс алып кетиңиз" does not say that people are meant. In a gas cylinder guide it can be read as "take everything/all of them away immediately", i.e. carry the cylinders off, instead of "Get everyone away immediately". It must name people explicitly. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the counter, the instruction to take cover without furniture, full certainty before an escape, irritation in place of stinging, and all types of eye drops. The last wording corrections had no second check.
