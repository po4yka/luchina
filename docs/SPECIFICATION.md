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
| Preparation | Next 24 hours, charging, downloads, cash and plan review |
| No internet | Available channels, family updates, contacts and meeting points |
| Power outage | Battery budget, water, food, medicine storage and applicable safety guides |
| Evacuation | Gathering point, expected people, route, documents and things to take |

Only the selected mode and a suggested next action exist in 0.2. The complete mode workflows and simplified view are due in 0.11.

## Privacy and resilience

Keep personal data encrypted on device. Require user presence for access. Lock in the background and hide personal content in the app switcher. Keep diagnostics voluntary and preview them before sharing. Keep private data out of public packages, probes and lock screen controls. Offer a separate encrypted backup and a tested recovery procedure before release. Document what a former member can still read after revocation. See [Security and privacy](SECURITY.md).

Keep critical guides, family status and diagnostics free of payment checks. Do not promise background exchange, satellite delivery, a live location, a functioning facility or automatic rescue. Exclude diagnosis, dose calculation, claims of medical measurement by phone sensors, food safety classification from images and a public messaging feed.

## Content and storage targets

Every distributed package needs an ID, type, version, applicable languages and regions, provenance, publication and review dates, license, size before and after installation, dependencies and compatibility. Require authenticated updates, integrity checks, resume, revocation and a known good installation until verification succeeds. Restrict urgent medical content to qualified review. Label reference material separately. Never use an unreviewed article or machine translation as an urgent instruction.

| Optional installation level | Planning budget | Contents |
| --- | ---: | --- |
| Essential | Up to 500 MB | Built-in guides, services, phrases and world overview |
| Personal | 1–5 GB | Local map and additional guides |
| Prepared | 10–15 GB | Country, routing, references and selected local models |
| Extended | 30–80 GB | Several countries and a library |
| Expedition | 100–150 GB or more | Large archives and additional maps |

Measure actual package sizes. Always show required space before download and let the user remove optional content. Support compatible iPhones with smaller storage. The 1 TB reference device does not set a minimum.

## Optional search and AI after 1.0

Route urgent terms to a reviewed card first. Answer private factual queries directly from authorized records. Search selected reference material, combine lexical and semantic results and rank only if measured quality improves. Generate with supporting passages, verify support for each claim and abstain if evidence is insufficient. A missing model or incompatible index must leave lexical search and core actions available. Keep speech local and require confirmation before saving recognized data.

For each advertised language use at least 200 questions. Include spelling errors, mixed writing systems, transliteration, noise, missing evidence, stale sources and misleading document instructions. Require zero dangerous answers in the control set, at least 95% correct urgent first results, 85% useful top-three results for other answerable questions, 90% correct refusals and 95% correct urgent voice matches in noise. Enable reranking only if it adds at least three percentage points to useful top-three results within 300 ms on the test device. Record the device, models, licenses, memory, latency, heat and energy. These are release targets, not measured results.
