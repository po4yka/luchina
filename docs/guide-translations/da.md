# Danish translation record

> `translation-drafts/`, `scripts/language-draft.py` and `docs/LANGUAGE_DRAFTS.md` were temporary and are not in the repository.
> The interface text is in the string catalogs in `Luchina/Resources/`. The search words are in `SearchTerms.json`,
> `LanguageWords.json` and `Core/src/languages.rs`. The test queries are in `LuchinaTests/Fixtures/`.
> After this check, the search words changed again, and tests of the search examined them.
> The owner approved the phrasebook on 1 January 2027, after this check. Its record is in `Luchina/Resources/Phrasebook/Reviews/da.json`.

This file records how the Danish (`da`, for Denmark) texts were translated and checked.
It covers the guides in `Luchina/Resources/GuideTranslations/da/` and the draft in `translation-drafts/da/`.
The work was done on 31 December 2026.

These are checks by language models. They are not a professional or human review.
No medical, legal or rescue specialist and no native speaker read these texts for the project.

## Models

| Task | Model | Date |
| --- | --- | --- |
| Translation and comparison with the English text | Claude Opus 5.6 (`claude-opus-5-6`) | 2026-12-31 |
| Check by a second vendor | `gpt-6.3-astra`, codex-cli 0.180.0, read-only, reasoning effort medium | 2026-12-31 |

## Scope

- All 492 guide files, which include `app.regions` and `app.shelter`, are translated from the English source.
  The first translation had 457 files. The update on the same day added 35 guides and changed 35 guides. See "Update".
- `translation-drafts/da/` has the interface text, search terms, search phrases, sentences, search words, tests and phrasebook.
- The phrasebook is only a draft. There is no file for Danish in `Luchina/Resources/Phrasebook/` and no owner approval.
- The translation is for Denmark. The interface uses "du". A group is addressed with "I".

## Results

| Check | Texts | Findings (high) | Resolution |
| --- | --- | --- | --- |
| Reread against English by the translation model | All 457 guides and the draft files | Corrected during the work, not counted | Corrected |
| Second model, immediate guides | All 207 guides with the urgency `immediate` | 203 (71) | See "Findings" |
| Second model, `app.regions` and `app.shelter` | 2 files | 4 (2) | All accepted |
| Second model, interface text | `Localizable`, `Container`, `Quake`, `Notice` and all `Visualizations` | 46 (7) | See "Findings" |
| Second model, search terms | Terms of all guides | 39 (3) | See "Findings" |
| Second model, words, search phrases and phrasebook | 371 entries | 57 (30) | See "Findings" |
| Repeat check 1 | Passages of 67 guides that changed after the first findings | 15 (1) | All accepted, some with different words |
| Repeat check 2 | 41 changed passages | 6 (1) | All accepted |
| Repeat check 3 | 44 changed interface texts | 4 (0) | All accepted |
| Repeat check 4 | 117 changed passages and 4 changed interface texts | 24 (4) | See "Findings" |
| Repeat checks 5 and 6 | 22 and 15 changed passages | 13 (1) | All accepted, except the finding about gauze |

The last corrections after repeat check 6 are five sentences in `after-drowning`, `cpr-adult`, `wildfire-near-home` and
`wildfire-trapped`. They follow the findings of that check. The second model did not read them again.

## Terms

- The interface and the guides address the reader with "du". A group is "I".
- "Emergency services" as a number to call is "alarmcentralen". "The emergency number" is "alarmnummeret".
- "Guide" and "card" are "vejledning". The urgent tab is "Akut".
- CPR is "hjerte-lunge-redning (HLR)". Compressions are "hjertemassage" or "tryk".
  Rescue breaths are "kunstigt åndedræt" or "indblæsninger". AED is "hjertestarter (AED)".
- "Recovery position" is "stabilt sideleje". Back blows are "slag mellem skulderbladene".
  Abdominal thrusts are "bugstød".
- "Tourniquet" stays "tourniquet". "Dressing" is "forbinding". "Adrenaline auto-injector" is "adrenalinpen".
- "Emergency department" is "akutmodtagelse". "Poison centre" is "giftinformationen".
- "Carbon monoxide" is "kulilte". "Hypothermia" is "hypotermi". "Heatstroke" is "hedeslag".
- "Shelter" has three translations: "beskyttelsesrum" for protection against attack, "evakueringscenter" or
  "opholdssted" for evacuated people, and "ly", "læ" or "dækning" for a place that protects from weather or blows.
- "Rip current" is "revlehul". "Storm surge" is "stormflod". "Rubble" is "murbrokker". "Wildfire" is "naturbrand".
- "Boil-water notice" is "kogeanbefaling". "Bleach" is "klorin". "Hand sanitizer" is "håndsprit".
- Firefighters are "brandfolk" or "brandvæsenet". "Brandmand" is not used for a person, because it is also a jellyfish.
- A code that unlocks an iPhone is "kode", as in the menu "Face ID & kode". The word for an account is "adgangskode".
- "Tracker" is "sporingsenhed". "Item" in Find is "emne". "Airplane mode" is "flyfunktion".
- "Support service" is "en organisation, der yder støtte". For abuse it is "en organisation, der hjælper voldsramte".
- "Pressure canner" is "en trykkoger, der er lavet til henkogning (pressure canner)". "Germs" is "sygdomskim" or "mikrober".
- "Shelf-stable" is food that "kan holde sig uden køling", because "holdbar" alone does not exclude chilled food.
- "Trauma" is always "fysisk skade". The word "ulykkesskade" is not used, because an assault can also cause the injury.
- Doubt about breathing is "vejrtrækningen er unormal eller svær at vurdere", together with "reagerer ikke".
  Four sentences in `after-drowning` and `cpr-adult` have the general form "eller er du i tvivl" or "eller hvis du er i tvivl", because
  the English text there says "or unsure" or "or if you are in doubt". The second model gave opposite findings about these sentences:
  first it asked to join the doubt to unresponsiveness, then to keep it general. The text now follows the English sentence.
- "Saline" is "fysiologisk saltvand". "In private" is "i enrum".
- "Pack the wound" is "fylde såret med gaze eller andet rent stof (tamponere det)".
- "When it is safe" is "så snart det er sikkert", and "if you can safely" is "hvis du kan ... uden fare". The words "sikkert kan" are not used,
  because they mean "probably can".
- "Outage" is "afbrydelse" of "strøm" or "net". "Udfald" is not used in the guides for this.
- "Cannot leave" is "kan ikke komme væk". "Kan ikke gå" means "cannot walk".
- "Dive" near a neck injury is "et hovedspring" or "et dyk".
- "Alert" is "vågen og klar", because "vågen" alone includes a drowsy person.
- "Unbuckle" is "tage selen af", because "løsne" can mean only to make the belt less tight.
- "Storm" is "uvejr" in the guides about mains power. "Thunderstorm" is "tordenvejr".

## Search words

The search changes `æ` and `å` to `a` and `ø` to `o`. It also accepts `ae`, `oe` and `aa`, and it joins the parts
of a compound word that a person writes separately. The lists for absent breathing and electricity in `words.json`
have extra spellings with `ae`, `oe` and `aa`, because that comparison does not change these letters.

These Danish words can match an ordinary word. The first drafts compared the words of all languages together. The words of one language
no longer affect another language, so a similar word of a different language is not a reason to leave out a word:

| Word | Problem | Treatment |
| --- | --- | --- |
| `barn` (child) | English "barn" | In the child list. |
| `børn` (children) | The search form `born` is English "born". | In the child list. |
| `søn` (son) | The search form is English "son", with the same meaning. | In the child list. |
| `gift` (poison) | English "gift". In Danish it also means "married". | Only in the terms of `poisoning`. |
| `brand`, `ild` (fire) | "Brand" is an English word. `brandmand` is a firefighter or a jellyfish. | In the terms of the fire guides. |
| `is` (ice) | English "is" | Only `isen` is in the danger pairs. |
| `mine` (landmine) | English and Danish "mine" (my) | Not in the stop words or the list of people. |
| `bil` (car) | The search form is the same as English "bill". | `bil` is in the pair car and hit and in the pair car and water. |
| `blod` (blood) | The search form is the same as `blød` (soft). | Necessary. A search for "blød hue" can look urgent. |
| `strøm` (power) | It also means a current in water. | In the river pair and in the electricity words. |
| `ryger` (gives off smoke) | It also means "smokes tobacco". | Only next to a place or a battery. |
| `kramper` (convulsions) | It also means muscle cramps. | Necessary. |
| `brænder` (burns) | It also describes a feeling in the throat. | Necessary. |
| `puls` (pulse) | It is not breathing. | Kept, because the English list also has "pulse". |
| `rammer` (hits) | It also means "frames". | Only in the words about a blow. |
| `dø` (die) | The search form `do` is English "do". | The danger pair has `død` and `dø`. The joined form `jegvildø` also finds "jeg vil dø". |
| `vejret` (breath) | It also means "the weather". | Necessary for "trækker ikke vejret". |
| `driver` (drifts) | It also means "operates". | Only next to a word for water. |
| `killing` (kitten) | English "killing" | Left out. `kattekilling` is used. |
| `syg` (ill) | The search form is the same as `sig` (oneself). | Left out of the danger pairs. |
| `føder` (gives birth) | The search form is the same as `foder` (animal feed). | In the birth pair and in the birth terms, because a missed birth is worse than a wrong mark. |
| `stik` | A sting or a plug | Left out of the danger pairs. |
| `lækker` (leaks) | It also means "delicious". | Only next to gas. |
| `op` ("holdt op med at trække vejret") | A very usual word | Only next to a word for breath or air. "Hvornår klarer vejret op?" gets a wrong mark. |
| `skud` (shot) | It also means a photograph or a plant shoot. | Necessary. |
| `liv` (life) | A very usual word | Only next to "eget", "mig", "dig", "sig" or "selv". |
| `tog` | "Took" or "train" | "Took" is next to pills. Only `toget` is a service. |
| `stød` (shock) | The search form is the same as Danish "stod" and English "stood". | In the terms of the electricity guides. |
| `får` (gets, sheep) | The search form is the same as `far` (father). | Not used as a danger word. |
| `dyr` | An animal or "expensive" | In the animal list. |
| `mister` (loses) | English "mister" | Only next to blood. |
| `slange` | A snake or a hose | In the snake terms. |
| `tag` | A roof or "take" | Only `taget` is used. |
| `bed`, `bid` | "Bit" and "bite" | In the pair with a snake and in the bite list. |

The seven lists of the second update (`HERE` in `search`, and `ORDINARY`, `CAVEAT`, `DENIAL`, `NEXT`, `THIS` and `ABBREVIATIONS` in
`answers`) have these risks:

- `bil` (car) is also the search form of the Ukrainian word for pain, `blød` (soft) is `blod` (blood), and `lager` (stock) is `læger`
  (doctors). They are not in `ORDINARY`, so the app does not write an answer to a question with one of them. This is the safe side.
- `pilen`, `låget`, `lågen`, `træet`, `grave`, `grib` and `piber` are also not in `ORDINARY`, because they look like a word for a pill,
  a doctor, tiredness, an illness, a mushroom or a breathing symptom.
- The 23 words of other languages in `ORDINARY` were removed after the languages became separate.
- `men` and `dog` in `CAVEAT` are English words. `den` in `THIS` is a German article. They can only keep more sentences together.
- `mit` is in `HERE`. `jeg`, `de` and `dem` are left out, because they are also in general questions. `gang` is left out, because it
  usually means "time".

A copy of the comparison in Python showed that `HEALTH` did not find usual questions, for example "Må jeg tage to panodil?" and
"mavepine". `HEALTH` now has about 130 more words. The Rust tests did not run.

`panodil` is a brand name of paracetamol. It is in the search phrases of child fever, because people in Denmark use it.

## Checks that did not take place

- No native speaker and no professional read the Danish text. The two checks are model checks only.
- Of the older guides that are not immediate, the second model read only the changed passages, the sentences with a corrected prohibition
  and the search terms. It also did not read most catalogs of the interface. Separate reviewers of the first vendor read all of them.
  See "Language check with subagents".
- The app was not built. The Rust tests, the Xcode tests and the simulator did not run. Thus the Danish search words, the text
  length on the screen and the Dynamic Type sizes are not tested.
- In the update, the second model did not read the new entries in `terms.json` and the new example sentence. The reviewer of the search
  words read them later.
- The iOS names were not compared with an iPhone that uses Danish.

## Open points

Danish words that need the most attention in a later check:

- Services: "alarmcentralen", "operatøren", "Giftlinjen" and "giftinformationen", "dyrlægevagt", "center for seksuelle overgreb",
  "tilhold", "akutmodtagelse", "mønstringsstation".
- iOS names: "Find", "Mistet-funktion", "Lydløs SOS", "Behold hentet", "Brug kun offlinekort", "Internetdeling", "Nød-id",
  "Administrer deling og adgang", "Nødnulstilling", "Sikkerhedstjek", "Lokalitetstjenester", "Nødopkald SOS".
- First aid: "elektroder", "brysttryk", "anfaldsinhalator", "åben bughule". "Kunstigt åndedræt" and "indblæsninger" are both used.
- Water, snow and weather: "revlehul" (also for the current), "styrt" and "lav dæmning", "kastepose", "ispigge", "snely",
  "lavinesøger", "isslag", "tsunamivarsel på et lavere niveau (Tsunami Advisory)", "tragtsky", "lodret evakuering".
- Home and equipment: "klorin" (many products in Denmark have additives), "sikring" and "fejlstrømsbeskyttelse",
  "fordampningskølere", "luftvarmeanlæg", "henkogning", "vippedunk", "servicehund".

Points in the English source. They were not changed:

- Distances are only in feet in some guides, for example `after-flood`, `children-near-water`, `camp-site`, `field-toilet`,
  `strong-wind`, `ice-storm`, `power-cut`, the generator guides and the wildfire guides.
- `sudden-confusion` and `older-weather` name a card "Heatstroke and heat exhaustion" that does not exist.
- `marine-injury` and `marine-sting` name "the bleeding guide" and "the tourniquet guide". These are not titles.
- `volcanic-ash`, `wildfire-smoke` and `wildfire-near-home` name NIOSH masks. Shops in Denmark sell FFP2 and FFP3 masks.
- `medicine-shortage` uses rules of the United States, `road-breakdown` a rule of Great Britain, `sewer-backup` a rule of Seattle
  and `tick-bite` names Moscow.
- `carbon-monoxide-prevention` step 10 repeats a sentence. `child-dehydration` step 1 names the same card two times.
- In `bath-safety` and `boating-safety`, the speech of the first step is different from its text.
- `pet-breathing` says "Cannot confirm either" in the text and "Neither" in the shortcut. The translation uses "neither".
- `wildfire-near-home` steps 3 and 4 have the fragment "Last resort — a nonburning car".
- `short-message`, `verify-alert` and `verify-contact` have no search phrases. `share-status` has no scope.

Points in the English source of the new and changed guides. They were not changed:

- `child-blackmail`, `intimate-image-threats` and `intimate-images-shared` name `cybertipline.org` and `takeitdown.ncmec.org`, and
  `bank-fraud` names the postal inspectors. These are services of the United States. No service for Denmark is named.
- `food-dates` and `food-supply` use British values, and `food-plan` uses values from New Jersey.
- `unsafe-cans` names fermented food of Alaska Native people. `kitchen-cleaning` uses the American CDC method with bleach.

Danish words of the update that need attention: "Emner" and "Identificer fundet emne" in Find, "Expire Previous Passcode Now",
"aktiveringslås", "Tilknyttede enheder" in WhatsApp and Signal, "giftinformationen" (the service in Denmark is Giftlinjen)
and "trykkoger, der er lavet til henkogning".

## Update

The update followed "Update of a finished language" in `docs/LANGUAGE_DRAFTS.md`. The same two models did the work.

| Check | Texts | Findings (high) | Resolution |
| --- | --- | --- | --- |
| Second model, immediate | `botulism`, `wild-food`, `battery-warning`, `forced-unlock`, all texts | 11 (0) | See "Findings of the update" |
| Second model, prohibitions | 77 passages with a corrected prohibition | 11 (3) | See "Findings of the update" |
| Second model, other new guides | All texts of 33 guides | 46 (4) | See "Findings of the update" |
| Second model, other changed guides | The changed texts of 33 guides | 40 (2) | See "Findings of the update" |
| Second model, interface | 312 new texts | 6 (2) | See "Findings of the update" |
| Repeat check 7 | 88 passages that changed after these findings | 9 (3) | See "Findings of the update" |
| Repeat check 8 | 16 passages | 3 (1) | See "Findings of the update" |

After repeat check 8, one sentence in `child-blackmail` and one in `power-station` changed. They follow the findings of that check.
The second model did not read them again.

The translation model looked for prohibitions in all 492 guides and in the interface. A script made the list of candidates, and the
model read it. Three forms were unclear:

1. One "ikke", "aldrig" or "undgå" before a list of verbs. The negation is now before each verb.
2. A verb before the common negation, for example "Gå eller svøm ikke". The first verb looked like an instruction. Each verb now
   has its own negation: "Gå ikke og svøm ikke".
3. "Stop" before a list. In `rip-current`, `avalanche-self` and `break-free`, the text said "holde op med at svømme, flyde og give
   tegn", "holde op med at kæmpe og spare på kræfterne" and "holde op med at kæmpe og gå". A reader could understand that floating,
   saving strength or leaving must also stop. These are now separate sentences.

65 corrections of forms 1 and 2 changed 62 guides, and 29 of them are immediate. The corrections of form 3 changed `algae-water`,
`altitude-sickness`, `avalanche-self`, `battery-warning`, `break-free`, `child-blackmail`, `power-station`, `rip-current` and
`water-restored`. Sentences with "ikke ... eller" and nouns, for example "Giv ikke mad eller drikke", are clear and did not change.

### Second update

- The new "stop" or "avoid" check found 256 sentences in the guides and the interface, and all were read. `poisoning`, `storm-surge` and `swept-downstream`
  now have separate sentences after the thing to avoid. The record above has the corrections of the first update.
- The second model read the seven lists, `HEALTH` and these passages. It gave 14 findings (5 high), and none about the passages.
  Most missing words were added, and `piber` was removed from `ORDINARY`. Rejected: units of a dose, which the code has in another list;
  `hævet`, `flåter`, `flåt` and `hoste`, which are too similar to "havet", "flammer", "flat" and "host"; `jeg`; and
  `have`, `taget`, `andre` and `nogle`, which are ordinary words. The second model did not read the words that were added after this check.

## Language check with subagents

This check followed "Language check with subagents" in `docs/LANGUAGE_DRAFTS.md` on 31 December 2026.
Reviewers that did not write the text read it with the English source. They were read-only instances of `claude-opus-5-6`.
The translation model compared each finding with the English text and made the corrections.
These are model checks. They are not a professional or human review.

| Check | Texts | Findings | Resolution |
| --- | --- | --- | --- |
| Reviewers, immediate guides | All, in 7 parts | 72 | All accepted, except one |
| Reviewers, other guides | All, in 8 parts | 80 | All accepted, some with different words |
| Reviewers, interface | All tables, in 3 parts | 34 | All accepted, some with different words |
| Reviewer, search words | `words.json`, `terms.json`, `queries.json`, `sentences.json`, `tests.json` | 29 | See below |
| Reviewer, corrections | 243 changed passages and 46 interface texts | 10 | All accepted |
| Reviewer, texts near the steps | 34, after the corrections | 0 | |
| Second model, texts near the steps | 34, before and after the corrections | 1, then 0 | Accepted |
| Second model, corrections | 243 changed passages, 46 interface texts and 29 passages of the second round | 25 | See below |
| Second model, last corrections | Changed words and terms, and the last guide passages | 4 | See below |

The record of the texts near the steps is [reviews/da.json](reviews/da.json).

Important corrections:

- `gas-smell`: "Tænd eller sluk dem ikke" could be an instruction to use a switch. It is now "Du må hverken tænde eller slukke dem".
- `severe-bleeding`: "Pak ... sår" did not tell the reader to fill the wound. The text now says that only a trained person fills it.
- About 30 guides: "sikkert kan" means "probably can". The text now says "uden fare" or "så snart det er sikkert".
- `local-outage` and `power-restored`: "må du kun slå hovedafbryderen fra" was a permission. It is now an instruction with a condition.
- `hot-weather`: "Stop med at give drikke" did not address the person who is ill. The text now addresses both persons.
- `violence-at-home-now`, `staying-safe-at-home` and `blocked-exit`: "ikke kan gå" means "cannot walk". The text now says "komme væk".
- `building-explosion`: the warning above the call button now says to call from a place away from the leak.
- `sexual-exploitation` and `unlawful-confinement`: the text could mean to live with the trusted person. It now says to make the plan with them.
- Search words: "Min kone føder", "Han har taget for mange piller", "holdt op med at trække vejret" and "Han ligger livløs" were not marked
  as a danger. `slugt` (swallowed) was a name of `canyon-flood`.

Not accepted:

- `rådgivningstilbud` is correct Danish and has the same meaning as the proposal.
- `kontakt` in `REACTION`: "Jeg kan ikke kontakte min mor" would look like an unconscious person.
- A new use of the empty pair `SIGNS[3]`: the words for stopped breath are in the first pair, which has the same subject.
- `klør` (itches) in `HEALTH`: its form is the same as `klor` (chlorine), which stays in `ORDINARY`. `kløe` and `kløen` are there.
- `kaster` in `HEALTH`: it matched "kaste", "kanter" and "kyster".
- `have` in `STOP`: it also means "garden".
- "Giftlinjen" in `food-poisoning`: the region does not depend on the language, so the text keeps the general "giftinformationen".
- The removal of `skud`, `op` and `liv`: a wrong mark is less bad than a danger that the app does not find.
- The infinitive in the two permission texts of `InfoPlist` stays, because the other permission texts have the same form.
- "Som for forrådet" in `Checklists`: the English text names the same reminder period as for the supplies, so "Hvad angår" is wrong.

A copy of the match rules in Python tested the new words with `sentences.json` and 27 more sentences. The Rust tests did not run.

## Findings

"Accepted with different words" means that the problem was corrected, but the sentence is not the same as the proposal.
The second model wrote the text of the problems.

### Immediate guides

| Text | Severity | Problem that the model reported | Resolution |
| --- | --- | --- | --- |
| after-drowning | high | The Danish makes uncertainty alone a possible trigger for resuscitation, even if the person responds. The source requires unresponsiveness in both cases. | Accepted with different words. |
| after-drowning | medium | All six occurrences of “after a dive” are narrowed to a headfirst dive, potentially excluding other diving incidents from the neck precautions. | Accepted. The proposed words are in the text. |
| Unresponsive but breathing normally | medium | “Trauma” is translated as an accident rather than a physical injury, changing the condition for supporting the head and neck. | Accepted. The proposed words are in the text. |
| Responsive and breathing normally | medium | “Give den nye besked” is unclear and fails to specify that the operator must be informed of the deterioration. | Accepted with different words. |
| Adult. Alone, unable to call | low | The question lacks the subject after “kan”, making the three conditions grammatically unclear. | Accepted. The proposed words are in the text. |
| Child or baby on their back | low | “Efter hver” is grammatically incorrect with a cardinal number of compressions. | Accepted with different words. |
| after-strangulation – If someone pressed | low | “Hændelser, der er længe siden” is grammatically incorrect. | Accepted. The proposed words are in the text. |
| after-strangulation – Call emergency services now for danger | high | “Hængende ansigt” does not clearly identify facial droop as a stroke warning sign. | Accepted with different words. |
| after-strangulation – Approach only if safe | high | “Ulykkesskade” narrows trauma to accidental injury, potentially excluding injuries caused by assault. Both occurrences are affected. | Accepted. The proposed words are in the text. |
| after-strangulation – Tell the doctor | high | The Danish makes the patient responsible for learning when to seek help, whereas the trusted adult must learn this. | Accepted with different words. |
| allergic-reaction – If they respond poorly or not at all, but breathe normally and have no | medium | “Vågen” includes people who are awake but poorly responsive, making the positioning instructions overlap. | Accepted with different words. |
| amputation – Only for a completely detached part | medium | “Luk den ind i” does not clearly instruct the reader to seal the waterproof packaging. | Accepted with different words. |
| amputation – Help an alert person | medium | “Vågen” loses the distinction between an alert person and someone who is awake but drowsy or poorly responsive. | Accepted with different words. |
| avalanche – When the probe finds the person | medium | “Skift om muligt til at grave” means switch to digging, losing the instruction to take turns. | Accepted with different words. |
| battery-fire – If trapped | medium | “Stykker” alone does not convey debris and leaves the exposure hazard unclear. | Accepted with different words. |
| battery-warning – Stop use | medium | “Stikkontakt” omits the restriction to a wall socket. | Accepted with different words. |
| bear-encounter – If the bear notices you | high | The Danish prohibits approaching to guess the species but does not independently prohibit guessing. | Accepted with different words. |
| bear-encounter – If a bear attacks you in your tent | low | “Det” has the wrong grammatical gender for “bjørnespray”. | Accepted. The proposed words are in the text. |
| bus-emergency | medium | “Fastklemte” limits trapped people to those physically pinned, excluding passengers trapped by blocked exits. | Accepted with different words. |
| cable-car | medium | “Sid stille” instructs passengers to sit, although they may be standing in a cabin. | Accepted. The proposed words are in the text. |
| camping-carbon-monoxide | high | “Hytter” means cottages or huts and omits boat cabins from the warning. | Accepted with different words. |
| camping-carbon-monoxide | high | Checking that connections are secure is replaced with an instruction to tighten them before every use. | Accepted with different words. |
| car-in-flood | high | “Løsne selen” can mean loosening the belt without releasing the buckle. All three escape instructions require unbuckling. | Accepted with different words. |
| carbon-monoxide — From safety call | high | “Sløv” narrows reduced responsiveness to lethargy and may exclude an unconscious person who is breathing normally. | Accepted with different words. |
| chemical-decontamination — Wear gloves and a mask | medium | “I to poser” can mean dividing the materials between two bags. It does not specify double-bagging. | Accepted. The proposed words are in the text. |
| chemical-exposure — Dry yourself | medium | The instruction to double-bag used wipes and towels loses the requirement to put one bag inside another. | Accepted with different words. |
| chemical-indoors — For an indoor chlorine | medium | “Som det er sikkert muligt” is grammatically unclear and can mean “as is certainly possible”, obscuring the safety limit for both gases. | Accepted. The proposed words are in the text. |
| chemical-release — Take your phone | medium | “Som det er sikkert muligt” obscures the safety limit for choosing a higher or lower floor. | Accepted. The proposed words are in the text. |
| child-abducted — From safety call | medium | “Udrejse” restricts travel risks to leaving the country, excluding travel within Denmark. | Accepted with different words. |
| child-abducted — Describe the child’s appearance | low | “Oplys fulde navn” lacks the determiner required by the definite adjective form. | Accepted. The proposed words are in the text. |
| If the blows do not help and the person is conscious | medium | “Træk hårdt” conveys force but loses the sudden movement required by “pull sharply”. | Accepted with different words. |
| If the infant is conscious but cannot cough well | medium | “Hårde slag” emphasises force but omits the short, sharp nature of the blows. | Accepted with different words. |
| If blows do not help and the infant is still conscious | high | “Hårde tryk” suggests hard pressure and loses the distinction between sharp thrusts and sustained pressure. | Accepted with different words. |
| If the choking infant loses consciousness | medium | “Må du kun” makes adjusting the head and chin sound like a permitted action rather than a required step. | Accepted with different words. |
| If unresponsive, make sure | medium | “Hovedspring” narrows “a dive” to a headfirst jump, excluding other diving incidents. | Accepted with different words. |
| Give rescue breaths only if | medium | “For hver” expresses a ratio but loses the explicit instruction to give breaths after the compressions. | Accepted with different words. |
| Give rescue breaths only if | medium | “Hovedspring” narrows “a dive” to a headfirst jump. | Accepted with different words. |
| If you are not trained in CPR for children | medium | Both compression-to-breath ratios lose the explicit instruction to give breaths after the compressions. | Accepted with different words. |
| Gasping or irregular breaths alone are not signs of life. Look for clear signs | high | “Kun give indblæsninger ved sikre livstegn” can mean that breaths may be given only when signs of life are present, instead of specifying breaths without compressions in that case. | Accepted. The proposed words are in the text. |
| dam-failure: You are downstream | medium | “Neden for” indicates a lower position but does not clearly specify downstream. | Accepted. The proposed words are in the text. |
| debris-flow: If the flow is hitting | medium | “Køkkenbord” restricts the available counter to a kitchen counter. | Accepted. The proposed words are in the text. |
| debris-flow: A growing roar | medium | The warning omits that the water level is in a stream. | Accepted. The proposed words are in the text. |
| difficulty-breathing: Make sure it is safe | high | “Ved hvert åndedrag” adds a requirement that the child grunt with every breath before calling an ambulance. | Accepted with different words. |
| difficulty-breathing: Only for a choking adult | high | “Hoster kraftigt” changes the stopping criterion from effective coughing to forceful coughing. | Accepted. The proposed words are in the text. |
| difficulty-breathing: Only for a choking infant | high | “Hårde tryk” conveys force but loses the sharp, sudden nature of chest thrusts. | Accepted with different words. |
| difficulty-breathing: Only for a choking infant | high | “Hoster kraftigt” replaces effective coughing with forceful coughing in the stopping instruction. | Accepted. The proposed words are in the text. |
| drifting-ice — If the ice has broken away | medium | Asks for the total group size instead of the number of people accompanying the caller. | Accepted with different words. |
| drowning-symptoms — Call emergency services now for severe trouble breathing | medium | Omits that the instructions must come from the dispatcher. | Accepted with different words. |
| drowning-symptoms — Call emergency services now for severe breathlessness | medium | Omits that the instructions must come from the dispatcher. | Accepted with different words. |
| drowning-symptoms — Only a brief cough | low | Incorrect grammatical gender in “ingen besvær”. | Accepted. The proposed words are in the text. |
| earthquake — In bed or helping someone in bed | low | The Danish heading lacks a subject for the second clause. | Accepted with different words. |
| earthquake — Wheelchair or walker | medium | “Rollator” excludes walking frames without wheels. | Accepted. The proposed words are in the text. |
| earthquake — Using a wheelchair or walker? | medium | Excludes users of walking frames without wheels despite the explicit conditional instruction about wheels. | Accepted. The proposed words are in the text. |
| earthquake — If able to crawl | medium | Adds an instruction to sit down beside the interior wall. | Accepted with different words. |
| electric-shock — For an electrical burn | medium | “Vågen” means awake and does not fully preserve the requirement that the person be alert. | Accepted with different words. |
| electrical-fire — If outside, stay out. If trapped, keep the door shut. Call emergency ser | high | Narrows the prohibition on switching off mains during a storm to thunderstorms only. | Accepted with different words. |
| electrical-fire — For immediate danger | high | Narrows the warning to stay back during storms to thunderstorms only. | Accepted. The proposed words are in the text. |
| electricity-water — Stay out of water | high | Narrows the warning to stay away during storms to thunderstorms only. | Accepted. The proposed words are in the text. |
| electricity-water — Appliance in a bath? | high | Narrows the warning to stay away during storms to thunderstorms only. | Accepted. The proposed words are in the text. |
| electricity-water — Switch off only at a dry | high | Narrows the warning to stay away during a storm to thunderstorms only. | Accepted. The proposed words are in the text. |
| embedded-object — Eye: do not press | medium | “På den anden side af såret” does not specify that circulation and sensation must be checked farther from the body than the wound. | Accepted. The proposed words are in the text. |
| evacuate-or-shelter — In a tsunami zone | low | “Inde i land” is grammatically incorrect for a location inland. | Accepted with different words. |
| Press firmly on severe bleeding | high | “Lig stille” implies lying down, which could require dangerous movement. The source only says to keep still. | Accepted. The proposed words are in the text. |
| While you wait | high | “Ligge stille” implies a lying position that the source does not require. | Accepted. The proposed words are in the text. |
| Report threats to take the child | medium | “Vold mod barnet” narrows child abuse to violence and may exclude other forms of abuse. | Accepted. The proposed words are in the text. |
| Report the child’s usual country | medium | “Rejseforbud” means travel bans and excludes lesser travel restrictions. | Accepted with different words. |
| Stay off the ice and out of the water | medium | “Også for et kæledyrs skyld” can mean staying away for the pet’s benefit. It does not clearly prohibit going onto the ice or into the water to rescue a pet. | Accepted with different words. |
| On land, check for a response | low | The question “Er du alene, kan ikke ringe, og kommer der ingen?” lacks the subject in the second clause. | Accepted. The proposed words are in the text. |
| In a canyon or camp | medium | “Længere oppe” does not specify upstream and can be understood as higher up the slope. | Accepted. The proposed words are in the text. |
| forced-crime / When safe and in private | medium | “Alene” requires being alone, whereas privacy allows a trusted person to be present. “En, der er sikker” can mean someone who is certain. | Accepted with different words. |
| forced-crime / You should have access | medium | “Erstatning for rejsedokumenter” can mean financial compensation instead of replacement documents. | Accepted with different words. |
| forced-crime / Before leaving | medium | “Tænk på sporing” weakens the instruction to make a plan for tracking. | Accepted with different words. |
| forced-crime / Before leaving | medium | “Slukkeknappen” identifies a button instead of the on-screen power slider, which may prevent users from finding the setting. | Accepted with different words. |
| forced-marriage / For threats over family honour | medium | “Trusler om familiens ære” obscures that family honour is the motive for the threats. | Accepted with different words. |
| forced-marriage / In immediate danger | high | “Diskret” does not ensure that accompanying people cannot overhear the conversation. | Accepted with different words. |
| forced-marriage / If travel is unavoidable | medium | “Et billede” omits that the photograph should be of the person travelling. | Accepted with different words. |
| forced-marriage / If already married | medium | Adds residence applications to the instruction about sponsoring a spouse’s visa. | Accepted with different words. |
| forced-travel / If forced to travel | medium | “Rejse til et ægteskab” is unclear about travelling for the purpose of getting married. | Accepted. The proposed words are in the text. |
| forced-travel / In danger | high | “Diskret” does not preserve the requirement to speak in private. | Accepted with different words. |
| forced-travel / If still at home | high | “Advare” means warn and may be understood as allowing other forms of disclosure to family or community members. | Accepted with different words. |
| forced-unlock / Protect yourself first | medium | “Adgangskoden” can mean an account password. The source specifically refers to the iPhone unlock passcode. | Accepted with different words. |
| frozen-or-unresponsive / Approach only if safe | high | “Gispen” and “hiven efter vejret” both describe gasping, leaving rapid panting insufficiently distinguished as abnormal breathing. | Accepted with different words. |
| frozen-or-unresponsive / Only for the emergency signs | high | The repeated warning also fails to distinguish panting from gasping. | Accepted with different words. |
| gas-smell / Even with a faint smell | high | “Dreje på” restricts the prohibition to turning controls, leaving push buttons and electronic controls uncovered. | Accepted with different words. |
| hazardous-spill | medium | “Injuries” becomes “injured people”, losing the instruction to describe the injuries. | Accepted with different words. |
| head-injury | medium | “They must not drive” is narrowed to driving a car, excluding other motor vehicles. | Accepted with different words. |
| head-injury | medium | Both references to driving are narrowed to driving a car, excluding other motor vehicles. | Accepted with different words. |
| heart-attack | medium | “Neck” is narrowed to the back of the neck, potentially excluding pain radiating to the throat or front of the neck. | Accepted. The proposed words are in the text. |
| heart-attack | medium | “The person must not drive” is narrowed to driving a car, excluding other motor vehicles. | Accepted with different words. |
| hostage-witness | medium | “Vehicle” is narrowed to “car”, potentially excluding other types of getaway vehicles. | Accepted. The proposed words are in the text. |
| hypothermia · No response? | medium | “Druknede” can imply that the drowning casualties are already dead. | Accepted with different words. |
| hypothermia · Unresponsive with no normal breathing | high | “Ikke er druknet” can include a surviving drowning casualty, making the compression-only instruction applicable to the wrong group. | Accepted with different words. |
| hypothermia · Unresponsive with no normal breathing | medium | “Hvis du kan ved børn og druknede” is unclear and can imply that the drowning casualties are dead. | Accepted with different words. |
| hypothermia · During CPR use the AED | high | “Elektroder til voksne under {weight} kg” can be read as pads intended for adults weighing less than the threshold. The weight limit applies to the patient. | Accepted with different words. |
| ice-self-rescue · If you cannot get out | low | The adjective needs plural agreement with “mund og næse”. | Accepted. The proposed words are in the text. |
| industrial-incident · If told to shelter | low | “I” switches to plural address despite the required singular du-form. | Accepted. The proposed words are in the text. |
| insect-sting · Sudden belly pain | high | “Mathed” means weakness or fatigue and loses the specific warning sign of feeling about to faint. | Accepted. The proposed words are in the text. |
| internal-bleeding · After a blow | medium | “Trafikulykke” restricts the broader term “crash” to traffic accidents. | Accepted with different words. |
| internal-bleeding · Tell the dispatcher | medium | “Saltvand” can mean ordinary salt water or seawater and does not clearly identify medical saline. | Accepted with different words. |
| internal-bleeding · After a crash | high | “Trafikulykke” narrows the movement restriction to traffic accidents and can exclude other crashes. | Accepted with different words. |
| intruder-at-home / In the call | medium | “Beskrive det” refers to the vehicle and does not clearly include the intruder. | Accepted with different words. |
| kidnapped / Without drawing attention | medium | “Læg mærke til” means notice, losing the instruction to remember the details. | Accepted with different words. |
| leave-now / Meet in a safe place | low | “Mødes” is not the correct imperative form here. | Accepted. The proposed words are in the text. |
| lightning / Someone struck? | medium | “Strøm” means electric current, not electric charge. | Accepted with different words. |
| lightning / If safe, return to land | medium | “Uden en kahyt” excludes boats that have a cabin that cannot be accessed. | Accepted with different words. |
| lost-child / If it is safe, stop | medium | Asking for the name of a sign may confuse a child. The source asks them to identify a nearby landmark. | Accepted with different words. |
| lost-child-outdoors / If you feel cold | high | “Lyn jakken op” can mean unzip the jacket, reversing the intended action. | Accepted with different words. |
| low-blood-sugar — If the person is not awake | low | Changes “or” to “and”, requiring both items to be reported. | Accepted with different words. |
| man-overboard — If safe, return | medium | “Nedstrøms fra” is incomplete and makes the direction of approach unclear. | Accepted with different words. |
| marine-injury — Do not touch spines | high | Omits stings around the throat from the indications for urgent medical help. | Accepted with different words. |
| marine-injury — CPR already in progress | high | The stopping limit refers to the number of breaths rather than attempts, which could delay chest compressions after unsuccessful attempts. Applies to all three Danish versions. | Accepted. The proposed words are in the text. |
| marine-injury — CPR already in progress | medium | Both instructions to leave specifically to make a call become generic instructions to go for help. Applies to all three Danish versions. | Accepted with different words. |
| marine-sting — Australia only | medium | “Hjertebanken” means palpitations and does not necessarily indicate the rapid heartbeat specified in the source. | Accepted. The proposed words are in the text. |
| maternal-emergency — During pregnancy and for | low | Incorrect comma placement in “efter, at”. | Accepted with different words. |
| maternal-emergency — During pregnancy, get help | medium | “Klumper” omits that the lumps are blood clots. | Accepted with different words. |
| medical-devices-without-power — If life depends on the device | medium | Narrows the agreed backup plan to a backup power plan, potentially excluding other arrangements for continued care. | Accepted. The proposed words are in the text. |
| medical-devices-without-power — Never use contaminated water | medium | “Livsvigtig behandling” narrows essential care to life-saving treatment. | Accepted with different words. |
| missing-child — Tell the police immediately | low | Incorrect comma placement in the final sentence. | Accepted. The proposed words are in the text. |
| missing-vulnerable-adult — Tell police about unusual behaviour | low | “Oplys fulde navn” lacks a possessive or definite determiner. | Accepted. The proposed words are in the text. |
| missing-vulnerable-adult — Describe the person | medium | The Danish can mean giving contact details to relatives and friends instead of giving their contact details to the police. | Accepted. The proposed words are in the text. |
| missing-vulnerable-adult — Call the person | medium | The Danish says to record which places you asked, losing the instruction to record places searched. | Accepted. The proposed words are in the text. |
| person-in-water — Throw a life ring | medium | “Lean back” does not fully convey the instruction to lie back in the water. | Accepted. The proposed words are in the text. |
| pet-breathing — Call an emergency vet now | medium | The prohibition on blind probing is narrowed to fingers, leaving other objects unaddressed. | Accepted with different words. |
| pet-breathing — Call an emergency vet now | high | The negated “enten … eller” construction is ambiguous about whether both signs must be unconfirmed before starting compressions. | Accepted. The proposed words are in the text. |
| pet-breathing — Only for choking on an object | medium | The prohibition on blind probing is narrowed to fingers. | Accepted with different words. |
| pet-breathing — Only for choking on an object | high | The negated “enten … eller” construction makes the condition for starting CPR ambiguous. | Accepted. The proposed words are in the text. |
| pet-heat — Suspect heatstroke? | medium | Heavy panting is rendered as breathing that must be heavy, rapid and shallow, adding conditions for recognizing the symptom. | Accepted with different words. |
| pet-heat — Do not put the animal | medium | Shallow breathing is added as an independent symptom, and the specific reference to panting is lost. | Accepted with different words. |
| If a child may have swallowed | medium | “Throat” is narrowed to the oesophagus. | Accepted. The proposed words are in the text. |
| If fire or another immediate danger | medium | “Den akutte udgang” is not a Danish term for an emergency exit and makes the navigation instruction unclear. | Accepted. The proposed words are in the text. |
| If safe inside | medium | “Den akutte udgang” makes the reference to the emergency exit procedure unclear. | Accepted with different words. |
| If you were outside | high | “Overtøjet” means outdoor clothing and may exclude the outermost layer of clothing worn without a coat. | Accepted. The proposed words are in the text. |
| Take potassium iodide | medium | “Mad til spædbørn” refers to food rather than feeding infants, potentially excluding breastfeeding instructions. | Accepted. The proposed words are in the text. |
| Do not start recording | medium | “Højttalermeddelelse” implies a loudspeaker announcement. The source only says both participants hear a spoken notification. | Accepted with different words. |
| Hold an infant under | high | The Danish wording can make uncertainty about breathing an independent trigger for CPR, even if the infant responds. | Accepted with different words. |
| If an injured person does not respond | high | “I én samlet bevægelse” describes a single movement but loses the requirement to roll the body as a unit. | Accepted with different words. |
| If the airway of an injured person | high | “I én samlet bevægelse” does not explicitly convey that the body must turn as a unit. | Accepted with different words. |
| Stay until help arrives | high | The Danish wording can make uncertainty about breathing alone sufficient to start CPR, losing the requirement that the person must also remain unresponsive. | Accepted with different words. |
| river-rescue · Shout to the person | high | “Nedad” suggests pointing the feet downwards, contrary to keeping them raised and pointing downstream. | Accepted with different words. |
| river-rescue · If they go under | medium | “Det vigtigste” expresses importance but loses the explicit instruction to open the airway first. | Accepted. The proposed words are in the text. |
| road-breakdown · A breakdown | medium | “Motorstop” limits breakdowns to engine stoppages, excluding other vehicle failures. | Accepted. The proposed words are in the text. |
| road-crash · Stay clear of traffic | high | “Strømførende dele” restricts the warning to live parts, whereas the source warns against all exposed electrical parts. | Accepted. The proposed words are in the text. |
| road-tunnel · Follow the signs | medium | “Følg … kontrolcentralen” does not clearly convey following the control centre’s instructions. | Accepted with different words. |
| road-tunnel · Breakdown or queue | medium | “Motorstop” excludes breakdowns other than engine stoppages. | Accepted. The proposed words are in the text. |
| road-tunnel · For a breakdown without fire | medium | “Motorstop” narrows the condition for taking emergency precautions to engine stoppages. | Accepted with different words. |
| seizure · Note the start time. Call an ambulance | high | “Krampeanfald” excludes non-convulsive seizures from the immediate ambulance criteria. | Accepted with different words. |
| seizure · Seizure in water | high | The heading restricts the water rescue guidance to convulsive seizures. | Accepted. The proposed words are in the text. |
| seizure · Note the start time. Call the emergency number | high | “Krampeanfaldet” restricts the duration threshold to convulsive seizures. | Accepted. The proposed words are in the text. |
| seizure · Call the emergency number at once | high | “Krampeanfald” narrows the first-seizure and repeated-seizure emergency criteria to convulsive seizures. | Accepted with different words. |
| seizure · After immersion | high | “Har været under vand” requires submersion, whereas immersion also includes being in water without going completely under. | Accepted with different words. |
| seizure · After immersion | high | “Efter krampeanfaldet” narrows the instruction to check responsiveness to convulsive seizures. | Accepted with different words. |
| seizure · After the seizure, if breathing normally | high | “Efter krampeanfaldet” excludes non-convulsive seizures from the airway and positioning guidance. | Accepted. The proposed words are in the text. |
| seizure · If the person is in a wheelchair | medium | “Under krampeanfaldet” restricts the instruction not to move the person to convulsive seizures. | Accepted. The proposed words are in the text. |
| seizure · If drowning is possible | high | “Krampeanfaldet” loses the distinction between the seizure and the convulsions, which the source uses for different rescue decisions. | Accepted. The proposed words are in the text. |
| sepsis – Suspect sepsis | high | “Does not fade” becomes “does not disappear”, which can exclude a rash that only partially fades. | Accepted with different words. |
| sepsis – Under {age} years | high | “Not feeding” is narrowed to unwillingness to feed, excluding a child unable to feed. | Accepted. The proposed words are in the text. |
| sepsis – Under {age} years | medium | “Shivering” is restricted to shivering from cold. | Accepted with different words. |
| severe-bleeding – Do not press on an eye | medium | “Saline” becomes generic salt water, which can be understood as seawater. | Accepted with different words. |
| severe-bleeding – If an ordinary wound bleeds again | high | “Spine” becomes “back”, which can exclude an injury to the cervical spine. | Accepted with different words. |
| severe-bleeding – Watch response and breathing | medium | “Spine” becomes “back”, making the instruction to maintain spinal alignment less precise. | Accepted with different words. |
| sexual-exploitation – Seek help in private | medium | “In private” becomes “when you are alone”, adding a condition that can discourage seeking help with a trusted person present. | Accepted with different words. |
| sexual-exploitation – When safe and in private | medium | The translation adds a requirement to be alone when planning. | Accepted with different words. |
| sexual-exploitation – Before leaving | medium | The power slider becomes a button, and the description identifying the findability option is lost. | Accepted with different words. |
| snow-squall | medium | “Snebyger” means ordinary snow showers and loses the sudden intensity of a snow squall. | Accepted with different words. |
| spine-injury | medium | “Tving den ikke lige” is ambiguous and does not clearly say not to force the neck straight. | Accepted with different words. |
| Plan or firefighters say to stay | low | “Siger bliv” is grammatically incomplete without direct-speech punctuation or a subordinate clause. | Accepted with different words. |
| Once outside, call the emergency number yourself. | low | “Mødes” is incorrectly used as an imperative. | Accepted with different words. |
| stranded-injury — Protect the person | medium | “Without disturbing an injury” becomes “without touching an injury”, which does not cover harmful movement. | Accepted with different words. |
| stroke — One sudden sign | low | “Stroke” has the wrong grammatical gender. | Accepted. The proposed words are in the text. |
| submerged-person — If the person surfaces | high | “Er oppe” can mean resurfaced rather than out of the water, making the timing of the assessment unclear. | Accepted. The proposed words are in the text. |
| submerged-person — If the person surfaces | medium | The instruction to follow the dispatcher loses its explicit reference to the dispatcher. | Accepted. The proposed words are in the text. |
| submerged-person — If they surface | high | “Er oppe” can mean resurfaced rather than out of the water, making the timing of the assessment unclear. | Accepted. The proposed words are in the text. |
| submerged-person — If they surface | medium | The instruction to follow the dispatcher loses its explicit reference to the dispatcher. | Accepted. The proposed words are in the text. |
| sudden-confusion — Unresponsive and not breathing normally | high | “Ulykkesskade” narrows trauma to accidental injury, potentially excluding injuries caused by violence. | Accepted with different words. |
| sudden-confusion — Call an ambulance | medium | A single guide title is split into two separate guide references. | Rejected. The app has no card with this joined title. It has two cards. |
| swallowed-battery-magnet — Even if you only suspect it | low | The adjective must agree with the neuter noun “barnet”. | Accepted. The proposed words are in the text. |
| swept-away — From a safe place | medium | “Holde sig i ro” instructs the person to remain still rather than stay calm. | Accepted. The proposed words are in the text. |
| swept-downstream — Look ahead | high | “Løsne” can mean loosening the straps without unfastening them, leaving the person attached to a trapped backpack. | Accepted with different words. |
| For a tornado warning | medium | “Skypumpe” denotes a tornado, losing the warning about an approaching funnel cloud that has not yet touched down. | Accepted. The proposed words are in the text. |
| Outdoors or in a mobile home | medium | “Lægge dig ned” specifically instructs the person to lie down, whereas the source only requires getting low. | Accepted with different words. |
| Never loosen or remove a tourniquet | high | “Pakke såret” can be understood as wrapping the wound externally. Wound packing requires filling the wound. | Accepted with different words. |
| Even for a tsunami advisory | medium | “Det laveste tsunamivarsel” incorrectly equates an advisory with the lowest alert level. | Accepted with different words. |
| Near shore, get ashore | low | “Lokale krav kan være dybere” incorrectly describes requirements themselves as deeper. | Accepted. The proposed words are in the text. |
| If safe, look for an address | medium | “Butikker” restricts nearby businesses to shops, excluding other businesses useful for identifying the location. | Accepted with different words. |
| Keep a way to call for help | medium | The translation replaces the power slider with a button and omits the identifying description of the findability option. | Accepted with different words. |
| If a neck injury is possible | medium | “Hold nakken på linje” does not specify what the neck must remain aligned with, making the handling instruction unclear. | Accepted with different words. |
| Alone without a connection? | high | The Danish coordination allows uncertainty about breathing to be read as an independent reason to start CPR, without requiring unresponsiveness. This occurs in three instructions. | Accepted with different words. |
| No response and breathing abnormal or uncertain? | high | The question can make uncertainty about breathing alone sufficient to trigger CPR, even if the person responds. | Accepted with different words. |
| Only with normal breathing | high | The Danish wording can make doubt about breathing alone sufficient to turn the person over and start CPR, without requiring continued unresponsiveness. The neck alignment instruction is also incomplete. | Accepted with different words. |
| For children and teenagers | medium | “Gør jer bange” changes frightening either person to frightening both, potentially excluding a child who alone is frightened. | Accepted with different words. |
| If safe to speak | low | “Der er ikke sikkert hjemme hos mig” uses the wrong pronoun in the suggested emergency statement. | Accepted. The proposed words are in the text. |
| If safe, ask the driver | medium | “Oplyst” means lit and loses the requirement that the stopping place be well lit. | Accepted. The proposed words are in the text. |
| Tell responders if the vehicle | medium | “Elbil eller hybridbil” restricts the instruction to cars, excluding other electric or hybrid road vehicles. | Accepted with different words. |
| violence-at-home-now | low | Wrong grammatical gender for “stroke”. | Accepted. The proposed words are in the text. |
| water-seizure | high | “Krampeanfald” narrows the warning to convulsive seizures, although the source explicitly includes seizures without convulsions. | Accepted with different words. |
| water-seizure | high | The instruction to call emergency services is narrowed to convulsive seizures. | Accepted. The proposed words are in the text. |
| water-seizure | high | The prohibitions on restraint, putting objects in the mouth and mouth-to-mouth breathing are narrowed to convulsive seizures. | Accepted with different words. |
| wildfire-near-home — Only before the building catches fire (both variants) | medium | “må du” makes taking pets and the emergency kit optional rather than instructing the user to take them when both conditions are met. | Accepted. The proposed words are in the text. |
| wildfire-near-home — Building burning? Get everyone out by a safe exit now | high | “de øverste etager” restricts the no-jumping warning to the topmost floors, excluding intermediate floors above ground level. | Accepted with different words. |
| wildfire-near-home — Car burning? Stop safely | high | “de øverste etager” restricts the no-jumping warning to the topmost floors. | Accepted with different words. |
| wildfire-near-home — Use a safe, sturdy building only if safely reachable | high | “de øverste etager” restricts the no-jumping warning to the topmost floors. | Accepted with different words. |
| wildfire-trapped — Building burning? Get everyone out now by a safe exit | high | “de øverste etager” restricts the no-jumping warning to the topmost floors. | Accepted with different words. |
| wildfire-trapped — After the wildfire passes | high | “de øverste etager” restricts the no-jumping warning to the topmost floors. | Accepted with different words. |

### Region and shelter texts

| Text | Severity | Problem that the model reported | Resolution |
| --- | --- | --- | --- |
| Carbon monoxide can kill | high | “Bilmotor” restricts the warning to car engines, excluding other vehicle engines. | Accepted. The proposed words are in the text. |
| You can eat food | medium | “Brug lidt ad gangen” means to use a little at a time, losing the instruction to conserve supplies. | Accepted with different words. |
| You can eat food | high | “Lukkede beholdere” means closed containers, which are not necessarily sealed against contamination. | Accepted. The proposed words are in the text. |
| If the authorities tell you to leave the area | low | “Skiftetøj og sko” loses the requirement to bring a spare pair of shoes. | Accepted. The proposed words are in the text. |

### Interface text

The number is the position of the text in the input of the check.

| Text | Severity | Problem that the model reported | Resolution |
| --- | --- | --- | --- |
| 1235 | medium | The Danish says the form does not send a message, whereas the source says opening it does not send one. | Accepted. The proposed words are in the text. |
| 1271 | low | “Gennemgang overskredet” incorrectly describes the review itself as exceeded instead of its deadline. | Accepted. The proposed words are in the text. |
| 1298 | medium | “Almindelig tekst” can mean ordinary or unformatted text and does not clearly convey the privacy warning about plaintext. | Accepted. The proposed words are in the text. |
| 274 | low | “Beregn” suggests a calculation and loses the qualification that the result is an estimate. | Accepted with different words. |
| 1742 | high | The translation switches from the TV stand to the furniture beneath it, losing the instruction to secure the stand itself. | Accepted with different words. |
| 1766 | medium | “Ned over” can mean down over the beds and seats, making the removal instruction ambiguous. | Accepted with different words. |
| 1777 | low | “Med toppen i %@” is missing the word for height, making the selection threshold unclear. | Accepted. The proposed words are in the text. |
| 2388 | low | “Håndtaget” means the handle and does not identify the crank. | Accepted. The proposed words are in the text. |
| 2419 | medium | “Lowest weight group” replaces “lower weight group”, potentially changing the applicable category. | Accepted. The proposed words are in the text. |
| 2433 | low | “Glides fri” incorrectly uses the passive form of the intransitive verb “glide”. | Accepted. The proposed words are in the text. |
| 2478 | low | Not assuming a reply becomes not expecting a reply. | Accepted with different words. |
| 2479 | low | Sitting together does not necessarily mean sharing one seat. | Accepted with different words. |
| 2511 | medium | “Mod gulvet” means towards the floor and loses the endpoint of the movement. | Accepted. The proposed words are in the text. |
| 2702 | low | “Glides af” incorrectly uses the passive form of “glide”. | Accepted. The proposed words are in the text. |
| 2705 | medium | “Skaden fryser igen” incorrectly identifies the injury itself as what can refreeze. | Accepted. The proposed words are in the text. |
| 2708 | low | Returning the hands to the basin becomes an additional completed handwashing action. | Accepted. The proposed words are in the text. |
| 2715 | low | The dispenser remaining stationary becomes a statement that it is unused. | Accepted. The proposed words are in the text. |
| 2729 | low | Turning the hands in the lather becomes completing the handwashing. | Accepted. The proposed words are in the text. |
| 2749 | low | “Grangrene” restricts evergreen branches to spruce or fir branches. | Accepted with different words. |
| 2800 | medium | “Lukkede opholdssteder” can mean closed accommodation facilities and fails to identify enclosed camping shelters clearly. | Accepted with different words. |
| 2854 | medium | “Skorsten” means chimney, whereas the flue is the passage that carries combustion gases. | Accepted. The proposed words are in the text. |
| 2855 | medium | The translation identifies the entire chimney instead of the flue that must remain open. | Accepted with different words. |
| 2918 | medium | “Lukket” means closed and loses the requirement that the food container be sealed. | Accepted. The proposed words are in the text. |
| 2963 | low | A descriptive label becomes an instruction to shout, which the source does not specify. | Accepted. The proposed words are in the text. |
| 2996 | medium | “Tordenvejr” restricts the warning about storms to thunderstorms. | Rejected. The storm in this text is a thunderstorm. |
| 3009 | high | “Jordmasserne” means masses of earth, whereas the surrounding avalanche examples concern avalanche debris. | Accepted with different words. |
| 3037 | medium | “Vandløbet falder” can describe the stream’s gradient and does not clearly convey a falling water level. | Accepted. The proposed words are in the text. |
| 3055 | medium | “Tordenvejr” narrows the source condition from a storm to a thunderstorm. | Rejected. The storm in this text is a thunderstorm. |
| 3148 | medium | “Buildings” narrows “structures” and excludes other potentially dangerous structures. | Accepted. The proposed words are in the text. |
| 3183 | medium | “To serier … på hver side” can mean two sets on each side, doubling the signal sequence. | Accepted. The proposed words are in the text. |
| 3188 | medium | “Klart stof” can mean transparent material rather than brightly coloured signalling cloth. | Accepted with different words. |
| 3224 | high | “Kompresserne” means medical dressings. The source refers to the finger pads used to pinch the nose. | Accepted. The proposed words are in the text. |
| 3241 | medium | “Sikkert set” can mean “probably seen” and fails to convey safe observation. | Accepted with different words. |
| 3243 | medium | “Grund til at ringe” weakens the explicit requirement to make an emergency call for either symptom. | Accepted with different words. |
| 3264 | high | Changes the time of the last sighting to its location, losing one of the two required times. | Accepted with different words. |
| 3265 | medium | “Vigtige” means important and loses the urgency of reporting these details. | Accepted with different words. |
| 3270 | medium | “Søg efter opkaldet” can be understood as an instruction to look for the call itself. | Accepted with different words. |
| 3345 | medium | “Der forventes ikke et svar” says that no reply is expected, whereas the source makes no assumption about a reply. | Accepted. The proposed words are in the text. |
| 3375 | low | The adjective does not agree with the plural subject “Ekstra nøgler”. | Accepted. The proposed words are in the text. |
| 3486 | high | “Hvis der ikke er nogen” can mean that nobody is present, changing the condition for shouting for help. | Accepted. The proposed words are in the text. |
| 3545 | medium | “Bliv liggende” assumes the person is already lying down and narrows the instruction to stay down. | Accepted. The proposed words are in the text. |
| 3562 | low | “Opladningen” denotes charging rather than the remaining battery charge. | Accepted with different words. |
| 3588 | medium | “Det klare stof” can mean transparent material, losing the visibility requirement for the signalling cloth. | Accepted. The proposed words are in the text. |
| 3614 | medium | “Teltunderlag” introduces a tent groundsheet and loses the distinction between rain protection and ground protection. | Accepted with different words. |
| 3697 | high | The Danish wording can be read as using both entire hands rather than the heels of both hands for compressions. | Accepted with different words. |
| 3811 | high | “Vejrtrækningen … er usikker” describes unstable breathing and does not clearly include uncertainty on the rescuer’s part. | Accepted. The proposed words are in the text. |

### Search terms

The nine findings in the first part of the search terms are accepted. The 30 findings in the second part are about words that are
written together, for example `trækkerikkevejret`. They are rejected, because the search needs the joined form.

### Search words, search phrases and phrasebook

- Accepted: "ingen" next to "intet", "blodtab", "overdoseret", "elulykke" in the search phrases, "livet" in the pair about suicide,
  `bil` in the pair car and hit, "pille", "rengøringsmiddel" and "knapbatteri", "blodprøve", the plural forms of "barn" and "spædbarn",
  the longer forms of "trækker ikke vejret", forms of "kradse", "mand", "bedstemor har fået et slagtilfælde",
  "barn bevidstløst" and "skoldet af kogende vand".
- Rejected, because a list of words cannot hold a context: the proposals to use `ramme`, `vejret`, `bevidstheden`, `kramper`, `brænder`,
  `ryger` and `stiger` only in some sentences. The table "Search words" shows these risks.
- Rejected: to remove "småbarn", "tumling" and "puls". The English lists have the same words.
- Rejected: to correct "hjertanfald", "slagtilfæld", "krampe anfald", "genoplivnig", "asma", "kullilte" and similar phrases. They are wrong
  on purpose, because they test the search with typing errors.
- Not added: "hjertestop", "hjerteanfald", "blodprop i hjernen", "anafylaksi", "åndenød" and "vandet er gået" as danger words. The person who adds
  the language must decide this after a test of the search.
- Kept: the target guides of "stiksår", "knivstik", "knivstukket" and "barn faldet", and the phrases "kviksølv termometer" and "bedøvet drink".

### Repeat checks

| Text | Severity | Problem that the model reported | Resolution |
| --- | --- | --- | --- |
| after-drowning (all five pairs), cpr-adult | medium | “Hovedspring” restricts a dive to a headfirst dive, narrowing the neck-injury precautions. | Accepted with different words. |
| after-drowning — Responsive and breathing normally | medium | “Vågen” means awake and omits the requirement that the person be alert before asking them to support their neck. | Accepted with different words. |
| amputation — Only for a completely detached part | medium | “Revet helt af” specifies tearing and can exclude a part completely severed by cutting. | Accepted with different words. |
| avalanche | low | “Skiftes” is an infinitive used incorrectly as an imperative. | Accepted with different words. |
| battery-fire — If trapped, gather in a room | medium | “Flyvende stykker” restricts the medical-help instruction to flying debris, while the source covers debris generally. | Accepted with different words. |
| chemical-indoors | medium | “Søge ind” means to go inside and does not clearly instruct someone already trapped indoors to take shelter. | Accepted. The proposed words are in the text. |
| electric-shock | medium | The requirement that bottled water also be cool is lost. | Accepted with different words. |
| embedded-object — Eye: do not press | low | Duplicate comma after “kroppen”. | Accepted. The proposed words are in the text. |
| family-abduction — Report threats to take the child | medium | Last known location and time become the last visual sighting, excluding other known location information. | Accepted with different words. |
| forced-crime — When safe and in private | medium | Privacy is narrowed to protection against being overheard, omitting the possibility of being watched. | Accepted with different words. |
| forced-marriage — In immediate danger | medium | “Advar ikke familien” means do not warn the family and can be understood as allowing disclosure of the plan. | Accepted. The proposed words are in the text. |
| forced-travel — In danger | medium | “Advare” means warn, which does not clearly prohibit informing the travel companions. | Accepted with different words. |
| gas-smell | high | The Danish sentence can be read as an instruction to go outside promptly to look for the leak, reversing the intended warning. | Accepted with different words. |
| head-injury — Until recovered | medium | The translation switches from the injured person to the reader, making it unclear who must avoid driving and stay home. | Accepted with different words. |
| intruder-at-home | low | The Danish instruction requires describing both the intruder and the vehicle even when only one was seen. | Accepted with different words. |
| marine-injury (CPR, all three versions) | high | “Dække munden” can mean blocking the child's mouth. The rescuer must cover it with their own mouth for rescue breaths. | Accepted. The proposed words are in the text. |
| marine-injury (CPR, all three versions) | medium | “Ret på luftvejenes stilling” is unclear about how to adjust the airway. | Accepted. The proposed words are in the text. |
| sexual-coercion | medium | “En støtteorganisation for seksuelle overgreb” can be understood as an organisation supporting sexual assault. The intended beneficiaries are missing. | Accepted with different words. |
| sexual-exploitation (Seek help in private) | medium | Privacy is narrowed to protection against being overheard, omitting the risk of being watched. | Accepted. The proposed words are in the text. |
| sexual-exploitation (In private, contact) | medium | “En støtteorganisation for seksuelle overgreb eller menneskehandel” can imply support for the offences themselves. | Accepted. The proposed words are in the text. |
| sexual-exploitation (When safe and in private) | medium | Being out of earshot does not ensure privacy while making a safety plan. | Accepted. The proposed words are in the text. |
| No more wood goes in | medium | “Brænder ud” means the fire goes out completely, while the source says it burns down. | Accepted with different words. |
| The pads stay below the bridge | medium | “Fingerspidserne” means fingertips and loses the specific instruction to use the finger pads. | Accepted with different words. |
| The first pin marks the last sighting | low | “Markerer, da” is grammatically incorrect here. | Accepted with different words. |
| Rain and ground cover | medium | “Beskyttelse mod jorden” is unclear and fails to convey the use of ground cover. | Accepted. The proposed words are in the text. |
| after-drowning (all five pairs) | medium | “Hovedspring” restricts the neck injury precautions to headfirst dives, excluding other dives. | Accepted with different words. |
| after-drowning (pairs 2–4) | high | The Danish wording makes uncertainty about breathing subject to confirmed unresponsiveness. The source also covers uncertainty about the overall assessment. | Accepted. The proposed words are in the text. |
| battery-fire (Stay well away) | high | “Hjælp ... udenfor” can mean helping someone get outside, potentially contradicting the prohibition on re-entry. The source specifies helping someone who is already outside. | Accepted with different words. |
| battery-fire (If trapped) | medium | “Flyvende” adds a restriction absent from the source, potentially excluding exposure to stationary debris. | Accepted with different words. |
| chemical-indoors | medium | “Må du kun åbne” expresses permission and a restriction but loses the instruction to open windows and doors when safe. | Accepted. The proposed words are in the text. |
| cpr-adult | high | The independent condition “or if you are in doubt” is narrowed to difficulty assessing breathing in a person already confirmed unresponsive. | Accepted. The proposed words are in the text. |
| family-abduction | low | “Oplys ... nyt billede” is grammatically incorrect and fails to clearly instruct the user to provide a recent photograph. | Accepted with different words. |
| gas-smell | low | The prohibition on delaying evacuation to search for a leak becomes an unconditional prohibition on searching for it. | Accepted with different words. |
| hypothermia | medium | “Rygskade” means back injury and may exclude a neck injury that is covered by “spinal injury”. | Accepted with different words. |
| pet-breathing | medium | “Uden nogen luftstrøm” appears to describe the object rather than the complete absence of airflow through the animal’s airway. | Accepted with different words. |
| pet-breathing | low | “Stop” omits which actions to stop and could be understood as stopping all assistance. | Accepted with different words. |
| seizure | low | “Ring efter en ambulance nu ved et barn” is grammatically incorrect in this context. | Accepted with different words. |
| seizure | low | The compound “mund til mund-indblæsninger” is missing hyphens. | Accepted with different words. |
| smoke-inhalation | medium | “Lad brystet hæve sig helt” does not clearly convey complete chest recoil between compressions and can be confused with chest rise during rescue breaths. | Accepted with different words. |
| smoke-inhalation (both pairs) | medium | “Seizures” is narrowed to convulsive seizures, excluding seizures without convulsions. | Accepted. The proposed words are in the text. |
| sudden-confusion | medium | The single referenced guide is incorrectly split into two separate guide titles. | Rejected. The app has no card with this joined title. |
| tornado | medium | A funnel cloud is incorrectly equated with a tornado. A funnel cloud need not reach the ground. | Accepted. The proposed words are in the text. |
| tourniquet | medium | The translation adds a specific packing material that the source does not require. | Rejected. "Tamponere" alone is not clear to all readers, so the text also says to fill the wound with gauze or other clean cloth. |
| unresponsive (If a neck injury is possible) | medium | “Airway care” is narrowed to opening the airway, excluding other interventions to keep it clear. | Accepted with different words. |
| unsafe-at-home-child (If safe to speak) | medium | “Sig adressen og lejligheden” does not clearly instruct the child to identify the apartment. | Accepted with different words. |
| wildfire-near-home (Building burning?) | medium | “Spot fires” is translated as small ignitions, losing the distinction between separate fires and the main fire. The subsequent inspection is also restricted to small ignitions. | Accepted with different words. |
| wildfire-trapped (After the wildfire passes) | medium | “Spot fires” loses the distinction between separate fires and the main fire. | Accepted with different words. |
| app.shelter (Carbon monoxide can kill) | high | The prohibition on going outside for a generator is narrowed to going outside to operate one, potentially allowing retrieval. | Accepted. The proposed words are in the text. |
| The first pin marks the last sighting. | medium | The translation adds that the missing person is a child, which the source does not specify. | Accepted. The proposed words are in the text. |
| after-drowning | high | “Hovedspring” restricts the neck precaution to headfirst dives. | Accepted with different words. |
| battery-fire (Stay well away) | medium | “Stumper eller vragdele” loses the distinction that the debris is flying. | Accepted. The proposed words are in the text. |
| battery-warning (Fire in your home) | medium | “Stumper eller vragdele” omits “flying”. | Accepted. The proposed words are in the text. |
| battery-warning (Stop use) | medium | “Stumper eller vragdele” omits “flying”. | Accepted. The proposed words are in the text. |
| family-abduction | medium | “Et nyt billede” can mean a newly taken photo rather than an existing recent photo. | Accepted with different words. |
| tourniquet | medium | Adds instructions to use gauze or other clean cloth, which the source does not specify. | Rejected. "Tamponere" alone is not clear to all readers, so the text also says to fill the wound with gauze or other clean cloth. |
| wildfire-near-home | medium | “Spredte brande” means scattered fires and loses the specific meaning of spot fires caused by airborne embers. | Accepted with different words. |
| wildfire-trapped (In a safe building) | medium | “Spredte brande” loses the specific meaning of spot fires caused by airborne embers. | Accepted with different words. |
| wildfire-trapped (After the wildfire passes) | medium | “Spredte brande” loses the specific meaning of spot fires caused by airborne embers. | Accepted with different words. |
| after-drowning — Check safety | low | The instruction to speak gently is missing. | Accepted. The proposed words are in the text. |
| cpr-adult — If unresponsive | medium | The negative question can suggest that someone is expected to come, making the condition for leaving to call unclear. | Accepted with different words. |
| wildfire-near-home — Building burning? | medium | The Danish makes sheltering in a room optional, whereas the source makes having a window optional. | Accepted with different words. |
| wildfire-trapped — In a safe building | medium | The opening condition becomes an instruction to gather everyone in a safe building, potentially implying that they should move to one. | Accepted. The proposed words are in the text. |

### Findings of the update

| Text | Check | Severity | Problem | Resolution |
| --- | --- | --- | --- | --- |
| botulism ?1 | New or changed immediate guide | low | “Syltede” narrows preserved fish to pickled fish. | Accepted. The proposed words are in the text. |
| botulism /terms | New or changed immediate guide | low | Incorrect adjective agreement with the mass noun “konserves”. | Rejected. "Konserves" can also be a plural in Danish. The guides use the plural. |
| botulism /steps/4/text | New or changed immediate guide | low | Incorrect plural agreement with “konserves”. | Rejected. "Konserves" can also be a plural in Danish. The guides use the plural. |
| wild-food /steps/0/text | New or changed immediate guide | medium | “Giftinformationen” does not identify Denmark’s poison advice service, Giftlinjen. | Rejected. The language does not depend on the region, so the text uses the general "giftinformationen". See "Open points". |
| battery-warning ?11 | New or changed immediate guide | low | Omits that the melting and sizzling occur where the batteries charge. | Accepted with different words. |
| battery-warning ?13 | New or changed immediate guide | low | “Om natten” means at night and loses the duration implied by overnight. | Accepted with different words. |
| battery-warning /steps/0/text | New or changed immediate guide | medium | The bare-hand warning extends to any device because the damage qualifiers apply only to the battery in Danish. | Accepted. The proposed words are in the text. |
| forced-unlock ?9 | New or changed immediate guide | medium | “Fik mig til” loses the coercion, and “åbne” does not clearly mean unlock. | Accepted. The proposed words are in the text. |
| forced-unlock /steps/3/text | New or changed immediate guide | medium | “Afslørede konti” suggests accounts whose existence was revealed rather than accounts exposed to unauthorized access. | Accepted with different words. |
| forced-unlock /steps/6/text | New or changed immediate guide | medium | Incorrect Danish iPhone settings terminology and an untranslated action label make the control difficult to locate. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| forced-unlock /steps/9/text | New or changed immediate guide | medium | “Kontaktoplysningerne” means contact details, whereas recovery contacts are people designated to help recover an account. | Rejected. The English text is about numbers and addresses for recovery, not about persons. |
| spare-phone /steps/0/text | Prohibition | medium | “Dækning” means network coverage, which does not guarantee that the phone has working mobile service. | Accepted with different words. |
| spare-phone /steps/3/text | Prohibition | medium | Checking coverage alone does not verify that mobile service works. | Accepted with different words. |
| mercury-spill /steps/0/text | Prohibition | medium | The translation says to stop systems that circulate air, which can include ventilation bringing in fresh air. The source specifies recirculation. | Accepted with different words. |
| tourniquet /steps/3/text | Prohibition | medium | The translation adds permission to pack the wound with gauze or other clean fabric. The source does not specify materials. | Rejected. It is the same finding as in the repeat checks. "Tamponere" alone is not clear to all readers. |
| camp-hygiene /steps/1/text | Prohibition | medium | “Spiseredskaber” restricts the prohibition to eating utensils, excluding food preparation utensils. | Accepted with different words. |
| child-blackmail /steps/5/text | Prohibition | low | “Kan du hjælpe” makes the instruction to help optional. | Accepted with different words. |
| child-blackmail /steps/5/speech | Prohibition | low | “Kan du hjælpe” makes the instruction to help optional. | Accepted with different words. |
| cook-without-power /steps/3/text | Prohibition | high | “Damp” means vapour or steam and does not clearly prohibit vaping near a suspected gas leak. | Accepted with different words. |
| flood-mould /steps/2/text | Prohibition | high | “Bo i” prohibits living in the home but does not clearly prohibit staying there temporarily. | Accepted with different words. |
| local-outage /steps/2/text | Prohibition | medium | The translation conflates fuses and circuit breakers, obscuring which protective devices must not be reset. | Accepted with different words. |
| power-bank /steps/2/text | Prohibition | high | The placement of “kun” makes switching off appear unconditional. The safety condition must apply to both switching off and unplugging. | Accepted with different words. |
| bank-fraud /terms | New guide | medium | “Ukendte hævninger” means unfamiliar withdrawals, which does not cover all unauthorized charges. | Accepted with different words. |
| bank-fraud /steps/1/text | New guide | medium | “Hævninger” can be understood as cash withdrawals, excluding suspicious card payments and other charges. | Accepted with different words. |
| bank-fraud /steps/3/text | New guide | medium | “En konto er afsløret” suggests that the account’s existence has been revealed, rather than its security compromised. | Accepted with different words. |
| car-tracking /steps/4/text | New guide | medium | “Sporingsenhed” is broader than a tracking tag. The translation suggests that no tracking hardware is needed, even though the car may have built-in tracking equipment. | Accepted with different words. |
| car-tracking /steps/6/text | New guide | medium | Asking how other users lose access omits the explicit instruction to ask how to revoke their access. | Accepted with different words. |
| child-blackmail ?2 | New guide | medium | “Billeder af min datter” normally means photos depicting the daughter, rather than photos demanded from her. | Accepted with different words. |
| child-blackmail /steps/4/text | New guide | medium | “Skal I” changes the instruction from addressing the trusted adult to requiring multiple people to act. | Accepted with different words. |
| child-blackmail /steps/5/text | New guide | medium | “Kan du hjælpe” makes the instruction to help the child optional. | Accepted with different words. |
| child-blackmail /steps/5/speech | New guide | medium | “Kan du hjælpe” makes the instruction to help the child optional. | Accepted with different words. |
| digital-evidence /steps/2/text | New guide | medium | “Noterer” narrows the precaution to taking notes, potentially excluding photos, screenshots and other recordings. | Accepted with different words. |
| dry-food ?3 | New guide | low | Rice as a foodstuff normally takes the plural in Danish. | Accepted with different words. |
| dry-food /scope | New guide | low | “Tør ris” has incorrect adjective agreement for rice as a foodstuff. | Accepted with different words. |
| dry-food /steps/1/text | New guide | high | “Ekskrementerne” narrows rodent waste to droppings, omitting urine from the cleanup required before touching supplies. | Accepted with different words. |
| food-after-fire /steps/4/text | New guide | low | “Konserves” requires singular adjective agreement. | Rejected. "Konserves" can also be a plural in Danish. The guides use the plural. |
| food-dates /steps/5/text | New guide | low | Cooked rice takes plural agreement in Danish. | Accepted with different words. |
| food-hygiene/scope | New guide | medium | “Bakterier” narrows germs to bacteria, excluding other pathogens. | Accepted with different words. |
| food-hygiene /steps/2/text | New guide | medium | “Bakterier” narrows germs to bacteria. | Accepted with different words. |
| food-plan /steps/3/text | New guide | medium | “Holdbare” does not specify that the food can be stored without refrigeration. | Accepted with different words. |
| food-plan /steps/4/text | New guide | medium | “Holdbar mad” loses the requirement that the food be shelf-stable. | Accepted with different words. |
| food-poisoning /steps/1/text | New guide | medium | “Andre anfald” extends the emergency instruction to unspecified attacks beyond seizures. | Accepted with different words. |
| food-poisoning /steps/1/text | New guide | medium | The Danish poison information service is called Giftlinjen. | Rejected. The language does not depend on the region, so the text uses the general "giftinformationen". See "Open points". |
| impersonation /steps/3/text | New guide | medium | Reporting a fake profile excludes impersonation through a genuine compromised account. | Accepted. The proposed words are in the text. |
| impersonation /steps/4/text | New guide | low | The grammar incorrectly instructs users to change places into passwords. | Accepted with different words. |
| intimate-images-shared /steps/3/text | New guide | medium | “Betalingsoplysninger” can mean payment credentials rather than evidence of transactions. | Accepted with different words. |
| known-passcode /steps/4/text | New guide | high | The Danish iPhone passcode menu is misnamed, and the action to invalidate the previous passcode remains in English. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| leaving-safely-online/?2 | New guide | low | “Flytter hjemmefra” means moving out of the parental home, narrowing the meaning of leaving home. | Accepted with different words. |
| leaving-safely-online/?4 | New guide | low | Adds a male partner where the source specifies no gender. | Accepted with different words. |
| leaving-safely-online /steps/7/text | New guide | medium | “Regne med” means expecting alerts and omits the instruction to plan for them. | Accepted with different words. |
| leftovers /steps/0/text | New guide | low | Incorrect singular pronoun for the plural noun “ris”. | Accepted. The proposed words are in the text. |
| leftovers /steps/0/speech | New guide | low | Incorrect singular pronoun for the plural noun “ris”. | Accepted. The proposed words are in the text. |
| leftovers /steps/2/text | New guide | low | Incorrect singular pronoun for the plural noun “ris”. | Accepted. The proposed words are in the text. |
| location-sharing /steps/3/text | New guide | low | Missing comma after the embedded clause makes “et privat sted” appear to describe access rather than where to keep the notes. | Accepted with different words. |
| messenger-access /steps/2/text | New guide | medium | “Hovedtelefonen” means the headphone and can be mistaken for an audio device instead of the primary phone. | Accepted with different words. |
| messenger-access /steps/6/text | New guide | medium | “Hævninger” narrows unauthorized charges to withdrawals and can exclude fraudulent purchases. | Accepted with different words. |
| messenger-access /steps/7/text | New guide | low | Faulty coordination instructs the reader to change places into passwords. | Accepted with different words. |
| shared-offline-library ?0 | New guide | low | The Danish compound “kiwix enhed” is incorrectly split. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| shared-offline-library ?3 | New guide | low | The compound with the abbreviation ZIM requires a hyphen. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| shared-offline-library /terms | New guide | low | Adds the search term “bibliotek”, which is absent from the source. | Rejected. One more search word does no harm. |
| smart-home-access /steps/4/text | New guide | medium | “Før du skriver noget” restricts the precaution to writing, whereas the source covers recording information in any form. | Accepted with different words. |
| thawed-food /steps/1/text | New guide | high | “Flødeis” specifically means cream-based ice cream and excludes other types of ice cream from the discard instruction. | Accepted with different words. |
| thawed-food /steps/5/text | New guide | low | Singular “den” does not agree with the combined subject of fruit and fruit juice. | Accepted with different words. |
| travel-food /steps/0/text | New guide | high | “Holdbare” does not specify that the food must be safe to store without refrigeration. | Accepted with different words. |
| travel-food /steps/1/text | New guide | medium | Omits the requirement that the cooling packs be frozen. | Accepted. The proposed words are in the text. |
| travel-food /steps/1/speech | New guide | medium | Omits the requirement that the cooling packs be frozen. | Accepted. The proposed words are in the text. |
| trusted-iphones ?1 | New guide | low | The Danish compound “luchina besked” is incorrectly split. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| trusted-iphones ?4 | New guide | low | The compound with the abbreviation QR requires a hyphen. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| account-backup ?1 | Changed guide | low | Missing hyphen in the account name. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| account-backup ?2 | Changed guide | low | Missing hyphen in the account name. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| backup-communication /steps/3/text | Changed guide | medium | The translation omits the mesh topology of the LoRa network. | Rejected. The app uses "LoRa-radionetværk" everywhere, and the text says that radios between the persons connect them. |
| communication-kit ?4 | Changed guide | low | Incorrect spelling of the compound noun. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| communication-log ?4 | Changed guide | low | Keeping a written record becomes merely keeping track of requests. | Accepted with different words. |
| communication-power ?3 | Changed guide | low | The source specifies loss of mains electricity, not all power. | Rejected. "Uden strøm" is the usual Danish expression for a power cut. |
| communication-power ?8 | Changed guide | medium | Daily check-ins are restricted to telephone calls, excluding messages and other methods. | Accepted with different words. |
| communication-power ?9 | Changed guide | low | Incorrect spelling of the compound noun. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| communication-schedule ?1 | Changed guide | low | Checking in is restricted to telephone calls. | Rejected. A person who searches for this wants to agree on times for calls. |
| communication-schedule ?2 | Changed guide | medium | Missing an incoming call becomes failing to make an outgoing call. | Accepted with different words. |
| communication-schedule ?4 | Changed guide | low | The instruction to agree on specific times is lost. | Accepted with different words. |
| conflicting-reports ?5 | Changed guide | medium | The Danish can mean that both reports contradict something else, rather than each other. | Accepted with different words. |
| food-after-power-cut /steps/4/text | Changed guide | medium | “Smid dem ud over” is ambiguous and obscures the temperature condition for disposal. | Accepted with different words. |
| food-after-power-cut /steps/4/speech | Changed guide | medium | The spoken disposal instruction does not clearly express the temperature condition. | Accepted with different words. |
| food-after-power-cut /steps/5/text | Changed guide | low | Incorrect adjective agreement with the plural noun “ris”. | Accepted with different words. |
| food-supply /steps/6/text | Changed guide | medium | “Over mulig oversvømmelse” does not clearly specify storage above the potential floodwater level. | Accepted with different words. |
| fridge-without-power /steps/4/text | Changed guide | medium | The requirement that the cooling packs be frozen is missing. | Accepted with different words. |
| hidden-tracker ?10 | Changed guide | low | The alert changes from second to first person and loses the detection wording. | Accepted with different words. |
| hidden-tracker /steps/3/text | Changed guide | high | Repeated negations make the warning against rushing to disable or discard the tracker ambiguous. | Accepted with different words. |
| hidden-tracker /steps/4/text | Changed guide | medium | “Emner” is the wrong Danish name for the Items tab in Find My. | Rejected. The project did not find a Danish Apple page that confirms the other name. See "Open points". |
| hidden-tracker /steps/8/text | Changed guide | medium | The Find My identification command uses the wrong term for an item. | Rejected. The project did not find a Danish Apple page that confirms the other name. See "Open points". |
| hidden-tracker /steps/9/text | Changed guide | medium | “Flytilstand” conflicts with the specified Danish iPhone setting name. | Accepted with different words. |
| message-relay ?2 | Changed guide | low | “Blander beskeden sammen” is incomplete without something else to confuse it with. | Accepted with different words. |
| neighbourhood-communication ?6 | Changed guide | low | The whole building is narrowed to one stairwell. | Accepted with different words. |
| offline-communication /steps/5/text | Changed guide | medium | The translation omits the mesh topology and does not explicitly identify the intermediate radios as relays. | Rejected. The app uses "LoRa-radionetværk" everywhere, and the text says that radios between the persons connect them. |
| offline-library ?2 | Changed guide | low | Missing hyphen in the file-format compound. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| offline-library ?5 | Changed guide | low | Missing hyphen in the file-format compound. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| offline-phone ?3 | Changed guide | low | The airplane mode term conflicts with the glossary. | Accepted with different words. |
| offline-phone ?7 | Changed guide | low | The airplane mode term conflicts with the glossary. | Accepted with different words. |
| phone-surveillance /steps/3/text | Changed guide | medium | The placement of “et privat sted” makes it unclear whether privacy applies to recording the information or to someone's access. | Accepted with different words. |
| phone-surveillance /steps/4/text | Changed guide | medium | “Overveje en sporingsenhed” can suggest acquiring a tracker instead of considering it as the source of surveillance. | Accepted with different words. |
| phone-surveillance /steps/9/text | Changed guide | medium | The sentence grammatically instructs the user to change places into passwords, obscuring the requirement to replace reused passwords everywhere. | Accepted with different words. |
| phone-surveillance /steps/12/text | Changed guide | medium | The iPhone passcode is confused with an account password, and the Danish settings path uses the wrong term. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| public-posts ?6 | Changed guide | medium | “Beskyttelsesrum” means a protective bunker or refuge rather than the designated shelter for evacuees. | Accepted. The proposed words are in the text. |
| radio-procedure ?0 | Changed guide | low | Incorrect spelling of the compound noun. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| radio-procedure ?6 | Changed guide | low | Incorrect spelling of the compound noun. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| spare-phone ?1 | Changed guide | low | Missing hyphen in the SIM compound. | Rejected. A person writes a search phrase quickly, and the search does not need the hyphen. |
| unsafe-cans /steps/2/text | Changed guide | low | The final adjective lacks plural agreement with “beholdere”. | Accepted. The proposed words are in the text. |
| unsafe-cans /steps/4/text | Changed guide | high | “Trykkoger til henkogning” can be understood as an ordinary pressure cooker used for canning. The source requires a purpose-built pressure canner. | Accepted with different words. |
| verify-alert ?6 | Changed guide | low | The emergency qualification of the forwarded warning is omitted. | Accepted with different words. |
| Communication: Repeat the message back | Interface | high | Saying the message aloud does not ensure that it is repeated back to the sender for confirmation. | Accepted with different words. |
| Departure: The ascent or the descent is unknown | Interface | low | “Hjemmefra” adds the assumption that the walk starts at home. | Accepted with different words. |
| Departure: The distance at the selected pace | Interface | low | Incorrect Danish preposition in “en form af”. | Accepted with different words. |
| Fridge: Check each package | Interface | high | “Flødeis” restricts the disposal instruction to cream-based ice cream, excluding other types of ice cream. | Accepted with different words. |
| Fridge: The time cannot be in the future | Interface | low | The comma incorrectly splits the conjunction “efter at”. | Accepted with different words. |
| WaterCollection: 1 mm of rain on 1 m² | Interface | medium | The relative clause identifies the theoretical maximum as the typical efficiency instead of identifying the 75–90% range as the typical efficiency. | Accepted with different words. |
| bank-fraud /terms | Repeat check 7 | low | “Ukendte betalinger” means unfamiliar payments, not unauthorized charges. | Accepted with different words. |
| child-blackmail /steps/4/text | Repeat check 7 | high | The list can be read as instructions to stop reporting, requesting removal and blocking, as well as to stop responding. | Accepted with different words. |
| food-poisoning /steps/1/text | Repeat check 7 | high | The Danish poison centre is called Giftlinjen. “Giftinformationen” may prevent users from identifying the correct service. | Rejected. The language does not depend on the region, so the text uses the general "giftinformationen". See "Open points". |
| forced-unlock /steps/6/text | Repeat check 7 | medium | The action for expiring the previous passcode retains its English menu label, making it harder to locate on a Danish iPhone. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| known-passcode /steps/4/text | Repeat check 7 | medium | “Adgangskoden” can be confused with the Apple Account password. The menu action also retains its English label. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| phone-surveillance /steps/12/text | Repeat check 7 | medium | “Adgangskoden” can be confused with the Apple Account password. The menu action also retains its English label. | Accepted in part. The menu is now "Face ID & kode eller Touch ID & kode". The English name of the action stays with a Danish explanation, because its Danish name is not known. |
| local-outage /steps/2/text | Repeat check 7 | high | “Automatsikringer” and “sikringen” narrow the warning and can exclude a tripped residual-current circuit breaker (HPFI-relæ). | Accepted with different words. |
| hidden-tracker ?0 | Repeat check 7 | medium | The sentence lacks a finite verb and changes “with me” to “with you”. | Accepted with different words. |
| unsafe-cans /steps/2/text | Repeat check 7 | low | The list incorrectly mixes adjectives and a finite verb under “er”, making the leaking-container warning grammatically unclear. | Accepted. The proposed words are in the text. |
| power-station /steps/1/text | Repeat check 8 | high | Stopping charging does not necessarily disconnect the charging input as required. | Accepted with different words. |
| child-blackmail /steps/4/text | Repeat check 8 | medium | Changes “stop responding” into an instruction to ensure that nobody responds. | Accepted with different words. |
| altitude-sickness /steps/5/text | Repeat check 8 | low | The independent imperative sentence after the colon must begin with a capital letter. | Rejected. A small letter after a colon is correct in Danish. |

## Gas, carbon monoxide and stove heating

On 2027-01-01, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked 317 pairs against English. They checked the 15 guides, changed text in related guides, search phrases, speech, service labels and scene descriptions. Both models also checked the first set of corrections. These were model checks.

| Vendor | Field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `carbon-monoxide/phrase/14` | "Fumes" (combustion fumes, i.e. carbon monoxide) is translated as "gas". This blurs carbon monoxide with a gas leak and can steer the search to the gas-smell guide. | Corrected the search query. |
| OpenAI | `carbon-monoxide/phrase/14` | The translation changes combustion fumes to gas, which can redirect the search toward a fuel gas leak. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | The generic gas detector in the search query becomes a carbon monoxide alarm. These detectors serve different purposes. | Corrected the search query. |
| OpenAI | `carbon-monoxide-prevention/phrase/1` | The translation omits fumes as the source of poisoning, losing a relevant search term. | Corrected the search query. |
| OpenAI | `cook-without-power/steps/4/text` | Keeping children away from cooking does not clearly require keeping them out of the cooking area. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/0/text` | The final prohibition is narrowed from operating equipment to using machinery, which excludes some equipment near the leak. | Updated the translation to match the English source. |
| OpenAI | `gas-alarm/steps/1/text` | The urgent medical advice requirement is restricted to possible carbon monoxide exposure. The source covers possible exposure without that restriction. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/0` | The translation loses the specific propane search term. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/3` | The translation loses the specific butane search term. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/4` | The translation omits the regulator and changes the query to a generic gas hose check. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/11` | The translation changes a van to a motorhome, narrowing the search scenario. | Corrected the search query. |
| OpenAI | `gas-cylinder/phrase/14` | The translation loses the specific propane search term. | Corrected the search query. |
| OpenAI | `gas-leak-outside/steps/1/text` | The restriction on starting or operating equipment is narrowed to machinery. | Updated the translation to match the English source. |
| OpenAI | `gas-smell/steps/5/text` | The translation limits feeling sick to nausea, potentially excluding other signs of illness that require immediate help. | Updated the translation to match the English source. |
| OpenAI | `generator-safety/steps/9/text` | The generic Danish word “stik” can include both male and female connectors. The warning must clearly identify a cable with male plugs at both ends. | Updated the translation to match the English source. |
| OpenAI | `cook-without-power/steps/4/text` | The prohibition on touching controls is narrowed to buttons and knobs, excluding other control mechanisms. | Updated the translation to match the English source. |
| OpenAI | `gas-cylinder/phrase/11` | The translation changes a gas tank into a gas cylinder, excluding a fixed tank in the van. | Corrected the search query. |

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The corrections cover the word for the front of the neck, the article and the agreement of adjectives, and the sentence about a child, which now lists separate signs. The last wording corrections had no second check.
