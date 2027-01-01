# European Portuguese guide translation

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This record is for the 492 files in `Luchina/Resources/GuideTranslations/pt/` and for the draft in `translation-drafts/pt/`. The rules are in [Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`. The text is for Portugal, not for Brazil.

A model check is not a professional or human review. No doctor, rescuer, lawyer, translator or native speaker read this text.

## Models and dates

| Work | Model | Date |
| --- | --- | --- |
| Translation, first check against the English text, and corrections | Claude Opus 5.6 (`claude-opus-5-6`), with subagents of the same session | 2026-12-31 |
| Second check, from a different vendor | OpenAI `gpt-6.3-astra` through Codex CLI 0.180.0, in read-only mode | 2026-12-31 |

The second model received the English text and the Portuguese text. It did not receive the opinion of the first model. After the first runs, the prompt told it not to report «SBV», «alta-voz» and the card titles, because these are fixed terms.

## Scope

- The first round was for 457 files. The second check read all of them. This includes the 207 guides with `"urgency": "immediate"`, `app.regions` and `app.shelter`.
- It also read the catalogs `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`, and the files `words.json`, `terms.json`, `queries.json`, `sentences.json` and `tests.json`. It did not read the other catalogs.
- The first model read the text of all batches against the English text. In the batches 9 to 22, it did not read all search words and search phrases again.
- The second model read the corrected sentences again in several runs. It did not read the last corrections of `medical-devices-without-power` and `pet-breathing` again. The update replaced the last corrections of `phone-surveillance` and `unsafe-cans`.
- `python3 scripts/guide-translations.py check pt` and `python3 scripts/language-draft.py check pt` checked the format, the values, the numbers, the card names and the phrases.

## Results of the second check in the first round

The table counts a finding again if the model reported it in two runs. A script made the count: a finding is "changed" if the reported words are not in the text now. Some of the changed findings use different words from the proposal. Some of the findings without a change have a correction that keeps the reported words.

| Severity | Changed | Without a change |
| --- | --- | --- |
| High | 412 | 18 |
| Medium | 489 | 172 |
| Low | 380 | 26 |
| Source | 15 | 76 |

These are 1588 findings about the guides and the catalogs. The model also reported 35 findings about the search words of the draft.

## Update with the food and digital safety guides

On 2026-12-31, the draft received the new texts from `main`. The same models did the work.

- There are 35 new guides, 35 changed guides, 312 new interface strings, new search terms and one new sentence.
- For each changed guide, the first model compared the English text before and after the change. It translated each changed part again.
- The second model read these texts: all of `botulism`, `wild-food`, `battery-warning` and `forced-unlock`; the other new guides; the new parts of the other changed guides; each correction of a prohibition; and the 312 new strings.
- The second model did not read the new entries of `terms.json` or the new sentence in `sentences.json`.
- The second model reported 27 high, 56 medium, 50 low and 15 source findings. It reported some findings again for each guide that uses the same sentence.
- The second model read the corrected sentences again in three runs. The last run read `bank-fraud`, `food-dates`, `leftovers` and `wild-food`.

### Prohibitions in lists of verbs

After one "do not", a reader can take the next verb for an instruction. A script listed the sentences of all guides and strings that have a verb after a negation. The first model read this list. The script can miss a sentence with an unusual form. These texts now repeat the negation:

| Guide | Text now |
| --- | --- |
| `battery-warning` (two sentences) | «Não abra, não repare, não reutilize nem carregue» |
| `flash-flood` | «Nunca caminhe, nunca nade e nunca conduza» |
| `kidnapped` | «Não corra nem vá para portas ou janelas» |
| `storage-fire` | «Não abra, não desligue nem mova o sistema. Não combata o fogo.» |
| `strong-wind` | «Não caminhe, não nade nem conduza» |
| `app.shelter` | «não coma alimentos da horta, não coma nem beba nada» |
| `cook-without-power` | «não use telefones, não ligue nem desligue» |
| `power-bank` | «Nunca abra, não repare, não volte a usar nem carregue» |

A list with only two verbs has the form «Não X nem Y». The word «nem» is a negation.

The first model also read the sentences that have "stop" or "avoid" before a list of verbs. No sentence changed. After «pare de», «deixe de» or «evite», the verbs of the list are infinitives. The next instruction is an imperative, for example «pare de tentar nadar, flutue e faça sinais».

### Word lists for warnings in answers

The draft now has the lists `ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS` and `ABBREVIATIONS` of `answers` and the list `HERE` of `search`. The smoke pair of `SIGNS` has «cozinha» and other rooms and devices.

For `ORDINARY`, a script outside the repository copied the comparison of words from the code. It compared the words of the guides and the interface with the health words. The first model selected the ordinary words. Words with a usual health meaning are not in the list, for example «compressões», «pontos», «parado», «alerta», «pico» and «surdo».

The second model read the lists and the smoke pair. It reported 50 findings. Most of them caused a change. It did not read the changed lists again. These proposals did not cause a change:

- «me» and «tu» are not in `HERE`, because "me" is an ordinary word in English requests such as "tell me".
- «p» and «n» are not in `ABBREVIATIONS`, because the code already accepts a single letter.

These words can cause a wrong result:

- The code removes diacritics. Thus «está» agrees with «esta» in `THIS`, and «más» in Spanish agrees with «mas» in `CAVEAT`. The app can then keep more text together than necessary.
- «seguir» in `NEXT` also means "to obey". The app can then reject an answer that is correct.
- «quarto» in `HERE` and in the smoke pair also means "fourth", and «cozinha» also means "cooks".
- «nos», «pais» and «prima» are not in `HERE`. Without diacritics, «nós» and «país» are the same as «nos» and «pais». "Prima" is an ordinary word in Italian.

### Main corrections of the update

| Subject | Correction |
| --- | --- |
| Quick close | «Esconder a atividade de um programa de vigilância» can mean that the program is hidden. The text now says «não impede que um programa de vigilância veja o que faz». |
| "Do not drive yourself" | «Não vá a conduzir para o hospital» is too narrow. The text now says «Não conduza». |
| Suspicious link | «Confirme o pedido» can mean "approve the request". The text now says «verifique se o pedido é verdadeiro». |
| Bank telephone number | «Número do seu cartão» is the card number. The text now says «número de telefone indicado no seu cartão». |
| Time limits for food | «Em {rice} horas» can mean "after". The text now says «no prazo de {rice} horas». |
| Sealed packs after a flood | «Fechadas» does not mean sealed. The text now says «seladas». |
| Anaphylaxis | «Levante os ombros» can mean a movement of the shoulders. The text now says «fique deitado com os ombros elevados». |
| Household bleach | «Ter estado guardada» can refer to the past. The text now says «estar guardada». |

### Names of Apple functions

The first model compared these names with the Portuguese support pages of Apple: «Verificação de segurança», «Gerir partilha e acesso», «Reposição de emergência», «Notificações de seguimento», «Identificar objeto encontrado», «Instruções para desativar», «Proteção de dispositivos roubados», «Locais importantes» and «Modo de bloqueio».

It did not find a source for «Espelhamento do iPhone», «Bloqueio de ativação», «Hotspot pessoal» and the Android name «Bloqueio remoto». The text describes "Expire Previous Passcode Now" and gives the English name in parentheses.

## Language check with subagents

On 2026-12-31, thirteen runs of read-only subagents (Claude Opus 5.6) checked the draft. They did not write the text. The first model compared each finding with the English text before a correction.

| Part | Texts | Findings |
| --- | --- | --- |
| Guides with `"urgency": "immediate"`, `app.regions`, `app.shelter` | 211 files, all lines | 35 |
| Other guides | 281 files, all lines | 52 |
| Interface | All catalogs | 32 |
| Words and test texts | `words.json`, `terms.json`, `sentences.json`, `queries.json`, `tests.json` | 35 |
| Texts near the steps | 34 rows, two runs | 2 |

These are 156 findings. Some of them report one problem in more than one part. The second model (`gpt-6.3-astra`) checked the texts near the steps and the corrections:

- It read the first version of the 34 texts three times, because a file was not updated. [reviews/pt.json](reviews/pt.json) records this version one time. Then it read each of the two later versions.
- It read 172 changed texts and reported 11 findings. All 11 caused a correction.
- It read the second corrections and the changed search words, and reported 2 findings. They needed no change: one prohibition is in the sentence before, and «bebê» is an intentional search form.

### Important corrections of this check

- "Inland" was «para o interior», which can mean "indoors". It is now «para longe da costa» in `tsunami`, `earthquake`, `after-earthquake`, `storm-surge`, `evacuate-or-shelter` and three scene captions.
- "Call from outside" was «ligue do exterior» or «ligue … no exterior», which can mean a call from abroad. It is now «Já no exterior, ligue».
- "Alert" was «desperta» or «consciente» in some guides. It is now «desperta e lúcida», also where water is permitted only for a fully alert person.
- In `cpr-adult`, the helper could be the person who starts compressions. The reader now starts compressions, and the helper turns on the defibrillator.
- In `tsunami`, "at the waterfront" now applies to the reader and not to the earthquake.
- "Do not wait to collect evidence" was «Não espere para recolher provas». It is now «Não fique à espera de recolher provas» in nine guides.
- «Objeto preso» and «objeto cravado» are now «objeto espetado», except in the eye.
- In the interface, a guide is always «guia», and the text about official broadcasts in `Shelter` now gives them priority over the app.
- `search.PREPARATION` had «preparar-me». The search divides it, so each sentence with «me» lost the weak signs of gas and smoke.
- `search.STATES` had «enfarte» in the place for a stroke. It is not there now.

### Findings about words that need a change in the code

`words.json` has no list for these words. The draft did not change them.

- «Chama» and «chame» are forms of «chamas». «Como se chama esta rua?» then tells of a fire. Add «chama chame chamo» to `OTHER_WORDS`.
- «Sentido» is a form of «sentidos». «Isto faz sentido?» then tells of an unconscious person. Add «sentido» to `OTHER_WORDS`.
- «Parte» is a form of «parto». «A minha filha faz parte do clube» then tells of a birth.
- «Choque» is similar to the English "choke", and «cheia» (flood) is similar to «cheira» (smell).

The first model did not remove «testar» and «guardar» from `search.PREPARATION`, because «guardar» is usual in questions about gas and fuel. It kept «operadora», because 28 texts use it. `GuideSearch.people` has no «bebe», because it is the start of «bebeu».

## Glossary

| English | Portuguese |
| --- | --- |
| Call emergency services | ligue para os serviços de emergência |
| Dispatcher, operator | operador |
| CPR | reanimação (SBV) |
| Rescue breaths, chest compressions | insuflações, compressões torácicas |
| Gasps | arfadas |
| Not breathing normally | não respira normalmente |
| AED | DAE, desfibrilhador |
| Recovery position | posição lateral de segurança |
| Turn onto the back | vire a pessoa de barriga para cima |
| Alert | desperta e lúcida |
| Inland (tsunami) | para longe da costa |
| Call from outside | já no exterior, ligue |
| Stuck or embedded object | objeto espetado |
| Guide, card (interface) | guia |
| Severe bleeding, tourniquet | hemorragia grave, torniquete |
| Seizure | crise epilética ou convulsão |
| Heatstroke, heat exhaustion | golpe de calor, esgotamento pelo calor |
| Stroke, heart attack | AVC, enfarte |
| Warm door | porta morna ou quente |
| Shelter in place | abrigue-se no interior |
| Evacuation shelter, refuge | centro de acolhimento, casa de abrigo |
| Flash flood, rip current | cheia rápida, agueiro |
| Storm, thunderstorm | tempestade, trovoada |
| Mobile phone, any phone | telemóvel, telefone |
| Speakerphone | alta-voz |
| Power cut, breaker panel | falha de eletricidade, quadro elétrico |

All instructions use the formal imperative without «você». The person who needs help is «a pessoa». Quoted words for a small child can use «tu».

## Main corrections

| Subject | Correction |
| --- | --- |
| Gasps | «Arfadas isoladas» can exclude gasps that repeat. The text now says «arfadas». |
| Doors in a fire | «Quente» is a higher limit than "warm". The text now says «morno ou quente». |
| Position | «Vire a pessoa de costas» can mean "turn the person away". The text now says «de barriga para cima». |
| Distance to a child in water | «À distância de um braço» reads as an instruction to stay one arm away. The text now says «ao alcance da sua mão». |
| Choking | The two signs are alternatives: «não conseguir falar ou não conseguir tossir». |
| Seizures | «Convulsão» or «crise epilética» alone can exclude some seizures. The usual term is now «crise epilética ou convulsão». |
| "Alert" | A conscious person is not always alert. The text now says «desperta e lúcida» where the condition decides about drinks or position. |
| Generators | «Dentro de casa» does not include all buildings. The text now says «dentro de um edifício». |
| Mines | The telephone limit now includes the exact distance: «a {phone} metros ou menos». |
| Fire in a pan | The text now includes a pot: «a frigideira ou o tacho». |
| Caregiver abuse | The text no longer tells the reader to plan with the person who can be dangerous. |
| Mittens | «Luva sem dedos» and «mitene» leave the fingers open. The text now says «luva de polegar separado». |
| Form of address | Plural imperatives such as «Combinem» are now singular. |
| Search words | The words now include «falta de ar», «enfarte», «112», first-person forms such as «engasguei», and magnets. «Frieiras» is not a word for frostbite and is not in the text now. |

## Findings without a correction

| Reason | Example |
| --- | --- |
| The proposal replaced «SBV» with «RCP». INEM uses «Suporte Básico de Vida (SBV)» for the public. «RCP» is in the search words. | `cpr-adult`, `poisoning`, `stroke` |
| The two texts have the same meaning. | `tourniquet`, `communication-kit` |
| The proposal used a different fixed term or title. | `child-disclosure`, `virtual-kidnapping` |
| The word is an intentional search form or misspelling. | «bebê», joined words in `terms.json` |
| The problem is in the English text. | The next table |

## Doubts about the English text

The English text did not change. The Portuguese text follows it, unless the table gives an exception.

| Guide | Doubt |
| --- | --- |
| `after-drowning` | "Otherwise" can tell the reader to tilt the head after a jaw lift opened the airway. |
| `after-earthquake`, `earthquake` | Some sentences can read as an instruction to leave during the shaking. |
| `car-in-flood` | The steps 4 and 5 give different conditions for the seat belt. |
| `chemical-decontamination`, `chemical-exposure`, `chemical-indoors`, `chemical-release` | "At least {wash} to {wash-end} minutes" does not give a clear minimum. `flooded-well` has the same problem with days. |
| `cpr-child`, `recovery-position` | The text does not say in which direction to tilt the head. `recovery-position` also gives a time to turn the person without the condition that the person breathes. |
| `seizure`, `febrile-seizure` | Two steps give the time limit differently: "at" the limit and "more than" the limit. |
| `drowning-symptoms`, `marine-injury`, `river-rescue`, `unresponsive` | The rules for a child who moves but does not breathe normally are not equal. |
| `marine-sting`, `marine-injury` | The advice about heat for an unknown jellyfish is not equal in the two guides. It covers only the United Kingdom and Australia. |
| `clothes-on-fire` | "Otherwise" is ambiguous: it is not clear who alternates compressions and breaths. |
| `food-poisoning` | It is not clear if each sign in the list needs fever. |
| `battery-warning` | "Stay outside" has no condition, but the step before tells some readers to stay in an unaffected flat. |
| `leaving-safely-online` | "That device" can refer to the new device. |
| `phone-surveillance` | The text tells the reader to ask the carrier to cancel the plan, without the condition "if you want to". |
| `offline-file-transfer` | The exception for a medical device comes after the instruction to turn off the hotspot. |
| `kitchen-cleaning` | The text gives no time for the utensils in boiling water. |
| `fridge-without-power` | The text can read as if raw food is separate only during a transfer. |
| Digital safety guides | "Do not wait to collect evidence" can read as an instruction to collect it immediately. |
| `Water` strings | "Two times longer" is not a clear factor. |
| `Departure` strings | It is not clear which time is double for children. |
| `road-crash` | The rule to press on all other wounds does not name the exceptions for an eye and an open abdomen. |
| `radiation-emergency` | "Lie face down outside" can read as an instruction to go outside. |
| `sunburn` | The cooling instruction comes before the CPR condition. |
| `splinter` | The text can delay pressure on a wound until the object is out. |
| `oven-fire` | "Leave now" comes before "switch it off". The Portuguese text says that this must not delay the exit. |
| `power-cut`, `power-restored` | "If dry" does not say what must be dry. |
| `backfeed` | "Three prongs" does not describe the plugs in Portugal. |
| `infant-feeding` | "Give breast milk before powdered formula" can mean an order or a preference. |
| `wildfire-near-home`, `wildfire-trapped` | It is not clear when a person without shelter must call. |
| `wilderness-no-signal` | The rule about hypothermia and the exception for a sole companion can conflict. |
| `earthquake-prepare` | A sentence about one country does not name the country. |
| `nosebleed`, `sewage-spill`, `tick-bite` | One sentence is ambiguous or occurs two times. |
| `older-weather`, `sudden-confusion` | The text names the card “Heatstroke and heat exhaustion”. This card does not exist. The Portuguese text names «Golpe de calor». |
| `lightning`, `field-toilet`, `flood-mould`, `generator-fuel`, `generator-safety`, `unsafe-cans` | Distances or heights are only in yards or feet. |
| `hypothermia`, `lightning-strike` | "Just left of the breastbone" does not say whose left. |

The required query `asthma-attack|choking` does not accept `difficulty-breathing`. The Portuguese query is «tem falta de ar», for which that guide is also correct.

## Open doubts about the Portuguese text

- The names of iOS settings and apps are not checked on an iPhone in European Portuguese. Examples: «SOS emergência», «Ficha médica», «Central de controlo», «Encontrar», «Notificações de rastreio», «Verificação de segurança», «Modo perdido».
- «Ligar via Bluetooth» is not checked in the app Briar.
- «Reanimação (SBV)» is correct for the public in Portugal, but the second model preferred «RCP» many times.
- «Cubomedusa», «caravela (bluebottle)», «aviso de nível inferior» (tsunami advisory), «abrigo reforçado» (tornado safe room), «escopro para gelo», «grampos para gelo» and «painéis de condução» are not checked with a specialist source.
- «Posto da polícia» is a general term. The PSP uses «esquadra».
- "Pressure canner" is «panela de pressão própria para conservas». This device is not common in Portugal.
- `self-defence-law` uses «legítima defesa» for all countries.
- `distress-signals` keeps the names "Police" and "Mountain Rescue" in English.
- Some sentences use a masculine form for the reader, such as «levá-lo» or «perdido».
- These search words have more than one meaning: `chamas`, `fogo`, `fumo`, `cobra`, `trombose`, `dar` with `luz`, `azul` with `ficou`, `cara`, `deita`, and the short months `mar`, `set` and `out`. «Para», «mata», «carregar» and «custa» are not in some groups, because their common meaning is different.
- `SIGNS` pair 4 ("want" and "die") has no English meaning in Portuguese. The Portuguese draft uses this place for «falta» and «ar».
- `GuideSearch.absentBreathing` has no diacritics, because the code compares it with a query without diacritics.

## Checks that did not take place

- No person read the text.
- No person or model checked the layout, the Dynamic Type sizes or the speech of the Portuguese text in the app.
- There was no app build, no simulator run, no Rust test and no search test with these files. A script outside the repository repeated the rules for `search.STATES`, `search.SIGNS` and `search.BLOOD` with the Portuguese lists only.
- The subagent for the words did not compare `queries.json` with the German file row by row. It compared about 10 entries of `terms.json` with the other languages.
- No subagent could check the names of functions in iOS and other apps.
- The second model did not read the catalogs that the scope does not name, or `Luchina/Resources/Phrasebook/pt.json`. This phrasebook did not change.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The restriction on cooking or burning anything without a chimney or vent is narrowed to a heating stove or fireplace, omitting cooking stoves. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide-prevention/phrase/2` | The search phrase changes a heater into a water heater, narrowing the intended equipment category. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/1/text` | The wording can be understood as allowing a quick inspection or damper adjustment. The source prohibits delaying evacuation for either action. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/0/choices/2/label` | Smoke exposure is narrowed to smoke inhalation, potentially excluding people who were exposed but are unsure whether they inhaled smoke. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/0/choices/3/label` | The condition for proceeding to the food check excludes only smoke inhalation instead of all smoke exposure. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/5/choices/0/label` | Smoke exposure is narrowed to smoke inhalation, potentially excluding people who were exposed but are unsure whether they inhaled smoke. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase loses the explicit LPG reference and changes moving a burning cylinder into the less specific act of handling it. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/12` | The translation loses the fact that gas continues to escape without stopping after the cylinder was knocked over. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | The search phrase omits propane, which identifies the specific fuel involved in the fire exposure. | Corrected the search query. |
| OpenAI | `gas-leak-outside/phrase/2` | The Portuguese sentence can attribute the loud noise to the excavator instead of the damaged gas pipe. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/0` | The translation asks about keeping a generator in a garage, losing the critical distinction between storing it and running it. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/8` | The search phrase omits the petrol fuel type specified in the source. | Corrected the search query. |
| OpenAI | `generator-safety/phrase/8` | The translation identifies the exhaust pipe near the window rather than the exhaust fumes from our generator. | Corrected the search query. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The removal of dry chemicals no longer requires a brush. The last wording corrections had no second check.
