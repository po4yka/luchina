# Luchina development roadmap

This plan adapts the 24 December 2026 brief for international households. The [specification](SPECIFICATION.md) defines the product. [Architecture](ARCHITECTURE.md) describes the implementation and its limits. Version 0.10 is in development. The work of 0.7 and a part of 0.8 are still open. Keep the 0.2 exit checks open until evidence is available. A version number in the project does not indicate public release.

The first release must help a person assess communication, contact family, estimate supplies and select a safe next action. Nearby services and preparation checks support those tasks. No account, purchase, model download or working server can be a condition for urgent access.

LUC-045 through LUC-080 come from a comparison with the Hardtack app on 25 December 2026. The source was its store description and setup screens. One tool has no visible name there and has no ID here. The release estimates below do not include these items. Priorities are proposals until the household interviews are complete. [Dependencies](DEPENDENCIES.md) selects the libraries and the project license. Those libraries are approved. Ask before adding any other production dependency.

## Work before release engineering

Interview 5–10 households over one to two weeks in parallel with development. Include a household across borders, an older person, a child with an adult and a person who does not use the app. Ask about the first 72 hours of an actual disruption, contact delays, tasks people will repeat each month and reasons to decline installation. Observe setup and a paper exercise. Record which core tasks a majority would use and revise the order of work from that evidence.

Test the following situations throughout development.

| Situation | Observable result |
| --- | --- |
| Only a few websites work | Show observations and uncertainty. Offer calls, SMS and local materials. |
| A family in two countries loses internet access for a week | Each member knows the next contact window, fallback contact and meeting plan. |
| Ten hours without electricity | A person can find energy, water, food and medicine storage information. |
| Travel without roaming | Region, maps, documents and local phrases work after preparation. |
| Lost phone | A trusted copy restores the plan. A locked device hides private fields. |
| Move between countries | New resources apply. Existing balances, expiration dates and family data keep their meaning. |
| Relative without the app | Printed instructions and a readable SMS give the agreed plan. |

## 0.2 — International foundation

P0. Allow 2–3 engineering weeks. Cover the 27 EU states, twelve other countries and Worldwide. See the [coverage register](COUNTRY_SUPPORT.md). Keep all other system regions selectable. Start regional and medical content review now.

| ID | Work | Acceptance or remaining work |
| --- | --- | --- |
| LUC-001 | Specification and plan | Keep this roadmap, release criteria and implemented limits consistent. |
| LUC-002 | Regional schema | Version the bundled data. Reject bad references, invalid call targets and incomplete translations. |
| LUC-003 | Country catalog | Check exactly 39 country mappings and Worldwide with an independent test list. |
| LUC-004 | EU rules | Each EU country resolves the common verified 112 guide. Keep the country name in the interface. |
| LUC-005 | Emergency contacts | Resolve numbers, service types and instructions from data. Preserve leading zeros. |
| LUC-006 | Source register | Record scope, date, authority and limits. Complete local review before release. |
| LUC-007 | Personal settings | Select home and current country independently. Save travel favorites, guide language, formats and a home time zone. |
| LUC-008 | International values | Test decimal separators, ambiguous pasted input, invalid dates and day boundaries across zones. |
| LUC-009 | Money and time | Keep separate cash balances. Use one for coverage. Show home time. Support explicit international contact numbers. |
| LUC-010 | Migration | Read 0.1 preferences and encrypted snapshots. Preserve bytes on failure. Document the limit for old dates. |
| LUC-011 | Recovery design | Define the export boundary and failure rules before changing private storage. Implement and test recovery in 0.3. |
| LUC-012 | CI | Check Rust and regional data on Linux. Run the integration script on a compatible Apple silicon runner. Record hosted results separately. |
| LUC-013 | Coverage tests | Run both languages across all 40 selections. Test unsupported regions and transitions between countries. |
| LUC-014 | Translation checks | Verify language sets, placeholders, nonempty strings and guide steps. Expand language coverage in waves. |
| LUC-015 | Package format | Define the bundled format now. Require verification, staged installation and recovery before accepting downloaded updates. |
| LUC-016 | Members and devices | Define identity and ownership boundaries now. Implement the member model in 0.5. |
| LUC-017 | Events and conflicts | Specify ordering, duplicate handling and conflict rules before implementing exchange in 0.6. |
| LUC-018 | Guide production | Establish the evidence and translation process. Prepare 80 topics for 0.8. |

Exit requires passing automation, an upgrade from a real 0.1 installation with synthetic data, an offline setup and travel exercise, and review of each published service and translation. A tested mapping alone cannot certify a telephone service. Never call emergency services to test the product.

### 0.2.x follow-up

Check hosted automation, migration from an installed 0.1 build, offline startup and travel, locking and authentication on an iPhone. Review regional evidence and accessibility. Allow 3–5 engineering days for the remaining checks, excluding external review. Continue the source, translation and withdrawal process for guides during 0.3. Complete the reviewed library in 0.8.

## 0.3 — Personal readiness

The original 3–4 weeks cover inventory and planning. Estimate recovery, language review and added automation separately. Ship only after the acceptance checks below. An ID records scope, not a test result.

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-019 | P0 | Track items and multiple dated batches. Show each remaining quantity. |
| LUC-020 | P0 | Assign a storage place to a batch. Find stock by place. |
| LUC-021 | P0 | Use compatible units, local decimals and at most three fractional digits. |
| LUC-022 | P0 | Record receipts, use and disposal. Preserve history and reject overdrafts. |
| LUC-023 | P0 | Open 0.1 and 0.2 plans. Convert once in memory. Preserve original bytes until save. |
| LUC-024 | P0 | Calculate whole days in Rust. Use earlier expiry first and allow individual consumption. |
| LUC-025 | P0 | Select 24 h, 72 h, 7, 14, 30 or a custom number of days. |
| LUC-026 | P0 | Show the first shortage and exact gaps. Exclude unknown inputs from estimates. |
| LUC-027 | P0 | Combine automatic and manual purchases by category. Track cost by currency. Preview the list before sharing. Confirm receipt once. |
| LUC-028 | P0 | Identify expired, expiring and stale stock. Recheck at a day boundary. |
| LUC-029 | P0 | Schedule optional local review and expiry reminders. Show no private values on the lock screen. |
| LUC-030 | P0 | Update Supplies with targets, stock, rates, history, purchases and reviews. |
| LUC-031 | P0 | Show the unlocked summary and next action on Now. Hide them on lock. |
| LUC-032 | P1 | Add fuel, hygiene, infant, pet, equipment and custom lists outside the five-category minimum. |
| LUC-033 | P0 | Export an encrypted copy. Verify it separately. Confirm replacement and test loss of the source phone. |
| LUC-034 | P1 | Add wave 1 interfaces. Check all 360 language and region pairs. Review urgent translations separately. |
| LUC-035 | P0 | Run UI automation for setup, access boundaries and inventory flows. |
| LUC-036 | P0 | Check large text, VoiceOver, appearance, date boundaries, travel and offline operation. |
| LUC-037 | P0 | Keep the specification, architecture, migration and test instructions current. |

### 0.3 regression checks

- **LUC-021, 023** — Open both old formats with quantities near the rounding boundary. Check each balance. Reject excess precision in new input. Check a format region that uses different digits from the interface.
- **LUC-024, 026, 027** — Change the household count and change it back. Require a rate review. Change a three-day target to seven days after saving a price. Check the remaining quantity in the share preview and after receipt.
- **LUC-028–030** — Check the local day boundary and the alert date. Open Add batch from a category with a rate and no stock. Confirm its unit.
- **LUC-033, 035, 036** — Verify a file, fail a write, reopen the previous store and restore to a new store. Test entry, purchase, withdrawal and lock in the simulator. Keep [physical device checks](TESTING.md#physical-device-checks) separate.

Follow 019–023 with 024–026, then connect purchases, reminders and views. Test recovery with the new schema. Run language, accessibility and guide reviews throughout. Exit when a household can prepare offline, see what runs out first, fill a gap, reopen the saved plan and restore a separate copy. A missing amount must remain distinct from zero. Keep the original currency.

### 0.3.x follow-up: offline tools

These items do not block the 0.3 exit. Start with LUC-045 through LUC-049. Every tool must work in airplane mode without a download. Ask for a permission only when the user opens a tool that needs it. Explain what still works after a refusal. Check sensors, light and sound on a physical iPhone.

Status on 27 December 2026: LUC-045 through LUC-057 are implemented and pass the simulator checks. The checks on a physical iPhone in [Testing](TESTING.md) are open. The buttons for water and hospital need a map. Only the map of Georgia is available for download. See [Preparedness experience](EXPERIENCE.md).

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-045 | P0 | Add a Tools screen that opens from Now. Keep the five tabs. Open it while the private plan is locked. Show no private data. Hide a tool if the device lacks the hardware. |
| LUC-046 | P0 | Add a steady light and a repeating SOS signal. Check the SOS timing. Turn the light off when the user stops it or leaves the app. |
| LUC-047 | P0 | Add a loud whistle signal. Warn about the volume before the first use. Stop it with one action. Check it with silent mode on and after an audio interruption. |
| LUC-048 | P1 | Send entered text as Morse code by light and sound. Show the text and the code. Identify unsupported characters. Do not remove them without notice. |
| LUC-049 | P0 | Show the direction of north, the coordinates, their accuracy and the time of the last fix. Say whether north is true or magnetic. Report poor calibration. Never use the location to change the current country. |
| LUC-050 | P1 | Show sunrise, sunset, remaining daylight and the moon phase. Accept manual coordinates. Compare the results with published tables for five places, including polar day and polar night. |
| LUC-051 | P1 | Show pressure, its recorded change and estimated altitude. Show a change only for the period that the app recorded. Describe a fall in pressure as a possible change in weather, not a forecast. |
| LUC-052 | P2 | Estimate the height of an object and the angle of a slope. Show the inputs and the uncertainty. Compare the results with a measured object and a known angle. |
| LUC-053 | P1 | Estimate the distance to a storm from the time between lightning and thunder. A 10-second delay must give about 3.4 km. Never describe a distance as safe. |
| LUC-054 | P1 | Convert volume, distance, mass and temperature, including gallons, miles and °F. Use the selected number format. Test known values in both directions. |
| LUC-055 | P2 | Show stars, planets and north for a time and place. Record the license and size of the star catalog. Compare positions with a published reference. |
| LUC-056 | P1 | Add shortcuts on Now for light, compass, water, hospital and phrases. Show a shortcut only when its function is available. Water and hospital depend on LUC-068 and LUC-069. Phrases depend on LUC-065. |
| LUC-057 | P1 | Add a short tour to the first setup. Allow the user to skip it at each step and open it again from Settings. Keep Urgent available. Show only functions in the current build. Check every interface language with large text. |

## 0.4 — Medicine cabinet

P0. Allow 2–3 weeks. Support manual records, package codes, photos, local text recognition and confirmation of every imported value. Record trade and confirmed generic names, manufacturer, package, owner, instructions, expiry, quantity, storage conditions and a user-entered schedule. Remind users to replenish stock and check storage during an outage.

| ID | P0 work and acceptance |
| --- | --- |
| LUC-038 | Create, find, edit and remove private records. Keep the printed name, confirmed generic name, manufacturer, package, code, owner, instructions, expiry, quantity, unit, place, storage conditions and personal schedule. |
| LUC-039 | Accept typed package codes, camera captures and selected photos. Keep manual entry available without permission. |
| LUC-040 | Read text and barcodes on the device. Require a separate confirmation for each value and photo. Keep the source available for comparison. |
| LUC-041 | Show low, empty, expiring and expired stock. Support a personal replenishment threshold and optional local alerts. |
| LUC-042 | Show storage instructions during a power outage. Remind the household to check its cabinet. |
| LUC-043 | Migrate earlier plans on save. Protect photos and records in local storage and encrypted recovery files. |
| LUC-044 | Verify privacy, data entry, recognition, recovery, reminders and all nine interface languages. Keep hardware checks separate. |

Exit when a person can maintain a cabinet offline without a barcode database. Never infer a dose, treatment, substitution or prescription.

## 0.5 — Family protocol

P0. Allow 3–4 weeks. Introduce members, roles, devices, multiple groups, trusted contacts, languages, time zones, optional location sharing, pets and individual responsibilities. Support primary, alternate and out-of-town meeting points. Add recurring contact windows, missed contact rules and plan acknowledgement. Distinguish safe, help, moving, arrived, changed plan, loss of contact and unknown.

Provide an A4 plan and wallet PDF with a preview of selected contacts, meeting points, times and local numbers. Test it with a relative without the app.

Exit when two people in different time zones agree on the next check-in across daylight saving changes. Display author, creation, receipt, age, source and acknowledgement. Never present an old update as current safety.

Status on 26 December 2026: the protocol is implemented with plan format 5 and passes the simulator checks, including clock changes. The test with a relative without the app, printing and SMS on a physical iPhone and the review of the translations by speakers are open.

Status of the optional location on 1 January 2027: the complete path works, from the consent to the map of the recipient. See [Location in a status](ARCHITECTURE.md#location-in-a-status). Tests use synthetic positions. A reading outdoors and indoors, the system question for access and a transfer between two physical iPhones are open.

## 0.6 — Offline family exchange

P0. Allow 5–8 weeks. Implement authenticated events, in-person invitations, device trust, QR status and plan transfer, multi-frame resume and foreground Bluetooth LE exchange. Add an optional location field, recipient language and concise readable SMS templates. Keep recipient selection and sending under user control.

Test two physical iPhones without internet. Disconnect and resume. Deliver events late, in reverse order and more than once. Verify convergence, visible conflicts, revocation for future data and a separate receipt state. Measure background behavior with locked phones for a day. Keep an explicit foreground path.

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-058 | P1 | Exchange text messages between trusted family iPhones over Bluetooth or local Wi-Fi without internet. Use the system frameworks and open protocols in [Dependencies](DEPENDENCIES.md#system-frameworks). Show saved, sent, received and failed as separate states. Test two iPhones in airplane mode with these radios on. Android is not supported. |
| LUC-059 | P0 | Send the Safe status to a selected trusted device from Now after confirmation. Show it as received only after that device acknowledges it. Keep the SMS path available. |

Status on 26 December 2026: LUC-017, LUC-058 and LUC-059 are implemented. An exchange between two simulators passed before the last corrections, and the automated tests pass after them. Bluetooth and the camera on two physical iPhones, the behavior with locked phones for a day and the review of the translations by speakers are open.

## 0.7 — Connectivity and energy

P0. Allow 3–4 weeks. Check path state, possible sign-in pages, DNS, TLS and several reviewed regional and external sites. Collect user reports about calls, SMS and card payments. Show host, time, evidence, uncertainty and a suggested action. Keep all network checks manual. Test controlled failures, redirects, cancellation and a restricted router.

Measure charge history, remaining time with uncertainty, external batteries and a daily budget. Suppress optional work, AI and frequent location updates in low power mode. Exchange in agreed windows. Verify heat and consumption on hardware.

Status on 27 December 2026: the code is complete and passes the simulator checks. Open: heat and consumption on a physical iPhone, the sites from inside each country, and a real network with a sign-in page. See [Connectivity and energy](CONNECTIVITY.md).

## 0.8 — Emergency guides

P0. Allow 4–6 engineering weeks. Content production and the [medical content review](SPECIFICATION.md#medical-content-review) start in 0.2. Plan for 80 core guides, with additional local guides.

Status on 26 December 2026: the guide format, the approval rule and the withdrawal list are implemented. The guides for first aid (20), for children, older adults and pets (6), for fire, gas, power failure and food (22), and for water, earthquakes, floods, extreme temperatures, evacuation and family communication (32) are written in English and Russian. This completes the core topics in the table below. They include the cards of LUC-061 and LUC-063. The rhythm of LUC-062 and the timer of LUC-064 are in the project too. These are the original targets. See the [review records](../Luchina/Resources/Guides/Reviews) for the current status. On 29 December 2026 the owner removed the approval gate: the release shows all guides that are not withdrawn. Many current texts still have a check by one vendor only.

On 29 December 2026 the **Water, hygiene and sanitation** topic expanded from 8 core guides to 30 guides in English and Russian. The 22 additions cover water use and supply, storage, hygiene, toilets, waste and recovery. The topic has six shortcuts and five sections. The revised infant feeding guide remains in the family topic. The [guide review rules](GUIDES.md#publication-check) apply to each new or revised version. These counts describe the files in the repository. Only approved versions appear in the release catalog.

### Injury guides, 30 December 2026

The [injury topic](GUIDES.md#browse-guides) has 34 English and Russian guides. It includes 22 new guides, 11 revised guides and the frostbite guide from the weather update. The related guide for a severe allergic reaction stays in Health and first aid. The new guides extend the original targets below.

- Immediate danger covers internal bleeding, open chest wounds, abdominal injuries, embedded objects, amputation, tourniquets, spinal injuries and crush injuries.
- Other injuries cover small wounds, punctures, wound infections, sprains, dislocations, rib injuries, finger injuries, splinters, face injuries, tooth injuries and sunburn. Separate guides cover insect stings, spiders and scorpions, and marine stings.
- The topic, [search](SEARCH.md#guides-and-urgent-terms), links and step shortcuts use the local catalog. All nine interface languages have topic labels and search terms. The new [scene plans](guide-scenes/step-comparisons.md#injury-guides) do not enable public scenes.
- **Before merge** — Resolve each open finding in the [review records](../Luchina/Resources/Guides/Reviews) and run the [publication check](GUIDES.md#publication-check). The release shows each merged guide. The owner requested a separate decision on `severe-bleeding` version 2 before the merge. Four guides refer to it, including `recovery-position`.

### Original targets

| Topics | Target |
| --- | ---: |
| First aid | 20 |
| Fire and smoke | 6 |
| Gas and carbon monoxide | 4 |
| Power failure | 6 |
| Water and sanitation | 8 |
| Food storage | 20 |
| Earthquakes and floods | 4 each |
| Extreme temperatures | 6 |
| Evacuation and family communication | 5 each |
| [Children, older adults and pets](#children-older-adults-and-pets) | 6 core |

On 29 December 2026, the [food collection](FOOD.md) expanded from six to twenty guides. The release includes all valid guides except withdrawn versions.

Exit with 50–100 reviewed guides. Include a stable ID, urgency, scope, versions, sources, license, dates, review record, search terms, speech, illustrations and timers where useful. Test offline withdrawal of a known bad version after a signed update. Require the medical content review for medical material and the [check of urgent translations](PHRASEBOOK.md#checks-and-approval).

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-060 | P1 | Extend the library from 80 to 108 guides after the core guides pass review. Add fire making and shelter. The additional guides do not block 0.8 or 1.0. |
| LUC-061 | P0 | Add CPR, severe bleeding, choking and burns to Urgent. Complete the [medical content review](SPECIFICATION.md#medical-content-review) before inclusion. Open each card during setup and while the plan is locked. Keep the local call action above the steps. |
| LUC-062 | P0 | Play a CPR rhythm of 110 beats per minute with sound and a visible beat. Include the rate in the medical content review of LUC-061. Measure the rate for two minutes. Check silent mode and an audio interruption. |
| LUC-063 | P0 | Explain how to make water safer by boiling, disinfection and filtration. State when a method does not work, such as with chemical contamination. Show the source for each time and quantity. Complete the medical content review. |
| LUC-064 | P2 | Add a timer for sheltering after a nuclear explosion. Use an official source and the medical content review. Put current official instructions first. Never state that it is safe to go outside. |
| LUC-065 | P1 | Add an offline phrasebook in 22 languages from the [language rollout](#language-rollout). Show a phrase in large text and speak it when a voice is available. Require checks by models from two vendors for urgent phrases. Track these languages separately from the interface. |

Status on 28 December 2026: the phrasebook has 34 phrases in 22 languages. Models from two vendors checked all languages, and the owner approved them, so the app shows the 24 urgent phrases. On 1 January 2027 the owner approved nine more languages of the interface after the same checks, so the phrasebook has 31 languages. No native speaker checked them.

### Fire and smoke audit follow-up

The table above records the original target of six guides. The audit found
seven guides across several topics. The new section has 18 guides in English
and Russian. It includes the vehicle fire guide that is also in the transport
collection. The count excludes carbon monoxide, burns, electric shock,
cooking during a power cut, home battery storage and wildfire on a trail.
The [power outage guide group](POWER.md) also includes `electrical-fire`,
`battery-warning` and `battery-fire`. Use `storage-fire` for a home battery system.

| Priority | Guides in this change | What to check |
| --- | --- | --- |
| P0 | `home-fire`, `stairwell-smoke`, `trapped-by-fire`, `public-building-fire` | Distinguish fire inside the home from smoke outside. Respect the building plan. Keep evacuation, shelter and rescue on separate paths. |
| P0 | `smoke-inhalation`, `clothes-on-fire` | Distinguish smoke exposure from outdoor haze. Include abnormal breathing, the call for help and burn care. |
| P0 | `cooking-fire`, `oven-fire`, `electrical-fire` | Separate pans from closed appliances and live equipment. Remove the conflicting pan instruction in `cook-without-power`. |
| P0 | `battery-warning`, `battery-fire`, `vehicle-fire` | Distinguish damage from active smoke or fire. Do not direct people back to a device or burning vehicle. |
| P0 | `wildfire-near-home`, `wildfire-trapped`, `wildfire-smoke` | Separate evacuation orders, a blocked route and smoke without a local fire. |
| P1 | `home-fire-plan`, `wildfire-preparation`, `after-fire` | Keep preparation and return separate from actions during a fire. |

- The [conditional steps](GUIDES.md#conditional-steps) keep each route separate.
  Back returns to the last step that the reader saw. Each path must work even
  after withdrawal of a related guide. Read the first action before its scope.
- [Search](SEARCH.md#fire-and-smoke) uses terms in nine interface languages.
  Check the locked route, large text, the local call and a region without a
  number. Check that an urgent match cannot suggest an opposite action.
- The [gallery and guide player](guide-scenes/README.md#fire-and-smoke) share 24 models on 21 steps.
  Check contact, visibility, reduced motion and cost on a physical device.
- The release shows each valid guide unless its version is withdrawn.
  Before merge, check the final texts and interface with models from two
  vendors. Resolve findings from primary sources and report gaps to the owner.
- P2. Assess separate needs for chimney fires, balconies and façades, tunnels,
  campsites, solar panels, regional extinguisher
  guidance and alarms with an unknown source. Keep these outside the 18 guides.

### Children, older adults and pets

30 December 2026. The [topic](../Luchina/App/GuideTopics.swift) now has **45 guides with 223 steps** in English and Russian. It includes the seven new family guides from the evacuation update and the guides for sudden confusion and a child in a hot car. We added 30 guides and revised the steps for fever, dehydration, infant feeding, falls and sudden confusion. We also corrected the sequence of actions for missing people, evacuation, animal poisoning and breathing emergencies. The first version of `missing-child` stays withdrawn.

| Group | Added | Total | New subjects |
| --- | ---: | ---: | --- |
| Children and infants | 11 | 18 | Danger signs, a sick newborn, a seizure with fever, a swallowed battery or magnet, cup feeding, expressed milk, safe sleep, separation, school pickup, distress and extra support |
| Older adults and people who need help | 8 | 10 | A fall when alone, fall prevention, a missing person with dementia, evacuation with dementia, interrupted care, medicine supply, accessible warnings and checks in heat or cold |
| Pets and other animals | 11 | 12 | Poisoning, overheating, breathing and collapse, injuries, evacuation, a lost pet, shelter, supplies, small animals, livestock and return home |
| Family contact | 0 | 5 | Family drills, separation, tracing, a missed check-in and a missing relative come from the evacuation and communication guides. |

The app has search names in nine languages. It separates veterinary care from first aid for a person. The first step about a building fire in each of the two pet evacuation guides keeps the regional call button. The breathing guide for dogs and cats links directly to the action for each condition.

We checked the content codes and review records of all 45 guides and three linked guides, `older-fall`, `food-supply` and `safer-water`. Each current version has checks from two model vendors. The [records](../Luchina/Resources/Guides/Reviews) list the findings and their resolutions. These checks do not constitute a professional review or an owner decision. The app shows valid guides unless their version is withdrawn.

The guide for a helper after a fall now belongs to Injuries. The guide for a person who fell alone links to it. The design register covers all 234 steps of the family topic and the linked fall guide, including the 108 steps of the 30 new guides. For 128 steps, keep text first. The other entries describe what an illustration must show and how to check it. The [scene comparison](guide-scenes/step-comparisons.md#revised-family-guides) covers 14 existing studies. For new studies, first check the cup at the lower lip, protection of the head during a seizure, an underarm thermometer, access to a fall alarm and safe use of a carrier and lead. Check each movement against its step before release.

## 0.9 — Maps and travel

P0. Allow 4–6 weeks. Use MapLibre Native, OpenStreetMap data in PMTiles files and Valhalla from the [dependency selection](DEPENDENCIES.md). Measure size, memory and battery cost on a device before adoption. Add a world overview, country and city downloads, offline address search, family points, manual markers, distance, compass, tracks and return paths. Include dated data for pharmacies, hospitals, water, transport, fuel and officially confirmed shelters.

Exit when a traveler can prepare a country package, check it offline and find a meeting point without roaming. Show location uncertainty and data age. A map entry cannot confirm that a facility is open.

Complete LUC-066 first. Maps, books and models all depend on it.

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-066 | P0 | Add a download manager for the package format in LUC-015. Start a download only on request. Use Wi-Fi only by default and continue after the user leaves the app. Show the size and free space first. Support pause, resume and removal. Verify a package before installation. Keep the installed version after a failure. |
| LUC-067 | P0 | Let the user select and save an area with streets and paths. Open, move and zoom the map in airplane mode. Show the data date and attribution. |
| LUC-068 | P0 | Show and search hospitals, pharmacies, water and other places in a saved area. Show the distance and data date. Do not claim that a place is open or that water is safe to drink. |
| LUC-069 | P0 | Find a route offline to a listed place, a meeting point or any point on the map. Support walking and driving. Report when no route exists or the saved area is too small. Compare sample routes with known roads. |
| LUC-070 | P2 | Offer satellite images as a separate download with a capture date. Review the source, license, resolution and size before adding them. |

Status on 26 December 2026: LUC-066 is partial. The download manager and the signed package format of LUC-015 are implemented and pass the tests with a local server. The production key, the hosting and the first public packages exist. See [the hosting](PACKAGES.md#hosting). LUC-067, LUC-068 and LUC-069 work in the simulator with a sample area. The map of Georgia is available for download, without a road network for routes. Since 1 January 2027, the app also has an address search, tracks with a way back, guidance along a route, and routes for countries with traffic on the left side. Tracks work with the published maps. The other functions need [new versions of the maps](MAPS.md#packages-that-need-a-new-version). The checks on a physical iPhone, a real address file of a large country, and a recording with a locked iPhone are open. LUC-070 works in the simulator with a sample package: the map can show images with 10 m for each pixel, with their source and date. The image files of Andorra and Georgia were built from the mosaics of the third quarter of 2026. The images of Georgia are available for download with the production key, together with a map of Georgia. See [the hosting](PACKAGES.md#hosting). The simulator showed the images below this map. The check on a physical iPhone is open.

## 0.10 — Recovery, documents and paper

P0 for recovery and printing. P1 for advanced document handling. Re-estimate the original 3–5 weeks after moving file recovery to 0.3 and printable plans to 0.5. Extend recovery to a trusted family device. Test loss of the original phone. Evaluate irreversible deletion separately after recovery works.

Support scans, PDF and photos, renewal dates and selective sharing. Cover identity, insurance, prescriptions, authorizations, children and pets. Extend the A4 plan and wallet card from 0.5. Include selected contacts, meeting points, local times, emergency numbers and an optional QR. Preview all disclosed data before export or printing.

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-071 | P1 | Add a medical card that a stranger can read without authentication. Keep it off by default and separate from the encrypted plan. Let the user enter each field and preview the public view. Explain who can read it before the user turns it on. Recommend Apple Medical ID as well. Copy nothing from the plan automatically. Remove all card data when the user turns it off. |

Status on 26 December 2026: recovery through a trusted family iPhone with a code on paper, encrypted documents with renewal dates and selective sharing, the optional QR code on paper and LUC-071 are implemented and pass the simulator checks. The transfer between two physical iPhones, the document camera, printing, the file protection of a locked iPhone and an independent review of the design are open. See [Recovery](RECOVERY.md#open-checks).

Status on 31 December 2026: the [record of belongings for insurance](RECOVERY.md#belongings-for-insurance) with photos, comparison after an event and PDF export is implemented. The camera on a physical iPhone, the time of a large backup and the memory for a full record are open.

## 0.11 — Preparedness experience

P0. Allow 2–3 weeks. Complete the five mode workflows in the [specification](SPECIFICATION.md). Add optional setup for household, outside contact, first meeting point, package size, second phone and offline rehearsal. Check stale supplies, installed voices and maps, storage, backup, last exchange and unavailable functions. Add a simple view for status, help, a trusted call, a meeting point and an urgent guide.

Test widgets, Shortcuts, App Intents, the Action button, timers, notifications and Live Activities without private lock screen data. Confirm the user can always decline suggested modes.

Status on 27 December 2026: the modes, the optional setup, the readiness check, the simple view, one widget, one control and one App Intent are implemented and pass the simulator checks. The widget, the control and the intent open only public functions. A second App Intent opens the guides from the search of the iPhone and from Siri. Open: the search of the iPhone on a physical iPhone, the lock screen, the Action button and Siri phrases on a physical iPhone, and signing of the widget extension. See [Preparedness experience](EXPERIENCE.md).

Status on 31 December 2026: the fridge and the departure tools can show a [timer on the lock screen](EXPERIENCE.md#timers-notifications-and-live-activities). The check on a physical iPhone is open.

Status on 1 January 2027: [We are leaving](EXPERIENCE.md#leaving) connects the guides, the checklist, the meeting point, the route, the track and the status for an evacuation. A walk with a physical iPhone and a drill with the same steps are open.

## 1.0 — Release decision

Allow 4–6 weeks for stabilization. The original 0.2–1.0 estimate was 35–52 engineering weeks for one developer. This estimate excludes waiting for independent reviewers, content production and translations.

- Demonstrate the seven core tasks, all five modes, offline startup, recovery and a full day in airplane mode.
- Run a cross-border family exercise, interrupted exchange on two phones, VoiceOver and large text, low battery, thermal and storage tests.
- Review all 39 regional profiles, source freshness, translations, privacy, licenses and distribution availability for each country. Prepare App Review notes.
- Complete external review of storage and synchronization before public release. Keep testing closed until the release criteria pass. Record exceptions and repeat failed checks.

## Later releases

| Version | Work and decision |
| --- | --- |
| 1.1 | Add ZIM, PDF, EPUB, bookmarks, language-specific full-text indexes and source labels. Use the readers in [Dependencies](DEPENDENCIES.md). |
| 1.2 | Evaluate local speech, semantic search, reranking and grounded answers. Admit each language only after its own quality and hardware checks. |
| 1.3 | Large files over local Wi-Fi with interruption and resume, book folders and files through the system dialogs, signed bulletins, temporary local sharing and a relay through trusted iPhones are in the app. Open: tests on physical iPhones, a USB-C drive, the production key for bulletins, and Wi-Fi Aware. It is ready to turn on with one setting and stays off until the App IDs have the capability and two iPhones pass the test. See [Relay, local sharing and large files](SHARING.md). |
| 1.4 | Evaluate Apple Watch, nearby finding with consent, NFC equipment tags, camera features and sensor features outside LUC-045 through LUC-055. |
| 2.0 | Evaluate external radios, Meshtastic, sensors and advanced drills. Review local equipment limits for every supported country before enabling a radio feature. |

| ID | Version | Priority | Work and acceptance |
| --- | --- | --- | --- |
| LUC-072 | 1.1 | P1 | Suggest a set of books for the storage limit that the user selects. Show the total size, free space and each item before download. Let the user change the set and select the book language separately from the interface language. |
| LUC-073 | 1.1 | P1 | Add a catalog and an offline reader. Evaluate Wikipedia, WikiMed, MedlinePlus, Wikivoyage and iFixit first. Show the source, date, language and license. Label books as reference material. Keep them out of Urgent and never use them to calculate doses. |
| LUC-074 | 1.1 | P2 | Offer software manuals such as Python, Git and Linux in the book catalog. Show the source, date, language and license of each one. |
| LUC-075 | 1.1 | P1 | Search guides, books and saved map places from one field without internet. Put a reviewed urgent card first for urgent terms. Include private records only while the plan is unlocked. Label the source of each result. |
| LUC-076 | 1.2 | P1 | Answer a question from guides and installed books with a link to each supporting passage. Without a model, show the best matching passages. Decline when evidence is insufficient. Meet the thresholds in the [specification](SPECIFICATION.md#optional-search-and-ai-after-10). |
| LUC-077 | 1.2 | P2 | Offer a local model as an optional download. Show its size, license and supported devices. Let the user remove it. Keep urgent cards and search available without it. Select the model from the [technical experiments](#technical-experiments-and-documentation). |
| LUC-078 | 1.2 | P2 | Translate entered text offline after the language download. Show it in large text or speak it. Include emergency messages. Warn that machine translation can contain errors. List the supported language pairs from device tests. |
| LUC-079 | 1.3 | P2 | Let other phones relay family messages. Encrypt each message so that only the recipient can read it. Do not add a public feed or promise delivery. Test three iPhones when the first and last cannot connect directly. |
| LUC-080 | 1.3 | P2 | Share installed books with nearby devices over local Wi-Fi without internet. Let the user start and stop sharing. Offer only packages that permit redistribution. Never expose the private plan. |

Status on 1 January 2027: the code of LUC-072, LUC-073 and LUC-074 is complete, and a [first set of books](BOOKS.md#first-set) is ready: the manuals of Git, Python, Bash and ArchWiki, and Wikivoyage in English, French, German, Italian, Polish, Romanian, Russian, Spanish and Ukrainian. No book is available to users, because the owner has not signed and published the set. Open after that: a check on a physical iPhone, and WikiMed. LUC-075 is in the app: one field searches guides, the plan, map places and books. Open for LUC-075: a check on a physical iPhone, and a check of the search words by a model from a second vendor. See [Search](SEARCH.md). LUC-076, LUC-077 and LUC-078 are partial. An independent measurement on 2 January 2027 with the package for the search by meaning gave the correct urgent guide first for 58 of 70 questions in English and 62 of 70 in Russian. The target is 95%. The targets for useful answers and correct refusals are also not reached. See the [evaluation](ANSWERS.md#evaluation). The owner decided on 29 December 2026 to show the answers in a release anyway. See [Answers](ANSWERS.md#evaluation) and [Translation](TRANSLATION.md). LUC-079 is in the app, and the code and the simulator tests are complete. The test with three physical iPhones, when the first and last cannot connect directly, is open. LUC-080 is in the app, and the code and the simulator tests are complete. A test with two physical iPhones and signed book packages that permit redistribution are open. A release build has nothing to share before that.

## Offline travel and languages

Georgia is the [pilot](TRAVEL.md). A Russian speaker in Georgia must be able to prepare the phone, understand a public announcement, compare it with the recording, read a sign and find an address without roaming. Test in airplane mode with a locked plan and on a physical iPhone. Repeat in Armenia, Azerbaijan, Turkey and Kazakhstan as data becomes available. Keep the interface, home, current region and saved destinations independent. Support an emergency message in every translation tool. Always show the original and warn about possible errors.

| ID | Priority | Work and acceptance |
| --- | --- | --- |
| LUC-087 | P0 | Identify speech with TinyLID. Show alternatives for uncertain speech, let the user correct the language and retain sound when a model is missing. Expand the signed TinyASR catalog. |
| LUC-088 | P0 | Translate completed phrases during capture and import. Show a changing draft separately, large bilingual captions and time codes. Replay a selected phrase at normal or reduced speed. Save the result with the protected recording. |
| LUC-089 | P0 | Select an installed local translator for each direction. Start with Apple Translation and OPUS-MT for Georgian to Russian and English. Show availability, package size, errors and the engine in use. Test numbers and omissions separately for each direction. |
| LUC-090 | P0 | Compare numbers, times, dates, amounts, units, addresses, platform and exit numbers, names and negation. Mark possible differences, preserve both texts and allow correction and replay. Never suppress the translation. |
| LUC-091 | P0 | Prepare several destinations, including transit stops. Choose languages and a basic, travel or residence set. Show size, free space, optional data, missing components and a local check of speech, translation, OCR, voices, phrases and maps. Download only on request. |
| LUC-092 | P0 | Prepare and publish a new Georgia map with house numbers, walking and driving routes. Check road cuts, traffic side, source date and old maps. Repeat per country after checking its borders. |
| LUC-093 | P0 | Add downloadable OCR for Georgian, Armenian, Greek and Hebrew. Select the script when Vision cannot read it, compare the text with the photo and translate it locally. |
| LUC-094 | P1.1 | Import a PDF, screenshot, photo or audio from Files and the share sheet. Scan several pages, preserve tables, show both texts and link facts to pages. Save documents in protected storage only on request. |
| LUC-095 | P1.1 | Show local names, translations, transliteration and pronunciation on the map. Search aliases and old names. Offer places from speech and notices, let the user choose a match and show a destination card to a driver. Protect personal addresses. |
| LUC-096 | P1.3 | Extend the [phrasebook](PHRASEBOOK.md#travel-packs) to 500–1000 phrases per language. Add audio, grammatical templates and packs for emergencies, medicine, police, transit, flights, housing, utilities, shopping, food, banking, authorities, children, work and mobile service. Add pictograms, drawing, time, price, body, map and yes or no controls. |
| LUC-097 | P1.1 / later | Extract facts without a model in P1.1. In a later step with a model, offer plain language, deadlines, required documents, changes and draft replies. Link each claim to a line, page or audio interval. Distinguish interpretation from source text. |
| LUC-098 | P1.4 | Overlay [translation on the live camera image](TRANSLATION.md#camera-translation) for signs, menus, labels and timetables. Freeze, zoom and switch to the original. |
| LUC-099 | P1.5 | Add city GTFS packs with bilingual stops, transfers, last departures, service calendars and optional position alerts. Show the data date and distinguish a timetable from live service. |
| LUC-100 | P1.6 | Add country guides, local dictionaries and glossaries. Include alert systems, consular contacts by citizenship, health services, institutions, payments, utilities, address formats, holidays, transport and signs. Track sources and dates. Test local name hints in speech recognition. |
| LUC-101 | P0 / P1.2 | [Compare](TRANSLATOR-EVALUATION.md) Apple Translation, OPUS-MT, TranslateGemma, Tbilisi AI Lab, MADLAD and local language models on the same corpus in parallel with P1.1. Check distribution rights, size, RAM, latency and battery. In P1.2 let the user select engines and see each download size. Offer another engine, back translation and a visible intermediate text for two-stage translation. Agreement cannot prove accuracy. |
| LUC-102 | P2 | Detect speakers and language changes in two-way conversation and multilingual broadcasts. Keep manual control and prevent playback from feeding the microphone. |

P1.4 implements LUC-098 with Georgia as the pilot. PR [#321](https://github.com/po4yka/luchina/pull/321) delivered P1.3. P1.5 starts with LUC-099.

1. In airplane mode, try the Georgian sign in Russian and English. Match each line to its position in the image. Check a price, a platform number, a departure time and a prohibition against the original.
2. On an iPhone, move between signs during recognition and translation. Check rotation, freeze, zoom, pan and resume. Check a dense menu with a local translator and without it. Confirm that unread lines stay visible.
3. Deny camera access and choose a photo. Check large text, VoiceOver, Urgent and backgrounding. Verify that the camera stops and that the app does not keep the image.

P1.3 implements LUC-096 with Georgia as the pilot. Each of the 31 languages has 34 quick phrases and 490 travel cards. The 14 packs use 98 places and tasks with five questions or requests each. Counts exclude variable prices, times and body parts. Keep the review of the new texts separate from the approved quick phrases. The two vendor checks, owner decision and physical iPhone audio check are open.

1. From a trip to Georgia, open Georgian without changing the saved phrasebook language. Search for a pharmacy in either language. Choose a question, show both texts and play the Georgian audio at both speeds.
2. With a locked plan and no network, point to a pictogram, answer yes or no, draw a route and undo a stroke. Set a meeting time, confirm a price in GEL, point to a body part and open a saved map.
3. Check a missing map, a missing voice, large text, a change of region and interruption by Urgent. Keep the warning on translations.

P1.2 implements these parts of LUC-101 for Georgia. See the [second comparison](TRANSLATOR-EVALUATION.md#second-comparison) and the [simulator probe](TRANSLATOR-EVALUATION.md#ios-simulator-probe). The owner still has to decide on publication. Physical iPhone checks for speed, peak memory, heat and battery use remain open.

1. Choose a primary and a second translator for each direction. Keep automatic selection for Apple and OPUS-MT. Show local availability, size, memory and package controls.
2. Compare the original with two translations or translate a result back. Identify each engine. Show English between Tbilisi AI Lab and TranslateGemma or MADLAD. Keep the links to pages and recording times.
3. Mark changes to times, amounts, names, negation and movement instructions. Keep the error warning on every result. Never block an emergency message.
4. Offer three editable sets for Georgia. Start with both OPUS-MT directions. Add TranslateGemma, then Tbilisi AI Lab and MADLAD. Keep speech, OCR and maps separate.

For [P1.1](NOTICES.md#documents-and-recordings), start with a Georgian notice in a Russian interface. Find a deadline, a prohibition, a fare and a platform. Trace each result to a line on a page or to the recording. Compare the original with the translation, choose between similar names, show the local address and plan a walking or driving route. Repeat without a map, without a translator and with the plan locked. Save a document and a favorite only on request. Check search, deletion, backup and lock.

Use the [package manager](PACKAGES.md) for signed data and models. Keep executable code in the app. Check download, pause, recovery, removal, changed versions, missing voices and low storage. The owner signs and publishes packages separately. Record package availability, simulator results and device evidence separately.

## Situation awareness and household resilience

These items come from the planning note of the owner of 2 January 2027 and a comparison with the code on the same day. No item is complete. The priorities and sizes (S, M, L) come from the note. A dash means that the note gives no value. The sizes are not time estimates. The external services in this section are candidates: their access, terms, coverage and licenses are not checked. Each feature that gets their data must follow the [rules for public sources](SPECIFICATION.md#public-sources) and [ADR 0005](adr/0005-public-sources.md).

### Household tools

| ID | Priority | Size | Work and acceptance | Already in the app |
| --- | --- | --- | --- | --- |
| LUC-103 | P1 | S/M | **Help card.** Open one screen with one tap. Show the location that the user confirmed, coordinates, a landmark, the floor and a short description of the situation. Show all in large text in the local language, with a text to dictate. Never delay a call or promise that help arrives. | Location after a tap, large translated text, phrasebook |
| LUC-104 | P1 | S | **Geo Inspector.** Convert coordinates and full Plus Codes offline. Read them from text and QR codes, and show the point on a downloaded map. Refuse an ambiguous value. | Decimal coordinates, points on the map, QR camera |
| LUC-105 | P1 | S | **Link and QR Inspector.** Examine a link without opening it. Show the actual domain, similar characters from other scripts, a match with a local list of official sites and visible warning signs. Offer a request for the domain registration (RDAP) only after a tap. Never say that a link is safe. | QR camera, guide about suspicious links |
| LUC-106 | P1 | M | **What if?** Simulate a scenario, such as 72 hours without electricity, water and internet. Include dependencies: food that needs an electric appliance, energy for all devices, storage conditions of medicines and supplies in another place. Show the first limit, explain it and compare one improvement. Do not change real supplies. Do not show a safety score. Keep unknown values unknown. | Days per supply, first shortage, power plan and calculators, all separate |
| LUC-107 | P1 | M | **Equipment passport.** Record the measured capacity of a power bank, the last test of a flashlight or radio, the used life of a water filter, and the test and replacement dates of a smoke alarm. Use the interval of the manufacturer. Show checked, unknown or service necessary. | Nominal power bank capacity, review date of an item, checklists |
| LUC-108 | P1 | M | **Adaptive consumption.** Suggest a personal daily rate from the history of use. Do not count disposal, a move or spoilage as use. Change a rate only after confirmation. Give no suggestion if the history is too short, and none for medicines. | History that separates use and disposal |
| LUC-109 | P1 | M | **Travel Ready.** Extend LUC-091 to one readiness screen for a country or region. Add local emergency numbers, offline guides and books, and document reading. Offer missing packages with their total size. Open each item without internet to verify it. | Checks of languages, speech, OCR, maps and routes |
| LUC-110 | P1 | S/M | **Backup check.** Compare a verified copy with the current plan. Show its version, and missing and old data. Record the date of the last successful check. Never replace the plan during a check. | Check of the file and key without a change, date and contents of the copy |
| LUC-111 | P1 | M | **Offline Pocketbook.** Export selected guides, checklists, the evacuation plan and contacts to one document or a set of PDF files for paper, a USB drive or another device. Include versions and sources. Include only what the user selects and no secret keys. | Separate PDF files for the family plan, checklists, home plan and belongings |
| LUC-112 | P1 | M | **Incident Log.** After an event, keep one local timeline of contacts with services, request numbers, confirmed states, restoration times, family tasks, damage photos and receipts. Export selected data to a PDF after preview and editing. Never say that a return home is safe. | Contact log, one event with damage photos, receipts and a PDF |

### Situation Monitor

An offline center for public information, not a general RSS reader. Start without accounts and without a Luchina server. LUC-113 is the first step and a feature of its own. Use its results to decide on the other sources.

| ID | Priority | Size | Work and acceptance |
| --- | --- | --- | --- |
| LUC-113 | P1 | M/L | **Official alerts.** Read Common Alerting Protocol (CAP) messages of authorized services from one verified EU country, with a manual update. Keep the last message with its source, time, area and period of validity. Apply changes and cancellations. Link it to a matching guide. Do not promise system emergency alerts. A public CAP feed for Georgia is not confirmed. |
| LUC-114 | — | — | **Sources.** Add adapters for CAP, RSS and Atom, JSON, GeoJSON and, where no API exists, individually checked HTML pages. Group them in regional sets. Examine GDACS, USGS, MeteoAlarm and IODA, and NEA and Telasi for Georgia. Show a broken adapter as an error and not as an absence of news. |
| LUC-115 | — | — | **Local analysis.** Convert each message to an event, time, place, source, urgency, validity, changes and cancellation. Remove duplicates, compare areas and check dates in Rust. Separate official urgent warnings, confirmed important events, unconfirmed signals and ordinary news by text and symbol, not only by color. Keep the original sources and their contradictions. |
| LUC-116 | — | — | **Updates on a weak connection.** Get urgent warnings and cancellations first, then headlines and short texts, then permitted complete texts. Use small independent requests with ETag, If-Modified-Since or a cursor. Save each successful result immediately. Keep 7–30 days offline. Test a connection that stops after each step. |
| LUC-117 | — | — | **Automatic updates and notifications.** After the two separate consents, update when a connection returns while the app is open, and when iOS gives background time. Use local notifications. Critical Alerts need a permission from Apple and are not part of this item. Test Low Power Mode, Low Data Mode and an app that the user closed. |
| LUC-118 | — | — | **Exchange without internet.** Give compact updates to other Luchina iPhones through local sharing. Keep the time, origin and, if present, the signature of the publisher. Mark unverified data. Forward only content that permits it. Do not use the family relay of LUC-079. |

### Verification and observation tools

These tools help to check information and observe the situation. They do not collect data about people.

| ID | Priority | Size | Work and acceptance |
| --- | --- | --- | --- |
| LUC-119 | P1 | M | **Claim Checker.** Extract claims, dates and places from a forwarded message or screenshot. Search for them in downloaded official sources and news. Show confirmed by a source, contradiction, no source found or old data, each with its passages. A model gives no verdict. Needs LUC-113 or LUC-114. Reuse the text recognition and facts of [notices](NOTICES.md). |
| LUC-120 | P1 | M | **Media Inspector.** Show the metadata of a photo, video or document, and its Content Credentials (C2PA): integrity, signer and history of changes. Compare an image with saved material. Explain that a valid signature confirms the origin and not that the event is true. The C2PA library is a new production dependency and needs approval. |
| LUC-121 | — | — | **AI image signs.** First show the declared origin from C2PA. Then evaluate a local detector on new generators, iPhone photos, screenshots, compressed and partly changed images. Show confirmed origin, probable signs or insufficient data. No signs never means that a photo is real. Add no detector to the app if the evaluation does not show reliable results. An online watermark check, such as SynthID, needs a separate decision, because it sends the image away. |
| LUC-122 | P1 | M | **Network Observatory.** Compare the local network check with public measurements. Examine IODA, Cloudflare Radar, OONI and RIPE Atlas. Help to separate a local problem from a possible regional one. Never name a block or a shutdown as the cause from one anomaly. Do not start the network check automatically. |
| LUC-123 | P1 | M/L | **Earth Observation.** Show the last received observations of fires, disasters and air quality as offline map layers. Examine NASA FIRMS, Copernicus EMS, OpenAQ and the air quality portal of Georgia. Show the time and limits of each observation. |
| LUC-124 | P2 | L | **Risk Atlas.** Add verified map layers for floods, landslides, wildfires and official restrictions. Check if meeting points or routes cross them. Show the date and source. Start with one region that has reliable open data. An old map is not a forecast, and missing data does not mean safety. |
| LUC-125 | P1 | M/L | **Mobility.** Extend the timetables of LUC-099 with official route changes and closed stations, roads and crossings. Check if they affect the evacuation routes. Examine GTFS Realtime in cities that have it. Offline, show the last known state with its date and do not promise that a route is open. |

### Proposed order

1. LUC-103, LUC-104 and LUC-105. They are small and work offline.
2. LUC-107 and LUC-108, then LUC-106, which uses their data.
3. LUC-109, LUC-110, LUC-111 and LUC-112. They extend existing features.
4. LUC-113 with manual updates. Then decide on LUC-114 through LUC-118.
5. LUC-119 and LUC-122 through LUC-125 when their sources are available. LUC-120 after the approval of the dependency, then the evaluation for LUC-121.

Each merged item must be complete and visible in the release. Do not merge an adapter or a switch that has no working source.

## Interactive 3D examples

Use the [design rules and ten examples](../DESIGN.md#interactive-3d-examples) and the [3D skills](skills.md#3d-scenes). Keep all essential instructions available offline without opening a model. Track the six phases separately from release dates.

Phase 4 started with 80 [bundled guides](../Luchina/Resources/Guides) and 653 steps in English and Russian. The next 45 guides initially added 353 steps. Guide revisions can change the step count and the conditions for each model. Use the [current counts](#phase-4-guide-coverage) below. Track the regional call guide, shelter instructions and tips outside the guides separately.

| ID | Phase | Work and acceptance |
| --- | --- | --- |
| LUC-081 | 1. Engine and style | Build scenes in Swift with RealityKit, a virtual orthographic camera and common materials. Verify that play, pause, seek and replay give the same pose at the same time. Stop updates when hidden. Check the button controls and Reduce Motion. |
| LUC-082 | 2. Reference scenes | Inspect all ten [scenes](../Luchina/Features/Visualizations/VisualScene.swift) at the start, middle and end from each viewpoint. Check the three tool examples and the exact meeting guide while locked and offline. Verify that the six examples of objects and people open in every build, including Release. |
| LUC-083 | 3. Model library | Reuse human joints, equipment, rooms and terrain. Add selection, cutaways and separate parts where they explain an action. Test joint limits, hand contact and part alignment. Evaluate Blender and USDZ for detailed models. Record each asset's source, license and installed size. |
| LUC-084 | 4. Guide coverage | Use the [step register](#phase-4-guide-coverage). Give each model a viewer task. Check the result against the exact step, including conditions, timing, viewpoints and translations. Test a changed source and withdrawal during playback. |
| LUC-085 | 5. Other tips | List tips in Now, preparation, tools, supplies, communication and energy. Reuse scenes for the same actions. Check each link and compare calculated examples with the Rust core. Keep rehearsal separate from actual status, messages and saved data. |
| LUC-086 | 6. Verification and performance | Check the [language and region combinations](LOCALIZATION.md), both appearances, large text, VoiceOver and low power mode. On a physical iPhone, measure load time, frame rate, peak memory, heat, energy use and installed size. Compare total storage with the [Essential budget](SPECIFICATION.md#content-and-storage-targets). |

### Current gallery and earlier comparisons

Readers can open **538 studies on 526 steps in 187 guides** in the gallery or directly below the step controls. The two app guides add six models on six steps. Together these give **544 models on 532 distinct steps in 189 guides** for the base instructions. The count includes the original 417 studies, 11 [water and ice studies](guide-scenes/README.md#water-and-ice-safety), eight [fire studies](guide-scenes/README.md#fire-and-smoke), nine [power studies](../Luchina/Features/Visualizations/PowerStudies.swift), 24 [backcountry studies](../Luchina/Features/Visualizations/BackcountryStudies.swift), 12 [heating studies](../Luchina/Features/Visualizations/HeatSourceStudies.swift), nine more steps of [adult CPR](../Luchina/Features/Visualizations/CPRPoses.swift), 12 more scenes of [child and infant CPR](../Luchina/Features/Visualizations/ChildCPRStories.swift), three more scenes of the recovery position, three more [choking scenes](../Luchina/Features/Visualizations/ChokingStories.swift), 16 studies of [home hazards and routes](guide-scenes/README.md#home-hazards-and-routes) and 14 studies of [food, care and communication](guide-scenes/README.md#food-care-and-communication). The three tools and six examples of objects and people are separate.

The [step view](../Luchina/Features/KnowledgeView.swift) keeps the instruction, call, timer, rhythm and navigation in the guide. Choose a model by name. The outdoor collection opens a sheet. The other routes show the player in the step. Each model has one button and starts paused. Changing the model or step ends playback. The [source check](../Luchina/Features/Visualizations/VisualScene.swift) compares the open guide with the current library. A replacement, withdrawal, missing step or changed content hides the model. A regional instruction replaces only the affected step. That step keeps its text without the base model.

| LUC-084 P0 work | Result |
| --- | --- |
| Restore 16 [first aid studies](guide-scenes/people/README.md#source-checks-for-medical-review) | Three adult CPR models, seven child CPR models, five recovery position models and one bleeding model match their sources. The pad model now uses step 12 and the aligned turn uses step 9. Check hand contact, return of the insert and the marker positions. |
| Compare [56 unchanged steps](guide-scenes/step-comparisons.md) | Checked both source languages, values, conditions and viewer tasks in 28 guides. Four scopes changed. The adult chest return also belongs to the 16 above. |
| Restore five [interface tests](../LuchinaUITests/VisualizationFlowTests.swift) | Two models are in the sets above. Three more show the door and handle, observation of a seated person and head cover on a chair. A missing control now fails the test. Check the guide and step below the model. |
| Prevent coverage loss in [CI](TESTING.md) | Compare available models by gallery, guide and model ID. Report moves, restored models, withdrawals and blocked sources. A new model cannot replace a lost one in this check. |

The three sets restore **74 distinct models** (16 + 56 − 1 + 3). The count rose from 226 to 300 across 71 guides. At that point, 63 of the first 145 studies and 237 of the other 267 matched their guides. The [family guide comparison](guide-scenes/step-comparisons.md#revised-family-guides) covers the infant studies that moved to new steps. The [source register](../Luchina/Resources/StudySources.json) is separate from the [public sequences](../Luchina/Resources/GuideScenes.json). A model can match its step while other steps of that guide still need design review.

The [110 viewer checks](guide-scenes/revisions.json) cover 107 steps in 48 guides. In the revised injury guides, the open eye and the call appear on steps 1 and 2. The reach for an alarm, the transfer to a support and the rise to a seat appear on steps 6, 8 and 9 of `older-fall`. The road crash example shows the hazard switch within reach in a stopped car. The lamps flash together. Four steps have more than one model. Count each step once.

| Shared step | What to compare |
| --- | --- |
| `choking-infant/3` | Support of the head and forearm, then hand contact on the back |
| `clothes-on-fire/1` | One continuous sequence and three close views of the stop, drop and roll |
| `tick-bite/3` | Position of the tips near the skin and the straight lift |
| `road-crash/1` | Approaching traffic and a close view of the hazard switch and lamps |

The ice rescue now shows a call from land before a flat exit or a float on the back. The stove shows smoke before the burner goes off. The water level changes in small steps in place of the old meal example. Check the arms during the jump from a car, the fixed back during chest movement and the start of water flow in the eye example. The dressing example states its limit. Run `python3 scripts/verify-guide-scenes.py home-fire` to compare the door check on step 2 with movement below smoke on step 3. The report omits obsolete design instructions when the full guide needs review.

LUC-083 now covers all ten examples. The [model library](../DESIGN.md#model-library) adds joint motion, a two-person grip, hollow parts, surface textures and contact shadows. The [motion tests](../LuchinaTests/VisualizationTests.swift) check the feet, fingers, arm lengths and grip during the handoff. The [model tests](../LuchinaTests/SceneModelTests.swift) check mesh faces, contact planes, compass alignment and spring travel. The [interface tests](../LuchinaUITests/VisualizationFlowTests.swift) capture the start, middle and end of each example.

Compare the hand, body and case transfer with **Show joint motion** on and off. Both views use the same pose, camera and supports. Check the thumb and fingers on opposite sides of each handle during transfer. The [motion diagram](../Luchina/Features/Visualizations/HumanJoints.swift) shows how the limbs move. It does not establish a safe technique for any of the 195 steps that involve people.

We exported the flashlight rim from Blender 5.3 as a static USDZ file with 256 vertices and 256 faces. The 8,652-byte file passed `usdchecker --arkit`. The app builds this rim and the other parts in Swift so that the tests and renderer use the same dimensions. At that time, the app had no external model or texture files. Check the installed size and load time on an iPhone before adding authored models.

We inspected all ten models in Debug on the iPhone 17e simulator with iOS 27.3. We checked the overview, front, side and top views at the start, middle and end. The last three views used Reduce Motion. Use the overview or top view to check both grips. In the side view, one person hides the other. Checks of distribution builds, VoiceOver and performance on a physical iPhone remain open.

Before the merge of a safety scene, apply the [guide checks](GUIDES.md#publication-check) and the [medical content review](SPECIFICATION.md#medical-content-review) where applicable. A failed scene must leave the text available. A withdrawn guide must also hide its scene.

### Phase 4. Guide coverage

With the first aid, family, fire, outdoor, heating, water safety, food and offline communication updates, the bundle contains **497 guides and 2,963 steps**. The [design register](guide-scenes/README.md) has a record for each guide. The table counts the current instructions. A model can match a step even when the design for the whole guide is old.

| Design status | Guides | Steps | Steps with a model | Steps without a model |
| --- | ---: | ---: | ---: | ---: |
| Current | 497 | 2,963 | 532 | 2,431 |
| Compare again | 0 | 0 | 0 | 0 |
| First design needed | 0 | 0 | 0 | 0 |
| Total | 497 | 2,963 | 532 | 2,431 |

The 2,431 steps without a model use text first. See the [design decisions](guide-scenes/README.md#open-model-plans).

The 34 water and ice guides have 129 steps. A study illustrates 50 steps. The other 79 use text and speech. The two river guides also appear in the outdoor section.

#### Earlier gallery groups

Before the power, backcountry, fire and water updates, these 289 studies referred to 68 guides. The table groups the 15 studies in **Safety examples** with the corresponding subjects. It excludes the original 145 studies, nine more adult CPR studies and 12 more child CPR studies. A guide can also have models in that earlier set.

| Group | Guides with studies | Linked models | Available in the gallery | Of these, in Safety examples |
| --- | ---: | ---: | ---: | ---: |
| At home and at camp, roads and water supply | 35 | 107 | 107 | 4 |
| Snow, water and other outdoor hazards | 13 | 92 | 92 | 4 |
| Care, search, protection and personal safety | 20 | 90 | 90 | 7 |
| Total | 68 | 289 | 289 | 15 |

The [home, camp and roadside group](guide-scenes/README.md#home-camp-and-roadside) shows all 133 entries. Compare conditions at the same time and camera angle. Check contact, the first event that permits movement and the condition that stops it. Read the scope and full step below each model. A diagram can show only part of a step.

The [fire and smoke review](guide-scenes/README.md#fire-and-smoke) covers all 18 guides and 91 steps. There are 24 models for 21 steps across 13 guides. The other 70 steps keep the text first. Six wildfire models moved to the guides for preparation, blocked routes, smoke or return. Compare both source steps when checking a move. The gallery test checks all models against the bundled guides. A changed or withdrawn source still hides its models.

The [water and sanitation models](../Luchina/Features/Visualizations/WaterStudies.swift) show the two water circuits, separate containers, a handwashing station, a temporary toilet and the boundary between clean and dirty areas. The gallery checks these five models and nine existing studies against their steps in eight guides.

The [outdoor group](guide-scenes/README.md#snow-water-and-natural-hazards) now has 123 studies. Check the position of the body against the water, the grip before a pull, the support at the edge of the ice and the route relative to moving debris. Compare 54 pairs of conditions at the same position in the player.

The [care and protection group](guide-scenes/README.md#care-search-and-personal-safety) defines 83 models. Seven earlier designs use **Safety examples**. For the 52 pairs of conditions, compare the available models at the same time and camera position. For the other 31 steps, use a second angle to check an obstruction, contact or sequence. Keep the full step and its conditions below the example. Check the hand position, the order of a call and a search, the conditions for an exit and the distinction between a request and a reply.

Next, check comprehension with readers. Recheck the content code for each guide after a text or interface change. Compare the model with the full instruction before you update its source record. A model cannot determine consent, a diagnosis, the safety of a location or whether help will arrive.

Each record gives the source version and content code. Each row in `steps` gives the model family, the action and a viewer test, in source order. Use the test to decide whether the model helps. For example, pause at contact, rotate to see an obstruction, compare two routes or trace the return of a reply. A moving icon by itself cannot explain a decision.

The entries marked **Text first** need information that a model cannot establish. These include the local collection point, school release rules and a person's medical history. Keep the question visible. Reuse the surrounding scene only if a reviewer can show how it helps the reader find or compare that information. Do not invent a local route, a diagnosis or a successful outcome.

#### Delivery order

1. **App guides, 6 steps.** [Meeting points](../Luchina/Resources/Guides/meeting-point.json) shows two landmarks, the time and contact on one plan, then a copy for each person. [Share your status](../Luchina/Resources/Guides/share-status.json) separates a local entry, an unsent draft and a reply. Compare the same exchange with and without a reply. Match the fictional people on the plan to their portraits on the phones. These examples use no household data.
2. **Objects and places.** Reuse equipment, supplies, home and terrain models. Start with the bag, rooms and routes. Show a fit, a clearance, a path or a barrier. Use a cutaway if the important contact is hidden.
3. **Communication and decisions.** Keep the condition and consequence together. Compare outcomes at the same scale. Stop at an unknown state when only a person or an authority can provide the answer.
4. **People.** The [211 movement storyboards](guide-scenes/people/README.md) cover 85 guides. All 220 linked models have a current source. The original studies include 12 movement examples, 18 first aid examples, 31 interactions, 55 body movements and 29 hand actions. Check the age group, side, joint motion and timing from two directions. Resolve the differences between sources for the child and infant models. Check each study in the gallery before the merge.

These groups describe reusable models. They do not change the urgency of the cards. Within each group, use the urgent order and review related steps as one sequence. For every step, ask a viewer to perform its test without coaching. Record which action the viewer could explain. Revise or defer any model that obscures a condition or adds no information.

Run `python3 scripts/verify-guide-scenes.py` to count coverage or add a guide ID to inspect its steps. Use `python3 scripts/verify-guide-scenes.py --compare origin/main` before a pull request. The [register tests](../scripts/tests/test_guide_scenes.py) and [coverage tests](../scripts/tests/test_scene_coverage.py) run in CI. They reject missing rows, activation of a hidden guide and an old or missing design of an active guide. For other guides, a stale content code or a missing design gives a warning. A study of a changed guide stays hidden until a new review renews its content code. The tests cannot verify the meaning of a picture. The [step tests](../LuchinaTests/ScenePlaybackTests.swift) compare each guide step with the [study sources](../Luchina/Resources/StudySources.json) or the [app sequences](../Luchina/Resources/GuideScenes.json) in both guide languages. Review a changed source before updating its content code.

## Language rollout

Country coverage and language readiness are separate. Track interface, guides, urgent translation, phrasebook, speech output, speech recognition, lexical search, semantic search and AI independently.

| Wave | Languages |
| --- | --- |
| Baseline | English, Russian |
| 1 (0.3 interface) | German, French, Spanish, Italian, Polish, Ukrainian, Georgian |
| 2 | Portuguese, Dutch, Romanian, Czech, Greek, Bulgarian, Hungarian |
| 3 | Kazakh, Armenian, Azerbaijani, Belarusian, Uzbek, Kyrgyz, Tajik, Turkmen |
| 4 | Danish, Swedish, Finnish, Estonian, Latvian, Lithuanian, Croatian, Slovak, Slovenian, Irish, Maltese |

The target is 35 interface languages. Test 1,400 language and region combinations when all waves are available. Use representative visual checks alongside the full data matrix.

## Technical experiments and documentation

Run early device experiments before committing to a transport or model. Compare candidate models on 50 questions. Test 50 spoken phrases per pilot language in quiet, outdoors and in a whisper. Run speech, search and answer 20 times in sequence. Record peak memory, thermal state, latency and battery use. Verify the quality thresholds in the [specification](SPECIFICATION.md).

As each subsystem ships, extend the current documents with testable requirements, member and event schemas, migrations, recovery, threat model, privacy, package and content rules, maps, energy, connectivity, AI evaluations and release evidence. Record major choices and rejected alternatives in architecture decision records.
