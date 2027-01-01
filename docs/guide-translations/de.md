# German translation record

This file records how the German (`de`) guide texts in
`Luchina/Resources/GuideTranslations/de/` were translated and checked.
The work was done on 31 December 2026.

These are checks by language models. They are not a professional or human review.
No medical, legal or rescue specialist and no native speaker read these texts for the project.

## Models

| Task | Model | Date |
| --- | --- | --- |
| Translation and comparison with the English text | Claude Opus 5.6 (`claude-opus-5-6`) | 2026-12-31 |
| Check by a second vendor | `gpt-6.3-astra`, codex-cli 0.180.0, read-only, reasoning effort medium | 2026-12-31 |

## Scope

- The translation has all 457 IDs, with `app.regions` and `app.shelter`. The first part had 425 IDs.
  Then 32 guides about communication were added. None of them has the urgency `immediate`.
- The first check by the second vendor covered the first 425 IDs. This includes all 207 guides
  with the urgency `immediate`, `app.regions` and `app.shelter`.
- A second pass by the translation model compared the texts with the English.
  It did not cover the last group: `wildfire-trapped`, `witness-attack`, `wood-stove`,
  `wound-infection`, `app.regions` and `app.shelter`. The second vendor checked that group.
- The 32 communication guides also had no full second pass by the translation model. It compared only the number
  of sentences and negations with the English. The second vendor checked all 32 guides.
- The second vendor checked the search phrases of all guides separately.

## Results

| Check | Texts | Findings | Resolution |
| --- | --- | --- | --- |
| First | The first 425 IDs | 325 (6 critical, 247 major, 72 minor) | 282 accepted, 43 rejected |
| Second | 396 changed texts in 214 guides | 54 | All accepted |
| Third | 63 changed texts in 40 guides | 6 | All accepted |
| Fourth | 41 changed texts in 30 guides | 4 | All accepted |
| Search phrases | The first 425 IDs | 146 | 142 accepted, 4 rejected |
| Communication guides | 32 guides | 13 | All accepted |
| Search phrases of the communication guides | 12 guides with phrases | 2 | All accepted |
| Last | 49 texts in 37 guides, changed or checked again | 2 | All accepted |

Of the 43 rejected findings, 19 were resolved later by a change of the text. 24 stay rejected.
The last check included the changes after the fourth check and the corrections in the communication guides.
The second vendor did not check the changes after the last check. They are in `stairwell-smoke` and `dam-danger`.
"Accepted with other wording" means
that the defect was corrected, but not with the exact text that the model proposed.

## Terms

- The interface addresses the reader with "du".
- AED is "Defibrillator (AED)". The first check rejected this change. The second check gave the reason
  to accept it.
- "Lifeguard" as a person to call is "Rettungsschwimmer". "Wasserrettung" stays for the service
  at a beach and for rescue training.
- `stairwell-smoke`, `/steps/0` and `/steps/3`: two checks disagreed about the place for "crawl low under smoke inside".
  One proposed "im Gebäude" and the other "in der Wohnung". The text now has "in der Wohnung",
  because the English text of `/steps/3` and the Russian text of both steps name the flat.

## Open points

Most of these points come from the English text. The source is unchanged.

- `older-weather` and `sudden-confusion` name a card "Heatstroke and heat exhaustion". No card has this title.
  The German text names the card "Hitzschlag".
- `finger-injury` names a tourniquet guide and an amputation guide without the card titles.
- `severe-bleeding` and `recovery-position` refer to steps by position.
- `field-toilet`, `flood-mould`, `generator-fuel`, `after-flood`, `camp-site`, `lightning` and `unsafe-cans`
  give some values only in feet or yards.
- Some guides refer to organizations or rules of the United States or the United Kingdom, for example
  NIOSH, CDC and FDA. `sewer-backup` has a rule from Seattle.
- "Storm" in `electrical-fire`, `electricity-water`, `power-cut` and `power-restored` is "Gewitter"
  in German, because the Russian text says thunderstorm. The English word is wider.
- "Shivering" in `sepsis` is "Schüttelfrost" in German, because the Russian text says chills.
- "Before exposure" in `infant-feeding`, "otherwise alternate" in `clothes-on-fire` and
  "reverse your pole grip" in `river-crossing` have more than one possible meaning.
- "Throat" in `marine-injury` and `marine-sting` can mean the inside or the outside of the neck.
- `dehydration` gives the quantity of salt two times.
- The value `{size}` in `campfire` is 0.5. German needs a decimal comma, so the app must format the number.
- Some German names of iPhone functions, such as "Wo ist?" and "Modus „Verloren“", were not compared
  with a German iPhone.

- These German names of buttons and functions are also not confirmed on a device: "Geladen behalten",
  "Nur Offline-Karten verwenden", "eSIM-Schnellübertragung" and "Notruf SOS" on the iPhone,
  and "Über Bluetooth verbinden" in Briar. Only web search results, which are not official Apple pages in German,
  support "Geladen behalten" and "Nur Offline-Karten verwenden".
- "After each session" in `communication-power` can mean a charging session or a use session.
  The German text has "danach jedes Mal", which permits the two meanings.

## Findings of the first check

- cpr-adult /steps/1/text (major): "Kopfsprung" covers only headfirst dives. Accepted with other wording: "Nach einem Sprung ins Wasser oder Tauchgang und bei einer möglichen Halsverletzung".
- cpr-adult /steps/1/text (major): "rufe Hilfe" after CPR can mean shouting. Accepted: now "wähle den Notruf".
- cpr-adult /steps/1/text (major): "rufe so schnell wie möglich Hilfe" can mean shouting. Accepted: now "wähle so schnell wie möglich den Notruf".
- cpr-adult /steps/5/text (major): "Kopfsprung" covers only headfirst dives. Accepted with other wording, the same as in step 1.
- crash-occupant /steps/1/text (major): "rufe jetzt Hilfe" can mean shouting. Accepted: now "rufe jetzt telefonisch Hilfe".
- electric-vehicle-crash /steps/2/text (major): "Notdienste" is not clear. Accepted: now "der Leitstelle oder dem Autohaus".
- cable-car /steps/1/text (major): "Verhalte dich ruhig" can mean quiet or calm. Accepted: now "Halte dich still".
- cable-car /steps/2/text (major): "Notdienste" is not clear. Accepted: now "wähle den Notruf".
- power-line-down /steps/2/text (major): the ban on approaching things that the wire touches was lost. Accepted with other wording.
- industrial-incident /steps/1/text (major): "im Freien Schutz suchen" can read as an order to shelter outdoors. Accepted with other wording: "Wenn draußen Chemikalien freigesetzt wurden und du Schutz suchen sollst, geh in ein Gebäude."
- chemical-release /steps/3/text (major): "Verbrennungen" is wrong for chemical burns that need rinsing. Accepted: the shared sentence already had "Verätzungen" before this review.
- chemical-release /steps/3/text (major): the hospital sentence used "Verbrennungen". Accepted: the shared sentence already had "Verätzungen" before this review.
- chemical-release /steps/4/text (major): the runoff sentence used "Verbrennungen". Accepted: the shared sentence already had "Verätzungen" before this review.
- radiation-emergency /steps/7/text (minor): "verschlossenes Wasser" describes the water as sealed. Accepted: now "Wasser aus verschlossenen Flaschen".
- suspicious-item /steps/0/text (major): "Warne andere, Abstand zu halten" can reverse the meaning. Accepted.
- unexploded-device /steps/3/text (major): "Warne andere, Abstand zu halten" can reverse the meaning. Accepted.
- abdominal-pain /steps/2/text (minor): "bei jedem Blut im Stuhl" is not correct German. Accepted with other wording: "bei Blut im Stuhl ..., egal wie wenig es ist".
- mercury-spill /steps/2/text (minor): "falte sie" tells the reader to fold the glass. Accepted: now "wickle sie".
- after-drowning /steps/4/text (major): "immer wieder" is weaker than "continuously". Accepted: now "fortlaufend".
- after-drowning /steps/4/speech (major): the same defect. Accepted.
- after-drowning /steps/5/text (major): the same defect. Accepted.
- after-drowning /steps/5/speech (major): the same defect. Accepted.
- abuse-warning-signs /steps/0/text (major): "dich zu töten" excluded threats to kill others. Accepted with other wording: "jemanden zu töten".
- abuse-warning-signs /steps/1/text (major): "hängender Mundwinkel" is narrower than facial droop. Accepted: now "herabhängende Gesichtshälfte".
- after-disaster-support /steps/1/text (major): the German offered a task to the distressed person. Accepted with other wording: "Biete an, etwas Konkretes zu übernehmen".
- after-fire /steps/0/text (minor): the adjective endings did not agree with "Haut". Accepted with other wording: "wenn Lippen oder Haut sehr blass, blau oder grau sind".
- after-fire /steps/0/text (major): "Atemnot" narrowed "any difficulty breathing" for a child. Accepted with other wording: "Atembeschwerden jeder Art".
- after-fire /steps/2/text (major): "Akkus" excluded other batteries. Accepted.
- after-fire /steps/2/text (major): the certification for asbestos assessment was not exact. Accepted.
- after-fire /steps/3/text (major): "Atemnot" narrowed "any difficulty breathing" for a child. Accepted with other wording: "Atembeschwerden jeder Art".
- after-strangulation /steps/0/text (major): "hängendes Gesicht" is not clearly facial droop. Accepted: now "herabhängende Gesichtshälfte".
- allergic-reaction /steps/0/text (major): "Lass die Person nicht stehen" can mean "do not leave the person behind". Accepted with other wording: "Die Person darf nicht aufstehen und nicht stehen".
- allergic-reaction /steps/0/text (major): "geschwollene" does not agree with all nouns and "enger Hals" is unclear. Accepted with other wording: "Schwellung an..., Engegefühl im Hals".
- altitude-sickness /steps/0/text (minor): the adjectives do not agree with "Lippen" and "Nägeln". Accepted with other wording: "wenn Haut, Lippen, Zunge oder Nägel blau oder grau sind".
- after-leaving-abuse /steps/1/text (major): "Festnetz zu Hause" limits the warning to landlines. Rejected: the English means home phones or shared phones, and the Russian text also says "home phone".
- after-trauma /steps/1/text (minor): "Taubheit" alone suggests deafness or physical numbness. Accepted with other wording: "innere Taubheit".
- after-violence-support /steps/2/text (minor): the same defect. Accepted with other wording: "innere Taubheit".
- asthma-attack /steps/0/text (major): "nicht weißt" is narrower than "unsure". Accepted: now "unsicher bist".
- asthma-attack /steps/0/text (major): "kaum reagiert" sets a higher threshold than "responding poorly". Accepted with other wording: "nur vermindert reagiert".
- battery-fire /steps/0/text (major): "es" refers only to "Gerät", not to "Akku". Accepted with other wording: "bewege weder den Akku noch das Gerät".
- battery-warning /title (minor): "heißer" does not say "overheating". Rejected: titles are fixed, and the text says "überhitzt".
- bear-encounter /steps/0/shortcuts/2/label (minor): the label omitted "American". Accepted.
- bear-encounter /steps/2/shortcuts/2/label (minor): the same defect. Accepted.
- bear-encounter /steps/3/shortcuts/1/label (minor): the same defect. Accepted.
- await-rescue /steps/1/text (minor): the imperative changed to the plural. Accepted with other wording: "Zieh bei Kälte zusätzliche Schichten an".
- await-rescue /steps/3/text (major): "Trillerpfeife" excluded whistling without equipment. Accepted: now "pfeife oder rufe zurück".
- break-free /steps/1/text (minor): "Hole dringende ärztliche Behandlung" is not idiomatic. Accepted: now "Lass dich dringend ärztlich behandeln".
- camping-carbon-monoxide /steps/3/text (major): the check of the connections became an instruction to secure them. Accepted: the Russian text confirms the check.
- cannot-call-safely /steps/3/text (major): the safety condition could apply only to the second option. Accepted with other wording: the condition is now before both options.
- cannot-evacuate /steps/3/text (major): "deinen Ersatz" means a substitute for the reader. Accepted with other wording: "die Person, die als Ersatz eingeplant ist".
- boating-safety /steps/0/text (major): the text told the reader to leave the equipment on shore. Accepted with other wording: "eine Beschreibung des Boots und der Ausrüstung".
- broken-bone /steps/6/text (major): "Belaste den Arm nicht" still permits use. Accepted: now "Benutze den Arm nicht".
- burns /steps/0/text (major): "diesen Schritt" was unclear for electricity. Accepted with other wording: the step has the name of its button.
- burns /steps/0/text (major): "diesen Schritt" was unclear for chemicals. Accepted with other wording: the step has the name of its button.
- campfire /steps/7/text (major): "Waldbrand" excludes grass fires. Accepted with other wording: "Wald- oder Flächenbrand", which keeps the glossary term.
- campfire-out /steps/6/text (major): the same defect. Accepted with other wording: "Wald- und Flächenbrände".
- chemical-exposure /steps/0/text (major): "Reiße ... ab" forbids only tearing frozen fabric off. Accepted with other wording: "Zieh keine festgefrorene Kleidung ab".
- chemical-exposure /steps/0/text (major): "Nur bei Dämpfen" does not clearly mean fumes alone. Accepted with other wording.
- chemical-exposure /steps/3/text (minor): "festgefroren" was used as a transitive verb. Accepted with other wording.
- chemical-exposure /steps/6/text (major): "unverletzte Haut" is narrower than unburned skin. Accepted with other wording: "nicht verätzte Haut".
- chemical-indoors /steps/3/text (major): "Verbrennungen" is wrong for chemical burns that need rinsing. Accepted: the shared sentence already had "Verätzungen" before this review.
- chemical-indoors /steps/3/text (major): the hospital sentence used "Verbrennungen". Accepted: the shared sentence already had "Verätzungen" before this review.
- chemical-indoors /steps/4/text (major): the runoff sentence used "Verbrennungen". Accepted: the shared sentence already had "Verätzungen" before this review.
- child-abducted /steps/0/text (major): "Ausreiserisiken" covers only travel out of the country. Accepted with other wording.
- child-danger /steps/1/text (minor): the adjective endings do not agree with "Lippen". Accepted.
- child-discloses-abuse /scope (minor): "Jugendliche" made one teenager plural. Accepted with other wording: "eine jugendliche Person".
- carbon-monoxide-prevention /steps/3/text (major): "Ofenklappe" can mean the stove door. Accepted with other wording: "Klappe im Rauchabzug".
- care-interrupted /steps/2/text (minor): "Arztstellen" means physician positions. Accepted with other wording: "Kontakte von Pflegedienst und Arztpraxis".
- caregiver-abuse /steps/0/text (major): "eine andere Pflegekraft" excludes other staff. Accepted with other wording.
- caregiver-abuse /steps/1/text (major): "Festnetz zu Hause" excludes mobile calls from home. Accepted. The same sentence changes in other guides.
- caregiver-abuse /steps/2/text (major): "Gehhilfen" excludes wheelchairs, and the doctor clause was too narrow. Accepted.
- caregiver-abuse /steps/6/text (major): "Gehhilfen" excludes wheelchairs. Accepted.
- child-dehydration /steps/8/text (major): "kleine Mahlzeiten" does not separate milk feeds from food. Accepted with other wording.
- choking /title (minor): "Erwachsene" can be read as a plural or a woman. Rejected: titles are fixed.
- choking /steps/6/text (minor): "siehe" needs the accusative. Accepted.
- cold-water /steps/0/speech (major): the position on the back was lost. Accepted: fixed in text and speech, and the Russian also says to lie on the back.
- cold-water /steps/0/speech (major): "über Wasser" was lost. Accepted: fixed in text and speech.
- cold-water /steps/4/speech (major): "if safe" became the condition that you stay afloat. Rejected: speech repeats the text, and the text gives this more exact condition. Changed later: the text now has a translation of the English speech.
- child-fever /steps/3/text (minor): the adjective endings do not agree with "Lippen". Accepted with other wording.
- child-fever /steps/10/text (major): "mit einem Schwamm" limits the ban to a sponge. Accepted.
- child-support /steps/1/text (major): "lebenswichtige Geräte" is narrower than essential devices. Accepted with other wording: "unverzichtbare Geräte".
- children-near-water /steps/0/speech (minor): the order differs from the English speech. Rejected: speech repeats the German text, and no instruction is lost. Changed later: the text now has a translation of the English speech.
- children-near-water /steps/2/text (major): "am Meer" lost the use in the sea. Accepted with other wording.
- confined-space /scope (minor): the text said inside the lift and only a house door. Accepted.
- cracking-ice /steps/0/speech (major): the condition that the ice cracks is missing. Rejected: speech repeats the text, and the title and scope give the condition. Changed later: the text now has a translation of the English speech.
- cut-off-by-tide /steps/0/text (minor): "euch" assumes more than one person. Accepted with other wording: "dass die Flut den Rückweg abgeschnitten hat".
- cut-off-by-tide /steps/0/speech (minor): the same sentence. Accepted with the same change.
- debris-flow /scope (minor): "Bachlauf" excludes dry channels. Accepted with other wording: "Rinne im Gelände".
- contact-plan /steps/0/text (major): one contact became several people. Accepted.
- contact-plan /steps/0/text (major): "ihnen" sent messages to several people. Accepted with other wording.
- dam-danger /steps/0/speech (major): "before you set out" is missing. Rejected: speech repeats the text, and the text does not give this time. Changed later: the text now has a translation of the English speech.
- danger-at-home /steps/1/text (major): "die Person" can mean the friend. Accepted with other wording: "die gewalttätige Person".
- danger-at-home /steps/6/text (major): "Ersatz für Medikamente" suggests other medicines. Accepted with other wording.
- dementia-missing /steps/1/text (minor): "Foto angeben" is wrong for handing over a photo. Accepted with other wording: "Gib ein aktuelles Foto weiter und nenne...".
- difficulty-breathing /steps/2/text (major): "Druckmassagen" for single compressions. Accepted with other wording: the glossary term "Kompressionen" was already there when this check started.
- difficulty-breathing /steps/2/text (major): the same word for the trained count. Accepted with other wording: "Kompressionen"; this text was already there.
- difficulty-breathing /steps/2/text (major): AED written as "Defibrillator". Rejected: this is the glossary term, and the sentence tells the reader to follow the device instructions. Changed later: the text now has "Defibrillator (AED)".
- diving-injury /steps/1/text (critical): "überstrecken" can be read as only too much extension. Accepted: "ohne den Hals zu neigen".
- diving-injury /steps/1/text (critical): "nicht ertrunken" can mean "not dead from drowning". Accepted with other wording: "bei Erwachsenen ohne Ertrinkungsunfall".
- diving-injury /steps/1/speech (critical): "überstrecken". Accepted: same sentence.
- diving-injury /steps/1/speech (critical): "nicht ertrunken". Accepted with other wording: same sentence.
- drifting-ice /steps/1/text (major): "zu brechen beginnt" is later than the first cracks. Accepted with other wording: "Risse bekommt".
- dehydration /steps/2/text (major): weakness looked like a condition for not drinking enough. Accepted with other wording.
- distress-signals /title (minor): "Hilfe signalisieren" can mean that help is there. Rejected: titles are fixed.
- distress-signals /steps/0/text (major): "Telefon" does not ask for the number. Accepted: "Telefonnummer".
- distress-signals /steps/1/regional/GB/text (major): "Behinderung" is narrower than "difficulties". Accepted.
- doxing /steps/0/text (major): harm was limited to the reader. Accepted with other wording: "Wenn unmittelbar jemand zu Schaden kommen könnte".
- electrical-fire /steps/4/text (major): "Gewitter" for "storm". Rejected: the Russian source says thunderstorm ("гроза").
- electrical-fire /steps/6/text (major): "Gewitter". Rejected: same reason.
- electricity-water /steps/0/text (major): "Gewitter". Rejected: same reason.
- electricity-water /steps/1/text (major): "Gewitter". Rejected: same reason.
- electricity-water /steps/2/text (major): "Gewitter". Rejected: same reason.
- emergency-laundry /steps/7/text (minor): the timer started at soaping, not at scrubbing. Accepted: "wenn du beginnst, die Hände zu reiben".
- evacuation /steps/3/text (minor): "Rucksack" was too narrow, and items were taken only if all were ready. Accepted with other wording: "Tasche ... soweit sie bereitliegen".
- family-abduction /steps/3/text (major): "ersetzte Pässe" means passports that were replaced. Accepted with other wording: "neuer Pässe und Ersatzpässe".
- evacuation-plan /steps/3/text (major): "Tanke" did not say to fill the tank. Accepted with other wording: "Tanke es früh voll oder lade es früh".
- evacuation-route-blocked /steps/2/text (major): "Erfrage im Lokalradio" sounded like asking the station. Accepted.
- evacuation-with-infant /steps/7/text (major): "abgepumpt" left out milk expressed by hand. Accepted with other wording.
- evacuation-with-infant /steps/8/text (major): the check on arrival looked optional. Accepted with other wording: "bei der Ankunft und möglichst auch unterwegs".
- explain-crisis-to-child /steps/4/text (minor): "consider" was lost. Accepted with other wording: "Überlege, ... zu sprechen".
- exposed-heat /steps/0/text (major): it was not clear whose clothes to remove. Accepted with other wording: "Zieh der Person ... aus".
- expressed-milk /steps/2/text (major): "abgepumpt" left out milk expressed by hand. Accepted with other wording.
- extension-cords /steps/1/text (minor): "unter der Grenze" excluded the limit itself. Accepted.
- extreme-cold /steps/2/text (minor): "aus dem Babybett fern" was wrong grammar. Accepted.
- eye-injury /steps/3/text (major): "ins Auge geflogen" was narrower than "hit the eye". Accepted.
- eye-injury /steps/4/text (major): same phrase. Accepted.
- face-injury /steps/0/text (major): "im Hals" can mean the throat. Accepted with other wording: "Schmerzen oder Steifheit im Nacken".
- fainting /steps/0/text (major): the position of the infant's head was not clear. Accepted with other wording.
- fell-through-ice /steps/3/text (major): "über der Brust" does not say across the chest. Accepted with other wording: now "quer vor der Brust".
- flood-at-home /steps/7/text (major): limited to people who called the emergency number. Rejected: the guide tells the reader to call emergency services, and the next sentence is about the dispatcher.
- flood-warning /steps/0/text (major): the condition that the reader is in the area was missing. Accepted with other wording: "Wenn du in einem hochwassergefährdeten Gebiet bist, für das eine Warnung gilt".
- flood-warning /steps/3/text (major): the ban on wet switches could apply only while standing in water. Accepted with other wording: now two sentences.
- followed-driving /steps/0/text (major): only picking up the phone was prohibited. Accepted with other wording: "und bediene es nicht" added.
- family-tracing /steps/0/text (major): "in Sicherheit" replaced the condition that the contact is safe. Accepted with other wording: "Wenn es sicher ist".
- financial-abuse /steps/1/text (major): the warning covered only landline calls. Accepted: the shared sentence already had "Anrufe von zu Hause".
- finger-injury /steps/2/text (major): "Anleitung zur Amputation" sounds like instructions to amputate. Accepted with other wording: "Anleitung für abgetrennte Körperteile", which agrees with the card title.
- food-after-flood /steps/1/text (major): "Kronkorken" was narrower than crimped caps. Accepted with other wording: "aufgepresste Verschlüsse (zum Beispiel Kronkorken)".
- forced-crime /steps/10/text (minor): change from singular to plural in one sentence. Accepted: now "vereinbare mit ihr".
- forced-marriage /steps/2/text (minor): change from plural to singular in one sentence. Accepted: now "Vereinbare".
- forced-travel /steps/0/text (minor): "Erkläre" had no object. Accepted with other wording: "Wenn du ... gehindert wirst, erkläre das".
- food-supply /steps/0/text (major): the text gave a storage time, not a quantity. Accepted with other wording: "einen Vorrat bereit, der für mindestens {days} Tage reicht".
- forest-night /steps/4/text (major): "Seht regelmäßig nacheinander" is ambiguous. Accepted: now "Prüft regelmäßig gegenseitig, wie es euch geht".
- frightened-child /steps/4/text (minor): "consider" became a direct instruction. Accepted with other wording: "Überlege, ... zu sprechen".
- gas-smell /steps/5/text (major): the fault service was added as an alternative for a sick person. Accepted with other wording: now only "sag es der Leitstelle".
- go-bag /steps/8/text (minor): the clause with "was" had no link to "Liste". Accepted: now "eine Liste der Dinge, die".
- heat-exhaustion /steps/0/text (major): "Defibrillator" without "automated external". Rejected: the glossary sets "Defibrillator" for AED, and the text says to follow the instructions of the device. Changed later: the text now has "Defibrillator (AED)".
- heat-exhaustion /steps/1/text (major): "Gib nur Wasser" can mean "give only water". Accepted with other wording: "Gib Wasser nur, wenn".
- heater-water /steps/1/text (major): "Hilf nicht mit" did not clearly prohibit draining the tank yourself. Accepted with other wording: "Beteilige dich nicht am Ablassen".
- heatstroke /steps/1/text (major): "Defibrillator" does not say AED. Rejected: it is the fixed glossary term and the usual public word for an AED. Changed later: the text now has "Defibrillator (AED)".
- home-fire /steps/0/text (minor): "eines" has the wrong gender. Accepted with other wording: "eine davon".
- home-fire /steps/1/text (minor): the same word. Accepted with other wording: "eine davon".
- hypothermia /steps/1/text (major): "Ertrunkenen" suggests dead people. Accepted.
- hypothermia /steps/1/text (major): "Defibrillator" does not say AED. Rejected: glossary term. Changed later: the text now has "Defibrillator (AED)".
- hypothermia /steps/1/shortcuts/1/label (major): the same. Rejected: glossary term.
- hypothermia /steps/2/text (major): "Ertrunkenen" suggests dead people. Accepted with other wording.
- hypothermia /steps/2/text (major): "nicht ertrunkenen Erwachsenen". Accepted: the text already had "Erwachsenen ohne Ertrinkungsunfall".
- hypothermia /steps/2/text (major): "Defibrillator" does not say AED. Rejected: glossary term. Changed later: the text now has "Defibrillator (AED)".
- hypothermia /steps/2/shortcuts/0/label (major): the same. Rejected: glossary term.
- hypothermia /steps/3/text (major): "Defibrillator" does not say AED. Rejected: glossary term. Changed later: the text now has "Defibrillator (AED)".
- hypothermia /steps/3/text (major): the weight limit seems to apply to the pads or adults. Accepted.
- hidden-tracker /steps/1/text (minor): one past verb for present and past access. Accepted with other wording.
- hiking-kit /steps/3/text (major): "Feuerverbote" is narrower than fire restrictions. Accepted with other wording.
- home-fire-plan /steps/4/text (major): "Gebäudeplan" and "vorsieht" change the condition. Accepted with other wording.
- hot-weather /steps/1/text (major): "Defibrillator" does not say AED. Rejected: glossary term. Changed later: the text now has "Defibrillator (AED)".
- hot-weather /steps/13/text (minor): the three conditions for drinking are not clear. Accepted.
- internal-bleeding /steps/1/text (minor): "Blut im Husten" is wrong German. Accepted.
- ice-fishing /steps/0/text (major): "Zuflüssen" is narrower than streams. Accepted.
- ice-fishing /steps/0/speech (major): the same. Accepted with the same change.
- ice-safety /steps/0/text (major): the same. Accepted.
- ice-safety /steps/0/speech (major): the same. Accepted with the same change.
- infant-feeding /steps/0/text (major): milk stored before the release, not before the exposure. Rejected: the parent was outside during the release, and the Russian text says "before the accident". Changed later: the text now has "vor der Strahlenbelastung".
- infant-feeding /steps/0/text (minor): "streiche ab" is the wrong verb. Accepted with other wording.
- infant-feeding /steps/12/text (major): "aus dem Becher in einen Einwegbecher" sounds like cup to cup. Accepted with other wording.
- infant-feeding /steps/12/speech (major): the same. Accepted with other wording.
- infant-feeding /steps/14/text (major): the same. Accepted with other wording.
- infant-sleep /scope (minor): "Mittagsschlaf" is narrower than naps. Accepted with other wording: "beim Schlaf am Tag".
- kidnap-prevention /steps/1/text (major): the confirmation of the permission is missing. Accepted.
- landslide /steps/1/text (major): the flow is limited to mud and debris. Rejected: in this step the flow is the landslide flow of rocks and debris, and "Strom" alone can mean electricity.
- landslide /steps/2/text (major): the bridge warning leaves out water. Accepted with other wording.
- lightning-strike /steps/2/text (major): "Defibrillator" does not say AED. Rejected: it is the fixed glossary term and the usual public word for an AED. Changed later: the text now has "Defibrillator (AED)".
- lightning-strike /steps/5/text (major): the same. Rejected: glossary term. Changed later: the text now has "Defibrillator (AED)".
- lightning-strike /steps/5/text (major): the weight limit seems to apply to the pads or adults. Accepted.
- low-blood-sugar /steps/7/text (major): "Autofahren" is narrower than driving. Accepted with other wording.
- light-and-heat-without-power /steps/3/text (major): "was brennt" means things that burn already. Accepted with other wording.
- light-and-heat-without-power /steps/4/text (major): the sentence can let a child watch the candle. Accepted with other wording.
- living-with-uncertainty /steps/4/text (major): the choice of services is too narrow. Accepted with other wording. The guide bereavement uses the same line.
- lost-outdoors /steps/6/text (minor): "signalisiere um Hilfe" is wrong German. Accepted.
- marine-injury /steps/0/text (major): the airflow check became a general breathing check. Accepted: now "höchstens {check} Sekunden lang, ob Luft strömt".
- marine-injury /steps/0/speech (major): same defect. Accepted.
- marine-injury /steps/2/text (major): stings around the throat were missing. Accepted with other wording: now "im Mund, im Rachen, um den Mund herum oder am Hals".
- marine-injury /steps/3/text (major): the limit counted breaths, not attempts. Accepted with other wording: the suggestion added a placeholder that the English sentence does not have.
- marine-injury /steps/3/speech (major): same defect. Accepted with other wording.
- marine-sting /title (minor): the title does not name stings. Rejected: titles are fixed.
- marine-sting /steps/2/text (major): a sting on the throat was only a sting inside the throat. Accepted with other wording: now "im Rachen oder am Hals", because the Russian means inside.
- maternal-emergency /steps/1/text (major): "bei jeglichem Gewebe" was unclear. Accepted with other wording: now "wenn Gewebe abgeht".
- medical-devices-without-power /steps/1/text (major): "Akkus" excluded disposable batteries. Accepted.
- medical-devices-without-power /steps/6/text (major): same defect. Accepted.
- minor-wound /steps/3/text (minor): the pronoun did not agree with "Pflaster". Accepted with other wording: now "die Abdeckung".
- missed-check-in /steps/3/text (major): "ein Foto angeben" is wrong. Accepted with other wording.
- missing-relative /steps/5/text (major): "ein Foto angeben" is wrong. Accepted.
- newborn-ill /steps/0/text (major): the last "wenn" clause could read as an extra condition. Accepted: now "oder wenn".
- opioid-overdose /steps/2/text (critical): the infant sentence lost its conditions. Accepted with other wording: now one sentence with the same conditions.
- older-fall /steps/4/text (major): "ein hängendes Gesicht" is unclear. Accepted with other wording: now "eine herabhängende Gesichtshälfte".
- older-weather /steps/1/text (major): the card name has no heat exhaustion. Rejected: the card title is „Hitzschlag“, the English name is stale.
- out-of-water /steps/3/text (major): "telefonisch" excluded other ways to call for help. Accepted with other wording: now "Hilfe angefordert".
- out-of-water /steps/5/text (major): "Schaumschicht" excluded other scum. Accepted with other wording: now "Schaum oder Belag auf der Oberfläche".
- panic-attack /steps/6/text (minor): "Sprich ärztlich" is not German usage. Accepted.
- partner-stalking /steps/1/text (major): calls from home were limited to the landline. Accepted: the shared sentence already had the fix.
- person-in-water /steps/0/text (major): "Wasserrettung" for lifeguard. Rejected: the glossary sets this term. Changed later: the text now has "Rettungsschwimmer".
- person-in-water /steps/1/text (major): "Strecke ... aus" did not mean to spread arms and legs. Accepted: now "Spreize Arme und Beine".
- person-in-water /steps/3/text (major): "über der Brust" did not mean across the chest. Accepted: the shared sentence already had "quer vor der Brust".
- pet-breathing /steps/1/text (major): it was unclear that the initial breaths are given only once. Accepted with other wording: now "nur einmal".
- pet-livestock /steps/0/text (minor): "Allergien vorbereiten" is wrong. Accepted.
- pets /steps/4/text (major): "Marke" did not identify the pet. Accepted with other wording: now "Erkennungsmarke".
- phone-surveillance /steps/1/text (minor): "konnte" did not cover present access. Accepted: the shared sentence has the fix.
- phone-surveillance /steps/7/text (minor): genitive of "Apple Account". Accepted with other wording: now "das Passwort für deinen Apple Account".
- phone-surveillance /steps/8/text (minor): same defect. Accepted with other wording.
- phone-surveillance /steps/11/text (major): "Tu beides" told the reader to do both. Accepted with other wording: now "Tu das eine wie das andere nur, wenn".
- public-building-fire /steps/2/text (major): "im Gebäude Schutz suchen" loses the order to stay in place. Accepted with other wording: "an Ort und Stelle Schutz zu suchen".
- public-building-fire /steps/3/text (minor): "nenne ... dass" is not correct grammar. Accepted with other wording: "sag, wo du bist und dass du Hilfe brauchst".
- public-harassment /steps/1/text (major): one passenger became several passengers. Accepted.
- recovery-position /title (minor): the title joins an adjective and a verb. Rejected: titles are fixed and the meaning is clear.
- power-budget /steps/2/text (major): the text added devices to a power value. Accepted with other wording: "die Leistung der bereits laufenden Verbraucher".
- power-cut /steps/5/text (major): "Gewitter" is narrower than "storm". Rejected: the Russian text says thunderstorm ("при грозе").
- power-cut /steps/12/text (major): "Gewitter" is narrower than "storms". Rejected: the Russian text says thunderstorm ("в грозу").
- power-restored /steps/0/text (major): "Gewitter" is narrower than "storm". Rejected: the Russian text says thunderstorm ("в грозу").
- power-restored /steps/1/text (major): "Hochwasser" can exclude indoor flooding. Accepted: now "nach einer Überflutung".
- power-restored /steps/2/text (major): "Gewitter" is narrower than "storms". Rejected: the same sentence in power-cut has thunderstorm in Russian.
- rip-current /steps/0/text (major): "keine Luft mehr bekommst" means no breath at all. Accepted: now "schlecht Luft bekommst".
- rip-current /steps/0/speech (major): the same defect in the speech. Accepted: the same line.
- rib-injury /steps/1/text (major): the ban covered only food and drink, not oral medicine. Accepted: now "gib der Person nichts durch den Mund".
- river-crossing /steps/6/text (major): "wechsle den Griff" does not say "reverse". Rejected: the Russian text also says to change the grip, and the turn follows directly.
- safe-location-sharing /steps/1/text (major): "eigenes Konto" does not mean a separate account. Accepted.
- safer-water /steps/8/text (major): the ban could apply to cleaning containers. Accepted with other wording: "Nimm für Trinkwasser niemals die Reinigungslösung für Behälter".
- safer-water /steps/13/text (major): the time limit for iodine was not clear. Accepted with other wording: "verwende es nie länger als einige Wochen am Stück".
- seizure /steps/5/text (major): the position of the infant's head was not clear. Accepted with other wording: "den Kopf gestützt und etwas tiefer als den Körper".
- seizure /steps/6/text (major): "nicht wegbewegen" forbids only moving the person away. Accepted.
- seizure /steps/8/text (major): the position of the infant's head was not clear. Accepted with other wording, the same as in step 5.
- self-harm-risk /steps/4/text (minor): "ärztlich sprechen" is not correct German. Accepted with other wording: "mit ärztlichem Personal".
- sepsis /steps/0/text (minor): the adjective endings do not agree with "Lippen". Accepted with other wording: "wenn Haut, Lippen oder Zunge ... sind".
- sepsis /steps/2/text (major): "Schüttelfrost" is narrower than "shivering". Rejected: the Russian text says chills, it is the usual German sepsis sign, and "Kältegefühl" is also in the list.
- severe-bleeding /steps/1/text (major): "verletztes Augenlid" is wider than a cut eyelid. Accepted with other wording: "ein Schnitt am Augenlid".
- severe-bleeding /steps/7/text (major): doubt alone could start CPR. Rejected: the German condition has the same structure as the English and starts with "Wenn sie nicht reagiert".
- silent-help /steps/1/text (major): "Tippen" can mean typing. Accepted: now "Klopfen".
- silent-help /steps/1/regional/GB/text (major): "tippe" can mean typing. Accepted: now "klopfe".
- smoke-inhalation /steps/0/text (major): "die Atmung ist unsicher" does not say that the helper is unsure. Accepted with other wording: now "du bist unsicher".
- smoke-inhalation /steps/1/text (major): "Du bist in Seitenlage" puts the helper on the side. Accepted with other wording: "Du bist nicht sicher, ob die Person in Seitenlage atmet?".
- smoke-inhalation /steps/1/text (major): "die Atmung ist unsicher". Accepted with other wording, the same as in step 0.
- smoke-inhalation /steps/2/text (major): "Du bist in Seitenlage". Accepted with other wording, the same as in step 1.
- smoke-inhalation /steps/2/text (major): "die Atmung ist unsicher". Accepted with other wording, the same as in step 0.
- smoke-inhalation /steps/3/text (major): "Du bist in Seitenlage". Accepted with other wording, the same as in step 1.
- smoke-inhalation /steps/3/text (major): "die Atmung ist unsicher". Accepted with other wording, the same as in step 0.
- snake-bite /steps/0/text (minor): the limb is not connected to the verb. Accepted with other wording: "Sorge dafür, dass die Person sich still hält und besonders die gebissene Gliedmaße nicht bewegt".
- snake-bite /steps/5/text (major): "geschwollener oder enger Hals" can mean the outer neck. Accepted with other wording: "eine Schwellung im Hals oder ein Engegefühl im Hals".
- spider-scorpion /steps/0/text (major): "anschwellender Hals" and "Schwächegefühl" are not exact. Accepted with other wording: "eine Schwellung im Hals, das Gefühl, gleich ohnmächtig zu werden". "Feuchte Haut" stays.
- spider-scorpion /steps/3/text (major): the condition "alert" covered only lying down. Accepted.
- spot-drowning /steps/0/speech (major): "telefonisch Rettung" is limited to the phone and is not good German. Accepted with other wording: "Alarmiere sofort Rettungskräfte".
- spiked-drink /steps/0/text (major): the injection could be into the drink. Accepted with other wording: "der betroffenen Person etwas gespritzt".
- spiked-drink /steps/4/text (minor): one friend became several friends. Accepted with other wording: "eine befreundete Vertrauensperson".
- splinter /steps/2/text (major): "nicht fest zu" allowed loose taping. Accepted: now "Klebe sie nicht zu".
- stairwell-smoke /steps/0/text (major): "Gebäudeplan" means a floor plan. Accepted: now "Brandschutzplan des Gebäudes", as in home-fire-plan.
- stairwell-smoke /steps/1/text (major): "Gebäudeplan" means a floor plan. Accepted.
- stairwell-smoke /steps/3/text (critical): "nur" could also limit the stairs to an order from firefighters. Accepted.
- stairwell-smoke /steps/3/text (major): "Wohnung in der Nachbarschaft" can be in another building. Accepted: now "Nachbarwohnung".
- storage-fire /steps/0/text (major): "bringt euch alle" loses the task of the reader. Accepted with other wording: "bring alle sofort hinaus".
- stranded-injury /steps/4/text (minor): "eine Verletzung bewegen" is not correct. Accepted with other wording: "ohne den verletzten Körperteil zu bewegen".
- stroke /scope (major): "hängendes Gesicht" is not clear. Accepted: now "herabhängende Gesichtshälfte".
- strong-wind /steps/0/text (major): "Innenraum" can be any room. Accepted: now "innen liegender Raum".
- submerged-person /steps/0/text (major): "Wasserrettung" for lifeguard. Rejected: the glossary sets this term, as decided for person-in-water. Changed later: the text now has "Rettungsschwimmer".
- submerged-person /steps/0/speech (major): "Wasserrettung" for lifeguard. Rejected: the glossary sets this term. Changed later: the text now has "Rettungsschwimmer".
- sudden-confusion /steps/0/text (major): "bringt euch alle" changes between plural and singular. Accepted with other wording: "bring alle sofort nach draußen".
- sudden-confusion /steps/2/text (major): "hängendes Gesicht" is not clear. Accepted: now "herabhängende Gesichtshälfte".
- sudden-confusion /steps/3/text (minor): the card name omits heat exhaustion. Rejected: the English name is stale and the glossary sets "Hitzschlag".
- stolen-phone /steps/0/text (major): "nicht sicher bist" can mean unsure. Accepted: now "nicht in Sicherheit".
- stolen-phone /steps/3/text (major): "wichtige Konten" is not "sensitive". Accepted: now "sensible Konten".
- swept-off-rocks /steps/0/text (minor): "rufe telefonisch Rettung" is not good German. Accepted: now "wähle jetzt den Notruf".
- swept-off-rocks /steps/0/speech (minor): the same problem. Accepted.
- threat-now /steps/2/text (major): "Streite und kämpfe nicht darum" can sound like an order to argue. Accepted.
- tornado /scope (minor): "Trichter" is not clearly a funnel cloud. Accepted: now "Trichterwolke".
- tourniquet /steps/4/text (minor): "sie" does not agree with "Arm oder Bein". Accepted with other wording: "wenn ein Knochenbruch möglich ist".
- trapped-by-fire /steps/3/text (major): "die Person" meant only one missing person. Accepted with other wording: "wo Vermisste sein könnten".
- trapped-by-fire /steps/4/text (major): the type of help was missing. Accepted with other wording: "wer welche Hilfe braucht".
- tsunami /steps/0/text (major): "geh direkt am Wasser" can be an order to walk along the water. Accepted.
- tsunami /steps/2/text (major): "Schutzgebäude" excludes sites that are not buildings. Accepted with other wording: "ausgewiesener hoch gelegener Zufluchtsort (vertikale Evakuierung)".
- tsunami /steps/3/text (major): the same problem. Accepted with the same wording.
- tick-bite /steps/0/text (minor): "geschwollene" does not agree with all nouns. Accepted with other wording: "erschwerte Atmung, Schwellung an Lippen, Mund, Zunge oder Rachen".
- tick-bite /steps/4/text (major): "hängendes Gesicht" is not clear. Accepted with other wording: "herabhängende Gesichtshälfte".
- toilet-without-water /steps/6/text (major): the two times could be read as one condition. Accepted with other wording.
- unresponsive /steps/2/text (major): "nach dem Ertrinken" can suggest a dead person. Accepted: now "nach einem Ertrinkungsunfall".
- unresponsive /steps/3/text (major): "nicht ertrunken" can read as "not dead". Accepted with other wording: "Erwachsenen ohne Ertrinkungsunfall".
- unresponsive /steps/3/text (major): "nach dem Ertrinken" can suggest a dead person. Accepted: now "nach einem Ertrinkungsunfall".
- unresponsive /steps/3/text (major): AED became "Defibrillator". Rejected: the glossary sets "Defibrillator" for AED, and the sentence says that the device gives prompts. Changed later: the text now has "Defibrillator (AED)".
- unsafe-at-home-child /steps/0/text (major): "kämpfen" is too narrow for fighting. Accepted: now "streiten oder sich schlagen".
- violence-at-home-now /steps/0/text (major): the warning about traced calls was weaker, and only a landline was named. Accepted with other wording: "Anrufe vom Telefon zu Hause ... können zurückverfolgt werden", because the Russian means the home phone.
- violence-at-home-now /steps/2/text (major): "hängendes Gesicht" is unclear for facial droop. Accepted with other wording: "einer herabhängenden Gesichtshälfte", as in other guides.
- volcanic-eruption /steps/2/text (major): the condition was the place of the ash, not the place of the reader. Accepted.
- water-seizure /steps/0/text (major): "Wasserrettung" for lifeguard. Accepted with other wording: the glossary term stays, but "Rufe laut nach" now makes the shout clear.
- water-seizure /steps/0/speech (major): same. Accepted with other wording.
- water-seizure /steps/1/text (major): all ventilation was prohibited, not only mouth-to-mouth breaths. Accepted with other wording.
- water-seizure /steps/1/speech (major): same. Accepted with other wording.
- water-seizure /steps/2/text (major): "überstrecken" is narrower than tilting. Accepted: "ohne den Hals zu neigen".
- water-seizure /steps/2/text (major): "nicht ertrunken". Accepted with other wording: "ohne Ertrinkungsunfall".
- water-seizure /steps/2/text (major): "nach Ertrinken" can suggest a dead person. Accepted.
- water-seizure /steps/2/speech (major): "überstrecken". Accepted.
- water-seizure /steps/2/speech (major): "nicht ertrunken". Accepted with other wording.
- water-seizure /steps/2/speech (major): "nach Ertrinken". Accepted.
- vehicle-charging /steps/1/text (minor): singular "Warne" and plural "steigt". Rejected: all people must get out, and a singular form would lose this. Changed later: the text now has the singular form in both verbs.
- washing-without-shower /scope (major): "wenig sicherem Wasser" can mean water that is not very safe. Accepted with other wording: "einer kleinen Menge sicherem Wasser".
- wildfire-near-home /steps/0/choices/2/label (major): "eingeschlossen" suggests a person trapped in the car. Accepted: now "vom Fluchtweg abgeschnitten".
- wildfire-near-home /steps/1/choices/1/label (major): same. Accepted.
- water-uses /steps/2/text (major): "sicherer gelagerter Vorrat" can mean "stored more safely". Accepted with other wording: "ein gelagerter Vorrat an sicherem Trinkwasser".
- weather-prepare /steps/0/text (major): "wohnst" left out temporary guests in a mobile home. Accepted with other wording: "in einem Mobilheim bist".
- wilderness-no-signal /steps/0/text (major): "Bitte jemand anderen anzurufen" can mean "call someone else". Accepted.
- wildfire-smoke /steps/5/text (minor): the return limit applied to any departure. Accepted with other wording: "wegen des Feuers verlassen hast", which also covers people who left without an order.
- wildfire-trapped /steps/0/text (major): a bare "Evakuiere jetzt" tells the reader to evacuate others. Accepted with other wording: "Bring dich jetzt in Sicherheit".
- wildfire-trapped /steps/3/text, /steps/6/text, /steps/7/text (minor, three findings): "wegkannst" is one word. Accepted.
- witness-attack /steps/0/text (minor): a comma was missing. Accepted.
- witness-attack /steps/1/text (major): the German asked only whether there are weapons and injuries. Accepted.
- app.shelter /3 (major): the reader could continue while the shock wave still passes. Accepted: now "Sobald die Druckwelle vorbei ist".
- app.shelter /5 (minor): the room for the pet excluded the person who brushes it. Accepted.
- app.shelter /9 (major): "Feuerzeugbenzin" was too narrow for lighter fluid. Accepted: now "flüssige Anzünder", also in wood-stove.
- wound-infection /steps/0/text (major): trouble moving seemed to qualify numbness. Accepted, also in the shared sentence of other cards.
- wound-infection /steps/1/text (major): the tetanus condition left out people without any vaccination. Accepted with other wording.

## Findings of the translation model

These defects were found in the comparison with the English text. All are corrected.

- cpr-adult /steps/11/text: "immer wieder" was weaker than "keep checking". Now "fortlaufend".
- dam-failure /steps/2/text: "rufe Hilfe" can mean shouting. Now "rufe telefonisch Hilfe".
- chemical-release /steps/10/text: "Notdienste" is not clear. Now "Einsatzkräfte".
- chemical-decontamination /steps/0/text: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- abdominal-pain /steps/0/text: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- mercury-spill /steps/0/text: "Notdienste" is not clear. Now "Leitstelle".
- mercury-spill /steps/8/text: "Notdienste" is not clear. Now "Leitstelle".
- after-drowning /steps/0 to /steps/5, text and speech: "Kopfsprung" covers only headfirst dives. Now "Sprung ins Wasser oder Tauchgang".
- after-drowning /steps/0, text and speech: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- after-drowning /steps/3, text and speech: "immer wieder" was weaker than "keep checking". Now "fortlaufend".
- after-drowning /steps/2/continuations/0/label: "keine Verletzungsgefahr" means no danger of an injury. Now "kein Verdacht auf Verletzung".
- abuse-warning-signs /steps/1/text: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- after-strangulation /steps/0, /steps/3, /steps/5 and after-sexual-assault /steps/0: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- after-strangulation /steps/1, allergic-reaction /steps/3 and /steps/6: "kaum" set a higher threshold than "responds poorly". Now "vermindert oder gar nicht".
- after-strangulation /steps/3/text: "Hole ... ärztliche Behandlung" is not correct German usage. Now "Dringende ärztliche Behandlung brauchst du auch bei".
- allergic-reaction /steps/3 and /steps/8: "Lass die Person nicht stehen oder gehen" can mean "do not let the person leave". Now "Die Person darf nicht stehen oder gehen".
- altitude-sickness /steps/0 and /steps/3: "Ruhe dich ohne Notfallzeichen aus" did not state a condition. Now "Wenn es keine Notfallzeichen gibt".
- after-trauma /scope: "taub" can mean deaf. Now "innerlich taub".
- avalanche /steps/6/text: "am letzten Tag" does not mean "in the last day". Now "in den letzten vierundzwanzig Stunden".
- await-rescue /steps/1/text: "etwas Leuchtendes" can mean a lamp. Now "einen Gegenstand in leuchtender Farbe".
- battery-warning /steps/3/text: "Schalte ... nur aus" could mean "only switch off". The condition is now clear.
- camp-site /steps/7/text: "Grabstellen" means graves, not diggings of a bear. Now "aufgewühlte Erde".
- broken-bone /steps/2/text: "immer wieder" was weaker than "keep checking". Now "fortlaufend".
- burns /steps/3/text: a chemical burn was called "Verbrennung". Now "Verätzung durch Chemikalien".
- break-free /steps/1/text and camping-carbon-monoxide /steps/1/text: "Atemnot" was narrower than "trouble breathing". Now "Atembeschwerden".
- break-free /steps/3, campfire /steps/8 and campfire-out /steps/5: "Rufe Hilfe" sounds like shouting. Now "telefonisch Hilfe".
- bereavement /steps/0/text: "taub" can mean deaf. Now "innerlich taub".
- caregiver-abuse /steps/4/text: "im Freundeskreis" lost the word "trusted". Fixed.
- child-danger /steps/0/text: "Atemnot" is narrower than "difficulty breathing". Now "Atembeschwerden", as in the glossary.
- clothes-on-fire /steps/2, /steps/3, /steps/4 text: "Sonst wechsle..." after the "außer" sentence could tell an untrained person to give breaths. Now "Wenn du beatmest, wechsle...".
- clothes-on-fire /steps/2, /steps/3, /steps/4 text: "gerade hebt" can mean "is rising now". Now "leicht hebt", as in the Russian.
- cold-water /steps/1 text and speech: "Strecke Arme und Beine zur Seite" is not a natural instruction for the legs. Now "Spreize Arme und Beine".
- child-support /steps/0/text: "Notdienste" is not the glossary term. Now "Einsatzkräfte".
- children-near-water and cold-water: the speech repeated the longer text. It now follows the English speech. This resolves the speech findings that were rejected first.
- debris-flow /steps/0 to /steps/3 text: "Strom" can mean electricity, for example in "Melde den Strom". Now "Mure".
- cracking-ice /steps/2/text: "rufe Rettung" sounds like shouting. Now "wähle den Notruf".
- cpr-child /steps/2/text: "nur auf den Rücken, um..." could mean "only onto the back". Now "nur dann auf den Rücken, wenn...".
- cpr-child /steps/3/text: "Atemnot" is narrower than "breathing difficulty". Now "Atembeschwerden".
- cook-without-power /steps/10/text: "Atemnot" is narrower than "difficulty breathing". Now "Atembeschwerden".
- cracking-ice and dam-danger: the speech repeated the longer text. It now follows the English speech. This resolves the speech findings that were rejected first.
- difficulty-breathing /steps/3/text: "wechsle die Serien ab" was wrong grammar. Now "wechsle zwischen den beiden Serien ab".
- difficulty-breathing /steps/4/text: "wechsle ... Schläge ... und ... Bruststöße ab" was wrong grammar. Now "gib abwechselnd...".
- diving-injury /scope and /steps/0/text: "Kopfsprung" covered only headfirst dives. The Russian source says any jump into water. Now "Sprung ins Wasser". The fixed title still says "Kopfsprung".
- earthquake /steps/0/regional/GE/text: "geh unter einem Tisch tief hinunter" sounded like going downstairs. Now "duck dich unter einen stabilen Tisch".
- earthquake /steps/7/text: "Geh tief hinunter" outdoors sounded like going downhill. Now "Duck dich tief".
- exposed-heat /steps/1/text: "Rufe sofort an" did not say whom to call. Now "Wähle ... sofort den Notruf".
- exposed-heat /steps/2/text: "kühle ab" was wrong grammar and had no object. Now "sorge für Abkühlung".
- face-injury /steps/0/text: "schmerzenden oder steifen Hals" as an ambulance sign can mean the throat. Now "Nacken".
- family-abduction /steps/1/text: "Gib ... ein aktuelles Foto ... an" is wrong for handing over a photo. Now "gib ein aktuelles Foto weiter".
- evacuation-by-car /steps/3/text: "Wenn alles bereitliegt" made taking items depend on all being ready. Now "soweit sie bereitliegen".
- evacuation-with-infant /steps/1/text: same condition. Now "Nimm mit, was griffbereit ist".
- flood-at-home /steps/4/text: "Schnappen" is not the sound of an electrical fault. Now "Knacken".
- family-separated /steps/1/text: "ihn" had no clear reference and the place was not named. Now "im Gebäude Schutz zu suchen ... dass du es sicher verlassen kannst".
- flood-mould /steps/8/text: "Streiche nicht über Schimmel" can mean "do not stroke mould". Now "Überstreiche Schimmel nicht mit Farbe".
- flood-mould /steps/10/text: "die Kleidung von der Reinigung" can mean clothes from the dry cleaner. Now "die Kleidung, die du beim Reinigen getragen hast".
- frostbite /steps/8/text: "stich sie nicht auf" covered only puncture of blisters. Now "öffne sie nicht".
- heart-attack /steps/0/text: "Atemnot" was too severe for "breathlessness". Now "Kurzatmigkeit".
- heart-attack /steps/2/text: "kaum" was narrower than a poor response. Now "schlecht".
- gas-smell /steps/6/text: "kaum" was narrower than "respond poorly". Now "schlecht".
- generator-safety /steps/6/text: "ihn" had no reference at the start of the step. Now "den Generator".
- hypothermia /steps/6/text: "Decke auch den Kopf zu" can mean that the face is covered too. Now "Bedecke auch den Kopf".
- ice-self-rescue /steps/2/speech: "Bleib bis zum Ufer unten" is not clear on ice. Now "flach auf dem Eis".
- insect-sting /steps/2/text: the verb "zieh" had no "heraus".
- infant-feeding /steps/4/text: "Sturmwasser" is not the word for storm water. Now "abfließendes Regenwasser".
- infant-feeding /steps/6/text: "Gieße niemals" did not say what is forbidden. Now "Gieße ihm niemals Nahrung in den Mund".
- intimate-image-threats /steps/3/text: "Daten" reads as data, not dates. Now "Datumsangaben".
- living-with-uncertainty /steps/0/text: "sobald du sicher bist, was..." reads as "when you are certain what". Now "Wenn du in Sicherheit bist, benenne...".
- kidnapped /steps/2/text: "bleib unten" is not clear. Now "halte dich tief am Boden".
- low-blood-sugar /steps/0/text: "vermeide Bewegungen" did not say that the reader must not move the person. Now "bewege die Person möglichst nicht".
- marine-injury /steps/0 and /steps/3, text and speech, and /steps/3/continuations/0/label: "nicht ertrunken" can mean "not dead" (trap reported by the coordinator). Now "ohne Ertrinkungsunfall" or "kein Ertrinkungsunfall".
- out-of-water /steps/1/text: "Rufe ... sofort an" did not say whom to call. The shared sentence already had "Wähle ... den Notruf".
- panic-attack /steps/1/text: "Atemnot" was too severe for "breathlessness". Now "Kurzatmigkeit".
- older-fall /steps/1/text: "daneben" was not "around" a fracture or stuck object. Now "rundherum".
- pet-breathing /steps/0/text: "schwere Atmung" means heavy breathing. Now "erschwerte Atmung".
- pet-lost /steps/1/text: "ein aktuelles Foto angeben" is wrong. Now "Gib ihnen ein aktuelles Foto und nenne".
- recovery-position /scope: "kaum reagieren" was wrong for "responds poorly". Now "nur schlecht reagieren".
- public-building-fire /steps/2/text: "sobald du dich bewegt hast" did not say that the person changed location. Now "sobald du den Ort gewechselt hast".
- robbery /steps/4/text: "jede beteiligte Person" could include victims and witnesses. Now "jede Person, die dich überfallen hat".
- river-rescue /steps/2/text and speech: "Wechsle Herzdruckmassage und Beatmungen ab" is not correct grammar. Now "Wechsle zwischen Herzdruckmassage und Beatmungen".
- seizure /steps/5/text: "kaum reagiert" was wrong for "responding poorly". Now "schlecht oder gar nicht reagiert".
- seizure /steps/5/links/0/label: the same defect in the label. Now "reagiert schlecht oder gar nicht".
- spiked-drink /scope: the injection could be into the drink. Now "jemandem eine Substanz gespritzt".
- suicidal-thoughts /steps/3/text: "wenn du jetzt sicher bist" can mean "sure". Now "in Sicherheit".
- stairwell-smoke /steps/1/text: "du sicher bist" can mean "sure". Now "in Sicherheit".
- stairwell-smoke /steps/4/text: "die Person" meant only one missing person. Now "Vermisste".
- stolen-phone /steps/0/text: "zu dem Ort auf einer Karte" was not clear. Now "zu dem Ort, den eine Karte anzeigt".
- swept-off-rocks /steps/0/text: "Wenn du schwimmen kannst" can mean "if you know how to swim". Now "Sobald".
- tornado /steps/0/text: "Innenraum" can be any room. Now "innen liegender Raum".
- tornado /steps/2/text: "geh tief hinunter" in a car was not clear. Now "duck dich tief".
- tourniquet /steps/0/text: "ob du sicher bist" can mean "sure". Now "ob es für dich sicher ist".
- trapped-by-fire /steps/0/text: "Wohnung in der Nachbarschaft" can be in another building. Now "Nachbarwohnung".
- trip-plan /steps/0/text: "Daten" can mean data. Now "Datum".
- unresponsive /steps/4/text: it was not clear that the head of the infant, not the infant, must be a little lower than the body. Now "stütze dabei den Kopf so, dass er etwas tiefer liegt als der Körper".
- ups /steps/2/text: "Trenne bei Überlast nicht notwendige Verbraucher" could read as "do not disconnect necessary loads". Now "alle Verbraucher, die nicht unbedingt nötig sind".
- vehicle-charging /steps/1/text: "Akku" left out the starter battery. Now "ein Akku oder eine Batterie".
- wildfire-near-home /steps/0/choices/1 and 3, /steps/1/choices/0 and 2 (labels): "eingeschlossen" had the same defect for people on foot and near a building. Now "vom Fluchtweg abgeschnitten".
- water-uses /steps/7/text: "Ausfluss" is not the usual word for wound discharge. Now "Eiter oder anderer Flüssigkeit aus der Wunde".

## Findings of the second check

- after-drowning /steps/0/text (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- after-drowning /steps/0/speech (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- after-drowning /steps/1/text (major): “Auch nach einer Besserung” does not clearly convey that medical care is required even after complete recovery. Accepted with other wording.
- after-drowning /steps/1/text (critical): “Und” makes a dive and possible injury appear to be required together, although either alone calls for keeping the neck still. Accepted with other wording.
- after-drowning /steps/1/speech (major): “Auch nach einer Besserung” does not clearly convey that medical care is required even after complete recovery. Accepted with other wording.
- after-drowning /steps/1/speech (critical): “Und” makes a dive and possible injury appear to be required together, although either alone calls for keeping the neck still. Accepted with other wording.
- after-drowning /steps/4/text (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- after-drowning /steps/4/speech (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- after-drowning /steps/5/text (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- after-drowning /steps/5/speech (critical): “Und” makes a dive and possible neck injury appear to be required together, although either alone calls for the jaw lift without neck tilt. Accepted with other wording.
- break-free /steps/3/text (major): “Telefonisch” restricts calling for help to a telephone, excluding shouting for help when a phone is unavailable. Accepted with other wording.
- child-abducted /steps/0/text (minor): “Name” lacks the required accusative ending. Accepted.
- cpr-adult /steps/1/text (critical): “Und” replaces “or”, suggesting that both a dive and a possible neck injury are required before trying the jaw lift without head tilt. Accepted with other wording.
- cpr-adult /steps/5/text (critical): “Und” replaces “or”, suggesting that both a dive and a possible neck injury are required before trying the jaw lift without head tilt. Accepted with other wording.
- cpr-child /steps/5/text (major): “Without bending the neck too far” becomes an absolute prohibition on tilting the neck, contradicting the instruction to tilt the head further. Accepted with other wording.
- difficulty-breathing /steps/2/text (major): The translation drops the AED specification and refers to any defibrillator, including manual devices. Accepted with other wording.
- hypothermia /steps/1/text (major): The translation drops the AED specification and refers to any defibrillator, including manual devices. Accepted with other wording.
- hypothermia /steps/2/text (major): The translation drops the AED specification and refers to any defibrillator, including manual devices. Accepted with other wording.
- hypothermia /steps/3/text (major): The translation drops the AED specification even though the subsequent instructions refer to an automated device. Accepted with other wording.
- lightning-strike /steps/5/text (major): The translation drops the AED specification even though the subsequent instructions refer to an automated device. Accepted with other wording.
- marine-injury /steps/0/text (major): “Eingeklemmt” narrows “trapped” to being physically wedged or pinned, excluding other situations where someone cannot get free. Accepted with other wording.
- marine-injury /steps/0/speech (major): “Eingeklemmt” narrows “trapped” to being physically wedged or pinned, excluding other situations where someone cannot get free. Accepted with other wording.
- marine-sting /steps/2/text (minor): “Großbritannien” excludes Northern Ireland from the stated UK coverage. Accepted.
- medical-devices-without-power /steps/1/text (major): “Notstromplan” restricts the agreed backup plan to alternative electrical power, potentially excluding other agreed measures. Accepted.
- medical-devices-without-power /steps/1/text (major): “Im Hochwasser standen” restricts the testing requirement to equipment exposed to high water, potentially excluding equipment flooded by other causes. Accepted.
- medical-devices-without-power /steps/6/text (major): “Nach einem Hochwasser” narrows the flooding condition and can exclude indoor flooding from other causes. Accepted with other wording.
- seizure /steps/6/text (major): The translation omits the harness as a separate restraint that must remain fastened. Accepted with other wording.
- seizure /steps/8/text (minor): The translation loses the specific reference to an automated external defibrillator (AED). Accepted with other wording.
- stairwell-smoke /steps/0/text (minor): The question incorrectly combines an elliptical question with declarative word order. Accepted.
- stairwell-smoke /steps/0/text (major): The instruction to crawl low under smoke indoors is restricted to the flat, excluding other indoor areas. Accepted with other wording.
- unresponsive /steps/2/text (critical): Uncertainty is no longer explicitly limited to breathing and can be read as an independent reason to start CPR even when the person responds. Accepted.
- unresponsive /steps/2/text (critical): The final reassessment instruction makes general uncertainty an alternative to the combined conditions of unresponsiveness and abnormal or uncertain breathing. Accepted.
- unresponsive /steps/3/text (critical): The question makes general uncertainty an independent CPR trigger instead of requiring no response and abnormal or uncertain breathing. Accepted.
- unresponsive /steps/3/text (major): The translation loses the requirement for an automated external defibrillator and refers to any defibrillator. Accepted with other wording.
- unresponsive /steps/4/text (major): The placement of “oder du daran zweifelst” makes it unclear that continued unresponsiveness is required in both breathing scenarios. Accepted with other wording.
- water-seizure /steps/0/text (major): “Wasserrettung” denotes a rescue service rather than the nearby lifeguard the reader should shout for. Accepted.
- water-seizure /steps/0/speech (major): “Wasserrettung” denotes a rescue service rather than the nearby lifeguard the reader should shout for. Accepted.
- wildfire-trapped /steps/0/text (major): “Bring dich jetzt in Sicherheit” loses the explicit instruction to evacuate when a safe route exists and could be understood as sheltering in place. Accepted with other wording.
- after-fire /steps/0/text (major): “Gasversorger” identifies the gas supplier, which may differ from the emergency gas service that handles leaks. Accepted with other wording.
- broken-bone /steps/6/text (minor): “Bei Arm oder Handgelenk” omits the injury, and “es” does not agree with the masculine “Arm”. Accepted with other wording.
- campfire /steps/8/text (major): “Telefonisch” restricts calling for help to a telephone, excluding other ways of summoning help when there is no signal. Accepted with other wording.
- campfire-out /steps/5/text (major): “Telefonisch” restricts calling for help to a telephone, excluding other ways of summoning help when there is no signal. Accepted with other wording.
- children-near-water /steps/0/speech (major): “Auf Armlänge” suggests maintaining a distance of one arm’s length instead of keeping toddlers within immediate reach. Accepted with other wording.
- contact-plan /steps/0/text (major): “Sobald sie in Sicherheit ist” makes the contact person’s safety the condition for sending a message instead of each sender’s safety. Accepted with other wording.
- dam-danger /steps/0/speech (major): “Wehre” narrows the initial instruction to weirs and omits other types of dams. Accepted with other wording.
- dehydration /steps/2/text (critical): The German makes inability to sit or drink enough sound like an additional condition for calling an ambulance for the preceding symptoms, although each symptom independently warrants a call. Accepted with other wording.
- family-separated /steps/1/text (major): “Im Gebäude” adds a restriction to sheltering inside a building, excluding other designated places of shelter. Accepted.
- home-fire-plan /steps/4/text (major): “Bei Rauch” loses the instruction to crawl below the smoke layer. Accepted with other wording.
- infant-feeding /steps/0/text (major): The cutoff for stored milk is changed from before exposure to before the radiation release, potentially excluding safe milk stored before the parent was exposed. Accepted with other wording.
- lost-outdoors /steps/6/text (major): The German says that assistance can last hours or days, rather than that it may take that long to arrive. Accepted with other wording.
- rib-injury /steps/1/text (major): “Wegen Atemwegen” fails to specify that movement is permitted to keep the airway open. Accepted.
- safer-water /steps/13/text (minor): The recommendation to avoid prolonged iodine use is strengthened into an absolute prohibition. Accepted with other wording.
- trip-plan /steps/0/text (major): The singular “Datum” replaces multiple dates, and “Übernachtungen” omits the locations of overnight stops needed to trace the route. Accepted with other wording.
- vehicle-charging /steps/1/text (minor): The instruction switches from a singular to a plural imperative within the same sentence, changing who is addressed. Accepted.

## Findings of the third check

- diving-injury /steps/0/text (major): “Etwas, das schwimmt” means anything that floats, including objects that cannot support a person. The English specifies a flotation aid. Accepted.
- diving-injury /steps/0/speech (major): “Etwas, das schwimmt” means anything that floats, including objects that cannot support a person. The English specifies a flotation aid. Accepted.
- water-seizure /steps/0/text (major): “Krampfanfall” can exclude non-convulsive seizures, although the emergency call instruction applies to any seizure in water. Accepted.
- water-seizure /steps/0/speech (major): “Krampfanfall” can exclude non-convulsive seizures, although the emergency call instruction applies to any seizure in water. Accepted.
- hot-weather /steps/1/text (major): The cooling limit is conditional on whether core temperature is being measured instead of whether a reading is available, leaving an unsuccessful measurement uncovered. Accepted with other wording.
- infant-feeding /steps/0/text (major): The coordination makes discarding the milk appear to apply only to hand expression, although milk must be discarded regardless of the expression method. Accepted with other wording.

## Findings of the fourth check

- marine-injury /steps/0/text (major): “Wasserrettung” refers to a water rescue service rather than the lifeguard the reader should alert locally. Accepted.
- marine-injury /steps/0/speech (major): “Wasserrettung” refers to a water rescue service rather than the lifeguard the reader should alert locally. Accepted.
- stairwell-smoke /steps/3/text (major): “Im Gebäude” extends the instruction to crawl under smoke beyond the flat, potentially misleading readers into entering smoky communal areas. Accepted with other wording.
- dehydration /steps/2/text (major): “Wach” requires only wakefulness and loses the requirement that the person be alert before receiving oral rehydration solution. Accepted with other wording.

## Findings for the search phrases

- abdominal-pain /phrases/3: Unterleib refers specifically to the lower abdomen. Accepted.
- abduction-attempt /phrases/4: Mitnehmen can describe an ordinary offer of a ride and loses the coercion. Accepted.
- acute-distress /phrases/2: Zittern means physical trembling rather than being emotionally shaken. Accepted.
- after-leaving-abuse /phrases/6: Unnatural question construction with seit. Accepted.
- after-sexual-assault /phrases/0: Asks where to get help instead of what help is available. Accepted.
- after-storm /phrases/3: Orkan describes a severe windstorm rather than specifically a hurricane. Rejected.
- after-storm /phrases/4: Nachlässt means the wind is weakening rather than stopping. Accepted.
- allergic-reaction /phrases/7: Wohin mit dem pen does not clearly ask where to inject it. Accepted.
- altitude-sickness /phrases/0: Omits the specified altitude of 3500 metres. Accepted.
- amputation /phrases/4: Introduces a finger where the original covers any partially severed body part. Accepted.
- animal-bite /phrases/11: Knöchel alone can be understood as the ankle rather than a finger knuckle. Accepted.
- assault-medical-follow-up /phrases/7: Narrows treatment to pills. Accepted.
- assisted-evacuation /phrases/9: Loses the request for help preparing the son to leave calmly. Accepted.
- battery-fire /phrases/2: Ladeecke vom roller is unnatural and obscures the charger as the source. Accepted.
- battery-warning /phrases/7: Aufgegangen suggests the laptop has opened rather than swollen. Accepted.
- battery-warning /phrases/18: Ladeakku is an unnatural everyday term for a portable charger. Accepted.
- call.birth /phrases/6: Missing worden in the passive construction describing the birth. Rejected.
- campfire-out /phrases/7: Nach dem wasser is unnatural and does not clearly express pouring water on the ashes. Accepted.
- cannot-call-safely /phrases/3: The infinitive construction after statt is incomplete. Accepted.
- capsized-boat /phrases/3: Hat sich umgedreht can mean the canoe turned around rather than overturned. Accepted.
- car-in-flood /phrases/6: Fluss über der straße is unnatural and fails to convey the river sweeping across the road. Accepted.
- carbon-monoxide /phrases/1: Replaces proximity to the boiler with the fact that it is running. Accepted.
- caregiver-exhaustion /phrases/3: Missing reflexive pronoun with ausruhen. Accepted.
- chemical-exposure /phrases/6: Gefahrstoff loses the fact that the substance is a liquid. Accepted.
- chemical-indoors /phrases/5: Büroetage means the office storey rather than the floor surface where the container broke. Accepted.
- chemical-indoors /phrases/10: Chlor means chlorine rather than the household bleach that was mixed with another cleaner. Accepted.
- chemical-release /phrases/11: Seit dem Rauch is an unnatural way to express when the burning started. Accepted.
- chemical-release /phrases/12: A warehouse does not naturally take the verb abblasen in this context. Accepted.
- child-abducted /phrases/6: Invents an abduction involving a car. Accepted.
- child-coping /phrases/3: Reduces developmental regression to bedwetting alone. Accepted.
- child-dehydration /phrases/8: Macht nur noch Wasser in die Windel can suggest urination and loses the child's age. Accepted.
- child-discloses-abuse /phrases/7: Changes being denied food into there being no food at home. Accepted.
- choking /phrases/14: Omits that the breathing difficulty was caused by a bite of food. Accepted.
- clothes-on-fire /phrases/9: Omits the stop component of the three-part action. Accepted.
- crush-injury /phrases/7: Liegt unter Beton fest is an unnatural construction for someone pinned under concrete. Accepted.
- cut-off-by-tide /phrases/2: Der Strand ist zu suggests an administrative closure rather than the rising tide blocking access. Accepted.
- dam-failure /phrases/3: Unter einem kaputten Staudamm is unnatural and fails to convey living downstream of a breached dam. Accepted.
- dam-failure /phrases/5: Geplatzt is the wrong verb for a dam breaking. Accepted.
- de-escalation /phrases/4: Einen Konflikt beruhigen is an unnatural collocation. Accepted.
- drought /phrases/3: Der Brunnen steht niedrig incorrectly describes the well itself rather than its water level. Accepted.
- earthquake /phrases/5: The shared verb stellen suggests standing under the table. Accepted.
- earthquake-prepare /phrases/4: Reduces the three-part earthquake drill to getting under a table and omits holding on. Accepted.
- electric-shock /phrases/9: Heart fluttering is not necessarily a racing heartbeat. Accepted.
- electric-shock /phrases/12: The German loses the fact that the electrician touched a live mains wire. Accepted.
- electricity-water /phrases/4: The German omits that the wires are live. Accepted.
- evacuation-abroad /phrases/0: Adds a holiday restriction that is absent from the English. Accepted.
- evacuation-no-car /phrases/5: No transport is narrowed to no bus. Accepted.
- evacuation-plan /phrases/8: The expression "welche gefahren hat unser ort" is unnatural German. Accepted.
- evacuation-route-blocked /phrases/4: Asks whether bypassing a barrier is permitted instead of whether it is safe. Accepted.
- evacuation-route-blocked /phrases/8: Changes the map leading to a barricade into instructions to go through it. Accepted.
- evacuation-with-infant /phrases/2: Babynahrung includes solid baby food and loses the specific meaning of infant formula. Accepted.
- evacuation-with-infant /phrases/7: A quiet place is not necessarily a safe place. Accepted.
- exposed-heat /phrases/0: The expression "bei heißer wanderung" is unnatural German. Accepted.
- family-abduction /phrases/3: Changes an ongoing removal of the children into an intention to travel. Accepted.
- febrile-seizure /phrases/9: Adds the condition that the fever is rising. Accepted.
- field-toilet /phrases/3: Notdurft normally refers to relieving oneself and sounds unnatural as something to carry away. Accepted.
- field-toilet /phrases/4: Omits that the toilet paper has been used. Accepted.
- flood-at-home /phrases/9: Omits how quickly the basement is filling. Accepted.
- flood-warning /phrases/9: The clause "bevor es überschwemmt" is grammatically incomplete. Accepted.
- followed-driving /phrases/3: The expression "jemand jagt mein auto" sounds unnatural for a vehicle pursuit. Accepted.
- food-after-flood /phrases/1: The German literally asks whether the muddy metal cans can be eaten. Accepted.
- forced-labour /phrases/8: Mere possession of the passport loses the meaning that the employer took it away. Accepted.
- forced-marriage /phrases/1: Planning a wedding does not convey arranging a marriage on someone's behalf. Accepted.
- forced-marriage /phrases/6: The German loses the confiscation and withholding of the ticket. Accepted.
- frostbite /phrases/5: Invents several hours of exposure. Accepted.
- gas-cylinder /phrases/15: Changes the source of the smell from the heater's gas cylinder to the heater itself. Accepted.
- generator-safety /phrases/9: “Hausleitung” is not the usual German term for the house’s electrical wiring. Accepted.
- hazardous-spill /phrases/0: “Benzin” specifies petrol when the leaking fuel is unspecified. Accepted.
- heart-attack /phrases/0: “Starke Schmerzen” loses the crushing quality of the pain. Accepted.
- heart-attack /phrases/3: “Heftige Brustschmerzen” loses the crushing quality of the pain. Accepted.
- heat-exhaustion /phrases/0: “Mir ist schwach” is unidiomatic in everyday German. Accepted.
- heat-exhaustion /phrases/4: “Ansprechbar” means responsive and does not necessarily mean alert. Accepted.
- hostage-rescue /phrases/5: “Die Polizei stürmt, wo” is missing the object of “stürmt”. Accepted.
- household-diarrhoea /phrases/8: “Wie lange … darf ich wieder” asks about duration instead of how long to wait. Accepted.
- hygiene-without-water /phrases/5: The translation loses the tipping mechanism and says the water container itself was built. Accepted.
- kidnap-prevention /phrases/4: The German says the puppy is in the car instead of describing an offer to drive the child somewhere to see it. Accepted.
- kidnap-travel /phrases/6: “Im Urlaub” means on holiday and loses the distinction that the person is abroad. Accepted.
- leave-now /phrases/4: The German omits the need to get out, leaving the emergency unspecified. Accepted.
- lightning-strike /phrases/7: Lying on the ground does not necessarily mean the person collapsed. Accepted.
- maternal-emergency /phrases/1: The German adds heavy bleeding when the severity is unspecified. Accepted.
- maternal-emergency /phrases/2: The German restricts vision changes to blurred vision. Accepted.
- menstrual-hygiene /phrases/7: The German changes the situation from an evacuation to being in an emergency shelter. Accepted.
- menstrual-hygiene /phrases/9: The German restricts reusable period products to reusable pads. Accepted.
- missed-check-in /phrases/4: The family failing to call is different from the family missing an incoming call.. Accepted.
- missing-vulnerable-adult /phrases/5: Not knowing her address is different from being unable to say it.. Accepted.
- no-running-water /phrases/4: The German says the water company switched the people off. The object is missing.. Accepted.
- nosebleed /phrases/5: “nase läuft voll blut” suggests the nose is filling with blood rather than bleeding heavily.. Accepted.
- older-weather /phrases/4: Grandparents unnecessarily narrows the meaning of elderly people.. Accepted.
- out-of-water /phrases/1: “noch unterwegs auf dem weg” is redundant and unnatural and loses the hiking context.. Accepted.
- person-in-water /phrases/3: “kämpft im schwimmbad im wasser” is awkward and does not clearly convey struggling to stay afloat.. Accepted.
- person-on-tracks /phrases/1: The German adds that the person is lying down.. Accepted.
- pet-heat /phrases/3: “nach hitze ohne ende” is unnatural and adds an unspecified extreme duration.. Accepted.
- pet-return /phrases/4: The German invents abnormal behaviour after returning home.. Accepted.
- pet-small /phrases/2: “mitnehmen” means taking the parrot along and loses the question of how to carry it.. Accepted.
- pet-supplies /phrases/3: The German adds that the special food is missing.. Accepted.
- pets /phrases/3: The German restricts general pet carrier training to cats.. Accepted.
- poisoning /phrases/4: An empty medicine bottle becomes an empty packet of tablets.. Accepted.
- poisoning /phrases/13: “doppelt und noch mehr genommen” is unnatural and unclear about the extra dose.. Accepted.
- power-cut /phrases/3: The specific battery level of 30 percent is replaced with an almost empty battery.. Accepted.
- power-line-down /phrases/8: The German omits that the cable has fallen to the ground.. Accepted.
- power-line-down /phrases/9: The German omits that the buzzing power line has fallen.. Accepted.
- power-saving /phrases/1: “akkuvorrat” suggests a stock of batteries rather than the remaining charge.. Accepted.
- power-station /phrases/1: The German loses the distinction between starting a refrigerator and running it.. Accepted.
- power-station /phrases/2: The German omits the maximum output and the portable nature of the inverter.. Accepted.
- quarry-swimming /phrases/0: The German asks about permission rather than safety.. Accepted.
- recovery-position /phrases/11: “fremder liegt schlaff auf der party, luft bekommt er” is unnatural and does not clearly describe breathing.. Accepted.
- reproductive-coercion /phrases/1: Secretly removing a condom is more specific than removing it without asking.. Accepted.
- rib-injury /phrases/4: “atmen wird schlimmer” is an unnatural way to describe increasing breathing difficulty.. Accepted.
- river-rescue /phrases/7: “vom fluss weggetrieben” can mean drifting away from the river rather than being swept along by it.. Accepted.
- rockfall /phrases/9: The German loses the location of the rock slide on the hiking path.. Accepted.
- safe-swimming /phrases/2: The German asks whether swimming alone is permitted rather than safe.. Accepted.
- school-reunification /phrases/1: “kinder verlegt” is unnatural for moving children to another location and can suggest misplacing them.. Accepted.
- school-reunification /phrases/9: “bei der schule abmelden” can mean withdrawing the child from school rather than signing them out at pickup.. Accepted.
- severe-bleeding /phrases/3: Narrows a general tourniquet question to tying off a leg. Accepted.
- severe-bleeding /phrases/15: “Ader” loses the specific meaning of artery. Accepted.
- sewage-spill /phrases/5: The sewer system itself is described as pushing into the bathtub. Accepted.
- sewage-spill /phrases/10: The toilet and drains themselves are described as pushing upwards. Accepted.
- sexual-coercion /phrases/5: Changes refusing sex with him to saying no during sex. Accepted.
- share-status /phrases/4: Loses the specific one-tap action. Accepted.
- shelter-hygiene /phrases/3: Invents a gymnasium where the English specifies a temporary evacuation site. Accepted.
- silent-help /phrases/1: Says the person cannot make phone calls rather than cannot speak on the phone. Accepted.
- silent-help /phrases/2: “Leise” means quietly rather than silently. Accepted.
- sinking-car /phrases/12: Changes falling into a lake to rolling into one. Accepted.
- smoke-inhalation /phrases/4: Assumes smoke poisoning rather than simply inhaling smoke. Accepted.
- smoke-inhalation /phrases/6: Changes smoke inhalation into a diagnosis of smoke poisoning. Accepted.
- snake-bite /phrases/1: Narrows an unspecified viper to a particular species. Rejected.
- snake-bite /phrases/3: The literary past tense and phrasing sound unnatural for an urgent search. Accepted.
- snow-squall /phrases/1: Ordinary snow showers omit the sudden intense weather of a snow squall. Accepted.
- solar-outage /phrases/1: “Mit dem Stromnetz ausgegangen” is unnatural German for a grid outage. Accepted.
- spine-injury /phrases/6: Invents a vertebral fracture where the injury is unspecified. Accepted.
- staying-safe-at-home /phrases/2: “Für einen Gewaltausbruch planen” is an unnatural English calque. Accepted.
- staying-safe-at-home /phrases/6: “Schläger” restricts abuse to physical violence. Accepted.
- storm-surge /phrases/2: “Orkan” describes wind strength and does not specifically mean hurricane. Rejected.
- sudden-confusion /phrases/3: Suggests mixing up the day and the place with each other rather than being disoriented about both. Accepted.
- swept-downstream /phrases/9: “Treibe” loses the force and involuntary nature of being swept away. Accepted.
- tap-water-notice /phrases/4: Omits the water advisory that motivates emptying the ice maker. Accepted.
- tornado /phrases/6: “Wirbelsturm” is broader than tornado and the question about shelter is lost. Accepted.
- trapped-under-rubble /phrases/13: Changes the cellar entrance to the cellar exit. Accepted.
- trapped-under-rubble /phrases/14: “Schreibe von unter den Trümmern” is unnatural German. Accepted.
- trip-plan /phrases/2: “Von meiner Tour Bescheid sagen” uses the wrong preposition. Accepted.
- tsunami /phrases/3: “Vor der Welle klettern” is unnatural and unclear about escaping to higher ground. Accepted.
- unsafe-cans /phrases/6: Describes mould on the tomato jars themselves rather than on their contents. Accepted.
- virtual-kidnapping /phrases/3: The placement of “gefesselt” is unnatural and makes it unclear who is tied up. Accepted.
- water-restored /phrases/8: The translation loses the reference to the ice maker and asks about making ice cubes in general. Accepted.
- witness-attack /phrases/4: “überfall” suggests a raid or robbery rather than a physical assault in general. Accepted.
- wood-stove /phrases/1: “ofenklappe” can mean the stove door rather than the damper that controls airflow. Accepted.

## Findings for the communication guides

- alert-updates /steps/1/text (major): The German asks whether start and end times are specified instead of checking the actual times, and implies that both must be present. Accepted with other wording.
- backup-communication /steps/6/text (major): “Hausnotruf” narrows “personal alarm” to a home emergency call system, excluding other personal alarm devices. Accepted.
- communication-drill /steps/4/text (major): The German omits the instruction to repeat messages back to the sender for verification. Accepted with other wording.
- communication-kit /steps/2/text (major): “Akku” restricts the prohibition on using damaged batteries to rechargeable batteries, although the step covers both types. Accepted.
- communication-power /steps/3/text (major): The German specifies checking the remaining charge after each use instead of after each charging session. Accepted with other wording.
- communication-power /steps/4/text (major): “Akku” excludes damaged non-rechargeable batteries from the prohibition on use. Accepted.
- conflicting-reports /steps/2/text (major): “Eigene Beobachtungen” restricts direct observations to the reader’s own observations, excluding those of other eyewitnesses. Accepted.
- disaster-scams /steps/0/text (major): “Ausgezahlt” restricts the warning to monetary aid and excludes the release of aid in kind. Accepted with other wording.
- local-network /steps/0/text (major): The relative clause is ambiguous and can reverse the dependency, suggesting that phones and routers need medical devices or alarms. Accepted with other wording.
- radio-mesh /steps/1/regional/GE/text (major): “Nach dem nächsten Schritt” tells the reader to set the region after the next step instead of following that step to set it. Accepted with other wording.
- satellite-communication /scope (minor): “SMS” narrows text messages to a specific service, excluding other satellite messaging methods covered by the guide. Accepted.
- verify-contact /steps/3/text (major): “Keine Antwort beweist nichts” has an ambiguous double negation that can reverse the intended meaning that receiving no reply proves nothing. Accepted.
- walkie-talkies /steps/4/text (minor): The sentence incorrectly coordinates two indirect questions with a noun phrase, leaving the instruction to give a short message grammatically unclear. Accepted.
- backup-communication /phrases/3: “zweiter weg zur familie” suggests a physical route to the family rather than another way to contact them. Accepted.
- walkie-talkies /phrases/1: “funkgeräte” omits the handheld requirement and includes other types of radios. Accepted.

## Findings of the last check

- stairwell-smoke /steps/3/text (major): “Drinnen” loses the restriction to crawling inside the flat and could be understood to include smoke-filled communal areas. Accepted with other wording.
- dam-danger /steps/0/speech (minor): “Losfährst” narrows the instruction to people travelling by vehicle or boat, excluding those setting out on foot. Accepted.

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

Neither check found an urgent translation error. The value check caught an incomplete vegetable rule in thawed-food. The text and speech now give both limits and the conditions for refreezing.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Step 9 now specifies sensitive accounts. The previous wording referred to important accounts.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The passcode menu now names both biometric options. The query about opening a phone specifies unlocking. The previous passcode action uses the [Apple label](https://support.apple.com/de-de/127950).
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Targeted check of the digital safety guides

On 2026-12-31, OpenAI `gpt-6.3-astra` compared these guides with the defects that it had found in
another draft. Anthropic Claude Opus 5.6 examined each finding and changed `car-tracking`, `child-blackmail`, `forced-unlock`, `intimate-image-threats`, `intimate-images-shared`.
“Public services” now means services that are open to the public. The Android lock has the name from Google Help.
This was a model check of known defects, not a full or professional review.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the range, the uncertain delivery and the name of the team. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| OpenAI | `carbon-monoxide/phrase/20` | The translation loses the timing of symptom onset after lantern use and specifies a gas lantern where the source does not specify the fuel. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The prohibition on cooking or burning anything on an unvented stove is narrowed to doing so inside an oven or fireplace, omitting stovetop use. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/7` | The search phrase narrows a general gas appliance to a gas boiler. | Updated the translation. |
| OpenAI | `gas-alarm/steps/1/text` | The pronoun “damit” restricts the urgent medical advice instruction to carbon monoxide exposure, whereas the source leaves possible exposure unrestricted. | Updated the translation. |
| OpenAI | `gas-appliance-fault/steps/2/text` | “Geh … weg” can mean moving away from the appliance without leaving the building. The emergency instruction requires leaving. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/2` | The search phrase omits the canister as the suspected source of the smell, losing the cylinder-specific search intent. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/8` | The search phrase drops the LPG specification and narrows moving the cylinder to carrying it away. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/11` | The translation omits the gas tank as the source of the smell and changes the van to a motorhome, weakening the tank-specific search intent. | Updated the translation. |
| OpenAI | `generator-safety/steps/4/text` | “Niemals selbst etwas” extends the prohibition to connecting anything to the building wiring. The source specifically prohibits connecting the generator yourself. | Updated the translation. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it. The text now says to leave the area immediately without touching the controls.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
Shivering is now “zittert” or “Schüttelfrost”, and not “fröstelt”. Each sign in `sepsis` is now a separate reason to call. The translation keeps “verschmutzt” for contaminated clothing, because the full card uses this word. The last wording corrections had no second check.
