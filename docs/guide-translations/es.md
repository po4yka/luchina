# Spanish guide translation

This record is for the 457 files in `Luchina/Resources/GuideTranslations/es/`. The rules are in [Guide translations](../GUIDE_TRANSLATIONS.md).

A model check is not a professional or human review. No doctor, rescuer, lawyer, translator or native speaker read this text.

## Models and dates

| Work | Model | Date |
| --- | --- | --- |
| Translation, first check against the English text, and corrections | Claude Opus 5.6 (`claude-opus-5-6`) | 2026-12-31 |
| Second check, from a different vendor | OpenAI `gpt-6.3-astra` through Codex CLI 0.180.0, in read-only mode | 2026-12-31 |

The second model received the English text and the Spanish text of each guide. It did not receive the Russian text or the opinion of the first model.

## Scope

- The second check read all 457 files. This includes the 207 guides with `"urgency": "immediate"`, `app.regions` and `app.shelter`.
- The first check read most of the text line by line. For the first three batches (107 files), it read only the lines with the highest risk again. The second check read all lines of these files.
- After the second check, the first model compared the number of sentences in each line and the translations of repeated English sentences. This comparison found two sentences that were missing. Both are in the text now.
- The second model read 63 guides about power, travel and pets again after their corrections. It did not read the other corrected sentences again.
- The last batch has 32 guides about communication. None of them has `"urgency": "immediate"`. The first model wrote this batch directly from the English text and compared the number of sentences. The second model read all 32 guides. It then read 18 of them again after their corrections. It did not read the four corrections from that last run again.
- `python3 scripts/guide-translations.py check es` checked the format, the values, the numbers, the card names and the phrases.

## Results of the second check

The model reported 876 findings. The 32 guides about communication have 33 of them: 31 corrected and 2 not corrected. The table counts a finding again if the model reported it in two runs.

| Severity | Corrected | Not corrected | Problem in the English text |
| --- | --- | --- | --- |
| High | 231 | 38 | 0 |
| Medium | 294 | 63 | 0 |
| Low | 167 | 60 | 0 |
| Source | 3 | 15 | 5 |

Of the 695 corrected findings, 240 use the proposed text and 455 use other words.

## Main corrections

| Subject | Correction |
| --- | --- |
| Missing text | «No las tires a la basura doméstica» (`chemical-indoors`, `chemical-release`), «No retires los objetos» (`internal-bleeding`) and «Prueba otra talla u otro modelo» (`wildfire-smoke`) are in the text again. |
| Seizures | «Convulsión» does not include a seizure without shaking. The general term is now «crisis epiléptica». The card title is «Crisis epiléptica o convulsión». |
| Breathing | "Breathing is abnormal" must not read as "the person does not breathe". The text now says «respira de forma anormal» or «su respiración es anormal o dudosa». |
| Unclear person | «Mueve el cuello» can refer to the reader. The text now says «Mueve lo menos posible el cuello de la persona». Other sentences with an unclear pronoun now name the person. |
| Distance to a child in water | "Within arm's reach" is a maximum distance. The text no longer reads as an instruction to stay one arm away. |
| Avalanche | "Push off blocks of snow" means that the person pushes against the blocks. The text no longer says to move the blocks away. |
| Flooded well | No person removes debris before an electrician disconnects the power. The text no longer asks only for a request to the electrician. |
| Generator | The exhaust must point away from the buildings and the openings. The text now names them. |
| Fireplace | Ashes that are not cold are a danger. The text now says «aún no están frías». |
| Mobile home | «Casa prefabricada» can be a strong building in Spain. The text now says «casa móvil». |
| Suicide | The direct question is now «¿Estás pensando en suicidarte?». |
| Phones that a medical device needs | «Móvil» does not include a landline. The text now says «teléfono» (`communication-drill`, `local-network`, `nearby-messengers`). |
| Radio mesh | «Red de radio LoRa» did not say that the radios pass on the messages. The text now says «red de radio LoRa en malla». |
| Engine in a garage | The text now tells the reader not to start the engine and not to let it run (`radio-news`). |
| Form of address | All instructions use «tú». Plural forms such as «quedaos» are not in the text. |

## Findings without a correction

| Reason | Example |
| --- | --- |
| The two texts have the same meaning, or the proposal was equal to the text. | Most of these findings |
| The proposal added information that is not in the English text. | "Antiplatelet medicines" next to "blood thinners" (`older-fall`, `head-injury`) |
| The proposal used a word that shows the gender of the reader. | «Conductores y pasajeros» (`crash-occupant`) |
| Readers in some countries use the word in a search. | «Carro» (`abduction-attempt`), «burundanga» (`spiked-drink`) |
| The word is correct in Spanish. | «Picadura» for an insect bite |
| The proposed word has a different meaning. | «Indicativo» is an official call sign. The English text says "call names" (`backup-communication`). |

## Doubts about the English text

The English text did not change. The Spanish text follows it, unless the table gives an exception.

| Guide | Doubt |
| --- | --- |
| `chemical-exposure`, `chemical-indoors`, `chemical-release` | "At least {wash} to {wash-end} minutes" does not give a clear minimum. |
| `medical-devices-without-power` | It is not clear which water is safe for the device. |
| `radiation-emergency` | "Lie face down outside" can read as an instruction to go outside. The Spanish text says «si estás en el exterior». |
| `after-drowning` | The English text does not tell the reader to put their mouth over the person's mouth. The Russian text does. The Spanish text follows the Russian text. |
| `water-seizure` | The Russian text includes a seizure without shaking. The English text does not. |
| `sudden-confusion`, `older-weather` | The text names the card “Heatstroke and heat exhaustion”. This card does not exist. |
| `wilderness-no-signal` | "Never leave someone with suspected hypothermia alone" and the exception for a sole companion can conflict. |
| `child-danger`, `child-fever` | The two guides write the age limits differently: "from 3 through 6 months" and "3 to 6 months". |
| `cook-without-power`, `generator-safety`, `power-cut` | The limits in metres and in feet are not equal, or only feet are given. |
| `field-toilet`, `after-flood`, `generator-fuel` | Distances are only in feet. |
| `rib-injury` | The condition of "If not" is not clear. |
| `evacuation-plan` | The value for half a tank shows as 0,5. |
| `radio-news` | "Pull out the antenna, turn the radio" can mean that the reader turns the radio around or turns it on. The Spanish text says «gira la radio». |
| `offline-file-transfer` | The last step names only a medical device that needs Bluetooth. `nearby-messengers` also names an alarm. |
| `fight-back` | The search phrases ask where to hit, but the card has no technique. |

## Open doubts about the Spanish text

- The names of Apple settings, such as «Gestionar accesos y datos compartidos», «Localización», «Servicios del sistema» and «modo Perdido», are not checked on an iPhone in Spanish.
- «Conservar la descarga» (`offline-phone`) agrees with a search result from Apple support, but Apple can use «Conservar descarga» in other versions. The text describes the option «Only Use Offline Maps» without its exact Spanish name.
- `nearby-messengers` gives the Briar command as «Conectar vía Bluetooth». This name is not checked in the app.
- `distress-signals` keeps the names "Police" and "Mountain Rescue" in English, because the reader says them to an operator in England or Wales.
- «Aviso de tsunami de nivel bajo» translates "tsunami advisory". Countries use different names for this level.
- The text uses the words of Spain. Some words, such as «móvil» and «coche», are different in Latin America.
- No person checked the layout or the speech of the Spanish text in the app.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

Neither check found an urgent translation error. The first instruction now repeats the reference to wild berries from the scope.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

In step 6, the sentence now puts the safety condition before the instruction to stop sharing the location.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The warning about a block now covers more than a blocked contact. The query about opening the phone specifies unlocking. The previous passcode action uses the [Apple label](https://support.apple.com/es-es/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `child-blackmail`, `intimate-image-threats`, `intimate-images-shared`, `messenger-access`.
“Public services” now means services that are open to the public. The text on a stolen registration is clearer.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the choice of the user, the subject of the scan, the uncertain delivery and the name of the team. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `after-earthquake/steps/4/text` | «Heridas» can be understood as wounds only, narrowing the check for injuries after an earthquake. | Updated the translation. |
| OpenAI | `carbon-monoxide/steps/1/text` | «Responde poco» can exclude someone who is completely unresponsive but breathing normally from the instruction to turn them onto their side. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/4` | The translation loses both the heating-season context and the specific risk of gas poisoning, making the search query too general. | Updated the translation. |
| OpenAI | `gas-alarm/steps/0/text` | «Maquinaria» narrows the prohibition on operating equipment near the leak to machinery. | Updated the translation. |
| OpenAI | `gas-cylinder-safety/steps/3/text` | The wording grammatically attaches «sujetas en vertical» to the valves, making it unclear that the cylinders themselves must be secured upright. | Updated the translation. |
| OpenAI | `gas-leak-outside/steps/1/text` | «Maquinaria» narrows the prohibition on starting or operating equipment near gas to machinery. | Updated the translation. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it. The text now says to leave the area immediately without touching the controls.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
In `sepsis`, the child now “reacciona poco” and “está más somnoliento”. The earlier words could mean a rude answer or a longer sleep. The last wording corrections had no second check.
