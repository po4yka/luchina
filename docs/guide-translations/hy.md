# Armenian translation record

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Armenian (`hy`) texts were translated and checked:
the guides in `Luchina/Resources/GuideTranslations/hy/` and the drafts in `translation-drafts/hy/`.
The work was done on 31 December 2026.

These are checks by language models. They are not a professional or human review.
No medical, legal or rescue specialist and no native speaker read these texts for the project.
No person looked at these texts in the app, on a simulator or on an iPhone.

## Models

| Task | Model | Date |
| --- | --- | --- |
| Translation | Claude Opus 5.6 (`claude-opus-5-6`) in a main session | 2026-12-31 |
| Language check | Claude Opus 5.6 (`claude-opus-5-6`), subagents that did not write the text | 2026-12-31 |
| Check by a second vendor | `gpt-6.3-astra`, codex-cli 0.180.0, read-only, reasoning effort high | 2026-12-31 |

## Scope

- The translation has all 492 guide IDs, with `app.regions` and `app.shelter`, 4158 strings in 56 interface
  catalogs, the search words, the test queries and the sentences.
- The language is Eastern Armenian of Armenia in the reformed spelling.
- `Luchina/Resources/Phrasebook/hy.json` existed before this work. It is unchanged.
- The language check covered all 492 IDs, all interface strings and all words one time.
- The second vendor checked the 209 guides with the urgency `immediate`, `app.regions` and `app.shelter`,
  the search words, and all 56 interface catalogs.
- The second vendor read the changed texts of the 209 guides again in three more steps.
  It did not read the last corrections in `cooking-fire`, `battery-warning`, `chemical-release`, `diving-injury`,
  `smoke-inhalation`, `clothes-on-fire`, `forced-travel`, `poisoning`, `chemical-indoors` and `hypothermia`, or the corrections after the interface check.
- The second vendor did not check the text of the other 281 guides. Only the language check covered them.
- Models from the two vendors read the output of `python3 scripts/language-draft.py around hy` in its last version.
  [reviews/hy.json](reviews/hy.json) has the findings.

## Results

| Check | Model | Texts | Findings | Resolution |
| --- | --- | --- | --- | --- |
| First check of the guides | Second vendor | 209 guides `immediate`, `app.regions`, `app.shelter` | 1240 (340 high, 626 medium, 274 low) | 44 not accepted |
| Search words | Second vendor | All words, exact phrases and test texts | 315 (179 high, 106 medium, 30 low) | Most accepted |
| Interface | Second vendor | 56 catalogs | 572 (55 high, 250 medium, 267 low) | 86 not accepted |
| Language check of the other guides | Subagents | 281 guides | 224 (1 high, 89 medium, 134 low) | All accepted |
| Language check of the immediate guides | Subagents | 211 IDs | 116 (1 high, 31 medium, 84 low) | 6 not accepted |
| Language check of the interface | Subagents | 56 catalogs | 70 (0 high, 26 medium, 44 low) | 1 not accepted |
| Language check of the words | Subagents | All words and test texts | 60 (14 high, 34 medium, 12 low) | Most accepted |
| Check of the corrections | Second vendor | 584 changed texts of the immediate guides | 146 (58 high, 66 medium, 22 low) | 16 not accepted |
| Second check of the corrections | Second vendor | 157 texts changed after that | 62 (18 high, 36 medium, 8 low) | 15 not accepted |
| Third check of the corrections | Second vendor | 36 texts changed after that | 15 (9 high, 4 medium, 2 low) | All accepted |

"Not accepted" includes findings about the English source and proposals that conflict with a term of the glossary.
Some accepted findings have a correction in other words. A correction that applied to an identical passage
of a different guide was also made there.

## Terms

- The text addresses the reader as «դուք» with the plural imperative. The first person of a sentence stays in the first person.
- «և» is always one letter. The form «եվ» occurs only as «Եվ» at the start of a sentence.
- Each prohibited action has its own «մի՛». The text does not put a list after one prohibition.
- An imperative without a prohibition has no emphasis mark, because the search splits a word at the mark.

| English | Armenian |
| --- | --- |
| Emergency number, operator | արտակարգ իրավիճակների համար, օպերատոր |
| Rescuers, rescue service | փրկարարներ, փրկարար ծառայություն |
| Guide, step in the app | քարտ, քայլ |
| CPR, chest compressions, rescue breaths | ՍԹՎ, կրծքավանդակի սեղմումներ, արհեստական ներշնչումներ |
| Gasps that are not normal breathing | հատուկենտ ջղաձգական շնչումներ |
| Recovery position | կայուն կողային դիրք |
| Tourniquet, dressing, bandage | լարան, վիրակապ, բինտ |
| Embedded object | վերքում մնացած առարկա |
| Infant (under one year), young child | կրծքի երեխա, փոքր երեխա |
| Heatstroke, heat exhaustion | ջերմահարություն, ջերմային հյուծում |
| Hypothermia, frostbite | գերսառեցում, ցրտահարություն |
| Carbon monoxide | շմոլ գազ |
| Drop, cover, hold on | իջեք չորեքթաթ, մտեք ծածկի տակ, ամուր բռնվեք |
| Landslide, debris flow, rockfall | սողանք, սելավ, քարաթափում |
| Evacuate, evacuation order | տարհանվել, տարհանման հրահանգ |
| Protective shelter, evacuation shelter | ապաստարան, տարհանվածների կացարան |
| Emergency bag | տագնապային պայուսակ |
| Check-in | պայմանավորված կապ |
| Tracker | հետևող սարք |

- iPhone has no Armenian interface. The names of settings are descriptions. The English name is in parentheses where the reader must find it.

## Problems that occurred in more than one guide

- "Not breathing normally or unsure" could be read without "does not respond". The CPR texts now join the two conditions to no response.
- "Gasping" was translated as shortness of breath. The CPR conditions now use «հատուկենտ ջղաձգական շնչումներ».
- "Lift the jaw" and the trained jaw thrust had the same words. They are different now.
- "Frozen" could be read as "chilled" in the storage dates. The two words are different now.
- "Embedded object" had different names. One name is now in all guides.
- "Out of sight" in `suspicious-item` said only that the item is not visible. The text now asks for cover without a direct line of sight.
- «կատվաձուկ» for a stingray can also mean a catfish. The text now uses «սկատ».

## Points that need attention

### Armenian words that are not certain

- Technical and marine words: «Մեյդեյ», «ֆիզալիա», «քարաձուկ», «խորանարդաձև մեդուզա», «ձյան քիվ», «կրակի ճակատ»,
  «հետադարձ հոսանք» (backfeed), «կրկնիչ», «կանչանշան», «մագնիսական հակում», «պաշտպանական որոշում».
- «փայտացում» for tetanus, «գաղթուն» for the fontanelle, and «ջրազրկման դեմ խմելու լուծույթ (ռեհիդրոն)» for oral rehydration solution.
- Names in the interface: «Արտահայտություններ» (Phrasebook), «Շտապ» (Urgent), «Դուրսգրում» (disposal), «Բրիտանական» (Imperial),
  «ծայրից ծայր գաղտնագրում», names of stars, and names of iPhone functions.
- The first aid kit is «դեղատուփ» or «հավաքածու», as the sentence needs.
- The text says «դուք» to a child. The question about suicide to a near person uses «դու».
- "Just left of the breastbone" for the defibrillator pad has the addition "on the left side of the casualty". The English text does not say whose left side it is.
- The gauze for wound packing has the name «թանզիֆ». The English text does not name the material.

### Search words

- «մի» is "do not" and also "a". «ես» is "I" and also "you are". «կինը» is "woman" and "wife".
- «հոսանք» is electricity and a water current. «ցնցումներ» is a seizure and tremors of an earthquake. «խեղդվում» is choking and drowning.
- «դող» and «դեղին» are not in `answers.HEALTH`, because they also mean "tyre" and "yellow".
- Each danger word is in the `names` of one urgent guide, or of a small group of guides that belong together, for example `choking` and `choking-infant`.
  The full phrases are in `exact`. `emergency-call` keeps its long list, because it is not a guide.
- Some guides have a joined word in `names`, for example «ընկելէուչիարձագանքում». It matches only a joined text. The full phrase is in `exact`.
- «անգիտակից է» opens `unresponsive` as an exact phrase, because that guide starts with the breathing check. The words «անգիտակից» and «ուշագնաց» are in the names of `recovery-position`.
- `search.CAN` is empty. The pairs 1 and 3 of `search.SIGNS` are empty: the names of the guides cover them.
- The lists have usual forms in Latin and Russian letters. Many other spellings are possible.

### Code

- `fold()` in `Core/src/search.rs` has no rule for Armenian letters. «և» and «եւ» are different for the search.
- `words()` splits a word at «՞», «՛» and «՜». A question such as «Ինչպե՞ս» becomes two parts.
- `sentences()` in the answers code does not end a sentence at «։» (U+0589).
- `OTHER_WORDS` needs «ընկեր», «ընկերը» and «ընկերս».
- No Rust or Swift test ran with these words. A Python copy of the search rules passed all 204 queries,
  and each of the 720 exact phrases opened its guide. The copy is not exact.

### Labels to look at on a screen

These strings are much longer than the English text (catalog and number of the string in the catalog):
Checklists 23, Communication 10 and 17, Exchange 76 and 84, Localizable 59 and 259, Outage 17 and 29,
Packages 24, 30 and 54, Recovery 31, Satellite 12, Water 15, WaterCollection 24, and Visualizations 61, 257, 396, 425, 514,
536, 577, 597, 639, 680, 681, 774, 848, 931, 935, 978, 1261, 1345 and 1462.

### English source

The source is unchanged. These points come from the English text:

- `older-weather` and `sudden-confusion` name a card "Heatstroke and heat exhaustion". No card has this title.
- `finger-injury` names a "tourniquet guide" without the title. `kitchen-cleaning` and `cook-without-power` have the same type of reference.
- `power-line-down` says "at least {line}" and `electric-shock` says "more than {line}".
- "Otherwise alternate" in `clothes-on-fire`, `smoke-inhalation` and `after-drowning` has more than one meaning.
- `cpr-adult` step 2 says "Do not wait for the operator". The other steps tell the reader to follow the operator.
- `unexploded-device` "or if unsure" does not say what the reader is unsure about. The Armenian text says "if you suspect".
- `radiation-emergency` step 0 tells a person outside to lie face down. `car-in-flood` has a different order for the seat belt in steps 1 and 2.
- `chemical-release` step 7 closes the chimney damper without a condition. `radiation-emergency` step 3 has the condition about carbon monoxide.
- `tourniquet` step 3 and `severe-bleeding` step 4, `marine-injury` step 3 and `marine-sting` do not agree completely.
- `child-danger` and `child-dehydration` treat blood in vomit in different ways. The distances for a generator are different between guides.
- `local-outage` step 4 has a sentence only for Georgia. `sewer-backup` step 4 has a rule from Seattle.
- `medicine-shortage`, `infant-feeding`, `bank-fraud` and the guides about images name organizations of the United States without an explanation.
- `after-flood`, `strong-wind`, `lightning`, `camp-site`, `field-toilet` and `flood-mould` have some values only in feet or yards.
- `suicide-risk` and `self-harm-risk` can have the same title in a language. `spare-phone` has `{charge}` with "%" and no text for speech.
- `sewage-spill`, `recovery-position`, `no-running-water`, `electricity-water`, `frostbite` and `expressed-milk` repeat passages.
- `river-crossing` step 0: the text for speech leaves out the quick rise of the water.
- `Visualizations` 489 has an incomplete sentence. `Visualizations` 434 "Glass in a towel" does not agree with the paper in the guide.
- `Localizable` 134 and 279 and `Visualizations` 22, 869 and 1012 have a different content in English and Russian.
- `Water` 18 "two times longer" and `Water` 17 have more than one meaning. `Belongings` 77 "Storage" has no context.
- `MedicalCard` 0, `Packages` 38 and `Recovery` 45 say "is deleted" in a question before the deletion.
- `Notice` 39 says that the app cannot read Armenian print. Check that this is still true.

## Findings that were not accepted

Each line has the finding of the model and the reason.

- chemical-release /steps/7/text (high): Unconditional closure conflicts with the carbon monoxide precaution in radiation-emergency /steps/3/text. Not accepted: the problem is in the English source.
- sudden-confusion /steps/3/text (medium): Omits heat exhaustion from the referenced card title. Not accepted: the card "Heatstroke and heat exhaustion" does not exist; two cards have these names.
- home-fire /steps/0/text (low): The prohibition must cover the attempt to fight the fire. Not accepted: the prohibition was corrected before; "կապոտ" is the everyday word.
- wildfire-near-home /steps/0/text (low): The prohibition must cover attempting to fight the fire. The hood term is a Russian loan with an Armenian equivalent. Not accepted: the prohibition was corrected before; "կապոտ" is the everyday word.
- wildfire-near-home /steps/0/regional/GE/text (low): The regional version repeats the incomplete prohibition and Russian loan. Not accepted: the prohibition was corrected before; "կապոտ" is the everyday word.
- wildfire-near-home /steps/3/text (low): The prohibition must cover attempting to fight the fire. The hood term has an Armenian equivalent. Not accepted: the prohibition was corrected before; "կապոտ" is the everyday word.
- wildfire-near-home /steps/4/text (low): The prohibition must cover attempting to fight the fire. The hood term has an Armenian equivalent. Not accepted: the prohibition was corrected before; "կապոտ" is the everyday word.
- hypothermia /steps/2/text (high): The special compression ratio applies to people trained in paediatric basic life support. The translation broadens that qualification. Not accepted: same meaning.
- hypothermia /steps/1/text (medium): The glossary distinction identifying occasional gasps is missing. Not accepted: "occasional" is not in the English sentence.
- opioid-overdose /steps/1/text (medium): The glossary distinction identifying occasional gasps is missing. Not accepted: "occasional" is not in the English sentence.
- poisoning /steps/1/text (medium): The glossary distinction identifying occasional gasps is missing. Not accepted: "occasional" is not in the English sentence.
- poisoning /steps/2/text (medium): The same dangerous breathing pattern has a different, less precise name in the preceding step. Not accepted: "occasional" is not in the English sentence.
- hypothermia /steps/1/text (low): The first occurrence of CPR lacks the glossary expansion. Not accepted: a card name after a point is the usual form in all guides.
- low-blood-sugar /steps/0/text (low): The card reference lacks a governing verb, and CPR is unexplained. Not accepted: a card name after a point is the usual form in all guides.
- poisoning /steps/1/text (low): The card reference lacks a governing verb, and CPR is unexplained. Not accepted: a card name after a point is the usual form in all guides.
- opioid-overdose /steps/1/text (low): The first occurrence of CPR lacks the glossary expansion. Not accepted: a card name after a point is the usual form in all guides.
- maternal-emergency /title (low): The title incorrectly coordinates a noun with a time expression. Not accepted: title is changed in all files together.
- unresponsive /steps/2/text (high): This includes infants, conflicting with the infant-specific position in step 4 and recovery-position step 1. The source needs clarification. Not accepted: the problem is in the English source.
- car-in-flood /steps/2/text (high): Step 1 already instructs occupants to unbuckle when the car stops. The conflicting conditions can delay escape. Not accepted: the problem is in the English source.
- recovery-position /steps/1/links/0/label (low): The object of compression and the verb for giving breaths are missing. Not accepted: the label must stay short; the title above names the compressions.
- recovery-position /steps/9/links/0/label (low): The label does not clearly state what to compress or do first. Not accepted: the label must stay short; the title above names the compressions.
- cable-car /title (low): The title omits the explicit chairlift alternative. Not accepted: a title stays the same in all guides; the meaning is clear.
- car-in-flood /title (low): The title loses the fact that the car is trapped. Not accepted: a title stays the same in all guides; the meaning is clear.
- family-abduction /terms (low): The search term refers specifically to guardianship instead of the broader custody concept. Not accepted: people type this usual word.
- clothes-on-fire /steps/2/text (low): The training condition lacks the verb describing the skill. Not accepted: the short form is usual and clear.
- clothes-on-fire /steps/3/text (low): The training condition lacks the verb describing the skill. Not accepted: the short form is usual and clear.
- clothes-on-fire /steps/4/text (low): The training condition lacks the verb describing the skill. Not accepted: the short form is usual and clear.
- virtual-kidnapping /title (low): Loses the first-person recipient of the order. Not accepted: the title is clear without the pronoun.
- smoke-inhalation /steps/1/text (low): The Armenian construction for training in child CPR is incomplete and unnatural. Not accepted: the short form is usual and clear.
- smoke-inhalation /steps/2/text (low): The Armenian construction for training in child CPR is incomplete and unnatural. Not accepted: the short form is usual and clear.
- smoke-inhalation /steps/3/text (low): The Armenian construction for training in child CPR is incomplete and unnatural. Not accepted: the short form is usual and clear.
- wildfire-trapped /steps/4/text (low): Russian loanword where an Armenian equivalent is available. Not accepted: everyday word.
- diving-injury /title (medium): The title identifies jumping instead of diving. Not accepted: the title is clear and stays equal in all guides.
- ice-self-rescue /steps/1/text (medium): Հերյուն normally means a large sewing needle. It does not clearly identify ice rescue picks. Not accepted: the term was replaced in all guides.
- ice-self-rescue /steps/1/speech (medium): The device is unclear, and the spoken instruction does not say what to drive it into. Not accepted: the term was replaced in all guides.
- drowning-symptoms /title (medium): The Armenian can suggest suffocation and exclude milder breathlessness from the guide's apparent scope. Not accepted: the title is clear and stays equal in all guides.
- after-drowning /title (medium): Adds an external rescuer and can exclude someone who got out independently. Not accepted: the title is clear and stays equal in all guides.
- ice-self-rescue /title (medium): The Armenian can mean trapped underneath the ice sheet. The guide concerns a person in a hole. Not accepted: the title is clear and stays equal in all guides.
- ice-self-rescue /terms (low): The search term identifies large sewing needles instead of rescue picks. Not accepted: the term was replaced in all guides.
- tourniquet /steps/3/text (high): ENGLISH. The source permits packing without the fracture and embedded-object exclusions in severe-bleeding step four. Not accepted: the problem is in the English source.
- app.shelter /0 (low): The glossary requires durations in guide text to be written in words. Not accepted: the source has digits here.
- app.shelter /1 (low): The glossary requires durations in guide text to be written in words. Not accepted: the source has digits here.
- app.shelter /10 (low): The glossary requires durations in guide text to be written in words. Not accepted: the source has digits here.
- app.shelter /12 (low): The glossary requires durations in guide text to be written in words. Not accepted: the source has digits here.
- sudden-confusion /steps/3/text (medium): Omits heat exhaustion from the referenced card title. Not accepted: the card has this title in the app.
- severe-bleeding /steps/7/text (high): The wording can trigger CPR for uncertain breathing even when the person responds. Not accepted: already corrected; the packing material must be named in Armenian.
- severe-bleeding /steps/2/text (medium): The translation adds a specific packing material that the source does not require. Not accepted: already corrected; the packing material must be named in Armenian.
- recovery-position /steps/9/text (high): Lack of response must apply to both breathing conditions. Not accepted: corrected in all guides with the same clearer sentence.
- seizure /steps/4/text (high): The separate alternative can trigger CPR on a responsive person. Not accepted: corrected in all guides with the same clearer sentence.
- unresponsive /steps/2/text (high): All three occurrences can make uncertain breathing an independent reason to start CPR. Not accepted: corrected in all guides with the same clearer sentence.
- unresponsive /steps/3/text (high): The final question can be read as an independent indication for CPR. Not accepted: corrected in all guides with the same clearer sentence.
- robbery /steps/3/text (high): Restricts tourniquet instructions to the dispatcher, which the source does not require. Not accepted: the next words of the guide name the dispatcher.
- after-drowning /steps/0/text (high): The second alternative can trigger resuscitation without requiring unresponsiveness. Not accepted: already corrected in all guides.
- after-drowning /steps/0/text (high): Changes the specified jaw movement from lifting to pushing forward. Not accepted: already corrected in all guides.
- after-drowning /steps/4/text (high): Changes the specified jaw movement from lifting to pushing forward. Not accepted: already corrected in all guides.
- after-drowning /steps/5/text (high): Tells the rescuer to retry without specifying an adjustment. Not accepted: «open the airway again» is the usual Armenian wording for this step.
- marine-injury /steps/3/text (high): Reopening replaces adjusting the airway when there is no airflow. Not accepted: «open the airway again» is the usual Armenian wording for this step.
- marine-injury /steps/3/text (high): Tells the rescuer to retry without specifying an adjustment. Not accepted: «open the airway again» is the usual Armenian wording for this step.
- water-seizure /steps/2/text (low): Uses the glossary term for an infant instead of baby and changes terminology within the same step. Not accepted: «կրծքի երեխա» is the fixed term for baby and infant.
- water-seizure /steps/2/text (low): Uses a different term for the same baby later called «փոքրիկը». Not accepted: «կրծքի երեխա» is the fixed term for baby and infant.
- choking /steps/0/text (medium): The prohibition concerns blind finger sweeps, including when the finger is already inside the mouth. Not accepted: never put a finger blindly into the mouth covers the same act and is the wording of all guides.
- choking-infant /steps/0/text (medium): The prohibition concerns blind finger sweeps, including when the finger is already inside the mouth. Not accepted: never put a finger blindly into the mouth covers the same act and is the wording of all guides.
- difficulty-breathing /steps/3/text (medium): The prohibition concerns blind finger sweeps, including when the finger is already inside the mouth. Not accepted: never put a finger blindly into the mouth covers the same act and is the wording of all guides.
- hypothermia /steps/1/text (medium): The prohibition concerns blind finger sweeps, including when the finger is already inside the mouth. Not accepted: never put a finger blindly into the mouth covers the same act and is the wording of all guides.
- cpr-adult /steps/1/text (medium): Adds a forward jaw movement to the specified lifting action. Not accepted: the forward movement is part of the usual description of this lift.
- cpr-adult /steps/5/text (medium): Adds a forward jaw movement to the specified lifting action. Not accepted: the forward movement is part of the usual description of this lift.
- after-drowning /steps/1/text (high): The translation requires confirmed unresponsiveness even when the assessment is uncertain. Not accepted: the doubt is about the breathing; the wording is equal to the other CPR guides and was asked for by the earlier check.
- after-drowning /steps/2/text (high): The translation requires confirmed unresponsiveness even when the assessment is uncertain. Not accepted: the doubt is about the breathing; the wording is equal to the other CPR guides and was asked for by the earlier check.
- after-drowning /steps/3/text (high): The translation requires confirmed unresponsiveness even when the assessment is uncertain. Not accepted: the doubt is about the breathing; the wording is equal to the other CPR guides and was asked for by the earlier check.
- after-drowning /steps/0/text (medium): Adds a forward jaw movement that the source does not specify. Not accepted: the forward movement is part of the usual description of this lift.
- after-drowning /steps/4/text (medium): Adds a forward jaw movement that the source does not specify. Not accepted: the forward movement is part of the usual description of this lift.
- after-drowning /steps/5/text (medium): Adds a forward jaw movement that the source does not specify. Not accepted: the forward movement is part of the usual description of this lift.
- after-drowning /steps/5/text (medium): Prohibits blind finger insertion but does not explicitly prohibit blind sweeping. Not accepted: never put a finger blindly into the mouth covers the same act and is the wording of all guides.
- severe-bleeding /steps/3/text (medium): Adds a gauze-specific training requirement to the wound-packing instruction. Not accepted: the packing material must be named in Armenian.
- tourniquet /steps/3/text (medium): Narrows wound packing to gauze without a source restriction. Not accepted: the packing material must be named in Armenian.
- smoke-inhalation /steps/1/text (medium): neither text says whose left; a rescuer who faces the person can put the pad on the wrong side. Not accepted: the problem is in the English source.
- smoke-inhalation /steps/2/text (medium): same, whose left is not stated. Not accepted: the problem is in the English source.
- smoke-inhalation /steps/3/text (medium): same, whose left is not stated. Not accepted: the problem is in the English source.
- severe-bleeding /steps/3/text (medium): EN "if the dispatcher tells you": the dispatcher is lost, so an instruction from any bystander seems enough. Not accepted: already corrected with the wording of the other guides.
- tourniquet /steps/0/text (medium): EN "if the dispatcher tells you": the dispatcher is lost, so an instruction from any bystander seems enough. Not accepted: already corrected with the wording of the other guides.
- tourniquet /steps/1/text (medium): EN "if the dispatcher tells you": the dispatcher is lost, so an instruction from any bystander seems enough. Not accepted: already corrected with the wording of the other guides.
- Localizable 11 (medium): Refers to Supplies instead of the distinct Inventory screen in entry 117. Not accepted: label or title style of the app.
- Localizable 48 (low): Missing Armenian sentence-final punctuation. Not accepted: label or title style of the app.
- Localizable 67 (low): The literal expression is unnatural for telephone calls and lacks final punctuation. Not accepted: label or title style of the app.
- Localizable 208 (low): Missing Armenian sentence-final punctuation. Not accepted: label or title style of the app.
- Localizable 209 (low): Missing Armenian sentence-final punctuation. Not accepted: label or title style of the app.
- Localizable 259 (low): Missing question punctuation and an explicit indication of duration. Not accepted: label or title style of the app.
- Localizable 284 (low): Missing Armenian question mark and sentence-final punctuation. Not accepted: label or title style of the app.
- Container 64 (low): Missing Armenian sentence-final punctuation. Not accepted: titles without a full stop.
- Connectivity 9 (medium): Mobile data is a specific setting. The English iPhone setting names are missing. Not accepted: «բջջային համացանց» is the fixed term, and the description of the settings is clear.
- Connectivity 28 (medium): The English iPhone menu name is missing. Not accepted: «բջջային համացանց» is the fixed term, and the description of the settings is clear.
- Connectivity 50 (medium): Mobile internet and the mobile data connection are not the same term. Not accepted: «բջջային համացանց» is the fixed term, and the description of the settings is clear.
- Connectivity 4 (medium): A possible sign-in page becomes a possible network requirement. Not accepted: the short text agrees with the meaning of the check.
- Answers 25 (low): The English iPhone mode name is missing. Not accepted: the description of the mode is clear.
- Belongings 77 (low): “Space used” narrows the meaning of “Storage.”. Not accepted: the value beside the label is the used space.
- Answers 10 (low): Missing Armenian sentence-ending punctuation. Not accepted: label or title style of the app.
- Belongings 103 (low): Missing Armenian sentence-ending punctuation. Not accepted: label or title style of the app.
- Checklists 9 (low): Missing Armenian sentence-ending punctuation. Not accepted: label or title style of the app.
- Connectivity 12 (low): Missing Armenian sentence-ending punctuation. Not accepted: label or title style of the app.
- Connectivity 13 (low): Missing Armenian sentence-ending punctuation. Not accepted: label or title style of the app.
- Exchange 6 (high): The source implies guaranteed delivery, even without a receipt. Not accepted: the problem is in the English source.
- Experience 101 (medium): The English iPhone control name is missing. Not accepted: the Armenian description of the setting is clear.
- Experience 117 (medium): The English control name is missing from the instruction to restore connectivity. Not accepted: the Armenian description of the setting is clear.
- Energy 18 (medium): The user cannot identify the setting by its English iPhone name. Not accepted: the Armenian description of the setting is clear.
- Documents 3 (low): The Armenian question lacks its question mark and final stop. Not accepted: label or title style of the app.
- Documents 27 (low): The confirmation question lacks its Armenian final stop. Not accepted: label or title style of the app.
- Energy 11 (low): The confirmation question lacks its Armenian final stop. Not accepted: label or title style of the app.
- Energy 40 (low): The English name of the Settings app is missing. Not accepted: label style; the Armenian description of the setting is clear.
- Experience 19 (low): The English iPhone mode name is missing. Not accepted: label style; the Armenian description of the setting is clear.
- Experience 23 (low): The Armenian question lacks its question mark and final stop. Not accepted: label style; the Armenian description of the setting is clear.
- Experience 54 (low): The English name of the Settings app is missing. Not accepted: label style; the Armenian description of the setting is clear.
- Experience 96 (low): The Armenian question lacks its question mark and final stop. Not accepted: label style; the Armenian description of the setting is clear.
- GuideBrowser 66 (medium): The protective shelter is confused with temporary accommodation. Not accepted: the category has a tent and is about temporary accommodation.
- Family 8 (medium): The label does not distinguish report acknowledgement from plan confirmation. Not accepted: the short label is clear beside the report.
- Family 84 (medium): The label does not specify what the person has not acknowledged. Not accepted: the short label is clear beside the report.
- Family 115 (medium): The action is easily confused with recording plan confirmation. Not accepted: the short label is clear beside the report.
- Family 134 (medium): The English iPhone menu name is missing. Not accepted: the Armenian description of the setting is clear.
- Family 130 (low): The English iPhone feature name is missing. Not accepted: the Armenian description of the setting is clear.
- GuideBrowser 21 (low): The label can mean “according to the person” instead of grouping guides by person. Not accepted: short label of a filter.
- GuideBrowser 120 (low): The English iPhone search feature name is missing. Not accepted: the Armenian description of the setting is clear.
- Family 153 (low): Missing Armenian full stop after a question. Not accepted: label or title style of the app.
- GuideBrowser 133 (low): Missing Armenian full stop after a question. Not accepted: label or title style of the app.
- GuideBrowser 134 (low): Missing Armenian full stop after a question. Not accepted: label or title style of the app.
- GuideBrowser 135 (low): Missing Armenian full stop after a question. Not accepted: label or title style of the app.
- Maps 27 (medium): Specifies petrol instead of fuel in general. Not accepted: the everyday word for a fuel station.
- Packages 27 (medium): The button can be understood as terminating the download instead of pausing it. Not accepted: the word was selected in the language check for a pause.
- Packages 28 (medium): Can indicate a failed or interrupted download instead of a deliberate pause. Not accepted: the word was selected in the language check for a pause.
- LiveTimer 2 (low): The literal translation suggests living actions. The English Settings name is missing. Not accepted: the Armenian description of the setting is clear.
- MedicalCard 16 (low): Missing Armenian full stop after the question. Not accepted: label or title style of the app.
- Outage 17 (low): The direct question lacks Armenian question punctuation. The corrected field label retains the unit. Not accepted: label or title style of the app.
- Packages 31 (low): Missing Armenian full stop after the question. Not accepted: label or title style of the app.
- Phrasebook 9 (low): Names the phrases rather than the phrasebook. Not accepted: the name of the tool is short on purpose.
- Rooms 1 (medium): The permission is for camera access. The actual iPhone menu name is missing. Not accepted: the Armenian description of the setting is clear.
- Shelter 10 (medium): The English iPhone menu name needed to enable emergency reminders is missing. Not accepted: the Armenian description of the setting is clear.
- Sky 17 (medium): The permission wording is unclear and the actual iPhone menu name is missing. Not accepted: the Armenian description of the setting is clear.
- Sky 53 (medium): The literal wording does not clearly identify the location permission needed for navigation. Not accepted: the Armenian description of the setting is clear.
- Speech 6 (medium): The actual iPhone menu name needed to grant microphone access is missing. Not accepted: the Armenian description of the setting is clear.
- Satellite 23 (low): Use the same named app section as in Satellite 34. Not accepted: the sentence names the settings of the app.
- Sky 38 (low): The label should identify the remaining duration of daylight, not an amount of light. Not accepted: the label is clear with the value.
- Speech 2 (low): The button omits the English name of the iPhone menu it opens. Not accepted: the Armenian description of the setting is clear.
- SupplyScan 18 (medium): The required English menu name is missing. Not accepted: the Armenian description of the setting is clear.
- SupplyScan 0 (low): The glossary requires the Armenian term where an ordinary equivalent exists. Not accepted: the everyday word for a barcode in Armenia, the same in all texts.
- SupplyScan 14 (low): Use the Armenian equivalent consistently. Not accepted: the everyday word for a barcode in Armenia, the same in all texts.
- SupplyScan 15 (low): Use the Armenian equivalent consistently. Not accepted: the everyday word for a barcode in Armenia, the same in all texts.
- SupplyScan 16 (low): Use the Armenian equivalent consistently. Not accepted: the everyday word for a barcode in Armenia, the same in all texts.
- SupplyScan 17 (low): Use the Armenian equivalent consistently. Not accepted: the everyday word for a barcode in Armenia, the same in all texts.
- Translation 5 (low): The interrogative form needs Armenian question punctuation. Not accepted: label or title style of the app.
- Translation 18 (low): The interrogative form needs Armenian question punctuation. Not accepted: label or title style of the app.
- System 1 (low): A hike is a narrower activity than a walk. Not accepted: the tool is for hikes.
- Whistle 9 (low): The glossary requires the English iPhone feature name. Not accepted: the Armenian description of the setting is clear.
- Visualizations 179 (low): The Armenian phrase is incomplete and does not explicitly identify both feet. Not accepted: short label; the interface text has the digits of the source.
- Visualizations 48 (low): The glossary requires numbers in guide instructions to be written as words. Not accepted: short label; the interface text has the digits of the source.
- Visualizations 63 (low): The glossary requires numbers in guide instructions to be written as words. Not accepted: short label; the interface text has the digits of the source.
- Visualizations 170 (low): The glossary requires numbers in guide instructions to be written as words. Not accepted: short label; the interface text has the digits of the source.
- Visualizations 311 (low): The direct question lacks Armenian question punctuation. Not accepted: label without a question mark; the interface text has the digits of the source.
- Visualizations 404 (low): The guide requires numbers in words. Not accepted: label without a question mark; the interface text has the digits of the source.
- Visualizations 405 (low): The guide requires numbers in words. Not accepted: label without a question mark; the interface text has the digits of the source.
- Visualizations 412 (low): The guide requires numbers in words. The weight condition also needs a clear subject. Not accepted: label without a question mark; the interface text has the digits of the source.
- Visualizations 648 (medium): A lifeguard is specifically a water rescuer. Not accepted: glossary terms of the guides.
- Visualizations 653 (medium): The unexplained abbreviation can leave an untrained reader unsure what to start. Not accepted: glossary terms of the guides.
- Visualizations 654 (medium): The emergency instruction needs the full CPR term from the glossary. Not accepted: glossary terms of the guides.
- Visualizations 708 (low): Uses the term for a helper instead of the glossary term for a rescuer. Not accepted: glossary terms of the guides.
- Visualizations 939 (medium): The emergency instruction uses an unexplained medical abbreviation. Not accepted: ՍԹՎ is the term of all CPR guides and is explained there.
- Visualizations 940 (medium): The emergency instruction uses an unexplained medical abbreviation. Not accepted: ՍԹՎ is the term of all CPR guides and is explained there.
- Visualizations 1089 (high): Changes the time of the last sighting into a location. Not accepted: the English gives the place of the last sighting; ՍԹՎ is the term of all CPR guides.
- Visualizations 1014 (medium): The unexplained CPR abbreviation can be difficult to understand in an emergency. Not accepted: the English gives the place of the last sighting; ՍԹՎ is the term of all CPR guides.
- Visualizations 1484 (medium): The isolated verb can mean blowing on something and does not clearly identify a rescue breath. Not accepted: the CPR guides use «փչեք» for this step.
- Compass 11 (low): differs from the fixed button name in the interface terms, and Settings is an app, not a section; the same text is in Container 29 and Exchange 51. Not accepted: the longer form is the same in all catalogs.

## Findings with the severity high in the guides

All these findings changed the text, some in other words. The number of findings with a lower severity is in the table.

- vehicle-fire /steps/0/text: Landing on both feet simultaneously does not ensure that the feet touch.
- building-explosion /steps/0/text: Adds a downward direction that could lead people away from an exit.
- radiation-emergency /steps/1/text: The inability to enter a building can incorrectly qualify both conditions.
- chemical-indoors /steps/0/text: Changes exposure to an apparent effect and proximity to a release to proximity to any chemical.
- chemical-indoors /steps/1/text: Exposure can occur without a noticeable effect.
- chemical-release /steps/1/text: Exposure can occur without a noticeable effect.
- industrial-incident /steps/0/text: Readers could wait for an apparent effect before cleaning and seeking help.
- chemical-release /steps/8/text: An indoor room can still have exterior walls. The source specifies an inner room.
- head-injury /steps/3/text: The training requirement is ambiguous and the airway condition can read as an instruction.
- head-injury /steps/10/text: Each prohibited action needs its own negation.
- building-explosion /steps/1/text: Prohibits lighting a fire but omits using an existing flame.
- chemical-decontamination /steps/2/text: Shaking is different from brushing dry chemicals off the skin.
- chemical-exposure /steps/0/text: Shaking does not clearly convey brushing the chemical off.
- chemical-exposure /steps/2/text: Shaking does not clearly convey brushing the chemical off.
- chemical-exposure /steps/3/text: Shaking does not clearly convey brushing the chemical off.
- chemical-indoors /steps/3/text: Shaking does not clearly convey brushing the chemical off.
- chemical-release /steps/3/text: Shaking does not clearly convey brushing the chemical off.
- radiation-emergency /steps/7/text: Exposed containers can be closed. The translation limits cleaning to containers left open.
- fell-through-ice /steps/0/text: The two dangerous actions need separate verbs and prohibitions.
- unexploded-device /steps/4/text: The translation excludes the exact distance from the prohibition.
- unexploded-device /callWarning: The warning excludes the exact distance from the prohibition.
- fell-through-ice /steps/5/text: Ordinary inhalation can be confused with giving rescue breaths. The compression site is also missing.
- fell-through-ice /steps/5/text: The counted attempts are rescue breaths given to the casualty.
- fell-through-ice /steps/5/text: The translation again uses ordinary inhalation instead of rescue breaths.
- trapped-by-fire /steps/0/text: The instruction to make a telephone call can be understood as shouting for help.
- electric-shock /steps/0/text: The Armenian makes the action itself sound dry. The guide specifies what must be dry in the next step.
- unexploded-device /steps/4/text: The specific instruction to use the vehicle horn becomes an unrestricted instruction to signal.
- wildfire-near-home /steps/3/text: Embers are different from sparks. The instruction is to watch for them.
- wildfire-near-home /steps/4/text: Embers are different from sparks. The instruction is to watch for them.
- wildfire-near-home /steps/6/text: Sparks do not cover the hazard of residual embers.
- home-fire /steps/4/text: The prohibition covers all descent, including a possible safe exit.
- trapped-by-fire /steps/2/text: The prohibition covers all descent instead of climbing down from a height.
- choking-infant /steps/7/text: The Armenian can mean switching the AED on. The instruction requires attaching it to the infant.
- asthma-attack /steps/1/text: A puff is a release of medicine. One puff can involve several breaths.
- asthma-attack /steps/3/text: The instruction is to stop dispensing medicine. The Armenian refers to stopping inhalations and lacks the reflexive pronoun.
- choking-infant /steps/2/text: Any audible breathing could be mistaken for the specified loud breathing and cause an early stop.
- choking-infant /steps/3/text: The stopping condition loses the requirement for loud breathing.
- choking-infant /steps/4/text: The stopping condition allows any audible breathing instead of loud breathing.
- choking /steps/2/text: The stopping condition loses the requirement for loud breathing.
- choking /steps/3/text: The stopping condition loses the requirement for loud breathing.
- choking /steps/4/text: The stopping condition loses the requirement for loud breathing.
- choking /steps/5/text: The stopping condition loses the requirement for loud breathing.
- chemical-burn /steps/0/text: The Armenian says to shake the chemical off. The source specifies brushing it off without spreading it.
- choking-infant /steps/7/text: The instruction to stand clear is reduced to avoiding direct contact.
- person-in-water /steps/5/text: The reference to an unspecified sign makes the exception to chest compressions unclear.
- asthma-attack /steps/2/text: General breathlessness replaces gasping, a specific emergency sign in the source and glossary.
- allergic-reaction /steps/3/text: The two prohibited actions share one negation. The glossary requires a separate prohibition for each.
- allergic-reaction /steps/8/text: The two prohibited actions share one negation. The glossary requires a separate prohibition for each.
- difficulty-breathing /steps/0/text: The second condition can trigger CPR on a responsive person.
- difficulty-breathing /steps/2/text: Switching on the AED does not mean attaching its pads.
- cpr-child /steps/3/text: Uncertainty is not explicitly about breathing, and the response condition has ambiguous scope.
- cpr-child /steps/3/text: The injury exception can incorrectly apply to keeping the airway open.
- difficulty-breathing /steps/3/text: The translation can mean alternating individual blows and thrusts instead of complete series.
- difficulty-breathing /steps/3/text: Any audible breathing could be mistaken for the specified loud breathing that permits stopping.
- difficulty-breathing /steps/4/text: Both occurrences omit the loudness requirement for stopping.
- difficulty-breathing /steps/4/text: The stopping condition requires loud breathing, not merely audible breathing.
- cpr-child /steps/6/text: Initial “only” can restrict which breaths are excluded instead of saying these breaths alone are insufficient.
- cpr-child /steps/14/text: The misplaced restriction makes the criterion for signs of life ambiguous.
- difficulty-breathing /steps/1/text: The case ending means onto the outer thigh instead of into it.
- cpr-child /steps/10/text: The inclusive reading of the weight limit conflicts with standard mode at exactly that weight.
- cpr-child /steps/11/text: The weight boundary is ambiguous, and the pads are literally described as the size of an adult.
- difficulty-breathing /steps/0/shortcuts/1/label: The age threshold can overlap with the shortcut for children who have reached that age.
- difficulty-breathing /steps/4/text: The infant choking procedure must exclude children who have reached the specified age.
- heart-attack /steps/3/text: The chest pain requirement is missing, and the relative clause is ungrammatical.
- heatstroke /steps/7/text: A measurement in progress or an unsuccessful measurement still leaves the rescuer without a reading.
- heatstroke /steps/1/text: The unspecified doubt can refer to suspected heatstroke instead of breathing.
- medical-devices-without-power /steps/6/text: Inspection alone does not establish that the mains are safe to use.
- poisoning /steps/6/text: Shaking replaces brushing the chemical off the skin.
- hypothermia /steps/3/text: The wording can include the threshold. English specifies strictly below it.
- hypothermia /steps/3/text: The AED pad placement threshold must exclude the stated weight.
- meningitis /steps/1/text: The age groups can overlap at the boundary. The suffix also attaches directly to a placeholder.
- meningitis /steps/2/text: The translation names glass material, which could be a piece of glass, instead of a drinking glass.
- medical-devices-without-power /steps/2/text: The prohibition covers starting the generator but does not clearly cover keeping it running.
- low-blood-sugar /steps/1/text: Regaining consciousness alone is narrower than recovery after glucagon.
- low-blood-sugar /steps/1/text: The person may regain consciousness before fully recovering.
- maternal-emergency /steps/2/text: The wording can mean difficulty retaining fluid or controlling urination. English refers to vomiting after drinking.
- maternal-emergency /steps/1/text: The translation introduces a drop count and uses an unclear expression for spotting.
- aircraft-emergency /steps/0/text: The translation places the belt at the thigh bones instead of across the hips.
- unresponsive /steps/1/text: The Armenian makes the casualty the person who suspects an injury.
- unresponsive /steps/3/text: Turning on the device does not convey attaching its pads.
- seizure /steps/8/text: The chest must be dry before pad attachment. The translation refers to switching on the device.
- recovery-position /steps/7/text: «միանգամից» can mean immediately. It does not clearly require moving the body as one unit.
- recovery-position /steps/8/text: The wording can suggest a sudden movement instead of keeping the body aligned throughout the turn.
- unresponsive /steps/4/text: The instruction to roll as one unit is unclear, and the reference for neck alignment is missing.
- recovery-position /steps/3/text: Uncertainty has no explicit object and can be read as an independent reason to start CPR.
- recovery-position /steps/9/text: The uncertainty must concern breathing and remain conditional on no response.
- seizure /steps/4/text: The CPR condition is ambiguous about what is uncertain and whether no response is required.
- unresponsive /steps/2/text: All three occurrences can make uncertainty an independent CPR trigger.
- unresponsive /steps/3/text: The question does not clearly require no response in both cases.
- seizure /steps/9/text: Regaining consciousness alone does not convey full recovery before food or drink.
- seizure /scope: Loss of awareness can occur without complete loss of consciousness.
- stroke /steps/0/text: Slurred speech can still be understandable. The translation can miss a stroke sign.
- sepsis /steps/0/text: Slurred speech need not be unintelligible.
- sepsis /steps/0/text: Failure to fade refers to colour change, not complete disappearance.
- stroke /steps/5/text: The prohibition incorrectly applies only to the reader’s own car.
- cable-car /steps/1/text: Staying calm does not require remaining physically still.
- abduction-attempt /steps/1/text: Says to push a car instead of pushing the child into it.
- fight-back /steps/2/text: Can tell the reader to stop moving when escape becomes possible.
- family-abduction /steps/0/text: «շտապ օգնություն» normally means an ambulance in Armenia. The source calls for emergency help.
- blocked-exit /steps/1/text: Omits emergency services and can suggest shouting while hiding.
- person-on-tracks /steps/2/text: The second verb changes the subject from one bystander to unspecified people.
- armed-attack /steps/1/text: Adds an instruction to stand and substitutes thickness for solidity.
- road-crash /steps/6/text: Specifies cold water instead of cool water.
- road-crash /steps/0/text: «բաց թողեք» can mean to skip or disregard the wounds.
- road-tunnel /steps/0/text: The action does not explicitly say to drive out and can be confused with leaving the vehicle.
- child-abducted /steps/5/text: Restricts the prohibition to phone numbers and leaves other supplied contacts unrestricted.
- child-abducted /steps/0/text: Restricts travel risks to international travel.
- train-emergency /steps/0/text: An undamaged carriage can still be affected by smoke or another hazard.
- followed-driving /steps/0/text: Only prohibits picking up the phone and leaves manual use of a mounted phone unrestricted.
- intruder-at-home /steps/0/text: Simply closing a door does not secure it against entry.
- intruder-at-home /steps/5/text: The preparation step loses the requirement to secure the door.
- silent-help /steps/0/text: The reader must be able to hear prompts, not already hear them before calling.
- silent-help /steps/0/text: The translation tells someone who cannot safely speak to say the information aloud.
- ransom-demand /steps/1/text: The prohibition covers all supplied contact details, including accounts and addresses.
- forced-crime /steps/4/text: Being out of earshot does not ensure privacy from observation.
- forced-marriage /steps/5/text: Being out of earshot does not ensure privacy from observation.
- forced-travel /steps/5/text: Being out of earshot does not ensure privacy from observation.
- sexual-exploitation /steps/6/text: Being out of earshot does not ensure privacy from observation.
- forced-crime /steps/2/text: The Armenian term means secret observation and does not identify private browsing.
- forced-marriage /steps/4/text: The Armenian term means secret observation and does not identify private browsing.
- forced-travel /steps/4/text: The Armenian term means secret observation and does not identify private browsing.
- sexual-exploitation /steps/4/text: The Armenian term means secret observation and does not identify private browsing.
- forced-crime /steps/8/text: Location access and sharing your location with another person are different functions.
- sexual-exploitation /steps/9/text: Location access and sharing your location with another person are different functions.
- forced-marriage /steps/3/text: The translation suggests mediation by the family and can exclude mediation by outsiders.
- forced-marriage /steps/0/text: The warning also covers inadvertently alerting the family.
- forced-travel /steps/3/text: The warning also covers inadvertently alerting family or community members.
- robbery /steps/3/text: Leaving an embedded object in place also rules out moving or repositioning it.
- robbery /steps/3/text: The Armenian construction can attach the threat to the limb instead of the casualty’s life.
- robbery /steps/3/text: The translation restricts directions to those from the dispatcher.
- under-attack /steps/1/text: Otherwise can refer to failing to silence the phone, making someone shout while hiding.
- battery-fire /steps/0/text: Adds a downward direction that may lead towards the fire.
- battery-warning /steps/1/text: Adds a downward direction that may lead towards the fire.
- cooking-fire /steps/0/text: Adds a downward direction that may lead towards the fire.
- battery-warning /steps/2/text: Omits the requirement that the socket must be a wall socket.
- battery-warning /steps/3/text: The safety condition can appear to apply only to unplugging.
- cooking-fire /steps/0/text: Prohibits pouring water but leaves other ways of applying water open.
- cooking-fire /steps/0/text: The reader could keep rolling until the cooking fire goes out.
- cooking-fire /steps/0/text: The Armenian can mean switching off the heating system.
- battery-fire /steps/1/text: Outside can describe where the injury occurred instead of where to give help.
- clothes-on-fire /steps/2/text: Changes slow, laboured breathing into two independent CPR criteria and omits the glossary qualifier for gasps.
- clothes-on-fire /steps/3/text: Changes slow, laboured breathing into two independent CPR criteria and omits the glossary qualifier for gasps.
- clothes-on-fire /steps/4/text: Changes slow, laboured breathing into two independent CPR criteria and omits the glossary qualifier for gasps.
- clothes-on-fire /steps/2/text: The verb can mean hugging the infant with the arms instead of encircling the chest with the hands.
- clothes-on-fire /steps/3/text: The verb can mean hugging the infant with the arms instead of encircling the chest with the hands.
- clothes-on-fire /steps/4/text: The verb can mean hugging the infant with the arms instead of encircling the chest with the hands.
- clothes-on-fire /steps/2/text: The wording can mean a call to fetch the defibrillator instead of the emergency call.
- clothes-on-fire /steps/3/text: The wording can mean a call to fetch the defibrillator instead of the emergency call.
- clothes-on-fire /steps/4/text: The wording can mean a call to fetch the defibrillator instead of the emergency call.
- witness-attack /steps/0/text: Restricts the prohibition to people fighting and can exclude a one-sided assault or threat.
- virtual-kidnapping /steps/0/text: Generic help loses the emergency response requirement.
- electrical-fire /steps/4/text: A thunderstorm is only one kind of storm. The translation permits switching off mains during other storms.
- electrical-fire /steps/6/text: The instruction to stay back applies to all storms.
- stairwell-smoke /steps/5/text: The prohibition on climbing down is restricted to exterior walls.
- oven-fire /steps/0/text: Adds a downward direction that could lead someone away from a safe exit.
- smoke-inhalation /steps/0/text: Adds a downward direction that could lead someone away from a safe exit.
- smoke-inhalation /steps/1/text: The exception for clear signs of life can be read as applying only when breaths are impossible.
- smoke-inhalation /steps/2/text: The exception for clear signs of life can be read as applying only when breaths are impossible.
- smoke-inhalation /steps/3/text: The exception for clear signs of life can be read as applying only when breaths are impossible.
- smoke-inhalation /steps/1/text: Both AED instructions require strictly below the weight threshold. The translation can include the threshold itself.
- smoke-inhalation /steps/2/text: Both AED instructions require strictly below the weight threshold. The translation can include the threshold itself.
- smoke-inhalation /steps/3/text: Both AED instructions require strictly below the weight threshold. The translation can include the threshold itself.
- electrical-fire /steps/1/text: Smoke around the door requires another exit even when its source is unclear.
- wildfire-trapped /steps/0/choices/1/label: The second alternative loses the requirement that the car must not be on fire.
- wildfire-trapped /steps/3/text: The negative condition must clearly exclude both shelter options before the reader lies outside.
- wildfire-trapped /steps/5/text: Safe access is not stated as a mandatory condition. The wording can also suggest a fireproof car.
- wildfire-trapped /steps/5/text: The translation places the room away from flames without specifying that the window must be away from them.
- wildfire-trapped /steps/6/text: One blocked exit does not mean escape is impossible. The window must also be away from flames.
- wildfire-trapped /steps/0/text: One blocked road can trigger shelter instructions even when another safe route exists.
- wildfire-trapped /steps/5/text: A particular road may remain blocked while another safe escape route is available.
- wildfire-trapped /steps/2/text: Being surrounded is a narrower condition than being trapped. The reader may delay taking shelter.
- wildfire-trapped /steps/4/text: The prohibition covers extinguishing the fire but does not explicitly prohibit attempting to fight it.
- after-drowning /steps/1/text: The injury condition can incorrectly apply to opening the airway too.
- after-drowning /steps/1/speech: The injury condition can incorrectly apply to opening the airway too.
- after-drowning /steps/2/text: The injury condition can incorrectly apply to opening the airway too.
- after-drowning /steps/2/speech: The injury condition can incorrectly apply to opening the airway too.
- after-drowning /steps/3/text: The injury condition can incorrectly apply to opening the airway too.
- after-drowning /steps/3/speech: The injury condition can incorrectly apply to opening the airway too.
- ice-self-rescue /steps/2/text: Can mean moving without stopping. The instruction concerns standing upright.
- ice-self-rescue /steps/2/speech: Can mean do not stop. The explicit instruction to stay low is lost.
- after-drowning /steps/5/text: Adds an instruction to reposition the head even when a neck injury is possible.
- after-drowning /steps/5/speech: Adds an instruction to reposition the head even when a neck injury is possible.
- cold-water /steps/3/speech: A nearby place may still be unreachable. The condition for swimming changes.
- after-drowning /steps/5/text: The wording can make gasping and irregular, infrequent breathing sound like one combined condition.
- after-drowning /steps/5/speech: The wording can make gasping and irregular, infrequent breathing sound like one combined condition.
- drowning-symptoms /steps/0/text: The Armenian expression can mean ordinary breathlessness and obscures gasping as a separate emergency sign.
- drowning-symptoms /steps/0/speech: The Armenian expression can mean ordinary breathlessness and obscures gasping as a separate emergency sign.
- marine-injury /steps/1/text: The trauma exception can incorrectly apply to keeping the airway open.
- marine-injury /steps/2/text: The trauma exception can incorrectly apply to keeping the airway open.
- marine-injury /steps/3/text: The exception can incorrectly restrict calling an ambulance and maintaining the airway.
- marine-injury /steps/3/speech: The exception can incorrectly restrict calling an ambulance and maintaining the airway.
- marine-injury /steps/0/text: Air movement is ambiguous and can include ambient wind.
- marine-injury /steps/0/speech: Air movement is ambiguous and can include ambient wind.
- marine-injury /steps/3/text: The instruction must identify airflow through the casualty’s airway.
- marine-injury /steps/3/speech: The instruction must identify airflow through the casualty’s airway.
- marine-injury /steps/0/text: Medical collapse is reduced to physically falling down.
- marine-injury /steps/0/speech: Medical collapse is reduced to physically falling down.
- marine-injury /steps/0/text: The wording can mean injury to the fish itself and obscures the stonefish emergency indication.
- marine-injury /steps/0/speech: The wording can mean injury to the fish itself and obscures the stonefish emergency indication.
- marine-injury /steps/2/text: The injury can be understood as belonging to the animal.
- marine-injury /steps/2/text: The urgent-care condition must refer to an injury caused by the animal.
- marine-injury /steps/3/text: Covering the mouth can be understood as blocking it with a hand during rescue breathing.
- marine-injury /steps/3/speech: Covering the mouth can be understood as blocking it with a hand during rescue breathing.
- marine-injury /steps/0/text: The vague reference obscures which signs justify withholding compressions.
- marine-injury /steps/0/speech: The vague reference obscures which signs justify withholding compressions.
- marine-injury /steps/3/text: The reference to a sign is unclear at the compression decision.
- marine-injury /steps/3/speech: The reference to a sign is unclear at the compression decision.
- river-rescue /steps/2/text: The vague reference obscures which signs justify withholding compressions.
- river-rescue /steps/2/speech: The vague reference obscures which signs justify withholding compressions.
- submerged-person /steps/2/text: The vague reference obscures which signs justify withholding compressions.
- submerged-person /steps/2/speech: The vague reference obscures which signs justify withholding compressions.
- swept-downstream /steps/1/text: A heap is different from an entanglement and changes the condition for a hazardous manoeuvre.
- swept-downstream /steps/1/speech: A heap is different from an entanglement and changes the condition for a hazardous manoeuvre.
- swept-downstream /steps/1/text: A nearby exit can still be unreachable. The condition for conserving energy changes.
- swept-downstream /steps/1/speech: A nearby exit can still be unreachable. The condition for conserving energy changes.
- spot-drowning /steps/0/text: A lowered head and ordinary panting can be mistaken for the specified drowning signs.
- spot-drowning /steps/0/speech: Panting does not convey gasping, and the head position is unclear.
- after-earthquake /steps/0/text: Tells the reader to lie down instead of dropping to hands and knees.
- water-seizure /steps/2/text: Changes the direction of the jaw movement from upward to forward.
- water-seizure /steps/2/speech: Changes the direction of the jaw movement from upward to forward.
- avalanche /steps/2/text: Does not specify that the limit applies to the gaps between search passes.
- after-earthquake /steps/5/text: Restricts the prohibition to gas stoves and excludes other camping stoves.
- water-seizure /steps/0/text: Can mean approaching the person safely. The person must already be within reach.
- water-seizure /steps/0/speech: Can mean approaching the person safely. The person must already be within reach.
- avalanche-caught /steps/2/text: Covering the mouth with a hand can suggest blocking it. The instruction is to shield it with an arm.
- water-seizure /steps/1/text: Learning how to do something does not necessarily mean receiving training. The care plan is also mistranslated.
- water-seizure /steps/1/speech: Learning how to do something does not necessarily mean receiving training. The care plan is also mistranslated.
- avalanche-caught /steps/2/text: The translation can imply that all companions must be missing before the search starts.
- lightning-strike /steps/4/text: The Armenian tells the rescuer to inhale instead of giving air to the casualty.
- lightning /steps/1/text: The pronoun can refer to the absent signs of life instead of the attempted breaths.
- lightning-strike /steps/5/text: “Up to” can include the threshold. The source requires strictly less than the threshold for child mode.
- lightning-strike /steps/5/text: The adult-pad placement rule applies strictly below the threshold.
- tsunami /steps/0/text: “Lie down” conflicts with the hands-and-knees position in step 1. The glossary also contains this error.
- storm-surge /steps/4/text: The glossary renders “drop” as lying down, which conflicts with the earthquake guide.
- debris-flow /steps/0/text: A counter becomes any table or kitchen furniture, including unsuitable furniture.
- landslide /steps/0/text: The translation adds ordinary tables and unspecified kitchen furniture as places to climb.
- strong-wind /steps/4/text: Landing on both feet simultaneously does not explicitly require the feet to touch.
- lightning /steps/1/text: The first CPR instruction does not identify the chest or specify rescue breaths.
- lightning-strike /steps/3/text: Full recoil can be confused with the chest rise used to assess rescue breaths.
- lightning-strike /steps/4/text: The qualification for the different compression ratio loses the specific paediatric basic life support training requirement.
- abdominal-injury /steps/4/text: The wording can trigger CPR for abnormal breathing alone, even if the person responds.
- amputation /steps/5/text: Both breathing alternatives must require unresponsiveness.
- abdominal-injury /steps/2/text: The restriction covers any movement, including repositioning without relocation.
- abdominal-injury /steps/1/text: Տաք can mean hot, and թրջված can mean soaked. The source specifies warm water and moistened dressings.
- after-strangulation /steps/4/text: The translation assigns learning when to seek help to the patient instead of the accompanying adult.
- after-strangulation /steps/3/text: The translation makes persistent dizziness a requirement and can delay care for new dizziness.
- internal-bleeding /steps/4/text: The current wording can trigger CPR for abnormal breathing alone in a responsive person.
- severe-bleeding /steps/7/text: Uncertainty must concern breathing in an unresponsive person.
- crush-injury /steps/1/text: The timing can modify the expected bleeding instead of tourniquet application. The training and dispatcher alternatives are grammatically unclear.
- embedded-object /steps/1/text: The wording suggests attaching the cup directly to the embedded object.
- severe-bleeding /steps/1/text: The wording suggests attaching the cup directly to the embedded object.
- embedded-object /steps/0/text: The prohibition can be read as applying only to an open eye wound.
- internal-bleeding /steps/0/text: The prohibition can be read as applying only to an open eye wound.
- severe-bleeding /steps/0/text: The prohibition can be read as applying only to an open eye wound.
- embedded-object /steps/4/text: The late exception can appear to exclude pressure only. It applies to both actions.
- severe-bleeding /steps/0/text: Adding direct wound pressure can override the preceding fracture and embedded-object exceptions.
- insect-sting /steps/0/text: Collapse does not require prior exhaustion.
- marine-sting /steps/0/text: The translation adds exhaustion as a condition for recognizing collapse.
- crush-injury /steps/0/text: The genitive construction can suggest a threat to the limb instead of the person's life.
- crush-injury /steps/0/shortcuts/0/label: The shortcut ambiguously identifies whose life is threatened.
- crush-injury /steps/2/text: The wording can suggest a threat to the limb instead of the person's life.
- embedded-object /steps/0/shortcuts/0/label: The shortcut ambiguously identifies whose life is threatened.
- embedded-object /steps/2/text: The wording can suggest a threat to the limb instead of the person's life.
- internal-bleeding /steps/0/text: The wording can suggest a threat to the limb instead of the person's life.
- marine-sting /steps/1/text: The wording can suggest a threat to the limb instead of the person's life.
- severe-bleeding /steps/0/shortcuts/0/label: The shortcut ambiguously identifies whose life is threatened.
- severe-bleeding /steps/3/text: The wording can suggest a threat to the limb instead of the person's life.
- tourniquet /scope: The scope ambiguously identifies whose life is threatened and narrows direct pressure to the wound itself.
- self-harm-risk /steps/2/text: Limiting physical approach does not clearly convey restricting access.
- suicide-concern /steps/4/text: Limiting physical approach does not clearly convey restricting access.
- child-danger /steps/0/text: Changes OR to AND and requires loss of all interest before calling.
- child-danger /steps/1/text: Incorrectly extends the chickenpox and sunburn exception to yellow skin.
- fall-alone /steps/0/text: Makes independent reasons to call appear conditional on a major accident.
- child-danger /steps/1/text: The broken list obscures that a non-fading rash alone requires an immediate call.
- child-danger /steps/0/text: General weakness does not clearly convey abnormal loss of muscle tone.
- fall-alone /steps/1/text: Omits where to apply pressure and can imply pressing around any fracture even without severe bleeding.
- newborn-ill /steps/1/text: Makes coldness mandatory and loses clammy skin as an independent emergency sign.
- febrile-seizure /steps/1/text: Regaining consciousness is not the same as fully recovering. The oral intake restriction may end too early.
- altitude-sickness /steps/0/text: Illusions and hallucinations are different symptoms. The emergency sign may be missed.
- altitude-sickness /steps/0/text: Suggests suffocation and can exclude less severe breathlessness at rest.
- febrile-seizure /steps/0/text: Narrows any breathing problem to difficulty breathing.
- febrile-seizure /steps/2/text: Gasping is inadequately described, and the object of uncertainty is missing from the CPR condition.
- pet-breathing /steps/1/text: The question appears to ask whether the mouth is closed instead of whether airflow remains blocked.
- pet-breathing /steps/1/text: The condition for giving back blows does not identify what must remain blocked.
- pet-breathing /steps/1/text: The condition for repeating the choking maneuvers has an ambiguous referent.
- pet-breathing /steps/0/shortcuts/1/label: The shortcut must clearly identify complete airflow obstruction.
- pet-breathing /steps/4/text: The condition for returning to choking instructions is unclear.
- pet-breathing /steps/2/text: Says shoulders are on the hands instead of vertically above them during compressions.
- pet-breathing /steps/3/text: Straightening the neck does not clearly convey extending it for rescue breaths.
- pet-breathing /steps/4/text: The rescue-breath instruction loses neck extension.
- camping-carbon-monoxide /steps/3/text: Restricts the outdoor-only instruction to gas stoves and excludes other fuel-burning stoves.
- camping-carbon-monoxide /steps/4/text: Excludes camping stoves that use fuels other than gas from the after-use warning.
- camping-carbon-monoxide /steps/5/text: Narrows the safe placement instruction to gas stoves.
- bear-encounter /steps/0/text: Can mean hug the children without lifting them.
- bear-encounter /steps/0/text: Prohibits standing between them but can leave walking between them permissible.
- bear-encounter /steps/0/shortcuts/0/label: Does not identify who stalked whom and makes secrecy a condition for selecting the attack response.
- bear-encounter /steps/2/shortcuts/0/label: The attack-response shortcut leaves the stalker unidentified and adds a secrecy condition.
- bear-encounter /steps/3/text: Restricts the fight-back instruction to stalking that was secret.
- bear-encounter /steps/4/text: An added secrecy condition can lead to choosing the wrong response to a brown bear attack.
- canyon-flood /scope: Loses the upstream location of the distant storm and makes the warning difficult to understand.
- canyon-flood /steps/3/text: Suggests a noise from above instead of a growing roar from upstream.
- missing-child /steps/0/text: The wording can be understood as natural bodies of water only and omit other nearby water hazards.
- newborn-ill /steps/2/text: Misidentifies the fontanelle and loses bulging as a distinct warning sign.
- pet-injury /steps/0/text: An ordinary fall is not the same as a medical collapse.
- pet-poisoning /steps/0/text: Fails to distinguish collapse from an ordinary fall when deciding on immediate transport.
- power-line-down /steps/0/text: Small steps can involve lifting the feet. Shuffling requires ground contact.
- power-line-down /steps/0/text: The instruction after jumping omits the essential shuffling motion.
- power-line-down /steps/2/text: The prohibition on approaching covers only the wire and excludes objects and people in contact with it.
- power-line-down /steps/6/text: Readers could interpret this as physically returning toward the vehicle.
- electricity-water /steps/1/text: The translation prohibits touching an ambiguous object instead of reaching into the water with any object.
- electricity-water /steps/0/text: The warning is narrowed to panels and batteries and excludes the circuits they supply.
- electricity-water /steps/1/text: The warning is narrowed to panels and batteries and excludes the circuits they supply.
- power-line-down /scope: “Treat all as live” also covers the other listed electrical hazards.
- power-line-down /steps/1/text: Telling readers to take small steps contradicts the preceding prohibition on walking.
- power-line-down /steps/9/text: Small steps and sliding the feet are different movements.
- power-line-down /steps/3/text: The instruction to witnesses must specify shuffling without lifting the feet.
- power-line-down /steps/6/text: The instruction to occupants must specify shuffling without lifting the feet.
- gas-cylinder /steps/1/text: The prohibition covers closing the valve but loses other valve operation.
- gas-smell /steps/2/text: Appliance controls include more than buttons. The Armenian wording can leave other controls outside the prohibition.
- storage-fire /steps/0/text: Fumes are reduced to vapour, and the wording obscures early popping sounds and battery swelling.
- storage-fire /steps/0/text: The warning omits gaseous fumes.
- storage-fire /steps/2/text: The pronoun refers to the cables or inverter instead of the system that requires shutdown.
- whiteout /steps/1/text: The direction of the break is lost. It can occur well behind the apparent edge.
- stranded-injury /steps/3/text: The prohibition is narrowed to straightening the neck and leaves other forced positioning uncovered.
- evacuate-or-shelter /steps/1/text: Braking does not clearly require locking the wheels in place.
- botulism /steps/1/text: The prohibition must cover everything given by mouth, including medicines.
- leave-now /steps/0/text: Plugs became sockets. The objects of «դիպչել» also need definite dative endings.
- leave-now /steps/0/text: Only prohibits lighting a fire and omits avoiding existing flames.
- leave-now /steps/4/text: «Դրսից» means from outside and could prompt a trapped person to reach or climb outside.
- cannot-call-safely /steps/2/text: Writing and sending have different safety implications. The trusted person must make a phone call.
- leave-now /steps/5/text: The safety and escape conditions can be read as applying only to taking pets.
- botulism /steps/0/text: The translation can require visible dangling in addition to limpness before recognizing an emergency.
- app.shelter /8: The generator prohibition lacks its own negated verb and can be read as part of the positive instruction.
- app.shelter /10: A closed container is not necessarily sealed against radioactive contamination.
- app.shelter /10: The prohibition fails to cover containers that were closed but unsealed.
- food-dates /steps/0/text: EN 'frozen'; «սառեցրել» also means chilled (step 4 uses it so), thus the exception to the use-by date seems to cover food only kept in the fridge.
- cpr-adult /steps/1/text: Changes diving to jumping into water and lifting the jaw to pushing it forward.
- cpr-adult /steps/5/text: Changes diving to jumping into water and lifting the jaw to pushing it forward.
- cpr-child /steps/3/text: The separate sentence removes the condition that the rescuer must leave to call before placing the child on their side.
- embedded-object /steps/0/text: Can be read as squeezing the object itself from both sides.
- embedded-object /steps/2/text: Directs pressure onto the wound without specifying that pressure must be beside the object.
- crush-injury /steps/2/text: The opening condition appears to exclude anticipated bleeding, contradicting the next instruction.
- strong-wind /steps/4/text: Ordinary small steps can involve lifting the feet. The required shuffling movement is unclear.
- tsunami /steps/2/text: Turns the official override into an additional condition, losing the exception to the location requirement.
- tsunami /steps/4/text: Adds a requirement that the water must already be carrying the person away.
- suicide-risk /steps/1/text: The injury exception can incorrectly apply to keeping the airway open.
- fall-alone /steps/1/text: The first instruction directs pressure onto the bleeding site before giving the fracture exception.
- spider-scorpion /steps/3/text: Consciousness alone does not establish alertness. The sitting instruction can also be read independently of that condition.
- febrile-seizure /steps/2/text: The wording does not clearly distinguish gasping from laboured breathing when deciding to start CPR.
- carbon-monoxide /steps/1/text: The wording can describe ordinary breathlessness and does not clearly identify gasping as abnormal breathing.
- febrile-seizure /steps/2/text: The prohibition covers searching but does not explicitly prohibit blindly sweeping an obstruction out.
- power-line-down /scope: Excludes a vehicle that struck a pole without touching a wire and a pole with no apparent damage.
- storage-fire /steps/2/text: Allows shutdown during flooding if the equipment itself is not submerged.
- opioid-overdose /steps/2/text: Makes a repeat dose mandatory at a set time instead of following the package criteria for repeating it.
- hypothermia /steps/2/text: The special compression ratio requires specific paediatric basic life support training.
- recovery-position /steps/3/text: The wording can make uncertain breathing alone sufficient to start CPR, even if the infant responds.
- recovery-position /steps/9/text: The exception for clear signs of life can appear to apply only when breaths are impossible.
- recovery-position /steps/9/text: The absence of injury can appear to qualify only the adult, allowing an injured child to be turned.
- road-crash /steps/0/text: The prohibition can be read as extending to the required pressure on the bleeding point.
- being-followed /steps/1/text: The translation instructs the reader to make a second call instead of requesting police during the emergency call.
- being-followed /steps/3/text: Requires a second call instead of requesting police during the emergency call.
- intruder-at-home /steps/3/text: Repeats the instruction to call and omits the request for police.
- silent-help /steps/0/text: Broadens emergency chat to any online written channel, including channels without immediate responses.
- clothes-on-fire /steps/2/text: The source describes breaths that are both slow and laboured. The translation makes either sign sufficient.
- clothes-on-fire /steps/3/text: The source describes breaths that are both slow and laboured. The translation makes either sign sufficient.
- clothes-on-fire /steps/4/text: The source describes breaths that are both slow and laboured. The translation makes either sign sufficient.
- cooking-fire /steps/0/text: Saying that reaching over the pan is unnecessary does not explicitly exclude doing so.
- smoke-inhalation /steps/0/text: Changes a combined breathing sign into two independent CPR criteria.
- smoke-inhalation /steps/1/text: Changes a combined breathing sign into two independent CPR criteria.
- smoke-inhalation /steps/2/text: Changes a combined breathing sign into two independent CPR criteria.
- after-drowning /steps/0/text: The ambiguous transition can imply tilting the head after a successful jaw lift despite possible neck injury.
- after-drowning /steps/4/text: The ambiguous transition can imply tilting the head after a successful jaw lift despite possible neck injury.
- after-drowning /steps/5/text: Changes lifting the jaw to pushing it forward.
- marine-injury /steps/3/text: Changes lifting the jaw to pushing it forward.
- river-rescue /steps/2/text: Omits the upward movement of the jaw.
- spot-drowning /steps/0/text: Barely visible is a narrower warning sign than a low head position.
- drowning-symptoms /steps/0/text: Weak response implies some response and can exclude an unusual absence of response.
- marine-injury /steps/1/text: The separate instruction can be read as requiring only the absence of suspected trauma.
- marine-injury /steps/2/text: The separate instruction can be read as requiring only the absence of suspected trauma.
- water-seizure /steps/2/text: Changes lifting the jaw to pushing it forward.
- avalanche-caught /steps/2/text: Restricts immediate searching to people who were buried and escaped.
- sinking-car /callWarning: Allows calling while still beside the car if the reader feels safe.
- hypothermia /steps/1/text: Either slow or laboured breathing is abnormal. The translation requires both.
- cpr-adult /steps/11/text: Doubt alone is a reason to resume CPR. The translation requires confirmed unresponsiveness and limits doubt to breathing.
- robbery /steps/3/text: Adds an embedded-object condition that could prevent tourniquet use for other life-threatening limb bleeding.
- bus-emergency /steps/0/text: Can mean exit as soon as you stand up, even while the bus is moving.
- electrical-fire /steps/4/text: The water condition incorrectly limits the prohibition on interrupting CPR.
- drowning-symptoms /steps/0/text: Adds drooping as a requirement for limpness. The last clause can mean that failure to respond is usual.
- internal-bleeding /steps/0/text: Adds an embedded object as a condition for opening the tourniquet guide.
- marine-injury /steps/3/text: Adds a diving exception that can prevent the instructed airway manoeuvre.
- water-seizure /steps/2/text: Adds a diving exception and changes possible injury to suspected injury.
- river-rescue /steps/2/text: Absence of suspicion does not exclude possible injury.
- severe-bleeding /steps/3/text: Adds pressure beside an object as a condition for applying a tourniquet.
- marine-sting /steps/1/text: Adds an object and specifies a pressure location absent from the source.
- frozen-or-unresponsive /steps/0/text: Either slow or laboured breathing alone is abnormal.
- frozen-or-unresponsive /steps/1/text: Either slow or laboured breathing alone is abnormal.
- suicide-risk /steps/1/text: The separate sentence makes absence of injury appear sufficient for turning, regardless of breathing.
- clothes-on-fire /steps/2/text: The source describes breaths that are both slow and laboured. The translation makes either feature sufficient.
- clothes-on-fire /steps/3/text: The source describes breaths that are both slow and laboured. The translation makes either feature sufficient.
- clothes-on-fire /steps/4/text: The source describes breaths that are both slow and laboured. The translation makes either feature sufficient.
- forced-travel /steps/3/text: Avoiding suspicion does not explicitly prohibit informing family or community members.
- cooking-fire /steps/3/text: The wording can instruct the reader to inform trapped people instead of reporting them to the operator.
- smoke-inhalation /steps/0/text: Changes the combined breathing signs into alternatives, broadening the CPR criterion.
- smoke-inhalation /steps/1/text: Changes the combined breathing signs into alternatives, broadening the CPR criterion.
- smoke-inhalation /steps/2/text: Changes the combined breathing signs into alternatives, broadening the CPR criterion.
- smoke-inhalation /steps/3/text: Changes the combined breathing signs into alternatives, broadening the CPR criterion.
- hypothermia /steps/1/text: "slow or laboured" became "slow and laboured"; slow breathing alone must also count as abnormal and lead to CPR.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `carbon-monoxide/phrase/18` | "ավտոտնակում" means "in the garage" (the same word is used for garage throughout this set), so the caravan search intent is lost. Use the term for caravan used elsewhere in the set. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/phrase/2` | The translation says near the tent entrance, losing the enclosed or covered porch setting. | Corrected the search query. |
| OpenAI | `camping-carbon-monoxide/phrase/4` | The search phrase omits the gas burner and refers only to heating with gas. | Corrected the search query. |
| OpenAI | `carbon-monoxide/terms` | The standard CO abbreviation is missing from the search terms. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/11` | The translation omits that the unconscious person was found next to the running engine. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/18` | The Armenian word ավտոտնակում means in a garage, changing the location from a caravan. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/terms` | Ash and fire replace embers, losing the specific search term for residual burning coals. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | Alarm placement is limited to bedrooms, excluding other areas where people sleep. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | The generic gas detector query is narrowed to a carbon monoxide detector, conflating distinct detector types. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The query asks how many years apart inspections should be and substitutes a boiler for a heater. The source leaves the interval open. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The final sentence can be understood as an instruction not to hesitate to inspect the chimney or adjust the damper, reversing the evacuation priority. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/text` | The prohibition covers pouring water only, while the source prohibits any use of water. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The urgent medical advice requirement is restricted to possible carbon monoxide exposure. The source applies it to possible exposure generally. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/1/text` | The prohibition on returning to operate a valve is narrowed to turning it, excluding other valve mechanisms. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/3` | The search phrase omits butane, losing the specific fuel type. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/4` | The regulator hose becomes a generic cylinder pipe, losing the component being checked. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase omits LPG and refers to an unspecified burning cylinder. | Corrected the search query. |
| OpenAI | `gas-smell/phrase/9` | The pilot light is replaced with a boiler flame, changing the specific failure and introducing an appliance absent from the source. | Corrected the search query. |
| OpenAI | `generator-safety/steps/5/text` | Alarm placement is limited to bedrooms, excluding other areas where people sleep. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/phrase/8` | Exhaust is translated as smoke, which can imply a visible emission, and the petrol fuel type is omitted. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The instruction to check carbon monoxide alarms outside sleeping areas is narrowed to bedrooms. | Updated the translation to match the English source. |
| OpenAI | `sudden-confusion/steps/0/text` | The instruction about switching off appliances can be read as urging immediate shutdown. The source explicitly prohibits stopping to do so. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/scope` | The chimney requirement grammatically applies only to the fireplace, leaving stoves without a chimney within the apparent scope. | Updated the translation to match the English source. |
| OpenAI | `wood-stove/steps/2/text` | The smoke alarm instruction limits outside placement to bedrooms, losing the separate requirement for all sleeping areas. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/steps/1/text` | The wording specifies sound sensors, which can mean devices that detect sound, instead of carbon monoxide alarms that emit an audible warning. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/5/text` | The wording specifies sound sensors instead of carbon monoxide alarms that emit an audible warning. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
Fumes now include gas and vapor. Dry chemicals are brushed off. The sentence about shivering is complete. The last wording corrections had no second check.
