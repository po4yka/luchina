# Latvian guide translations: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/lv.json`.

This file records how the Latvian translation was made and checked.
The guides are in `Luchina/Resources/GuideTranslations/lv/`. The strings and the search
words are in `translation-drafts/lv/`.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Latvian text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first. The words for resuscitation were
   compared with public Latvian first aid material.
2. Claude Opus 5.6 translated the 457 guides and the draft. The main session and its
   subagents did the work, with two subagents at a time as the maximum. A script only
   assembled the JSON files. No translation service was used.
3. The same model compared each translation with the English text again: order of
   actions, negations, limits and conditions.
4. A model from a second vendor compared the 207 guides with `"urgency": "immediate"`,
   `app.regions`, `app.shelter`, 10 other guides, the string catalogs and the search
   words with the English text.
5. `python3 scripts/guide-translations.py check lv` and
   `python3 scripts/language-draft.py check lv` examined the format, the values and the
   completeness.

These steps describe the first version. The section "Update of 31 December 2026" describes
the new and changed guides. After the update there are 492 texts: 489 guides and three app texts.
The second vendor did not check 224 of them completely.

## Glossary

| English | Latvian |
| --- | --- |
| Call an ambulance | Izsauciet neatliekamo medicīnisko palīdzību |
| Emergency number | ārkārtas palīdzības numurs |
| CPR | atdzīvināšana |
| Rescue breaths | glābjošās ieelpas |
| Gasping | gaisa ķeršana |
| Open the airway | atveriet elpceļus |
| Collapse | pēkšņa saļimšana |
| Tourniquet | žņaugs |
| Dressing, pad | pārsējs |
| Heatstroke | karstuma dūriens |
| Seizure | krampju lēkme |
| Shelter (protected place) | patvertne, patvērums |
| Shelter for victims of abuse | krīzes centrs |
| Carbon monoxide | tvana gāze |
| Drive | vadīt transportlīdzekli |

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Guides | 219 of 219 IDs, in 31 packets: 295 high, 211 medium, 65 low |
| String catalogs | 48 catalogs, in 9 packets: 48 high, 128 medium, 15 low |
| Search words and phrasebook | 3 packets: 0 high, 45 medium, 8 low |

Each packet ended with a list of the compared IDs. Each finding was compared with the
English text. Most findings were accepted and corrected. The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Not breathing normally" was not grammatical or was not clear | Rewritten in all guides |
| "Open the airway" read as "free the airway of objects" | Corrected to "atveriet elpceļus" |
| "Collapse" included a fall | Corrected to "pēkšņa saļimšana" |
| "Do not drive" was only for cars | Corrected to "transportlīdzekli" where the English text is general |
| "Jump clear" did not say to jump away from the vehicle | Corrected to "izleciet ārā un prom" |
| "Shuffle away" did not say to keep small steps | Corrected to "sīkiem, šļūcošiem soļiem" |
| "Accessible transport" was only "available transport" | Corrected to transport for people with limited mobility |
| "Alert" was only "conscious" | Corrected to "pie pilnas samaņas" |
| Unclear pronouns and conditions that applied to the wrong part of a sentence | Corrected in each location |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Translate "Settings", "Airplane Mode" and other iPhone menu names | The English name stays, and a Latvian explanation follows it. |
| Use "mākslīgās elpināšanas iepūtieni" for rescue breaths | "Glābjošās ieelpas" is clear and is used in all guides. |
| Give the three words of "Drop, cover, hold on" literally | The Latvian text gives the same three actions in the usual words. |
| "Nereaģē un elpošana nav normāla vai par to šaubāties" is ambiguous | The doubt applies to the breathing, as in English. |
| Some search phrases have no diacritics | This is deliberate. People often type so. |

## Second pass

After the corrections, the same model with the same settings compared 483 corrected texts
in 175 guides again, in 9 packets. It gave 91 findings: 37 high, 32 medium and 22 low.
They were examined in the same way.

A third pass compared the 77 texts, in 45 guides, that changed after the second pass. It
asked for defects of high severity and for grammar errors.
It gave 5 findings, all of high severity, and all were accepted:

- `chemical-decontamination`: the washing time seemed to apply only to the hair.
- `recovery-position`, two texts: the text did not say that only the initial rescue breaths come first.
- `unresponsive`: the head of an infant is now "neitrālā stāvoklī", as in the other guides.
- `wildfire-trapped`: the text did not say to stay covered.

A fourth pass compared the 9 texts, in 5 guides, that changed after the third pass. It gave no
findings.

## Update of 31 December 2026

The update contains 35 new guides, 35 changed guides, 312 new interface strings, search
terms for 45 guides and one new urgent sentence. Claude Opus 5.6 translated the changed
parts again and did not only replace the `source` code. In 21 of the changed guides,
only the phrases are new.

### Prohibitions

A script listed the sentences in which a prohibition comes before a different verb, in all
guides and in the interface strings. The translator model read the list. In Latvian, the
negation is a part of the verb. Thus a verb without "ne-" is an instruction, and the lists
were clear. These texts were corrected:

- `animal-bite`: one sentence joined "do not wash the wounds" and "leave the chest wound uncovered".
- `botulism`, `food-poisoning`, `food-after-flood`, `food-after-power-cut`, `unsafe-cans` and
  `wild-food`: "do not drive" was not idiomatic. It is now "nesēdieties pie stūres", as in the other guides.

### Second vendor

The model, the tool and the settings are the same as in the first version.

| Item | Value |
| --- | --- |
| Guides | 51 of 51 IDs, in 14 packets: 38 high, 55 medium, 18 low |
| New strings | 312 strings, in 2 packets: 3 high, 13 medium, 6 low |

The 51 guides are the 35 new guides, 14 of the changed guides, `battery-warning` and
`animal-bite`. They include all new and changed guides with `"urgency": "immediate"`. For the other 20
changed guides, only the phrases are new, and the second vendor did not check these
phrases. It also did not check the new search terms.

Most findings were accepted. These were the main groups:

- A condition was too narrow, for example only visible tracks of rodents, or only a payment that was sent.
- "Use a safer device to plan before changes" was not clear. It is now clear in 11 guides.
- "Do not wait to collect evidence" was not clear. It is now clear in 9 guides.
- "Paired phone", "stormwater", "retort pouch", "relay service" and "mesh" had words that were not exact.

These findings were rejected:

| Finding | Reason |
| --- | --- |
| Use a different name for "Toksikoloģijas centrs" | All guides use this name. See the doubts below. |
| Do not use "slepeni" for "privately" | The person who is a threat must not see the action. |
| Use "pastaiga" for "walk" in the departure time tool | A "pastaiga" is a short, easy walk. The tool is for long routes with ascent. |
| Use the present tense for "overheating" in the title of `battery-warning` | The meaning is clear, and other cards use this title. |

The same model then compared the 122 corrected texts in 44 guides and 21 corrected strings again. It gave
3 findings of high severity and 1 of medium severity, for `bank-fraud`, `dry-food` and two
strings of the water tools. All were accepted. A last pass of these 4 texts gave no findings.

### Words for warnings in generated answers

The draft now has `answers.ORDINARY`, `answers.CAVEAT`, `answers.DENIAL`, `answers.NEXT`,
`answers.THIS`, `answers.ABBREVIATIONS` and `search.HERE`. The smoke pair has the words for
"kitchen". Claude Opus 5.6 wrote the lists.

- A script outside the repository compared the words of the Latvian guides and strings with
  `HEALTH` of all languages in the code. It follows the rules of `is_about_health`, but it is not the Rust
  code. `ORDINARY` has only words from this list. The words for bite and bee ("bite"),
  shock ("šoks"), thirst, sugar, dose, drink and crack are not in it.
- "grib" and "gribu" (want) are not in `ORDINARY`, because after `fold()` they are equal to the
  Russian "гриб" and "грибу" (mushroom). Thus a question with "gribu" is a health question.
- The question "cik daudz zāļu dot bērnam" (how much medicine to give a child) had no health
  word. `HEALTH` now has "zāļu" and more words for medicines and symptoms.
- `DENIAL` has complete negative forms, because Latvian joins the negation to the verb. The
  list cannot be complete.
- The script and the translator model also looked for "stop" and "avoid" before a list in all guides and
  strings. The word after them is an infinitive or a noun, and the next instruction is
  an imperative, so the sentences are clear. No text needed a correction for this reason.
- `self-rescue-water`: the form "nekuļieties" was wrong. It is now "nekulieties".

The same second vendor checked the seven lists. Many missing forms were added, and words such as
"saņem", "devis" and "lika" were removed from `ORDINARY`. A second check of the corrected lists and `HEALTH`
gave one finding of high severity, the word "zied" in `ORDINARY`, which was removed. It also
asked to remove the pronouns from `HERE`. This was rejected: see "Integration".

## Language check of 31 December 2026

Subagents (Claude Opus 5.6) that did not write the text read all guides, `app.regions`, `app.shelter`,
all interface strings, and the files with words and test texts. They compared the text
with English. The translator model checked each finding against the English text before a correction.
The second vendor (OpenAI, gpt-6.3-astra) read the 34 texts near the steps, the corrected guide texts, the
corrected strings and the changed word lists. These are model checks, not a review by a person.

| Part | Reader | Findings |
| --- | --- | --- |
| Texts near the steps, first version | subagent | 3 |
| Texts near the steps, first version | second vendor | 6 |
| Texts near the steps, corrected version | both | 0 |
| Interface strings without `Visualizations` | subagent | 5 |
| Guides and `Visualizations` | subagents | 160 |
| Word lists, search terms and test texts | subagent | 33 |
| Corrected texts | subagent and second vendor | 20 |
| Changed word lists | second vendor | 20 |

The numbers include questions, repeated findings and rejected findings.
[reviews/lv.json](reviews/lv.json) has the findings for the texts near the steps.

### Important corrections

- `unexploded-device`: "do not move to call" could be read as "stay still in order to call".
- `gas-smell`, `gas-cylinder`, `trapped-under-rubble`: the warning is now for a possible gas leak.
- `suicidal-thoughts`: "may hurt yourself now" could be read as a permission. Two more guides had
  the same phrase.
- `safer-water`: pregnancy, thyroid disease and iodine sensitivity are again separate reasons not
  to use iodine.
- `local-outage`: one trip of a breaker is sufficient to call an electrician, not only repeated trips.
- `fall-alone`: three separate reasons to call had become one. `broken-bone` step 3 is also corrected.
- `allergic-reaction` and `food-allergies`: "raise the shoulders" could be read as a shrug.
- `sewage-spill`: heating and ventilation must stay off, not only "do not switch on".
- `Visualizations`: the shock of an AED is "izlāde", as in the guides. A limp child is "ļengans", not "saļimis".
- `search.STATES`: "šāva" is equal to "sava" (own) after `fold()`, and "smaku" is also "smell". Each made an
  ordinary question an emergency. The words "logu", "tablešu", "zāļu", "paliek" and "kontrakcijas" were missing.

### Rejected findings

- Plural participles with "jūs" stay. This is one decision for all guides.
- "Within {phone} metres" stays "tuvāk par {phone} metriem". The exact limit has no practical effect.
- `backfeed`: the readers did not agree about "battery station". The text is "akumulatoru stacija", as in
  the first step of `power-station`.
- "rīt" is not in the pair for "cannot swallow", because it is also "tomorrow". "Norīt" stays.
- The verb "dzemdē" (gives birth) is only in a pair, because "dzemde" is also the uterus. Thus the word alone
  is not an emergency.

### Doubts

- "kūp" (smokes) is equal to the Polish "kup" (buy), and "dēla" and "dēlu" are equal to the Russian "дела" and
  "делу". They stay, because a missed emergency is worse.
- The English "no" in `search.NOT` is the Latvian "no" (from). "Elpošanas masku no putekļiem" (a mask
  against dust) can thus be shown as an emergency. Only a change in the code can prevent this.
- "Šāvieni" (shots) and "nemaņā" (unconscious) are not in the lists, because they are near ordinary words.
- These harmless questions can be shown as an emergency: water that becomes blue, herbal tea ("zāļu
  tēja") that a child drank, and a nail that became blue.
- `Luchina/Resources/Checklists.json` has the items of the checklists only in some languages. The draft has no
  place for them, so they are not translated into Latvian.

## Checks that did not take place

- Nobody compared the names of the iPhone settings with an iPhone. iOS has its own
  words, and the Latvian explanations come from the model.
- No Rust test, Xcode build or simulator ran. The search tests of the draft and the layout
  of the screens are not checked.
- The voice for spoken text is not checked.

## Integration

- `fold()` in `Core/src/search.rs` does not change ā, ē, ģ, ī, ķ, ļ, ņ and ū to plain letters.
  Add these letters. Without them, words that a person types without diacritics do not match.
- Latvian joins the negation to the verb ("neelpo", "nereaģē"). The draft lists these words
  as separate forms.
- These short words have more than one meaning and can give wrong results: "bite", "deg",
  "krampji", "avārija", "trieka", "sit", "rīt", "zāles".
- After `fold()`, the pronouns in `HERE` are equal to rare or ordinary words: "viņa" and "vīna"
  (of wine), "mani" and the Italian "mani" (hands), "māsa" and "masa" (mass). They stay, because `HERE` has an
  effect only near a phrase of danger. "Vīrs" (husband) is not in the list, because "virs"
  is the usual word for "above".
- `DENIAL` of English has "no", which is Latvian for "from". `THIS` of Polish has "to". Some
  Latvian sentences without a prohibition thus stay together with the next one. The script found this in
  164 of 13,500 sentences of the guides. The answer becomes longer or is not given, but it does not lose a warning.
- "šī", "šo" and "mītu" become "si", "so" and "mitu". These are ordinary words in Spanish and Italian,
  German and Estonian. The effect is the same.
- The label parser cannot read a date with the year first, such as "2027. gada 3. aprīlim".

## Known limits and doubts

- Distances in feet, yards or miles stay as in the English text.
- These terms are not certain: "ātras iedarbības inhalators" (reliever inhaler), "krājtelpa"
  (spacer), "ledus īleni" (ice picks), "virves maiss" (throw bag), "raiduztvērējs (bīpers)"
  (avalanche transceiver), "vulkāniska dubļu straume" (lahar), "pēkšņs stiprs
  sniegputenis" (snow squall), "zemākas pakāpes cunami brīdinājums" (tsunami advisory),
  "mīkstie sterilizētie maisiņi" (retort pouches), "fizālija", "kubomedūza", "akmenszivs",
  "drakonzivs", "seksuālās vardarbības krīzes centrs" (sexual assault centre), "atšķaidīts
  sīrups" (squash),
  "personīgā avārijas radiobāka" (personal locator beacon), "konservēšanas autoklāvs zem
  spiediena" (pressure canner), "nepieciešamā aizstāvēšanās" (self-defence in law) and
  "Toksikoloģijas centrs" (poison centre), "lietus noteces ūdens" (stormwater) and
  "režģtīkls" (mesh network).
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist. The Latvian text names the cards that exist.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `camping-carbon-monoxide/steps/4/text` | "pat kamēr dziest" is ambiguous. For lamps, stoves and grills it reads naturally as "even while going out", not "even as they cool". This weakens the warning that equipment stays dangerous after the flame is out. | Updated the translation to match the English source. |
| Anthropic | `gas-appliance-fault/steps/0/text` | Source "possible exposure" covers both fuel gas and carbon monoxide. "saskares ar gāzi" can be read as fuel gas only, because this text uses "gāze" for fuel gas and "tvana gāze" for carbon monoxide. The urgent medical advice may then seem not to apply to carbon monoxide. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/12` | The search phrase omits carbon monoxide and describes a single beep rather than an alarm that sounded and then stopped. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/steps/8/text` | The prohibition on using appliances during a suspected gas leak is narrowed to electrical appliances, excluding other appliances. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The search phrase narrows a general heater to a heating boiler. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/5/text` | The prohibition on using water is narrowed to pouring water. The instruction to report missing people also leaves the object of the report unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The pronoun referring to carbon monoxide limits the urgent medical advice requirement to possible carbon monoxide exposure. The source leaves exposure unrestricted. | Updated the translation to match the English source. |
| OpenAI | `gas-appliance-fault/steps/2/text` | The translation requires a certified gas professional instead of a registered gas professional. These credentials are not necessarily equivalent. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/3/text` | The suffocation warning lacks an explicit object, making it unclear that accumulated gas can suffocate people. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/4/text` | The requirement for a licensed professional is changed to certification, which does not necessarily establish licensing. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder-safety/steps/2/text` | The conditions for shutting off the supply are joined ambiguously. The instruction must clearly require both the absence of fire and the absence of a gas cloud, along with safe reach, exclusively during the routine test. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/steps/0/text` | The placement of the clause about entering the flat can imply that entry is still intended. The source requires keeping the door closed when gas is smelled before entry. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the words for being held, alerting the police, taking off clothing and a burning feeling in the eye. The last wording corrections had no second check.
