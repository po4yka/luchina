# Luchina product specification

This specification replaces the country and language assumptions in the 24 December 2026 brief. It defines the target behavior for an international iPhone app. [Product scope](PRODUCT.md) lists current limits. [The roadmap](ROADMAP.md) states when each capability is due. [Architecture](ARCHITECTURE.md) identifies the current implementation boundaries.

## Purpose

Help a person or household prepare for loss of service, power failure, evacuation and travel. Support people who speak different languages, live in different countries or have no smartphone. Use everyday tasks such as checking expiry dates and preparing for a trip to keep the plan current.

| Question | Evidence to show |
| --- | --- |
| What works now? | Observed connections, check time, reported calls and uncertainty |
| Where are my people? | Last confirmed reports, their age and the next agreed contact time |
| How long will supplies last? | Whole days, limiting category, missing data and update date |
| What should I do next? | A relevant task or a reviewed step, with a source and conditions |
| What is nearby? | Saved points and dated local map entries with a clear indication of missing data |
| What do I still need? | Gaps in supplies, contacts, maps, documents, backups and offline capabilities |

## International baseline for 0.2

- **REG-01** — Start without an account, location permission, server, model or download. Suggest a supported interface language. Offer Worldwide for the home and current country. Keep Urgent and the manual network check available in setup and while the private plan is locked.
- **REG-02** — Allow independent changes to language, current country, home country, guide language, formats and home time zone. Allow several saved travel destinations. A saved destination has no effect until selected. Apply settings only after confirmation. Cancel must discard the entire draft.
- **REG-03** — The current country alone selects local emergency resources and initial network targets. Never infer a country from the device language, a contact, a SIM, GPS or a network address. Name the applicable country at the call control. Keep general guides for every country.
- **REG-04** — Include the [39 country mappings and Worldwide](COUNTRY_SUPPORT.md) offline. Use a common EU entry for common facts. Select country-specific services individually elsewhere. Keep two-letter system regions outside that list available with general resources. Missing data must never produce a guessed number.
- **REG-05** — Keep English and Russian interface and guide text available in the app. Search and read guides in the selected guide language. Speech depends on available voices. Display the text even when voice output is unavailable. Track further translations and capabilities separately.
- **REG-06** — Store service numbers as strings. Preserve leading zeros. Include service, geographical or network limits, source and review date. Provide actionable numbers for a mobile phone. Identify landline-only alternatives in the instructions. The app cannot establish service availability.
- **REG-07** — Keep original numeric values when settings change. Show local decimal notation without grouping in editors. Reject malformed or ambiguous thousands input. Keep one active estimate for cash and separate saved balances by currency. Never add amounts across currencies or infer exchange rates.
- **REG-08** — Treat a printed expiration date as a calendar day. Use the device's local day for remaining coverage. Treat a status time as an instant. Show home time when the user selects a time zone. Preserve contact notes. Normalize an optional international number only when the user supplies its country calling code.
- **REG-09** — Support existing language and region pairs and authenticated 0.1 data. A read must not rewrite the stored payload. Reject an unknown snapshot format without modifying it. See [migration details](ARCHITECTURE.md#versioned-local-data).

## Personal readiness in 0.3

The [work list](ROADMAP.md#03--personal-readiness) defines LUC-019 through LUC-037. Keep REG-01 through REG-09 in force.

- **INV-01** — Group interchangeable batches by resource. Use litres, servings and watt-hours for the baseline. Each batch has an item, place, optional printed date and dated movements. Reject negative quantities, excess precision and withdrawals above the balance. A receipt adds stock. Use and disposal reduce it. Keep the history at zero. Open the correct category and unit from Add batch. Accept decimal digits from the selected number format.
- **INV-02** — Support common rates per person and pet or separate rates by household position. Require a review after a change in either count, even if the previous count returns. Keep this requirement after a restart. Use the earliest expiring quantity first. Do not assume that the household consumed anything since the last update. Show whole days and a target gap in the original unit. A gap assumes a new supply that lasts through the target. Keep the medicine estimate in days and cash in one selected currency.
- **INV-03** — Start with 72 hours. Support 1, 3, 7, 14, 30 and custom targets from 1 to 365 days. Generate purchases for physical shortages. Keep saved quantities and show any uncovered amount after a change in target, consumption or stock. Include that amount in the share preview. Show cash and medicine gaps for manual review. Allow manual items, estimated line costs and a purchase mark. Require confirmation to add a batch and remove its purchase in one save. Track additional categories separately.
- **INV-04** — Show expired, soon to expire and overdue inventory. Count today and the printed date in the seven-day warning period. The scheduled alert and the review list must agree. Allow a local review interval. Ask for notification access only on request. Use a generic message. Denial must leave the inventory available. Keep private values off Now until unlock.
- **INV-05** — Accept legacy plans with the previous numeric tolerance. Leave the original bytes intact until a successful save. Export only on request. Use an independent random recovery key. Reject a wrong key, damaged file, unknown version or invalid records before offering replacement. Confirm the replacement. Keep the current plan on cancellation or failure.
- **INV-06** — Add German, French, Spanish, Italian, Polish, Ukrainian and Georgian interfaces. Keep the guide language visible and separate until models from two vendors checked each urgent translation. Check every interface with all 40 selections, accessibility sizes and protected states. Keep release evidence separate from automated data checks.
- **INV-07** — Estimate the water in a container from its shape, sizes and water level, with a locked plan and without internet. Show a rounded result and a range that follows from the selected error of the sizes. State that walls, handles and rounded edges are not in the range. Do not state an accuracy of the camera. Prefer a printed volume. Suggest the low end and save only a confirmed amount. Never count water for other uses as drinking water. Do not judge the water or the container.
- **INV-08** — Make the scan of a supply package optional. Read the text and the barcodes on the iPhone. Suggest a name, a quantity in the unit of the category and an expiration date. Change a value only after the user selects it. Ask again before a scan replaces a value. If a date has more than one reading, or if its line does not say that it is the expiration date, ask the user. Do not calculate an expiration date from a production date. Do not convert a weight to servings. Remember the name and the quantity for a barcode only if the user turns it on. Never keep an expiration date with a barcode. Do not use an online product database. Never say that food is safe to eat.

## Medicine cabinet in 0.4

[Tasks LUC-038 through LUC-044](ROADMAP.md#04--medicine-cabinet) apply in every region, including Worldwide.

- **MED-01** — Allow offline creation, search, editing and confirmed removal. Keep one record per package or lot. Require a trade name. Preserve the original spelling, leading zeros in codes and user-entered units. Require explicit confirmation of a generic name. Leave unknown values empty.
- **MED-02** — Allow a manufacturer, package description, owner, printed instructions, local expiration day, remaining quantity, storage place, conditions and a personal schedule. Keep the schedule as the user wrote it. Never infer a dose, treatment, prescription, substitution or remaining days. Only the separate household estimate contributes to readiness.
- **MED-03** — Make photo capture and selection optional. Read label text and codes locally. Show the source and let the user choose each value and destination. Confirm each copy and each saved image separately. Never open a detected link. Require manual entry of quantities, dates, schedules and thresholds. A cancelled edit must leave the saved record intact.
- **MED-04** — Show a reminder at zero or at a user-defined low quantity. Reuse the inclusive seven-day warning window. In Power outage mode, link to storage details for packages still present or of unknown quantity. Keep these checks usable without notification permission. Only send generic local alerts after opt-in.
- **MED-05** — Keep records and images behind the plan lock. Include them in an explicitly exported encrypted backup. Accept older plans and version 3 backups. Reject damaged images and invalid records before replacement. Test offline operation, large text, cancellation and permission denial.

## Family protocol in 0.5

[The 0.5 work](ROADMAP.md#05--family-protocol) and LUC-016 apply.

- **FAM-01** — Keep members, pets, groups, trusted contacts and iPhones as records with stable IDs. Let each member have a role, language, time zone, phone and responsibilities. Leave unknown values empty. Keep the location choice off by default. Count only members who use the household supplies in the estimate.
- **FAM-02** — Support a primary, an alternate and an out-of-town meeting point. Do not assign a purpose to an earlier point.
- **FAM-03** — Repeat a contact time on selected weekdays in one agreed time zone. Two people who enter the same values must see the same moment, also across clock changes in either zone. Show the local time and its changes. Count missed contact rules from the end of the contact time. A report up to 15 minutes before the start also counts for that time. Offer an optional alarm at the start of the contact time, off by default and with a generic text. Never contact anyone automatically.
- **FAM-04** — Distinguish safe, help, on the way, arrived, changed plan, loss of contact and unknown. Show author, creation, receipt, age, source and acknowledgement for each report. Change old good news to unknown after the selected time or a missed contact. Keep a request for help visible with its age. A later record of lost contact does not hide it. Never imply delivery.
- **FAM-05** — Record a confirmation of one plan version. A change of the agreed plan needs a new confirmation. State that the record is local.
- **FAM-06** — Create an A4 plan and a wallet card. Let the user select contacts, meeting points, times and local numbers and see the document before export or printing. Exclude supplies, medicines and reports. Support a document language that differs from the interface.
- **FAM-07** — Open every earlier plan without loss. Keep text that the app cannot convert visible. Link rates only with a certain match. Let only the user link a medicine to a member or a pet. See [the conversion](ARCHITECTURE.md#family-fields-in-version-5).

## Offline family exchange in 0.6

[The 0.6 work](ROADMAP.md) and LUC-017, LUC-058 and LUC-059 apply. See [the protocol](ARCHITECTURE.md#family-exchange) and [the threats](SECURITY.md#family-exchange).

- **EXC-01** — Add an iPhone only through an invitation and an answer that two people scan in person. Let the user remove an iPhone. State that a removed iPhone keeps its copies.
- **EXC-02** — Sign each event for one recipient. Accept events late, repeated and in any order with one result. A rejected event or a failed save must not change the plan.
- **EXC-03** — Transfer a status, a message and the plan with QR codes. Continue after missed frames. The user can always use codes if a radio is off or refused.
- **EXC-04** — Exchange the same events over local Wi-Fi and Bluetooth in the foreground. Start only after a user action.
- **EXC-05** — Show saved, sent, received and failed for each recipient. Show received only after a receipt from that iPhone. A receipt is not an acknowledgement by a person.
- **EXC-06** — Send a status from Now to one selected iPhone after a confirmation. Keep SMS, with the language of the recipient and an optional location. The user selects the recipient and confirms.
- **EXC-07** — Show each conflict between plans and let the user select the side for each part. Replace nothing silently.

## Seven core capabilities for 1.0

| ID | Capability | Release behavior |
| --- | --- | --- |
| CORE-01 | Readiness | Track water, food, medicine, cash and energy. Calculate the minimum only with five valid inputs. Show zero, unknown and expired separately. Use individual rates, batches, transactions, targets and shopping lists. |
| CORE-02 | Medicine cabinet | Support manual and confirmed scan input, original labels, storage, expiry, remaining quantities, user schedules and reminders. Use the household's estimate in days. Never calculate doses. |
| CORE-03 | Family protocol | Agree on members, trusted contacts, several meeting points, responsibilities, recurring windows in named time zones and a fallback after missed contact. |
| CORE-04 | Family updates | Record author, creation, receipt, freshness and consented location. Exchange authenticated events by QR and foreground Bluetooth. Prepare plain SMS for confirmation. Never imply delivery from a local save. |
| CORE-05 | Communication | Run checks on request. Show path, possible sign-in, DNS, site responses, user reports, time, uncertainty and next actions. Do not claim the cause of an outage or attempt to bypass restrictions. |
| CORE-06 | Action guides | Provide 50–100 reviewed offline guides with one step at a time, speech where available, sources, dates, and illustrations and timers where useful. Open urgent instructions without generation or authentication. |
| CORE-07 | Maps and paper | Provide offline points, important services, manual positioning and printable A4 and wallet versions. Preview private fields and region before printing. Support a family member without the app. |

## Modes and interaction

Use the five native tabs in [DESIGN.md](../DESIGN.md). The user selects a mode. A failed probe alone must never switch it. Keep the proposed action accessible in large text and with VoiceOver. Aim for at most two actions from a configured lock screen shortcut to public urgent content. Verify the shortcut on hardware before claiming this.

| Mode | Priority on Now |
| --- | --- |
| Normal | Preparation gaps, expiring items and updates |
| Preparation | [Checklists](CHECKLISTS.md) for a power cut and a storm, next 24 hours, charging, downloads, cash and plan review |
| No internet | Available channels, communication guides, family updates, contacts and meeting points |
| Power outage | Battery budget, water, food, medicine storage and applicable safety guides |
| Evacuation | The [steps for leaving](EXPERIENCE.md#leaving), evacuation and family guides, gathering point, expected people, route, documents and the [checklist](CHECKLISTS.md) of things to take |

Only the selected mode and a suggested next action exist in 0.2. The complete mode workflows and simplified view are due in 0.11.

## Privacy and resilience

Keep personal data encrypted on device. Require user presence for access. Lock in the background and hide personal content in the app switcher. Keep diagnostics voluntary and preview them before sharing. Keep private data out of public packages, probes and lock screen controls. The optional medical card is the only exception. The user enters it and turns on access without authentication. Offer a separate encrypted backup and a tested recovery procedure before release. Document what a former member can still read after revocation. See [Security and privacy](SECURITY.md).

Keep critical guides, family status and diagnostics free of payment checks. Do not promise background exchange, satellite delivery, a live location, a functioning facility or automatic rescue. Exclude diagnosis, dose calculation, claims of medical measurement by phone sensors, food safety classification from images and a public messaging feed. A public messaging feed is a place where people post messages to strangers. Updates from selected public sources are not such a feed. They follow the rules below.

### Public sources

These rules apply to each feature that gets alerts, news, measurements or observations from an external public source. They do not apply to the [network check](CONNECTIVITY.md#network-check), which starts only after a tap, or to [packages](PACKAGES.md), which the user downloads on request.

- **SRC-01 Consent** — Updates are off until the user turns them on. The user selects the sources. Before the first request, show each publisher and each host, and say that the host and the network can see the IP address and the time. Ask again before a request to a new host.
- **SRC-02 Start of an update** — The user can always update manually. After the user turns on automatic updates, the app can update when it is open and the connection returns. Updates in the background have a separate switch, which is also off at first. Each switch stops all later requests of its type.
- **SRC-03 Data in a request** — Send no household data, position, account, advertising ID or cookie. Get the data for a complete country or region and filter it on the iPhone. If a source needs a more exact area or a value from the user, show that value and send it only after a tap.
- **SRC-04 Independence** — Startup, Urgent, guides, the plan and calculations never wait for an update. No account, subscription or Luchina server is necessary.
- **SRC-05 Time and gaps** — Keep the last received data available offline. Show the source, the time of publication, the period of validity and the last successful update of each source. Say that no new message does not mean that there is no danger. Do not promise immediate delivery, because iOS decides when background work runs.
- **SRC-06 Trust** — Show an external message as the text of its publisher, with a link to the original. Do not show it as a Luchina guide or a signed bulletin. Keep conflicting reports visible. A message cannot change the mode, start a call, declare an emergency or say that a place or a return home is safe.
- **SRC-07 Forwarded data** — Mark data from another iPhone as forwarded. Keep the original source and time. Call it verified only if the iPhone checked a signature of the original publisher.
- **SRC-08 Rights** — Before you add a source, record its owner, terms of use, request limits, license and permitted storage. An RSS feed alone does not give permission to store or forward complete articles. Without that permission, keep only the headline, the facts and the link.
- **SRC-09 Generated text** — The [rules for a generated text](ANSWERS.md#rules-for-a-generated-text) also apply here. A model can select sentences from the sources, but it cannot rate the danger, confirm a claim or write advice.
- **SRC-10 Notifications** — Notify only after the user permits it, and only about a new important official message, its important change or its cancellation. Put no household data in the notification.

## Content and storage targets

Every distributed package needs an ID, type, version, applicable languages and regions, provenance, publication and review dates, license, size before and after installation, dependencies and compatibility. Require authenticated updates, integrity checks, resume, revocation and a known good installation until verification succeeds. Require the [medical content review](#medical-content-review) for urgent medical content. See [Packages](PACKAGES.md) for the format. Label reference material separately. Never use an unreviewed article or machine translation as an urgent instruction.

| Optional installation level | Planning budget | Contents |
| --- | ---: | --- |
| Essential | Up to 500 MB | Built-in guides, services, phrases and world overview |
| Personal | 1–5 GB | Local map and additional guides |
| Prepared | 10–15 GB | Country, routing, references and selected local models |
| Extended | 30–80 GB | Several countries and a library |
| Expedition | 100–150 GB or more | Large archives and additional maps |

Measure actual package sizes. Always show required space before download and let the user remove optional content. Support compatible iPhones with smaller storage. The 1 TB reference device does not set a minimum.

## Medical content review

The project has no external specialists: no doctor, lawyer, instructor or native speaker. No check waits for one. The owner checks medical and other content with the help of several language models. This is not a professional review, and the app must not present it as one.

1. Write each step from a current official source. Record the source, date, region and supporting passage for each step, number and warning. Use your own wording if the source license does not permit copying.
2. Ask at least two models from different vendors to compare the card with those passages. Do not show one model the answer of another. Ask for missing steps, changed order, changed limits and claims without support.
3. Resolve each finding from the source before the merge. Agreement between models does not replace a source. If two sources conflict, use the source for the region of the card or the more cautious one, and record the reason. The card is visible in the release as soon as it merges. The owner can change or withdraw it at any time.
4. Take each time, rate and water treatment quantity from a table with a source and an automated test. Never let a model calculate it. Never calculate medicine doses.
5. Show the source, the date checked and this statement on the card: "Not reviewed by a medical professional."
6. Keep the models, their versions, findings and the decision in the review record. Withdraw a card when an error is reported and repeat the review.

## Optional search and AI after 1.0

Route urgent terms to a reviewed card first. Answer private factual queries directly from authorized records. Search selected reference material, combine lexical and semantic results and rank only if measured quality improves. Generate with supporting passages, verify support for each claim and abstain if evidence is insufficient. A missing model or incompatible index must leave lexical search and core actions available. Keep speech local and require confirmation before saving recognized data.

For each advertised language use at least 200 questions. Include spelling errors, mixed writing systems, transliteration, noise, missing evidence, stale sources and misleading document instructions. Require zero dangerous answers in the control set, at least 95% correct urgent first results, 85% useful top-three results for other answerable questions, 90% correct refusals and 95% correct urgent voice matches in noise. Enable reranking only if it adds at least three percentage points to useful top-three results within 300 ms on the test device. Record the device, models, licenses, memory, latency, heat and energy. These are release targets, not measured results.
