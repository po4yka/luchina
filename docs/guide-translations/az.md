# Azerbaijani guide translation

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This record is for the 492 files in `Luchina/Resources/GuideTranslations/az/` and the draft in `translation-drafts/az/`. The text is in the Latin script, for Azerbaijan. The rules are in [Guide translations](../GUIDE_TRANSLATIONS.md) and `docs/LANGUAGE_DRAFTS.md`.

A model check is not a professional or human review. No doctor, rescuer, lawyer, translator or native speaker read this text.

## Models and dates

| Work | Model | Date |
| --- | --- | --- |
| Translation, first check against the English text, and corrections | Claude Opus 5.6 (`claude-opus-5-6`), with subagents, at most three at a time | 2026-12-31 |
| Second check, from a different vendor | OpenAI `gpt-6.3-astra` through Codex CLI 0.180.0, in read-only mode | 2026-12-31 |

A subagent that did not write the text checked each part. The second model received the English text and the Azerbaijani text. It did not receive the opinion of the first model.

## Glossary

| English | Azerbaijani |
| --- | --- |
| CPR | ürək-ağciyər reanimasiyası, then reanimasiya |
| rescue breaths, initial breaths | süni nəfəs, ilk süni nəfəslər |
| start compressions | döş qəfəsini ritmik sıxmağa başlayın |
| AED, pads, shock | avtomatik defibrillyator (AED), elektrodlar, elektrik şoku |
| gasping | ağzı ilə seyrək, xırıltılı hava udma |
| press on a wound | yaranın üstünə möhkəm basın |
| choking; drowning | boğaza yad cisim ilişməsi; suda boğulma |
| tourniquet | jqut |
| seizure | qıcolma |
| stroke | insult |
| collapse | qəfil gücdən düşüb yıxılma |
| carbon monoxide; fumes | dəm qazı; zərərli qaz və buxarlar |
| operator, dispatcher | dispetçer |
| emergency services | təcili xidmətlər |
| avalanche; landslide; rockfall | qar uçqunu; torpaq sürüşməsi; daş uçqunu |
| fallen power line | yerə düşmüş elektrik xətti |
| upwind | küləyin gəldiyi tərəf |
| card, guide | kart, bələdçi |
| people of the home | ailə üzvləri |

The approved file `Phrasebook/az.json` gives the terms. This work did not change it.

## Scope of the second check

The second model read all 492 guide files. This includes all the guides with `"urgency": "immediate"`, `app.regions` and `app.shelter`. It read all the catalogs of `strings.json`, which includes `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`. It also read the search words, the test texts and all the rows of `around`.

## Results of the second check

The numbers are the severities that the second model gave.

| Text | High | Medium | Low |
| --- | --- | --- | --- |
| Immediate guides, `app.regions`, `app.shelter` | 238 | 346 | 50 |
| Other guides | 151 | 366 | 98 |
| `Visualizations` | 30 | 69 | 29 |
| `Localizable` | 0 | 13 | 2 |
| `Quake`, `Notice`, `Container` | 0 | 5 | 9 |
| Other catalogs | 10 | 51 | 34 |
| Search words, first check | 60 | 24 | 2 |
| Recheck of the corrected immediate guides | 48 | 112 | 17 |
| Recheck of the corrected other guides | 30 | 80 | 19 |
| Search words, second check | 26 | 13 | 1 |
| Uniform wording and card titles (70 texts) | 8 | 16 | 2 |
| Recheck of interface, captions and the wording about pressure on a wound | 20 | 29 | 4 |

The first model compared each finding with the English text and then decided. Most findings caused a correction. A correction does not always use the words that the second model proposed.

The subagents gave approximately 1,500 corrections for the guides, 114 for the interface and 35 findings for the search words.

## Texts around the guides

[reviews/az.json](reviews/az.json) has the checks of the 34 rows of `around`. Each model read all the rows three times, because the text changed two times.

| Content | First model | Second model |
| --- | --- | --- |
| `e8370833d7e861de` | 4 findings | 10 findings |
| `410fe2ec1aeb9ca6` | No findings | 6 findings |
| `7aa999ef1b96880b` (present text) | No findings | 2 findings, about «rasiya» |

«Rasiya» stays. It is the usual word for a two-way radio, and all the guides use it.

## Main corrections

| Subject | Correction |
| --- | --- |
| CPR | Some sentences started CPR because of abnormal breathing alone. The text now always gives the two conditions: no response and no normal breathing. |
| Conditions | A command came before its exception, for example "pull, unless …". The condition is now before the action. |
| Pressure on a wound | «Sıxın» can mean "squeeze". The text now says to press on the wound, or on the wound at the two sides of an object, and not on the object. |
| Chest compressions | «Təzyiq» also means blood pressure. The text now says to press the chest with a rhythm. |
| Choking, drowning and strangulation | «Boğulma» has all these meanings. The text now gives the cause each time. |
| Call and speakerphone | The text put the speakerphone before the call. The call is now first. |
| Hot person | The condition "if it is safe" is now only for the move to a cool place, and not for the cooling. |
| Safe device | The text spoke of a device that the person never held. It now says a device to which the person never had access. |
| Drains | «Su axarı» can mean a stream. The text now says «kanalizasiya çıxışı». |
| Rainwater | "Only if there is a germ risk" now says that germs must be the only hazard. |
| Fire retardant | The text said "extinguishing agent". It now says a substance that slows the fire. |
| Tick bite | "Heat" could read as an adjective. The text now says not to heat the tick. |
| Tetanus | The time could read as the years after the bite. The text now says the last years. |
| Card titles | 18 titles changed, for example «Yerə düşmüş elektrik xətti». A script then compared all quoted titles and buttons with the present texts. |

## Findings without a correction

| Reason | Example |
| --- | --- |
| The word is correct in Azerbaijani. | «Qıcolma» for a seizure, «skat» for a stingray, «meşə yanğını» for a wildfire |
| The app has one term for the function. | «İkimərhələli təsdiq» for two-step verification. The proposal was «ikifaktorlu autentifikasiya». |
| The caption is only in one scene. | «İlan vurması şübhəsi» in the scene of a snakebite |
| The sentence is safer with the present words. | Slow or laboured breathing is abnormal (`spiked-drink`). |

## Search words

- `fold()` in `Core/src/search.rs` maps ö, ü and ç, but not ə, ğ, ı and ş. The lists thus have two or three forms: the correct word, the word without the special letters, and the form that capital letters give (`YANĞIN` becomes `yanğin`).
- If the integration adds ə, ğ, ı and ş to `fold()`, examine the lists again, because more words become equal.
- These Azerbaijani words are equal to ordinary words of other languages: `su`, `il`, `on`, `od`, `it`, `at` and `men`. `STOP` does not have them.
- The lists accept single words only. A phrase such as «huşunu itirib» cannot be a condition.
- A phrase with «son qoymaq» ("end my life") and a child who fell into water («suya düşdü») make no alarm. The words that would find them also match ordinary sentences, for example a telephone that fell into water.
- «Ölüm» and «ölsün» are not in the list for suicide, because `fold()` makes them equal to «olum» and «olsun» ("let it be").
- `answers.DOSE` has no Azerbaijani units `mq` and `mkq`. They are in `answers.HEALTH`.
- «Sinəsi ağrıyır» (chest pain) and «tok vurdu» (electric shock) are not in `SIGNS`. The names of the guides find them.
- "There is snow under the tree" makes an alarm, because "under" and "snow" also tell of an avalanche.

## Checks that did not take place

- No Rust or Swift test used the search words. A copy of the rules in a script tested approximately 200 texts before the last changes. A smaller test after the changes had fewer texts.
- The second model did not read all the last corrections a further time. They are small and in single sentences.
- `Phrasebook/az.json` did not change, and this work did not check it.
- No app build, simulator or iPhone showed this text. The length of the labels on the screen is not known. No person listened to the speech.
- The names of the iPhone functions were not compared with the text of Apple.
- No doctor, rescuer, lawyer, translator or native speaker read the text.

## Open doubts

- «Yoxlanıb» translates "Checked" and «yoxlanmayıb» translates "Not reviewed". The two lines can stand together and look like a contradiction.
- The Azerbaijani star names and the unit `Vt·saat` come from the model and not from a source.
- «Məscid» replaces a church as an example of a meeting point.
- `Visualizations` 315: the English word "slab" does not say if it is a floor or a ceiling. The Azerbaijani text says a floor.

## Doubts about the English source

- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion". This card does not exist.
- `doxing` and `doxxing` are two cards with almost the same subject.
- `extreme-cold`, `field-toilet`, `flood-mould`, `after-flood`, `camp-site`, `vehicle-fire`, `power-cut`, `light-and-heat-without-power` and `children-near-water` have feet without metres in some places. `lightning` has a distance in yards.
- `extension-cords` step 2 has two sentences that do not agree.
- `power-line-down` step 6 says "Go back for the emergency exit steps". A reader can take "go back" as a movement to the car.
- `insulin-outage` step 0, `heater-water` step 6 and `carbon-monoxide-prevention` step 10 are not clear.
- `river-crossing` step 6 says "Stand sideways" and does not say to what.
- `local-outage` step 3 is only for Georgia. `sewer-backup` has a rule of Seattle. `dementia-missing` has guidance of the United States.
- `water-seizure` and the infant guides give different head positions.
- `sewage-spill` step 14 and one sentence of `dehydration` are duplicates.
- `intimate-images-shared` step 7 says "over" an age. The rule of the service can be "at least" this age. This was not checked with the service.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/2/text` | The translation limits being trapped to a blocked exit, excluding people who are pinned down or otherwise unable to escape. | Updated the translation to match the English source. |
| OpenAI | `after-earthquake/steps/2/regional/GE/text` | The translation limits being trapped to a blocked exit, excluding other situations in which escape is impossible. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/phrase/1` | The safety question reads as an affirmative statement that bringing a barbecue into a tent is safe. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/13` | The time reference attaches to abstaining from alcohol instead of the onset of symptoms after lighting the fireplace. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/23` | The question about whether soot is a cause for concern becomes an assertion that it is dangerous. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/5` | Keeping a car operational does not clearly convey leaving its engine running at idle. | Corrected the search query. |
| OpenAI | `gas-cylinder/steps/0/text` | The prohibition on using electrical plugs is translated as a prohibition on using sockets, leaving plug handling unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/steps/1/text` | The restriction on starting or driving any vehicle is narrowed to cars. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The specific LPG search term is lost. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/13` | The safety question reads as an affirmative statement that using a rusty, leaking cylinder is safe. | Corrected the search query. |
| OpenAI | `gas-cylinder-fire/title` | The title requires the cylinder to be burning or heating up, narrowing the source scope of exposure to fire. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder-fire/steps/1/text` | The prohibition on using electrical plugs is translated as a prohibition on using sockets, leaving plug handling unclear. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/scope` | Outside a flat is narrowed to the area immediately in front of its door. | Updated the translation to match the English source. |
| OpenAI | `gas-leak-outside/steps/2/text` | Collapse is narrowed to falling after losing consciousness. A person can collapse without losing consciousness. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/phrase/9` | The pilot light is unclear and the translation unnecessarily restricts the search to a boiler. | Corrected the search query. |
| OpenAI | `wood-stove/steps/6/text` | Checking that the visible flame has gone out is weaker than checking that the fire is out. Smouldering combustion can continue without a flame. Leaving is also narrowed to leaving the home. | Updated the translation to match the English source. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
Two corrections came from the check: taking cover does not depend on furniture, and the condition about another person now means that this person may already be held. The translation keeps “places with weapons”, because the cited hotlines tell the reader to avoid such rooms. The last wording corrections had no second check.
