# Czech translation: record of the check

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.

This file records how the Czech translation was made and checked. The guides are in
`Luchina/Resources/GuideTranslations/cs/`. The draft of the interface texts, the search
words and the test texts are in `translation-drafts/cs/`. The region is Czechia.

This was a check by language models. It is not a professional check and not a human
review. No doctor, rescuer or native speaker read the text. The check compared the
Czech text with the English text. It did not check if the advice is correct.

## Method

1. The titles of all cards and a glossary came first. The glossary uses the terms of
   `Luchina/Resources/Phrasebook/cs.json`. That file did not change.
2. Claude Opus 5.6 translated the first 457 guide files and the draft. The main session and its
   subagents did the work, with at most two subagents at a time. Scripts only assembled the
   JSON files and applied corrections that a model wrote. No translation service was used.
3. The same model compared the guides with the English text again, for the order of
   actions, negations, limits and conditions. The search words and the search phrases of
   packets 12 to 15 did not get this second comparison.
4. A script found the English sentences that had more than one Czech translation. The
   differences that could change the meaning were removed. Small variants stay, such as
   "ihned" and "hned".
5. A model from a second vendor compared the texts with the English source. See the
   next section.
6. `python3 scripts/guide-translations.py check cs` and
   `python3 scripts/language-draft.py check cs` examined the format, the values and the
   completeness.

## Second vendor

| Item | Value |
| --- | --- |
| Model | `gpt-6.3-astra`, reasoning effort high |
| Tool | `codex-cli` 0.180.0, read-only sandbox, empty working folder |
| Date | 2026-12-31 |
| Mandatory scope | 207 of 207 guides with `"urgency": "immediate"`, `app.regions`, `app.shelter`, the catalogs `Visualizations`, `Localizable`, `Quake`, `Notice` and `Container`, and the words of the draft |
| Additional scope | The 247 guides that are not immediate |
| Findings | 796 in the first pass: 632 high, 164 low |

Each finding was compared with the English text before a decision. Most findings were
accepted. Many proposals were rewritten, because the proposed Czech was not natural.
The table gives the main groups.

| Finding | Resolution |
| --- | --- |
| "Křeče" (convulsions, cramps) excluded a seizure without convulsions | Now "záchvat" in the calls that depend on it. "Křeče" stays where the source says convulsions, and in the name "Febrilní křeče". |
| "Vdechovat" for rescue breaths can mean "inhale" | Corrected to "foukat" |
| "Reaguje špatně nebo vůbec" had no clear negation | Corrected to "reaguje špatně nebo vůbec nereaguje" |
| "Zabodnutý předmět" excluded an object that is only stuck | Corrected to "uvízlý předmět" where the source says "stuck" |
| A doubt about breathing could start CPR on a person who responds | The condition "nereaguje" now applies to both cases |
| "Dítě chybí" can mean that the child is absent | Corrected to "pohřešujete dítě" |
| "Zvířata" included all animals | Corrected to "domácí mazlíčci" where the source says pets and the difference changes the action |
| "Kůži nedrhněte" excluded hair | Corrected to "Kůži ani vlasy nedrhněte" |
| "Výfukové plyny" excluded the gases of a cooker or a heater | Corrected to "spaliny" |
| "Jez" excluded other low dams | Now "jez nebo hráz" |
| "Mimo provoz" can mean "out of service" | Corrected to "mimo dosah projíždějících vozidel" |
| "Omamná látka v pití" excluded alcohol and injections | Corrected to a substance that somebody gave in secret |

These findings were rejected:

| Finding | Reason |
| --- | --- |
| "Radiační havárie" is narrower than "radiation emergency" | It is the usual Czech term, and readers search for it. |
| "Kojenecká výživa" can include other baby food | It is the usual Czech name of formula. |
| "Neměl přístup" is not the same as "has never accessed" | The Czech text is wider, so it is safer. |
| "Mina nebo nevybuchlá munice" | The scope is the same as in the source. |
| Some search phrases can also fit a different guide | The format fixes the guide for each phrase. |

## Second pass

After the corrections, the same model with the same settings compared the same texts
again on 2026-12-31: the 207 immediate guides, the 247 other guides, `app.regions`,
`app.shelter` and the five catalogs. The words of the draft did not get a second pass. This
pass asked only for defects of high severity, and it told the model which decisions to
ignore. It gave 31 findings: 14 in immediate guides, 12 in the other guides and 5 in the
catalogs. Most were accepted. Examples:

- `marine-sting`: a correction had cut the end of a sentence, and the instruction to call an
  ambulance was missing. The sentence is complete again. A script then compared the length
  and the number of sentences of all texts with the source. It found the same defect in
  `wound-infection`, `hidden-tracker` and `accessible-alerts`. All are corrected.
- `sudden-confusion`: "do not delay the emergency call" had become "do not delay help".
- `suicide-risk`: the title named only suicide. Now it names self-harm.
- `offline-file-transfer`: the text permitted to send files to all people. Now it permits to
  receive them.

A third pass compared 19 guides that got the last corrections. It gave one finding, in
`cpr-child`: the condition to leave the child had two alternatives in place of two conditions.
It is corrected, and the same wording in three more places is now clearer. These sentences and the five last captions and labels did not get one more check.

## Update for the food and digital safety guides

`main` got new guides after the first translation. Claude Opus 5.6 made this update on
2026-12-31, in the main session:

- 35 new guides, and the changed parts of 35 other guides. The total is now 492 files. In
  21 of the changed guides, only the search phrases or the Russian text changed.
- 312 new interface strings, the search words of the new guides, and the sentence
  "V kuchyni mám kouř".

**Prohibitions.** Czech joins the negation to each verb, so an imperative without "ne-" is
always an instruction to do the action. A script found the sentences of all 492 guides where
a verb without the negation follows a prohibition. The model read these sentences, and also
the lists of infinitives after words such as "nesmí" and "nenechte". Each prohibited action
has its own negation or depends on one clear negation. No correction was necessary.

**Second vendor.** The same model with the same settings compared these texts with the
English source on 2026-12-31, in 9 packets: the 35 new guides, the 14 guides with a changed
instruction or scope, `battery-warning` and the 312 strings. This includes the new or changed immediate guides:
`botulism`, `wild-food`, `forced-unlock` and `battery-warning`. The search words and the
search phrases did not get this check.

The first pass gave 61 findings: 42 high and 19 low. Most were accepted. Examples:

- `leftovers`, `food-after-power-cut`: "venku z chladu" could mean "outdoors". Now it is
  "bez chlazení".
- `thawed-food`: food had to be discarded only if the temperature and the time were unknown.
  Now one unknown value is sufficient.
- `dry-food`: the reader could stand on the wrong side of the wind. Now the wind must blow
  from the reader to the boxes.
- `intimate-images-shared`: the age condition was about all persons in the image. Now it is
  about the reader.

Rejected: "neměl přístup" for "has never accessed". The Czech text is wider, so it is safer.

The second pass, after the corrections, compared the same texts and asked only for defects of
high severity. It gave no findings.

**Names in iOS.** These names come from the Czech support pages of Apple: "Předměty",
"Identifikovat nalezený předmět", "Najít v okolí", "Pokyny pro deaktivování předmětu",
"Ukončit platnost předchozího kódu" and "Ochrana odcizených zařízení". The names of the
commands in WhatsApp, Telegram and Signal come from the model. Nobody compared them with
the apps in Czech.

## Word lists for generated answers

On 2026-12-31 Claude Opus 5.6 added the seven lists `answers.ORDINARY`, `answers.CAVEAT`,
`answers.DENIAL`, `answers.NEXT`, `answers.THIS`, `answers.ABBREVIATIONS` and `search.HERE`,
and the words for "kitchen" in the smoke pair. The second vendor did not check these lists.
No Rust test ran.

- `ORDINARY` comes from a comparison of 18,395 Czech words of the guides, the interface, the
  phrasebook and the test queries with the health words of all languages. A script repeated
  the rules of `answers.rs`. A model selected the ordinary words from the result. Words that
  can speak about health, an injury or poison are not in the list, for example "teplota",
  "horká", "modré", "bobulí", "jed" and "kapky".
- "být" (to be) is not in `ORDINARY`. Without the accent it becomes "bit", and then the English
  "bit" would no longer be a health word. Thus a generated answer with "být" counts as a
  text about health, and the app does not show it. The shared code must solve this: a list
  for each language, or a comparison that keeps the accents.
- `DENIAL` needs complete verbs, because Czech joins the negation to the verb. It has the
  negative imperatives of the guides. A different negative verb is not found.
- `THIS` does not have "ten", "ta", "ty" and "je", and `HERE` does not have "já", "on" and "naše".
  These words are ordinary in Czech or in a different language of the app.
- "to" is a very frequent word. The rule can keep a sentence together with its neighbour when
  this is not necessary. This is the safe side.

**"Stop" and "avoid" before a list.** A script found the sentences with "přestaňte", "vyhněte
se", "vynechte", "ukončete" and similar verbs before a list, and the lists after "bez". The
model read them. Each action after the list has its own imperative, for example "přestaňte
plavat, ležte na hladině a dávejte znamení o pomoc". No correction was necessary.

## Language check with subagents

The owner asked for this check on 2026-12-31. Read-only subagents with the model Claude
Opus 5.6 compared the texts with the English source. They did not write the texts, but the
translator is the same model. At most three subagents ran at the same time. The main session
compared the findings with the source and made all corrections.

| Part | Texts read | Findings |
| --- | --- | --- |
| Immediate guides, `app.regions`, `app.shelter` | all 211 files, 5 packets | 44 |
| Other guides | all 281 files, 5 packets | 27 |
| `Visualizations` | all | 8 |
| `Localizable`, `Checklists` and the other catalogs | all | 15 |
| Words, search terms, queries, sentences, test texts | all | 58 |

In the packets, a text that occurs in more than one guide was shown one time.

Important corrections:

- `suicidal-thoughts`: "můžete si teď ublížit" could be read as a permission. Now it is
  "pokud hrozí, že si teď ublížíte".
- `wild-food`, `fall-alone`, `child-fever`: separate reasons for a call could be read as one
  combined condition.
- `sudden-confusion`: with carbon monoxide, "volejte odtud" could mean a call from inside.
  Now it is "volejte až zvenku".
- `head-injury`: a condition for the jaw thrust looked like an instruction.
- `severe-bleeding`: "pokud se zhorší, obvaz povolte" could be about the bleeding. Now the
  sentence names the temperature, the colour and the feeling.
- `food-allergies`: the rule about shared oil and water had lost its meaning.
- `Recovery`: the notice before the deletion of a copy named the wrong person.
- `search.STATES` and `search.SIGNS` did not have usual words of danger, for example "topím
  se", "dusím se", "krvácím", "rodím" and "bolí mě srdce".
- `search.STATES`: "topí" also means "heats". It now needs "se" near it.

**Second vendor.** OpenAI `gpt-6.3-astra` with the same settings checked these texts:

- the 159 texts that changed in this check: 24 findings. A check of the 23 texts that changed
  after that gave 5 findings;
- `words.json`: 30 findings. It did not read `terms.json` and `queries.json` in this check;
- the 34 texts near the steps, in four rounds. The results of the two vendors are in
  [reviews/cs.json](reviews/cs.json). The last round had no findings from the two vendors.

Rejected: "Stáří" for "%@ ago", because the days would need a different case after "před";
"Chlorové bělidlo pro domácnost", because the glossary has "domácí chlorové bělidlo"; the wide
meaning of "childcare" in `child-coping`; "domov" for "home" in `Belongings`, because the text is
about the home plan; and words that can give frequent false alarms, for example "kabel" near
"leží" and the units "ml" and "mg" in `answers.HEALTH`.

The last corrections did not get one more check: the sentences in `battery-warning`,
`battery-fire` and `cpr-child` (the words come from the last findings), one caption in
`Visualizations`, and the words that came from the 30 findings.

**Search.** A Python copy of the rules in `search.rs` ran the Czech queries. It is
approximate, and it is not a Rust test. At the start, 30 of 195 queries gave a wrong guide,
and two urgent sentences gave no danger. After the corrections all queries and sentences gave
the expected result. For this, four expected results or queries changed: "otrava houbami" now
leads to `wild-food`, "pobodali ho" and "bodná rána nožem" are no longer queries for
`armed-attack`, and two new queries replace them.

- `wantToDie`, `wifeInLabour` and `dangerousBlood` match, and `ordinaryBlood` does not.
- `labelExpiry` and `labelProduction` contain a phrase of `SupplyLabel`, and "dubna" is in
  `SupplyLabel.months`.
- The quantity questions that were tried contain a word of `answers.HEALTH`.
  `answers.ORDINARY` has no word of that list.

## Danger words that are also ordinary words

The lists of words cannot tell these meanings apart. A search with one of these words can
show an urgent card when there is no danger.

| Word | Ordinary meaning |
| --- | --- |
| topí, topí se | heats a room |
| dusí | stews food |
| zaskočilo | surprised somebody |
| otrava, otrávený | a boring thing, an annoyed person. "Oprava" (repair) is one letter away from "otrava". |
| záchvat | a fit of laughter |
| křeče | menstrual or muscle cramps |
| oheň, hoří | a campfire, candles |
| kouří, kouř | smokes a cigarette |
| střelec, střílí | Sagittarius, a sports player |
| granát | a gemstone |
| výbuch | an outburst of laughter |
| rodí | a tree gives fruit |
| kolaps | a traffic jam |
| vědomí | also in "při vědomí", which means conscious |
| plyn | "máme v bytě plyn" means that a home has a gas supply |
| voda stoupá | the price of water increases |
| zatopilo | also "started the heating" |
| přejelo | a car crossed a bridge |
| zabít | "zabít čas" means to pass the time |
| dýchání, tep | "nemá problémy s dýcháním" says that there is no problem |

The function `fold()` in `Core/src/search.rs` has no rule for the letters ř, ď, ť, ň and ů.
A word that a person types without these accents does not get the same key. Thus the draft
gives the important words in the two forms. The rules for ř, ď, ť, ň and ů must go into the
shared code, which this work could not change. Czech also joins the negation to the verb:
"nedýchá", "nereaguje". The draft gives "nedýchá" as one word.

## Glossary

| English | Czech |
| --- | --- |
| emergency services, emergency number | tísňová linka, tísňové číslo |
| ambulance | záchranka |
| operator, dispatcher | operátor (tísňové linky) |
| emergency department | urgentní příjem |
| gas emergency service | plynárenská pohotovost |
| CPR | resuscitace |
| chest compressions | stlačování hrudníku |
| rescue breath | umělý vdech |
| gasps | lapavé dechy |
| unresponsive | nereaguje |
| fully alert | plně při vědomí |
| seizure | záchvat |
| tourniquet | škrtidlo |
| defibrillator | defibrilátor (AED) |
| heatstroke, heat exhaustion | úpal, vyčerpání z horka |
| safe water, drinking water | nezávadná voda, pitná voda |
| formula | kojenecká výživa |
| sewage | splašky |
| generator | elektrocentrála |
| carbon monoxide | oxid uhelnatý |
| power strip | zásuvková lišta |
| wildfire | požár lesa nebo trávy |
| shelter | úkryt; evakuační středisko for a public place |
| evacuation kit | evakuační zavazadlo |
| missing child | pohřešované dítě |
| meeting point | místo setkání |

The text speaks to the reader with "vy". Cards for children use "ty". The text avoids
forms that show the gender of the reader.

## Known limits and doubts

- Nobody compared the names of iPhone settings with an iPhone in Czech: "Tísňové volání SOS",
  "režim Ztraceno", "Najít", "Ponechat stažené", "Osobní hotspot", "Ovládací centrum",
  "Rychlý přenos eSIM", "Polohové služby" and others. The labels of Safety Check come from
  the Czech support pages of Apple.
- The Briar button in `nearby-messengers` stays in English, with an explanation in Czech.
- `older-weather` and `sudden-confusion` name the card "Heatstroke and heat exhaustion",
  which does not exist. The Czech text names the cards "Úpal" and "Vyčerpání z horka".
- Distances in feet and the limits from the United Kingdom and the United States stay as
  in the English text.
- Czech names of marine animals (čtyřhranka, měchýřovka, odranec, ostnatec) were not
  compared with a reference book.
- Some terms have no fixed Czech equivalent: tsunami "advisory" is "nižší stupeň výstrahy",
  "signal operator" is "železniční dispečer", "push-out windows" is "vytlačovací okna",
  "box fan" is "skříňový ventilátor", "sexual health clinic" is "klinika sexuálního zdraví".
- `distress-signals` keeps the English words "Police" and "Mountain Rescue", because the
  reader must say them.
- "Místní úřad krizového řízení" and "hygienická služba" are descriptions, not official names.
- `man-overboard` uses the call "Muž přes palubu!". The title is "Člověk přes palubu".
- Quotations to a close person use "ty". This can be too familiar for some readers.
- The search words contain the brand name "savo" and the names of the power stations
  Temelín and Dukovany, because people type them.

## Checks that were not done

- No Rust search tests, Rust build, Xcode build or simulator run. The task did not permit them.
- No check by a native speaker or a specialist.
- No check of the spoken text by ear, for example "S M S" and "N I O S H".
- No check of the length of the interface texts on a screen.
- No second-vendor check of the interface catalogs outside the scope in the table, except the
  texts that changed later.
- No second-vendor check of the search terms after the first translation.
- The phrasebook was not part of this check.

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `carbon-monoxide/terms` | Search terms omit the source words for alarm, vomiting, confusion and weakness (only 'malátnost' loosely covers weakness), so searches for these carbon monoxide symptoms may miss this emergency guide. | Updated the translation to match the English source. |
| OpenAI | `camping-carbon-monoxide/phrase/3` | The Czech phrase can mean that the stove itself is on fire rather than operating. | Corrected the search query. |
| OpenAI | `carbon-monoxide/terms` | The search terms omit vomiting and confusion and lack explicit equivalents for alarm and weakness. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/13` | The translation omits the absence of alcohol consumption, a distinguishing clue for possible poisoning. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/19` | The translation narrows feeling sick to actual vomiting. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/20` | The translation omits that the symptoms appeared after using the lamp. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/7` | The translation drops the question about what the user should check and changes servicing to inspection. | Corrected the search query. |
| OpenAI | `chimney-fire/steps/2/text` | The Czech term „kouřovod“ refers to the connecting smoke pipe and can exclude the chimney flue from the required inspection after a chimney fire. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/4/text` | The instruction to stay with the pan becomes an instruction to stay with cooking food, which can exclude an unattended pan of heating oil before food is added. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The medical advice requirement is narrowed to gas exposure, although the source also covers possible smoke exposure. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/8` | The translation loses the specific LPG search term and narrows moving the cylinder to carrying it away. | Corrected the search query. |
| OpenAI | `light-and-heat-without-power/steps/6/text` | The Czech prohibition covers carrying lit appliances but does not clearly prohibit moving them in other ways. | Updated the translation to match the English source. |
| OpenAI | `stove-season-preparation/steps/0/text` | Prohibiting a shared connecting smoke pipe does not clearly prohibit two appliances with separate pipes from sharing the same chimney flue. | Updated the translation to match the English source. |
| OpenAI | `carbon-monoxide/phrase/13` | The time clause modifies not drinking rather than the onset of feeling intoxicated after lighting the fireplace. | Corrected the search query. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The check corrected the ambulance sentence of `sepsis`: temperature, touch and shivering are now three separate signs. The last wording corrections had no second check.
