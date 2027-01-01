# Georgian guide translations

This file records how the Georgian text in `Luchina/Resources/GuideTranslations/ka/` was made and checked. Read [Guide translations](../GUIDE_TRANSLATIONS.md) for the format and the rules.

A model check is not a professional or human review. No native speaker, doctor, lawyer or instructor has read this text.

## Scope and models

| Work | Model | Date | Scope |
| --- | --- | --- | --- |
| Translation and comparison with the English text | Claude Opus 5.6 (`claude-opus-5-6`, Anthropic) | 31 December 2026 | 457 of 457 IDs |
| Check of the card titles | `gpt-6.3-astra` (OpenAI), reasoning level high, read-only mode | 31 December 2026 | 454 of 454 titles |
| Check of the text against the English text | `gpt-6.3-astra` (OpenAI), reasoning level high, read-only mode | 31 December 2026 | 209 of 209: all guides with the urgency `immediate`, `app.regions` and `app.shelter` |

The other 248 items had no check of their text by a model from a second vendor. Only their titles had this check. The model that made a translation also compared it with the English text. That comparison is not independent.

The second model read each text before the corrections. It did not read the corrected text again, with one exception: it read 9 guides twice (`open-chest`, `opioid-overdose`, `oven-fire`, `person-in-water` and the five `pet-` guides with the urgency `immediate`), because the text changed during the first check. The second check had two findings in `person-in-water`. Both changed the text, and that last change was not checked again.

The first model translated the text in one main session and in parallel sessions. It then compared the text with the English text, but it did not do a second full comparison of each guide of the first part.

The translation has two parts. The first part has 425 items. The second part has 32 guides about communication, which were added to the app later. None of these 32 guides has the urgency `immediate`. Thus the second model checked only their titles. The first model compared each sentence of the finished text with the English text and corrected the errors.

## Method

1. The terms and the form of address come from the Georgian interface. The text addresses the reader as „თქვენ“.
2. All card titles were translated first, so that one card can name another card exactly.
3. The text was translated from English in 26 batches. The Russian text was used only to resolve an ambiguity.
4. Each batch passed `python3 scripts/guide-translations.py check ka <ids>` before its commit.
5. Each finding of the second model was compared with the English text. When a finding was correct, other guides were searched for the same error.

## Terms and sources

The pages of the Georgian emergency service [112](https://112.gov.ge/?page_id=7888) and [its advice on natural hazards](https://112.gov.ge/?page_id=7630) use these words: წყალდიდობა (flood), მეწყერი (landslide), ღვარცოფი (debris flow), მიწისძვრა (earthquake), ხანძარი (fire), ევაკუაცია (evacuation), თავშესაფარი (shelter), ელექტროგადამცემი ხაზი (power line), აირის გაჟონვა (gas leak).

The site of the Emergency Management Service, `es.gov.ge`, did not open because of an error in its TLS certificate. No official Georgian source for the first aid terms was found. These terms come from the interface of the app:

| English | Georgian |
| --- | --- |
| CPR | რეანიმაცია |
| Chest compressions | კომპრესიები |
| Rescue breaths | ხელოვნური ჩაბერვა |
| Gasps that are not normal breathing | კრუნჩხვითი ჩასუნთქვები |
| AED | დეფიბრილატორი |
| Dispatcher | ოპერატორი |
| Drop (in an earthquake) | დაიჩოქეთ |
| Carbon monoxide | მხუთავი აირი |

The interface has no word for these terms. The translator selected them: ლახტი (tourniquet), ქარიშხალი (a storm that is not a thunderstorm).

Names of iPhone settings stay in English, or have the English name in brackets.

## Findings on the text

The second model reported 294 findings in 133 of the 209 items, with the repeated check of 9 guides included: 103 high, 167 medium and 24 low. The other 76 items had no findings.

| Resolution | Findings |
| --- | --- |
| Changed as proposed | 202 |
| Changed in other words | 85 |
| Not changed | 7 |

These errors occurred in more than one guide. The other guides were searched for the same words and corrected:

- “Give nothing by mouth” was not clear in some guides. The text is now „პირით არაფერი მისცეთ“.
- “Unless A or B” lost one of the two conditions. The text now uses „გარდა იმ შემთხვევისა, როცა“.
- “Storm” was translated as a thunderstorm. The text is now „ქარიშხალი“ when the English text does not say “thunderstorm”.
- “Can take up to N hours to appear” was translated as a fixed time. The text now gives a maximum.
- “In private” was translated as “alone”. The text now says that other persons must not hear or see the contact.
- “Support the head” was translated as “fix the head” in the first-aid position for an infant.

### Findings that did not change the text

| Guide | Finding | Reason |
| --- | --- | --- |
| `carbon-monoxide`, `abdominal-injury`, `tourniquet` | „რეანიმაცია“ does not say “CPR” exactly. | The interface and the card titles use this term for CPR. |
| `unresponsive`, `difficulty-breathing` | „დეფიბრილატორი“ does not say that the device is automated. | The interface uses this term for an AED. |
| `electrical-fire` | The search phrase „მოკლე ჩართვა“ is a short circuit and not an electrical arc. | It is a search phrase. A person in this situation can type it. |

## Findings on the titles

The second model reported 77 findings on the 454 titles: 68 in the first part and 9 in the second part. 73 changed the title, some in other words. The corrected titles were not checked again. The titles of `cpr-adult`, `cpr-child`, `camping-carbon-monoxide` and `flood-warning` did not change, because they use the terms of the interface.

## Open doubts

A native speaker must read these points first:

- **First aid terms.** „ლახტი“ (tourniquet), „კრუნჩხვითი ჩასუნთქვები“ (gasps), „კომპრესიები“ (chest compressions) and „ხელოვნური ჩაბერვა“ (rescue breaths) have no official Georgian source in this work.
- **Wrong card name in the English text.** `older-weather` and `sudden-confusion` name the card “Heatstroke and heat exhaustion”. No card has this title. The Georgian text names the two cards that exist: „სითბური დარტყმა“ and „სიცხით გამოფიტვა“.
- **Drowning.** „წყალში დახრჩობის შემდეგ“ can suggest that the person died. The English text includes persons who are alive.
- **Avalanche transceiver.** The guides use „ბიპერი (ტრანსივერი)“. The interface uses other words.
- **Sea animals.** „ქვა-თევზი“ (stonefish) and „ფიზალია (bluebottle)“ are descriptions or scientific names. „ყინულის სადგისები“ (ice picks) is also a description.
- **iPhone settings.** The names stay in English, because iOS was assumed to have no Georgian interface. This was not checked on an iPhone.
- **Ambiguous English text.** In `chemical-decontamination`, `low-blood-sugar`, `infant-feeding` and `heat-exhaustion` some English sentences have two possible meanings. The translation uses one of them. Compare these guides with the English and the Russian text.
- **Communication terms.** These terms have no official Georgian source in this work: „თანამგზავრული კომუნიკატორი“ (satellite messenger), „მეშ-ქსელი“ (mesh network), „ქვეკოდი“ (sub-code of a walkie-talkie), „მოსახმობი სიგნალი“ (call sign), „გამჭოლი დაშიფვრა“ (end-to-end encryption) and „შუამავალი ოპერატორი“ (relay service).
- **Satellite.** The communication guides and the interface use „თანამგზავრული“. `stranded-injury` uses „სატელიტური კომუნიკატორი“.
- **Names of app buttons.** The Briar button “Connect via Bluetooth” and the iPhone command names stay in English, with an explanation where necessary. The Georgian version of these apps was not checked.
- **Feet and yards.** The text keeps the units of the English text. Readers in Georgia use metres.
- **Informal address.** The words to shout in `fell-through-ice`, the words to a child in `sexual-exploitation` and the example messages to a relative in `paper-message` and `short-message` use „შენ“. The instructions to the reader use „თქვენ“.
- **`emergency-laundry`, `splinter`, `animal-bite`.** Short English words (“loosely”, “nibbled”) had no exact Georgian word. The translation describes them.

## All findings on the text

The column “Result” compares the first wording and the proposed wording with the final file.

| Guide | Place | Severity | Finding | Result |
| --- | --- | --- | --- | --- |
| `app.shelter` | `/7` | medium | Means heating the air and omits the forced-air mechanism that identifies which heating system to switch off. | Changed in other words |
| `app.shelter` | `/11` | medium | Narrows “childcare facility” to kindergarten, excluding other childcare facilities. | Changed as proposed |
| `app.shelter` | `/13` | medium | Means to put on clothes that need washing, whereas English specifies clothes that can be washed. | Changed as proposed |
| `whiteout` | `/steps/1/text` | medium | Omits the direction “back” from the visible edge, which identifies where the cornice can break. | Changed as proposed |
| `whiteout` | `/steps/3/text` | medium | Says to separate yourself from the ground without specifying thermal insulation. | Changed in other words |
| `whiteout` | `/steps/3/text` | low | The imperative requires the direct object in the nominative case. | Changed in other words |
| `wildfire-near-home` | `/steps/2/text` | medium | „სულ მცირე“ commonly means “at least,” making the restriction to tiny fires ambiguous. | Changed as proposed |
| `wildfire-near-home` | `/steps/4/text` | medium | „გადაფარებული“ describes being draped over something rather than keeping your body covered. | Changed as proposed |
| `wildfire-near-home` | `/steps/6/text` | low | „გეკეთოთ“ is incorrect for wearing clothes, trousers, shoes and socks. | Changed as proposed |
| `wildfire-trapped` | `/steps/1/text` | medium | A clear exit alone does not ensure that the entire escape route is clear. | Changed as proposed |
| `wildfire-trapped` | `/steps/2/text` | high | The instruction to get everyone out of the burning car is unclear. გადაიყვანეთ means to move or transfer someone. | Changed as proposed |
| `wildfire-trapped` | `/steps/3/text` | high | The wording suggests remaining draped over something instead of keeping yourself covered. | Changed in other words |
| `wildfire-trapped` | `/steps/4/text` | high | The explicit instruction to get everyone out of the car is missing. | Changed as proposed |
| `wildfire-trapped` | `/steps/6/text` | medium | A clear exit alone does not ensure that the entire escape route is clear. | Changed as proposed |
| `witness-attack` | `/steps/0/text` | high | Directs the witness to report their own location, which may differ from the attack location after moving to safety. | Changed in other words |
| `witness-attack` | `/steps/1/text` | medium | Refers to injured people instead of the injuries the operator needs to know about. | Changed as proposed |
| `battery-warning` | `/steps/0/text` | medium | Means getting warmer, which includes normal battery warming. The English warning applies to overheating. | Changed as proposed |
| `battery-warning` | `/steps/0/text` | medium | Switching off the device and unplugging it are different actions. The prohibition specifically concerns returning to unplug it. | Changed as proposed |
| `battery-warning` | `/steps/1/text` | high | Makes help conditional on an apparent effect and directs the reader to receive care. English requires obtaining care for everyone exposed, even without apparent effects. | Changed in other words |
| `battery-warning` | `/steps/2/text` | medium | Omits the requirement that the socket be a wall socket. | Changed as proposed |
| `battery-warning` | `/steps/2/text` | high | Makes help conditional on an apparent effect and directs the reader to receive care. English requires obtaining care for everyone exposed, even without apparent effects. | Changed in other words |
| `blizzard` | `/steps/4/text` | medium | Restricts the replacement to dry, warm clothing. English allows dry insulating material, including coverings when spare clothing is unavailable. | Changed in other words |
| `road-crash` | `/steps/0/text` | medium | The English says to avoid exposed electrical parts. The Georgian only prohibits touching them. | Changed as proposed |
| `road-crash` | `/steps/1/text` | medium | Asks which side of the road instead of the direction of travel. | Changed as proposed |
| `road-breakdown` | `/steps/2/text` | medium | Restricts the location marker to a kilometre marker, excluding other location markers. | Changed as proposed |
| `vehicle-fire` | `/steps/0/text` | high | Instructs the reader to jump or hop instead of specifying how to land after jumping clear. | Changed as proposed |
| `electric-vehicle-crash` | `/steps/1/text` | medium | Means toxic smoke. Toxic fumes can be present without visible smoke. | Changed as proposed |
| `hot-car` | `/title` | medium | Says the car is closed, omitting that the child is locked inside. | Changed as proposed |
| `hot-car` | `/steps/1/text` | medium | Says the child is clearly visible instead of appearing to be well. | Changed as proposed |
| `road-tunnel` | `/title` | medium | Uses the word for an accident or crash instead of a vehicle breakdown. | Changed as proposed |
| `car-in-flood` | `/title` | medium | Omits that the car is trapped and introduces a flowing current as a condition. | Changed in other words |
| `bus-emergency` | `/steps/0/text` | high | Limits use of emergency exits to a locked main door. The English covers any obstruction preventing exit. | Changed in other words |
| `bus-emergency` | `/steps/0/text` | medium | Refers to an ordinary openable window and loses the push-out emergency window mechanism. | Changed in other words |
| `bus-emergency` | `/steps/2/text` | medium | Asks only whether anyone is injured, omitting the instruction to report the injuries themselves. | Changed as proposed |
| `hazardous-spill` | `/steps/1/text` | medium | Asks only whether anyone is injured, omitting the instruction to describe the injuries. | Changed as proposed |
| `nuclear-blast` | `/steps/2/text` | high | Says to put the clothes into an already closed bag and omits sealing it after insertion. | Changed as proposed |
| `avalanche` | `/title` | medium | Narrows rescue to searching, excluding the subsequent rescue actions. | Changed as proposed |
| `avalanche` | `/steps/0/text` | medium | Instructs readers to begin searching rather than begin rescue, which also applies when the person's location is already known. | Changed as proposed |
| `avalanche` | `/steps/5/text` | medium | Replaces keeping the head and neck dry and warm with merely covering them. | Changed in other words |
| `battery-fire` | `/steps/1/text` | high | Makes medical help conditional on an effect on the person, whereas exposure alone is sufficient in English. | Changed as proposed |
| `battery-fire` | `/steps/2/text` | high | Makes requesting medical help conditional on an effect on the person, whereas exposure alone is sufficient in English. | Changed as proposed |
| `ferry-emergency` | `/title` | medium | “ავარია” means an accident and narrows the scope of “emergency”. | Changed as proposed |
| `ferry-emergency` | `/steps/2/text` | low | The clause specifying when and where to board is grammatically disconnected from the instruction to follow orders. | Changed as proposed |
| `building-explosion` | `/steps/0/text` | medium | Refers to debris that has already fallen instead of debris that is falling. | Changed as proposed |
| `building-explosion` | `/steps/0/text` | medium | Explicitly instructs the reader to descend. The English does not specify a direction. | Changed as proposed |
| `building-explosion` | `/steps/0/text` | medium | Refers to objects that have already fallen instead of objects that are falling. | Changed as proposed |
| `building-explosion` | `/steps/1/text` | medium | Asks what collapsed, excluding damage that did not cause collapse. | Changed as proposed |
| `building-explosion` | `/steps/1/text` | medium | Restricts the report to where missing people were last seen, excluding other information about their last known locations. | Changed as proposed |
| `power-line-down` | `/steps/0/text` | high | “დახტით” instructs the reader to jump or hop instead of landing with feet together. | Changed as proposed |
| `power-line-down` | `/steps/3/text` | high | Tells occupants to jump or hop instead of landing with feet together. | Changed as proposed |
| `power-line-down` | `/steps/6/text` | high | Instructs the reader to jump or hop instead of landing with feet together. | Changed as proposed |
| `power-line-down` | `/steps/8/text` | high | Instructs the reader to jump or hop instead of landing with feet together. | Changed as proposed |
| `industrial-incident` | `/steps/0/text` | high | Narrows exposure to direct contact and can exclude inhalation of hazardous substances. | Changed as proposed |
| `chemical-release` | `/scope` | low | The verb “გაჟონა” requires an ergative subject here. | Changed as proposed |
| `chemical-release` | `/steps/1/text` | high | Narrows possible exposure to direct contact and can exclude inhalation as a reason to call immediately. | Changed as proposed |
| `chemical-release` | `/steps/2/text` | medium | “ტანსაცმლისა და კანის ზომები” reads as clothing and skin measurements. The intended meaning is protective precautions. | Changed in other words |
| `chemical-release` | `/steps/3/text` | high | Omits sealing the inner bag and instructs the reader to put it into an already closed outer bag. | Changed in other words |
| `chemical-decontamination` | `/steps/2/choices/1/label` | low | Changes the condition from care being under way to the reader personally providing care. | Changed as proposed |
| `recovery-position` | `/steps/1/text` | high | Restricts the condition to attempts made by the reader, potentially causing repetition after another rescuer’s attempts. | Changed as proposed |
| `recovery-position` | `/steps/1/links/1/label` | high | Says the reader has not attempted the breaths, even if someone else has. | Changed as proposed |
| `recovery-position` | `/steps/1/links/2/label` | high | Restricts previous attempts to the reader, potentially misdirecting a replacement rescuer. | Changed as proposed |
| `recovery-position` | `/steps/3/text` | high | Restricts the condition to the reader’s own attempts, potentially causing repetition of the initial breaths. | Changed as proposed |
| `recovery-position` | `/steps/3/links/0/label` | high | Says the reader has not attempted the breaths, even if someone else has. | Changed as proposed |
| `recovery-position` | `/steps/3/links/1/label` | high | Restricts previous attempts to the reader, potentially misdirecting a replacement rescuer. | Changed as proposed |
| `recovery-position` | `/steps/9/text` | high | Restricts the condition to attempts made by the reader, potentially causing repetition after another rescuer’s attempts. | Changed as proposed |
| `recovery-position` | `/steps/9/links/1/label` | high | Says the reader has not attempted the breaths, even if someone else has. | Changed as proposed |
| `recovery-position` | `/steps/9/links/2/label` | high | Restricts previous attempts to the reader, potentially misdirecting a replacement rescuer. | Changed as proposed |
| `rip-current` | `/title` | medium | Adds a sea-only qualification although the guide also covers large lakes. | Changed as proposed |
| `rip-current` | `/terms` | low | Means “I am carrying something away from shore” instead of being pulled away from shore. | Changed as proposed |
| `rip-current` | `/steps/5/text` | medium | Describes waves as breakable or fragile instead of waves that are actively breaking, obscuring a visual identification cue. | Changed as proposed |
| `robbery` | `/steps/4/text` | medium | “მანქანები” narrows “vehicles” to cars and can exclude motorcycles and other means of transport. | Changed as proposed |
| `water-seizure` | `/steps/1/text` | high | Says only that the care plan includes the medicine, losing the requirement to administer it when the plan directs. | Changed as proposed |
| `unlawful-confinement` | `/terms` | medium | Means “I hold someone prisoner,” reversing the victim and captor. | Changed as proposed |
| `unlawful-confinement` | `/steps/1/text` | high | Means “only if you have taken someone hostage,” reversing the condition for avoiding resistance. | Changed in other words |
| `unlawful-confinement` | `/steps/4/text` | medium | Makes memorising numbers conditional on losing the phone, whereas English requires memorising them beforehand. | Changed as proposed |
| `unresponsive` | `/steps/3/text` | medium | Omits the distinction between an automated external defibrillator (AED) and other types of defibrillator. | Not changed |
| `violence-at-home-now` | `/scope` | high | Narrows “hurting you” to beating you, excluding other forms of physical harm. | Changed as proposed |
| `virtual-kidnapping` | `/steps/1/text` | low | Narrows fake images to photographs, excluding other fabricated images. | Changed as proposed |
| `volcanic-eruption` | `/scope` | medium | Says “below it” without specifying downstream, losing the direction of river flow that defines the affected area. | Changed as proposed |
| `after-drowning` | `/steps/5/text` | medium | Omits “obstruction,” allowing removal of anything visible and easily reachable, even if it does not block the airway. | Changed as proposed |
| `after-earthquake` | `/steps/0/text` | high | Means bend down, which does not convey dropping to the ground. | Changed in other words |
| `after-earthquake` | `/steps/3/text` | high | Can instruct someone indoors to go outside during shaking. The instruction applies to people already outside. | Changed as proposed |
| `after-strangulation` | `/steps/4/text` | medium | Tells the patient to learn when to seek help. The trusted adult must also learn when to get help. | Changed as proposed |
| `allergic-reaction` | `/steps/0/text` | high | The verb incorrectly takes the injector itself as its object instead of instructing the reader to use it to give an injection. | Changed as proposed |
| `allergic-reaction` | `/steps/0/text` | medium | წაქცევა means falling over. Medical collapse can occur without a physical fall. | Changed in other words |
| `allergic-reaction` | `/steps/3/text` | high | Being conscious does not necessarily mean being alert. A poorly responsive person may still be conscious, making the two positioning instructions overlap. | Changed as proposed |
| `amputation` | `/steps/4/text` | medium | Broadens the instruction from an alert person to anyone conscious, including someone who is drowsy. | Changed as proposed |
| `armed-attack` | `/steps/1/text` | high | Adds an instruction to stand, which may expose the reader to gunfire. The English does not specify posture. | Changed in other words |
| `armed-attack` | `/steps/1/text` | high | “Thick” replaces “solid”. Thickness alone does not establish that a wall is solid. | Changed as proposed |
| `armed-attack` | `/steps/2/text` | medium | Prohibits speaking but omits the instruction to avoid making other noise. | Changed as proposed |
| `camping-carbon-monoxide` | `/terms` | low | Means a travelling convoy, whereas “caravan” here means a camping trailer. | Changed as proposed |
| `camping-carbon-monoxide` | `/steps/3/text` | medium | Requires appliances to be correctly installed and functional but omits the maintenance requirement. | Changed as proposed |
| `camping-carbon-monoxide` | `/steps/5/text` | medium | “Properly arranged” does not specify a level surface, and ordinary stone slabs replace paving slabs. | Changed in other words |
| `cannot-evacuate` | `/steps/2/text` | medium | Means light-coloured cloth, which can be pale and inconspicuous. The source calls for a bright cloth to signal rescuers. | Changed as proposed |
| `canyon-flood` | `/terms` | low | Means the source of a river, whereas “upstream” refers to the direction against the current. | Changed as proposed |
| `carbon-monoxide` | `/scope` | medium | Restricts suspected exposure to the reader personally. The English also covers suspected exposure of another person. | Changed as proposed |
| `carbon-monoxide` | `/steps/1/text` | medium | Uses the general term for resuscitation instead of explicitly identifying CPR. | Not changed |
| `chemical-burn` | `/scope` | medium | Does not clearly identify the corrosive property of the substance. | Changed as proposed |
| `chemical-burn` | `/steps/0/text` | medium | Specifies one glove instead of gloves, potentially leaving one hand unprotected. | Changed as proposed |
| `chemical-burn` | `/steps/0/text` | high | Instructs the reader to remove their own clothing, even when helping someone else. The source requires removal of the contaminated clothing. | Changed as proposed |
| `radiation-emergency` | `/steps/1/text` | medium | Means scattered objects, rather than objects flying through the air during the blast. | Changed as proposed |
| `radiation-emergency` | `/steps/5/text` | medium | Narrows exposure to contact with radioactive dust, excluding other forms of radioactive contamination. | Changed as proposed |
| `radioactive-dust` | `/steps/3/text` | low | The verb lacks the indirect-object marker required for the two people or animals whose wounds are being covered. | Changed as proposed |
| `suspicious-item` | `/steps/1/text` | medium | Means staff or security are absent, excluding cases where they are present but unavailable. | Changed as proposed |
| `unexploded-device` | `/steps/4/text` | medium | Instructs the reader to signal again, losing the instruction to continue signalling. | Changed as proposed |
| `abdominal-injury` | `/steps/0/text` | high | Uses the general term resuscitation instead of specifying cardiopulmonary resuscitation (CPR). | Not changed |
| `abdominal-injury` | `/steps/1/text` | medium | Refers to the act of vomiting instead of vomit obstructing the airway. | Changed as proposed |
| `abdominal-injury` | `/steps/2/text` | medium | Requires the person to be free of pain, whereas the source requires that assuming the specified position be painless. | Changed as proposed |
| `abdominal-injury` | `/steps/2/text` | medium | Refers to the act of vomiting instead of vomit obstructing the airway. | Changed as proposed |
| `abdominal-injury` | `/steps/4/text` | high | Uses the general term resuscitation instead of specifying cardiopulmonary resuscitation (CPR). | Not changed |
| `chemical-exposure` | `/steps/4/text` | medium | Limits washing to contaminated areas, whereas English includes all other exposed skin, even if contamination is not apparent. | Changed as proposed |
| `chemical-exposure` | `/steps/8/text` | medium | Says to report whether exposure occurred but omits identifying which chemicals were involved. | Changed as proposed |
| `chemical-indoors` | `/steps/0/text` | low | The verb გაჟონა requires the ergative case here. | Changed as proposed |
| `chemical-indoors` | `/steps/0/text` | high | Narrows exposure to a chemical getting onto the person, potentially excluding inhalation. | Changed as proposed |
| `chemical-indoors` | `/steps/1/text` | high | The emergency-call condition may exclude people who inhaled fumes without direct contact. | Changed as proposed |
| `chemical-indoors` | `/steps/3/text` | low | The singular verb disagrees with the plural personal pronoun. | Changed in other words |
| `child-abducted` | `/steps/0/text` | medium | Prohibits chasing, whereas English prohibits following at all. | Changed as proposed |
| `child-danger` | `/steps/3/text` | medium | Adds “high” to the referenced guide title, potentially suggesting that the guidance applies only to high fever. | Changed in other words |
| `tornado` | `/scope` | medium | “ძაბრი” alone means a funnel and does not clearly identify the approaching funnel cloud. | Changed as proposed |
| `tornado` | `/terms` | low | The cloud component of “funnel cloud” is missing. | Changed as proposed |
| `tornado` | `/steps/1/text` | medium | Narrows storage units to storage containers, excluding other storage structures. | Changed as proposed |
| `tourniquet` | `/steps/0/text` | medium | Generic resuscitation loses the specific instruction to start CPR. | Not changed |
| `tourniquet` | `/steps/3/text` | medium | Specifies cloth as the packing material, which the English does not prescribe. | Changed in other words |
| `tourniquet` | `/steps/4/text` | high | “Possibly” appears to qualify the prohibition on moving the limb, making it sound optional. It must qualify the suspected fracture. | Changed as proposed |
| `tourniquet` | `/steps/4/text` | high | “გაშალეთ” means spread or unfold and can suggest extending the person's body or limbs instead of laying them flat. | Changed as proposed |
| `trapped-by-fire` | `/steps/1/text` | medium | Asks whether an evacuation agreement exists but omits reporting the actual arrangements. | Changed as proposed |
| `tsunami` | `/steps/0/text` | high | Means bend down, which does not convey dropping to the ground during shaking. | Changed in other words |
| `tsunami` | `/steps/3/text` | high | Means waterfronts or banks, whereas the English specifies waterways themselves. | Changed in other words |
| `tsunami` | `/steps/5/text` | high | Makes getting ashore unconditional and applies the safety condition only to going uphill. | Changed as proposed |
| `tsunami` | `/steps/5/regional/US/text` | high | Makes getting ashore unconditional and applies the safety condition only to going uphill. | Changed as proposed |
| `under-attack` | `/terms` | low | Means someone sprang at me, losing the meaning of being grabbed. | Changed as proposed |
| `under-attack` | `/steps/5/text` | medium | Changes “does not have to wait” into “should not wait,” turning the absence of a prerequisite into a directive. | Changed as proposed |
| `strong-wind` | `/steps/0/shortcuts/2/label` | low | Means “in a car,” which includes passengers, whereas the source specifies driving. | Changed as proposed |
| `submerged-person` | `/title` | medium | Says the person entered the water and did not come out, rather than disappeared beneath the surface and did not resurface. | Changed in other words |
| `submerged-person` | `/steps/2/text` | medium | Omits the anatomical location of the compressions. | Changed as proposed |
| `sudden-confusion` | `/steps/1/text` | high | Prohibits only food and drink. The source prohibits giving anything by mouth, including medication. | Changed as proposed |
| `suicidal-thoughts` | `/steps/0/text` | medium | Can be understood as seriously injuring your head, narrowing the emergency condition from any serious self-inflicted injury. | Changed as proposed |
| `suicide-concern` | `/steps/0/text` | medium | Can be understood as seriously injuring their head, narrowing the emergency condition from any serious self-inflicted injury. | Changed as proposed |
| `swallowed-battery-magnet` | `/steps/2/text` | low | The verb form “მოიყოლიოს” is incorrect for trapping something between objects. | Changed in other words |
| `swallowed-battery-magnet` | `/steps/2/text` | high | Says several magnets may appear together, losing the warning that they may look like a single magnet. | Changed as proposed |
| `swept-away` | `/steps/1/text` | high | Can mean moving away on foot and omits the instruction to push off obstacles with the feet. | Changed as proposed |
| `swept-downstream` | `/steps/2/text` | high | Makes the wind the source of shelter instead of the hazard to shelter from. | Changed as proposed |
| `dementia-missing` | `/steps/2/text` | medium | Says to check near fences and trees, whereas the source says to check the fences and trees themselves. | Changed as proposed |
| `difficulty-breathing` | `/steps/2/text` | medium | Omits that the defibrillator must be an automated external defibrillator (AED). | Not changed |
| `difficulty-breathing` | `/steps/3/text` | high | Adds a degree of severity to obesity, potentially restricting chest thrusts to people with excessive obesity. | Changed as proposed |
| `dislocation` | `/steps/2/text` | medium | Prohibits food and drink but does not explicitly cover everything given by mouth, including oral medication. | Changed as proposed |
| `diving-injury` | `/steps/0/text` | high | The OR between the two negative conditions can prohibit movement even when one of the two permitted exceptions applies. Either immediate danger or the need to protect breathing is sufficient. | Changed as proposed |
| `drowning-symptoms` | `/steps/1/text` | medium | Narrows any disturbance of breathing to difficulty breathing. | Changed as proposed |
| `dust-storm` | `/steps/0/text` | medium | Restricts the driving prohibition to a dust storm, whereas the English covers any blowing dust. | Changed as proposed |
| `dust-storm` | `/steps/0/text` | medium | Omits exposure to blowing sand from the condition for wearing a mask. | Changed as proposed |
| `dust-storm` | `/steps/3/text` | medium | Omits that the centre line must be a painted road marking. | Changed as proposed |
| `dust-storm` | `/steps/3/text` | high | Refers to a safe crossing rather than a safe place to leave the roadway. | Changed as proposed |
| `electric-shock` | `/steps/2/text` | high | Specifies keeping the feet together only when landing, whereas the English requires jumping with feet together. | Changed as proposed |
| `electric-shock` | `/steps/7/text` | medium | Being conscious does not necessarily mean being alert. The translation broadens the condition for cooling the burn. | Changed in other words |
| `child-disclosure` | `/scope` | low | Changes an explicit request to keep abuse secret into a desire for secrecy. | Changed as proposed |
| `choking` | `/steps/3/text` | high | Overweight is broader than obese, directing additional people to skip abdominal thrusts. | Changed as proposed |
| `choking` | `/steps/4/text` | high | Extends the chest-thrust instruction to overweight people instead of limiting it to pregnant or obese people. | Changed as proposed |
| `choking-infant` | `/steps/5/text` | high | Adds “blindly” to an unconditional prohibition on finger sweeps, implying that a non-blind sweep is permitted. | Changed in other words |
| `confined-space` | `/steps/1/text` | medium | Refers to a building entrance doorphone, whereas the English means the lift’s two-way communication system. | Changed in other words |
| `cpr-child` | `/steps/1/text` | medium | Does not explicitly instruct the rescuer to shout for help when there is no phone or signal. | Changed in other words |
| `cpr-child` | `/steps/14/text` | high | The otherwise clause can apply to the entire preceding condition, potentially directing compressions even if the child responds or breathes normally. The English restricts both alternatives to an unresponsive child without normal breathing. | Changed as proposed |
| `crush-injury` | `/steps/0/text` | medium | Instructs the rescuer to prevent the person from moving their neck, whereas the English instructs the rescuer to avoid moving the person’s neck themselves. | Changed as proposed |
| `cooking-fire` | `/steps/0/text` | high | Asks whether clothing is hanging on you, without saying it is burning. | Changed in other words |
| `cooking-fire` | `/steps/0/text` | high | Says to crawl in the smoke instead of underneath it. | Changed as proposed |
| `cpr-adult` | `/scope` | medium | Can also mean choking or suffocating, extending the exception for untrained rescuers beyond drowning. | Changed as proposed |
| `cpr-adult` | `/steps/1/text` | medium | Says the person jumped into water, which does not cover all diving incidents. | Changed in other words |
| `cpr-adult` | `/steps/2/shortcuts/0/label` | medium | Does not distinguish drowning from choking or suffocation, which can misdirect the reader to the wrong CPR sequence. | Changed as proposed |
| `cpr-adult` | `/steps/3/text` | medium | Says to cross the fingers rather than interlock them. | Changed as proposed |
| `cpr-adult` | `/steps/5/text` | medium | Says the person jumped into water, which does not cover all diving incidents. | Changed in other words |
| `cpr-adult` | `/steps/8/text` | medium | Omits “just” from the electrode placement instruction, allowing placement too far below the collarbone. | Changed in other words |
| `cpr-adult` | `/steps/10/text` | medium | Specifies crossed fingers instead of interlocked fingers. | Changed as proposed |
| `smoke-inhalation` | `/steps/0/choices/2/label` | low | The first-person verb მჭირდება incorrectly governs the third-person alternative as well. | Changed as proposed |
| `smoke-inhalation` | `/steps/1/text` | high | უცადეთ means “wait for” instead of “attempt”, potentially delaying rescue breaths. | Changed as proposed |
| `smoke-inhalation` | `/steps/2/text` | medium | “Only after” changes the stated upper time limit into a delay before symptoms appear. | Changed in other words |
| `smoke-inhalation` | `/steps/2/text` | high | უცადეთ means “wait for” instead of “attempt”, potentially delaying rescue breaths. | Changed as proposed |
| `smoke-inhalation` | `/steps/3/text` | high | უცადეთ means “wait for” instead of “attempt”, potentially delaying rescue breaths. | Changed as proposed |
| `smoke-inhalation` | `/steps/3/text` | medium | “Even after” loses the source’s upper time limit of “up to”. | Changed in other words |
| `snake-bite` | `/steps/4/text` | medium | The wording can indicate starting on top of the fingers or toes and omits the precise instruction to start just above them. | Changed in other words |
| `snow-squall` | `/steps/2/text` | medium | Changes “expect ice” into “avoid ice”, replacing a warning about possible road conditions with a different action. | Changed in other words |
| `spider-scorpion` | `/terms` | low | Means any brown spider and omits the identifying term “recluse”. | Changed in other words |
| `spider-scorpion` | `/steps/2/text` | medium | Restricts the instructions to a bite suffered by the reader, excluding a person they are helping. | Changed in other words |
| `spot-drowning` | `/steps/0/text` | high | Describes suffocation or breathlessness instead of the observable sign of gasping. | Changed as proposed |
| `stairwell-smoke` | `/steps/1/choices/2/label` | high | Requires a blocked escape route. An exit can be accessible but unsafe. | Changed as proposed |
| `stairwell-smoke` | `/steps/3/text` | medium | Says to bend down but omits the instruction to remain low while retreating. | Changed as proposed |
| `stairwell-smoke` | `/steps/5/text` | medium | Says to bend down but omits the instruction to remain low. | Changed as proposed |
| `storage-fire` | `/steps/0/text` | high | Narrows fumes to vapour and adds the condition that the odour must be unusual. Both changes narrow the evacuation triggers. | Changed as proposed |
| `storage-fire` | `/steps/0/text` | high | Limits the warning to vapour and omits hazardous gases covered by “fumes”. | Changed as proposed |
| `storage-fire` | `/steps/1/text` | high | Says not to switch the system off instead of prohibiting disconnection. These are distinct operations. | Changed as proposed |
| `stranded-injury` | `/steps/4/text` | medium | Says to put anything underneath the person, losing the requirement for thermal insulation from the ground. | Changed as proposed |
| `electrical-fire` | `/terms` | low | Means short circuit, whereas arcing is an electrical arc. | Not changed |
| `electrical-fire` | `/steps/0/text` | medium | Prohibits touching switches and phones rather than using them, which could discourage taking a phone outside. | Changed as proposed |
| `electrical-fire` | `/steps/0/choices/2/label` | medium | The person receiving the shock is in the wrong grammatical case. | Changed as proposed |
| `electrical-fire` | `/steps/1/choices/1/label` | medium | The person receiving the shock is in the wrong grammatical case. | Changed as proposed |
| `electrical-fire` | `/steps/2/choices/1/label` | medium | The person receiving the shock is in the wrong grammatical case. | Changed as proposed |
| `electrical-fire` | `/steps/3/choices/1/label` | medium | The person receiving the shock is in the wrong grammatical case. | Changed as proposed |
| `electrical-fire` | `/steps/4/text` | high | Narrows the prohibition on switching off mains during a storm to thunderstorms only. | Changed as proposed |
| `electrical-fire` | `/steps/6/text` | high | Restricts the instruction to stay away from the panel during storms to thunderstorms only. | Changed as proposed |
| `electricity-water` | `/steps/0/text` | high | Restricts the instruction to stay away during storms to thunderstorms only. | Changed as proposed |
| `electricity-water` | `/steps/1/text` | high | Restricts the instruction to stay away during storms to thunderstorms only. | Changed as proposed |
| `electricity-water` | `/steps/2/text` | high | Restricts the instruction to stay away during a storm to thunderstorms only. | Changed as proposed |
| `electricity-water` | `/steps/4/text` | medium | Narrows the electrical installation to wiring and affected appliances to those directly exposed to water. | Changed in other words |
| `evacuate-or-shelter` | `/steps/2/text` | high | Gives a general instruction to protect yourself but omits the specific action of taking cover. | Changed in other words |
| `febrile-seizure` | `/steps/1/text` | medium | Narrows the prohibition on giving anything by mouth to food, drink and medicine. | Changed as proposed |
| `febrile-seizure` | `/steps/2/text` | high | Omits the requirement that the visible, reachable object must be obstructing the airway. | Changed as proposed |
| `fell-through-ice` | `/steps/1/text` | medium | Says to move the legs and swim out, losing the specific instruction to kick and slide out flat onto the ice. | Changed in other words |
| `fell-through-ice` | `/steps/3/text` | medium | Omits the instruction to hold the rope across the chest. | Changed in other words |
| `fight-back` | `/steps/3/text` | high | Narrows the trigger for urgent medical care from any pressure on the neck to someone squeezing the neck. | Changed as proposed |
| `fight-back` | `/steps/4/text` | medium | Prohibits squeezing the neck but does not cover trying other forms of pressure on it. | Changed in other words |
| `flood-at-home` | `/steps/4/text` | medium | „ჭრიალი“ means creaking or squeaking, not snapping or popping. The list introduces an incorrect electrical warning sound. | Changed in other words |
| `gas-smell` | `/steps/2/text` | high | Says not to delay going to look for the leak, reversing the instruction to leave without delay. | Changed as proposed |
| `seizure` | `/scope` | medium | Narrows loss of awareness to loss of consciousness. | Changed in other words |
| `seizure` | `/steps/0/text` | high | Limits the emergency call condition to a seizure that started in water. The English covers any seizure occurring in water. | Changed as proposed |
| `seizure` | `/steps/0/text` | high | Says to stay until the person regains consciousness, although recovery can take longer. | Changed as proposed |
| `sepsis` | `/steps/1/text` | medium | Omits the inward direction of the movement that identifies chest retractions. | Changed in other words |
| `severe-bleeding` | `/steps/2/text` | medium | სახვევიდან means “from the dressing”, not “through the dressing”. | Changed as proposed |
| `severe-bleeding` | `/steps/3/text` | medium | Tells the reader to memorise the time instead of noting it down. | Changed as proposed |
| `sexual-exploitation` | `/steps/3/text` | high | Can mean being forced to film something rather than being filmed against your will. | Changed as proposed |
| `sexual-exploitation` | `/steps/4/text` | medium | Requires being alone, whereas the source requires privacy. | Changed in other words |
| `sexual-exploitation` | `/steps/5/text` | medium | Requires being alone instead of being able to communicate privately and safely. | Changed in other words |
| `sexual-exploitation` | `/steps/6/text` | medium | Requires being alone instead of having privacy and safety. | Changed in other words |
| `sexual-exploitation` | `/steps/6/text` | high | Makes memorising numbers conditional on having already lost the phone. The source says to memorise them beforehand. | Changed in other words |
| `sexual-exploitation` | `/steps/7/text` | medium | Says to repeat the plan rather than practise carrying it out. | Changed in other words |
| `sexual-exploitation` | `/steps/7/text` | medium | Changes asking about accessibility or care arrangements into stating one's needs. | Changed in other words |
| `sexual-exploitation` | `/steps/9/text` | medium | Says only to consider whether tracking is possible, omitting the instruction to plan for it. | Changed as proposed |
| `sexual-exploitation` | `/steps/10/text` | medium | Narrows associates to accomplices, excluding other people connected to the trafficker. | Changed in other words |
| `silent-help` | `/steps/3/text` | medium | Requires being alone instead of planning in private. | Changed in other words |
| `forced-crime` | `/steps/2/text` | medium | Requires being alone instead of seeking help confidentially, which can unnecessarily delay help. | Changed in other words |
| `forced-crime` | `/steps/4/text` | medium | Requires being alone instead of having privacy, even though planning may involve a trusted person. | Changed in other words |
| `forced-crime` | `/steps/8/text` | medium | Says to consider possible surveillance but omits the instruction to plan for tracking. | Changed as proposed |
| `forced-crime` | `/steps/10/text` | medium | Refers to the employer instead of the recruiter, who may be a different person. | Changed as proposed |
| `forced-marriage` | `/steps/4/text` | medium | Requires being alone instead of seeking help confidentially, which can unnecessarily delay help. | Changed in other words |
| `forced-marriage` | `/steps/5/text` | medium | Requires being alone instead of having privacy, even though planning may involve a trusted person. | Changed in other words |
| `forced-travel` | `/steps/4/text` | medium | Requires being alone instead of seeking help confidentially, which can unnecessarily delay help. | Changed in other words |
| `forced-travel` | `/steps/5/text` | medium | Requires being alone instead of having privacy, even though planning may involve a trusted person. | Changed in other words |
| `forced-unlock` | `/steps/2/text` | medium | Restricts the instruction to passwords someone actually learned, excluding exposed passwords whose disclosure is unconfirmed. | Changed as proposed |
| `gas-cylinder` | `/steps/3/text` | low | Uses an incorrect expression for gas catching fire and an incompatible subject case for აფეთქდეს. | Changed in other words |
| `head-injury` | `/steps/4/text` | medium | Means constantly feels sleepy, whereas English specifies repeatedly falling asleep. | Changed as proposed |
| `head-injury` | `/steps/7/text` | high | Restricts the prohibition to your own car. English prohibits driving the injured person regardless of whose car it is. | Changed as proposed |
| `head-injury` | `/steps/9/text` | medium | The pronoun can refer to the supervising adult in the preceding sentence. English assigns rest and permission to sleep to the injured person. | Changed as proposed |
| `heatstroke` | `/steps/6/text` | medium | Adds an instruction to lay the person down, although the earlier positioning instructions include holding an infant in the arms and an exception for suspected injury. | Changed as proposed |
| `heatstroke` | `/steps/7/text` | medium | Changes the condition from having no core temperature reading to being unable to measure it. The stopping rule also applies when no reading has been obtained yet. | Changed as proposed |
| `poisoning` | `/scope` | low | The relative pronoun რომელმაც is grammatically incompatible with კანზე მოხვდა. The person is the recipient of skin exposure. | Changed in other words |
| `poisoning` | `/steps/2/text` | medium | Means shortness of breath rather than gasping. The specific observable breathing sign is lost. | Changed as proposed |
| `poisoning` | `/steps/7/text` | medium | Says the battery can burn the esophagus but omits that it can burn all the way through the tissue. | Changed as proposed |
| `public-building-fire` | `/steps/0/choices/1/label` | high | Omits personal usability. A safe exit may exist that the reader cannot use. | Changed in other words |
| `public-building-fire` | `/steps/1/choices/1/label` | high | Omits personal usability. A safe exit may exist that the reader cannot use. | Changed in other words |
| `public-building-fire` | `/steps/2/choices/2/label` | high | Omits personal usability. A safe exit may exist that the reader cannot use. | Changed in other words |
| `public-building-fire` | `/steps/3/choices/1/label` | high | Omits personal usability. A safe exit may exist that the reader cannot use. | Changed in other words |
| `public-building-fire` | `/steps/4/choices/0/label` | high | Omits personal usability. A safe exit may exist that the reader cannot use. | Changed in other words |
| `ransom-demand` | `/steps/0/text` | medium | Means family news or affairs, narrowing the prohibition on revealing any family details. | Changed in other words |
| `ransom-demand` | `/steps/2/text` | medium | Means family news or affairs, narrowing the prohibition on revealing any family details. | Changed in other words |
| `ransom-demand` | `/steps/3/text` | medium | Says only this person will answer, losing the requirement that only this person could know the answer. | Changed as proposed |
| `lost-child-outdoors` | `/steps/2/text` | medium | Limits the instruction to people calling specifically to you. The English says to respond whenever you hear people calling out. | Changed as proposed |
| `low-blood-sugar` | `/steps/1/text` | medium | Says the infant’s head should be fixed in place instead of supported. | Changed in other words |
| `man-overboard` | `/steps/0/text` | high | Allows any floating object, even one incapable of keeping a person afloat. The English specifies a flotation aid. | Changed as proposed |
| `hypothermia` | `/steps/2/text` | medium | Prohibits pressing on the ribs but omits the instruction to keep fingers entirely off them. | Changed as proposed |
| `hypothermia` | `/steps/4/text` | medium | Means light red rather than bright red, changing the colour of the warning sign. | Changed in other words |
| `kidnapped` | `/steps/1/text` | medium | Specifies multiple hostages even when the caller may be the only hostage. | Changed as proposed |
| `kidnapped` | `/steps/1/text` | high | The safety condition applies only to responding, whereas English makes both listening and responding conditional on safety. | Changed as proposed |
| `leave-now` | `/steps/5/text` | medium | Broadens pets to all animals. | Changed as proposed |
| `lightning` | `/steps/0/text` | medium | Narrows open shelters to gazebos, leaving other open shelters outside the warning. | Changed in other words |
| `lightning` | `/steps/3/text` | medium | Means cliff edges, whereas English warns against cliffs generally. | Changed as proposed |
| `lightning-strike` | `/steps/1/text` | high | Changes continued exposure to lightning danger into being in an open area. A person can remain exposed in an inadequate shelter. | Changed as proposed |
| `lightning-strike` | `/steps/7/text` | medium | დამაგრებული means fixed or fastened, whereas the instruction is to support the infant’s head. | Changed in other words |
| `internal-bleeding` | `/steps/2/text` | high | The wording can make unresponsiveness a required condition alongside drowsiness or vomiting. English makes all three independent alternatives. | Changed as proposed |
| `internal-bleeding` | `/steps/4/text` | high | The wording can trigger CPR for abnormal breathing alone. English requires no response in both breathing scenarios. | Changed as proposed |
| `intruder-at-home` | `/steps/1/text` | medium | “Stranger” and “someone” do not mean an intruder. The intruder may be someone familiar, and another person in the home may be there legitimately. | Changed in other words |
| `intruder-at-home` | `/steps/3/text` | medium | The caller is told to report a stranger rather than someone who entered unlawfully. | Changed as proposed |
| `intruder-at-home` | `/steps/4/text` | medium | “Stranger” incorrectly limits the warning to an unfamiliar person. | Changed as proposed |
| `marine-sting` | `/steps/0/text` | high | Means “fell,” which does not reliably convey medical collapse. | Changed in other words |
| `missing-child` | `/steps/3/text` | medium | Changes a tendency to approach water or enter woods into a requirement that the child frequently does so. | Changed in other words |
| `missing-child` | `/steps/4/text` | medium | Can mean “after calling home.” English specifies searching at home after the police call. | Changed as proposed |
| `newborn-ill` | `/steps/1/text` | high | Makes coldness a condition in both alternatives, losing clammy skin as an independent reason to call. | Changed in other words |
| `marine-injury` | `/steps/0/text` | high | The source specifically requires checking airflow. Chest movement alone can be mistaken for breathing. | Changed as proposed |
| `marine-injury` | `/steps/0/text` | medium | Means fell down, which changes the medical warning sign of collapse. | Changed in other words |
| `marine-injury` | `/steps/1/choices/1/label` | medium | Suggests checking whether an ambulance is needed, whereas urgent medical care also includes care without ambulance transport. | Changed as proposed |
| `marine-injury` | `/steps/2/text` | medium | Incorrect adjective form and placement obscure that the spine is embedded. | Changed as proposed |
| `marine-injury` | `/steps/2/text` | high | The conditional can make urgent care for stingray or sea urchin injuries appear dependent on the sting location. The source lists independent indications. | Changed as proposed |
| `marine-injury` | `/steps/2/text` | high | Omits stings around the throat as an indication for urgent medical care. | Changed as proposed |
| `marine-injury` | `/steps/3/text` | high | Restricts initial breaths to someone removed from water, potentially excluding children and babies who were never in water. | Changed as proposed |
| `marine-injury` | `/steps/3/text` | high | Counts attempts after removal from water instead of all attempts made out of water, potentially causing repeated initial breaths in non-drowning cases. | Changed as proposed |
| `marine-injury` | `/steps/3/continuations/1/label` | high | Makes removal from water appear to be a prerequisite for proceeding to compressions in children. | Changed as proposed |
| `pet-poisoning` | `/scope` | low | The verb შეეხო requires a nominative subject and a dative object, unlike the preceding verbs. | Changed in other words |
| `pet-poisoning` | `/steps/1/text` | medium | The extra causative means making someone induce vomiting. The instruction is to avoid inducing vomiting in the animal. | Changed as proposed |
| `open-chest` | `/steps/2/text` | low | The subject of “coughed up blood” requires the ergative case. | Changed as proposed |
| `opioid-overdose` | `/steps/0/text` | medium | Describes someone as asleep instead of experiencing extreme sleepiness. | Changed in other words |
| `oven-fire` | `/steps/2/text` | medium | Says who remains inside, omitting that they are trapped. | Changed as proposed |
| `person-in-water` | `/steps/1/text` | high | Replaces the ability to stand and wade with merely being able to touch the bottom. | Changed as proposed |
| `person-in-water` | `/steps/1/choices/0/label` | medium | The grammatical construction makes the pole the one capable of gripping. | Changed as proposed |
| `person-in-water` | `/steps/3/text` | medium | Says to hold the rope near the chest, omitting its position across the chest. | Changed as proposed |
| `pet-breathing` | `/steps/0/text` | medium | Restricts the prohibition on blind probing to fingers, leaving out other objects. | Changed in other words |
| `pet-breathing` | `/steps/1/text` | medium | Restricts the prohibition on blind probing to fingers, leaving out other objects. | Changed in other words |
| `person-in-water` | `/steps/1/text` | high | The contradictory wording obscures the two conditions for swimming parallel to shore: inability to wade ashore and ability to swim. | Changed in other words |
| `person-in-water` | `/steps/1/choices/1/label` | medium | “Far away” changes the decision criterion from being beyond reach. A nearby person can also be beyond the reach of the pole. | Changed as proposed |

## Food and storage

On 2026-12-31, Anthropic Claude Sonnet 5.6 translated new and changed text in the [20 food guides](../FOOD.md). Claude Sonnet 5.6 and OpenAI gpt-6.3-astra independently compared the immediate guides `botulism` and `wild-food` and their search phrases with English and Russian. These were model checks.

The text now repeats the prohibition for both food and drink. The driving warning uses the same idiom in both guides.

## Digital safety and communication

On 2026-12-31, OpenAI GPT-6 and Anthropic Claude Opus 5.6 compared the translation
of `forced-unlock` and the new search phrase for `battery-warning` with the English
source. This was a model check, not a professional review.

Step 6 now makes safety a condition for ending location sharing. Step 7 now gives the maximum time for use of the old passcode. The same time limit was corrected in the two other affected guides.
The battery phrase retains both swelling and strong heating. It needed no change.

### Digital safety follow-up

On 2026-12-31, OpenAI gpt-6.3-astra and Anthropic Claude Sonnet 5.6 checked
the updated `forced-unlock` instructions and queries against English and Russian.
These were model checks.

The text names the person who makes the threat. It distinguishes a demand from a request. The checks cover actual changes, sensitive accounts and recovery contacts.
The English query about showing chats has two readings. The translation keeps
the Russian meaning. Someone uses threats to make the reader show their chats.

## Exchange between iPhones

On 2026-12-31, Anthropic Claude Opus 5.6 translated `trusted-iphones` and OpenAI gpt-6.3-astra compared it with English and Russian. This was a model check. It found no urgent error. The corrections cover the scope, the waiting message, the limit for the plan and the sentence about closing the app. The button names come from the interface strings. OpenAI gpt-6.3-astra then checked the first changes in `nearby-messengers`, `offline-file-transfer`, `backup-communication` and `offline-communication`. The corrections after this check, and the new sentence about the screen of a photo, had no second check.

## Gas, carbon monoxide and stove heating

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) compared 279 pairs with the English source. The check included all 15 guides, their search phrases, changed instructions in related guides and four interface strings. The models checked the corrections again. These are model checks only.

| Model vendor | Guide and field | Finding | Resolution |
| --- | --- | --- | --- |
| Anthropic | `generator-safety/steps/9/text` | "კედლის როზეტიდან" means "from a wall outlet", so the first sentence reads as a ban on taking power from an outlet. The source bans backfeeding the home through an outlet. | Updated the translation. |
| Anthropic | `camping-carbon-monoxide/steps/3/text` | "Caravans" is translated twice as "ავტოსახლი" (motorhome, used for "camper" in this card's scope), while steps 5 and 7 use "საცხოვრებელი მისაბმელი". This shifts the scope of the fume and fixed-appliance rules away from towed caravans. | Updated the translation. |
| OpenAI | `camping-carbon-monoxide/steps/3/text` | The translation substitutes a motorhome for a caravan in both safety instructions, leaving towed caravans outside their explicit scope. | Updated the translation. |
| OpenAI | `carbon-monoxide/steps/2/text` | The wording can restrict urgent medical advice to people already affected by the gas, whereas everyone exposed needs it, including people without apparent effects. | Updated the translation. |
| OpenAI | `carbon-monoxide/phrase/18` | The Georgian word ქარავანი means a travelling convoy, not a residential caravan. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/6/text` | The final prohibition covers switching on an unvented appliance but does not clearly prohibit keeping one running while someone sleeps. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/steps/8/text` | The prohibition on using appliances during a suspected gas leak is narrowed to electrical appliances. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/0` | The search query changes a generic gas detector into a carbon monoxide detector. These detectors are not interchangeable. | Updated the translation. |
| OpenAI | `carbon-monoxide-prevention/phrase/8` | The generic Georgian word for stove or oven makes the query ambiguous about using a cooking oven for space heating. | Updated the translation. |
| OpenAI | `cook-without-power/steps/9/speech` | The final instruction refers specifically to laying the person down, whereas the operator must guide the person's positioning generally. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/7` | The query omits the cylinder and locates the smell near the portable stove instead, losing the distinction between a cylinder leak and an appliance fault. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/8` | The specific LPG search term is lost in the generic reference to a gas cylinder. | Updated the translation. |
| OpenAI | `gas-cylinder/phrase/15` | The placement of ოდნავ can describe a slightly rotten egg rather than the faint intensity of the warning smell. | Updated the translation. |
| OpenAI | `gas-smell/phrase/9` | The search query changes an extinguished pilot light into an extinguished boiler burner and introduces a boiler that the source does not specify. | Updated the translation. |
| OpenAI | `generator-safety/steps/8/text` | The translation compares one combined power figure against both generator ratings without distinguishing the combined running demand from the demand during startup. This can obscure startup overloads. | Updated the translation. |
| OpenAI | `wood-stove/steps/6/text` | The verb ბჟუტავდეს describes a dim or flickering flame and does not clearly convey hazardous smouldering without a flame. | Updated the translation. |

## Cooking during an outage

On 2026-12-31, Claude Opus 5.6 (Anthropic) and GPT-6.3 Astra (OpenAI) checked the nine changed strings in `cook-without-power` against English. The check covered steps 1, 5, 6 and 11. Claude reported no issues. The following changes address the findings from GPT. Both emergency choices now include exposure to smoke. The food option excludes it. The prohibition on smoking now includes all forms of smoking and vaping.

## Corrected emergency steps

On 2027-01-01, Anthropic Claude Opus 5.6 translated the changed sentences of `chemical-exposure`, `debris-flow`, `sepsis`, `unlawful-confinement` and `virtual-kidnapping`.
OpenAI gpt-6.3-astra and a separate run of Anthropic Claude Opus 5.6 compared the changed steps with English. These were model checks, not a professional review.
The upper age limit in `sepsis` is now included, and the two temperature limits are complete sentences. The skin that touched the chemical is now named. The translation keeps the instruction to obey, because the cited BKA page tells hostages to follow instructions. The last wording corrections had no second check.
