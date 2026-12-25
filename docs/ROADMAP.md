# Luchina development roadmap

This plan adapts the 24 December 2026 brief for international households. The [specification](SPECIFICATION.md) defines the product. [Architecture](ARCHITECTURE.md) describes the implementation and its limits. Version 0.4 is in development. Keep the 0.2 exit checks open until evidence is available. A version number in the project does not indicate public release.

The first release must help a person assess communication, contact family, estimate supplies and select a safe next action. Nearby services and preparation checks support those tasks. No account, purchase, model download or working server can be a condition for urgent access.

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

## 0.6 — Offline family exchange

P0. Allow 5–8 weeks. Implement authenticated events, in-person invitations, device trust, QR status and plan transfer, multi-frame resume and foreground Bluetooth LE exchange. Add an optional location field, recipient language and concise readable SMS templates. Keep recipient selection and sending under user control.

Test two physical iPhones without internet. Disconnect and resume. Deliver events late, in reverse order and more than once. Verify convergence, visible conflicts, revocation for future data and a separate receipt state. Measure background behavior with locked phones for a day. Keep an explicit foreground path.

## 0.7 — Connectivity and energy

P0. Allow 3–4 weeks. Check path state, possible sign-in pages, DNS, TLS and several reviewed regional and external sites. Collect user reports about calls, SMS and card payments. Show host, time, evidence, uncertainty and a suggested action. Keep all network checks manual. Test controlled failures, redirects, cancellation and a restricted router.

Measure charge history, remaining time with uncertainty, external batteries and a daily budget. Suppress optional work, AI and frequent location updates in low power mode. Exchange in agreed windows. Verify heat and consumption on hardware.

## 0.8 — Emergency guides

P0. Allow 4–6 engineering weeks. Content production and qualified review start in 0.2. Plan for 80 core guides, with additional local guides.

| Topics | Target |
| --- | ---: |
| First aid | 20 |
| Fire and smoke | 6 |
| Gas and carbon monoxide | 4 |
| Power failure | 6 |
| Water and sanitation | 8 |
| Food storage | 6 |
| Earthquakes and floods | 4 each |
| Extreme temperatures | 6 |
| Evacuation and family communication | 5 each |
| Children, older adults and pets | 6 |

Exit with 50–100 reviewed guides. Include a stable ID, urgency, scope, versions, sources, license, dates, review record, search terms, speech, illustrations and timers where useful. Test offline withdrawal of a known bad version after a signed update. Require appropriate professional review for medical material and human review of urgent translations.

## 0.9 — Maps and travel

P0. Allow 4–6 weeks. Evaluate MapLibre Native, OpenStreetMap, PMTiles or MBTiles and Valhalla on device before adoption. Review licenses, distribution rights, attribution, size and battery cost. Add a world overview, country and city downloads, offline address search, family points, manual markers, distance, compass, tracks and return paths. Include dated data for pharmacies, hospitals, water, transport, fuel and officially confirmed shelters.

Exit when a traveler can prepare a country package, check it offline and find a meeting point without roaming. Show location uncertainty and data age. A map entry cannot confirm that a facility is open.

## 0.10 — Recovery, documents and paper

P0 for recovery and printing. P1 for advanced document handling. Re-estimate the original 3–5 weeks after moving file recovery to 0.3 and printable plans to 0.5. Extend recovery to a trusted family device. Test loss of the original phone. Evaluate irreversible deletion separately after recovery works.

Support scans, PDF and photos, renewal dates and selective sharing. Cover identity, insurance, prescriptions, authorizations, children and pets. Extend the A4 plan and wallet card from 0.5. Include selected contacts, meeting points, local times, emergency numbers and an optional QR. Preview all disclosed data before export or printing.

## 0.11 — Preparedness experience

P0. Allow 2–3 weeks. Complete the five mode workflows in the [specification](SPECIFICATION.md). Add optional setup for household, outside contact, first meeting point, package size, second phone and offline rehearsal. Check stale supplies, installed voices and maps, storage, backup, last exchange and unavailable functions. Add a simple view for status, help, a trusted call, a meeting point and an urgent guide.

Test widgets, Shortcuts, App Intents, the Action button, timers, notifications and Live Activities without private lock screen data. Confirm the user can always decline suggested modes.

## 1.0 — Release decision

Allow 4–6 weeks for stabilization. The original 0.2–1.0 estimate was 35–52 engineering weeks for one developer. This estimate excludes waiting for independent reviewers, content production and translations.

- Demonstrate the seven core tasks, all five modes, offline startup, recovery and a full day in airplane mode.
- Run a cross-border family exercise, interrupted exchange on two phones, VoiceOver and large text, low battery, thermal and storage tests.
- Review all 39 regional profiles, source freshness, translations, privacy, licenses and distribution availability for each country. Prepare App Review notes.
- Complete external review of storage and synchronization before public release. Keep testing closed until the release criteria pass. Record exceptions and repeat failed checks.

## Later releases

| Version | Work and decision |
| --- | --- |
| 1.1 | Add ZIM, PDF, EPUB, bookmarks, language-specific full-text indexes and source labels. Decide on a reader after reviewing license compatibility. |
| 1.2 | Evaluate local speech, semantic search, reranking and grounded answers. Admit each language only after its own quality and hardware checks. |
| 1.3 | Test a 5 GB Wi-Fi Aware transfer with interruption and resume. Add file and USB-C exchange, signed bulletins, temporary local sharing and an optional relay. |
| 1.4 | Evaluate Apple Watch, nearby finding with consent, NFC equipment tags, camera and sensor features. |
| 2.0 | Evaluate external radios, Meshtastic, sensors and advanced drills. Review local equipment limits for every supported country before enabling a radio feature. |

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
