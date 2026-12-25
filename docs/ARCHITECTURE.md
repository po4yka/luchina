# Luchina architecture

Luchina runs on one iPhone with iOS 27.3. SwiftUI owns the interface and navigation. Swift connects to iOS services and owns persistent state. Two pure Rust functions calculate supply coverage and interpret connectivity observations. The app has no server component.

This document describes the 0.2 development build. See the [specification](SPECIFICATION.md) for product requirements and the [roadmap](ROADMAP.md) for planned milestones.

## Runtime boundaries

```mermaid
flowchart TD
    Root[RootView] <-->|Locale and travel preferences| Defaults[(App preferences)]
    Root --> Setup[SettingsView]
    Root --> Tabs[MainTabs]
    Setup --> Public[Guides and network check]
    Tabs --> Public
    Public --> Catalog[Bundled regional catalog]
    Setup --> Catalog
    Tabs --> Session[Session]
    Session --> Vault[Vault]
    Vault --> Auth[LocalAuthentication and Keychain]
    Vault --> Store[(SwiftData encrypted payload)]
    Session --> Plan[Household]
    Plan -->|Supply values| Bridge[UniFFI]
    Public -->|Network observations| Bridge
    Bridge --> Core[Rust readiness and diagnose]
    Public -->|Manual check| Sites[Two HTTPS sites]
    Tabs -->|User prepares a message| SMS[System message composer]
```

| Owner | Responsibility |
| --- | --- |
| [App](../Luchina/App/LuchinaApp.swift) | Resolve setup, inject settings, own tab selection, session, mode and network state. Each tab has its own navigation stack. |
| [AppLocale](../Luchina/App/AppLocale.swift) | Validate the saved selection. Resolve translations, formats, speech language, currency and regional resources. |
| [RegionalCatalog](../Luchina/App/RegionalCatalog.swift) | Decode the offline contact profiles. Reject incomplete or unsafe data. No network access. |
| [RegionalValues](../Luchina/Data/RegionalValues.swift) | Read and write calendar days. Parse ungrouped input and explicit international numbers. |
| [Features](../Luchina/Features/) | Present state, collect input, show validation errors and call platform services when requested. Editors hold drafts until save. |
| [Household](../Luchina/Data/Household.swift) | Define the stored value types. Prepare input for the supply calculation. Format a saved check-in for display or an SMS. |
| [Session and Vault](../Luchina/Data/Vault.swift) | Control access to the plan on the main actor. Authenticate, encrypt, load and save a snapshot. |
| [Rust core](../Core/src/lib.rs) | Validate numeric inputs and return typed results. It receives no contact, location, message, user preference or encryption key. |

## Startup and state lifetime

1. `RootView` reads `appLocale` from app preferences. An absent or invalid value opens [setup](../Luchina/Features/SettingsView.swift). A valid 0.1 pair retains the language and sets both countries to its region. Setup does not open or replace the plan.
2. Setup previews the draft. Both the urgent guides and manual network check work before confirmation. Continue stores one identifier. Subsequent launches open Now with the plan locked.
3. In Settings, Save replaces the identifier. Cancel discards the draft. The app updates both environment values, resets navigation and discards the old network observations. This prevents a result for one host from appearing under another host.
4. The mode and network results live in memory. The lock action clears the private session and returns to Now. An inactive scene shows a privacy cover. Background entry locks the session. A generation check prevents a late authentication result from reopening it.

## Regional resolution

The [country table](../Luchina/Resources/Regions.json) contains a schema version, a common review date, a country-to-profile map and a profile dictionary. Version 1 maps 27 explicit codes to a common EU profile, twelve to individual profiles and 001 to the general profile. A country outside the map resolves to general resources. A missing or invalid catalog falls back to the two general guides without call targets. The bundle is the only accepted distribution channel in 0.2.

Each regional profile lists ordered service and number pairs, the source URL, steps per guide language and an optional first probe host. Store dial strings as text. Keep separate numbers for mobile and landline instructions. The view constructs call links only from validated mobile entries. The app has no automatic dialing path. See the [source register](COUNTRY_SUPPORT.md).

The interface locale controls labels. The optional format override changes displayed dates and quantities. The guide override controls text, search and speech. The active country controls the profile and default currency. Saved destinations, home zone and home country never silently change those values. No setting modifies the private plan. The legacy preference combines language and country. Extended state uses a `v2:` prefix and JSON under the same key. A validation failure returns to setup.

## Private data

Only an unlocked session exposes the plan to Family, Supplies and Map. Now can show a private summary after unlock. The plan contains household fields, meeting points, local check-ins and one active stock entry per category. It can hold additional balances by currency and an optional international phone number. It stores stable status and category identifiers. Display strings are resolved when the user reads a record.

`Session.update` edits a copy. `Vault` encodes the full value as JSON, seals it with CryptoKit and writes one SwiftData row. The session publishes the copy only after the save succeeds. A failed save rolls the context back. A read error leaves the stored row intact. See [Security and privacy](SECURITY.md) for key access and recovery limits.

## Versioned local data

The SwiftData row and Keychain identity remain unchanged. After authentication and decryption, the decoder accepts the flat 0.1 household or a version 2 envelope with a plan. Reject unknown versions and malformed records. Do not change the original bytes on read. The next successful edit writes a version 2 envelope inside the sealed payload. Older builds cannot read the new format. Do not downgrade a device that holds the only copy.

- Old cash with no currency means GEL. New unspecified cash uses XXX. Selecting another balance moves the previous amount, rate and expiration into the other balances. Only the active balance enters the Rust calculation. No exchange rate is applied.
- New expiration values store Gregorian year, month and day. Derive the local calendar day at evaluation and count the inclusive distance in calendar days. An old absolute timestamp has no original zone. Interpret it in the device zone at read until the next successful save. Ask users who moved time zones to check old labels.
- A check-in remains an instant. Display home time in the chosen named zone. The contact window is still free text. The optional phone field accepts an explicit plus prefix, removes display separators and checks basic digit syntax. It cannot verify allocation or reachability.

## Supply calculation

[Supplies](../Luchina/Features/StocksView.swift) validates the editor input. Swift computes the number of calendar days through the expiration date, including that day. If the household has pets, an absent pet rate excludes that category, except for medicines.

`readiness` groups the inputs by category. The core converts quantities to thousandths and uses checked arithmetic. For water, food, cash and power it divides the quantity by total daily use for people and pets and keeps whole days. Medicines use the household's own estimate in whole days. The expiration limit caps each result.

A duplicate, invalid or absent category counts as missing. A valid zero remains zero. The result lists known categories in order of increasing coverage and gives an overall minimum only when all five categories are valid.

## Communication

[NetworkCheck](../Luchina/Features/NetworkView.swift) observes the first network path after a user starts a check. It skips the requests if the path is unavailable or ultra-constrained. Otherwise it checks two hosts in sequence. Leaving the screen cancels the task.

The Rust arguments `local` and `foreign` refer to the first and second observations. The host names do not establish server location. Each observation can be true, false or unknown. `diagnose` uses the user's report about calls only when both probes fail. If any required evidence is missing, the result is inconclusive.

[Family](../Luchina/Features/FamilyView.swift) prepares text from the local check-in and presents the system message composer. The user controls the recipient and sending. The app has no incoming message channel.

## Build boundaries

[project.yml](../project.yml) defines the app and test targets. [build-core.sh](../scripts/build-core.sh) produces Swift bindings and a static XCFramework with ARM64 device and simulator slices. Keep both outputs together under `.build/`. Regenerate them after a Rust change. Regenerate the tracked Xcode project with XcodeGen after a file list or settings change. See [Verification](TESTING.md).

## Planned boundaries

These interfaces describe work after the 0.2 foundation. No remote package loader, family exchange or backup service exists in this build.

| Boundary | Design rule |
| --- | --- |
| SwiftUI and iOS adapters | Keep authentication, protected storage, user permission, location, Bluetooth, messaging, speech, notifications and energy observations in Swift. Keep the five native tabs. |
| Rust and UniFFI | Move independently testable domain rules into Rust as they appear. Split domain, readiness, family, events, sync, network, regions, content, search and FFI into workspace crates only as each gains real behavior. Keep the ABI small and typed. |
| Protected data | Separate household records, event log and private attachments from public packages, maps, indexes, model files and preferences. Never put secrets in the package catalog. |
| Device recovery | Export a separate encrypted, authenticated and versioned copy on request. Verify it in isolation before replacing any plan. Keep the last durable plan if authentication, validation or storage fails. Test recovery without the source device. |
| Content packages | Require a signed manifest and supported schema before loading external content. Track IDs, region, language, license, review, size, dependencies and revocation. Download in verified chunks, stage changes, block unauthorized rollback and keep a known good copy until activation succeeds. |

### Family identity and events

A member has a stable ID independent of a display name, contact or country. A member may own several enrolled devices. Group membership grants explicit access to selected records. A person controls location sharing. Revoke a device for future exchange and explain the limits for copies already received. Use reviewed platform and library mechanisms.

Record immutable event ID, schema, author, device, device counter, logical order, creation, receipt, optional expiry and authenticated content. Transport the same event by QR or foreground Bluetooth. Compare received counters, request gaps and apply each event once. Keep local creation, transport and recipient acknowledgement separate. Plain SMS remains a human-readable alternative.

Resolve status by author and event order. Show conflicting plans, contacts and points for a human decision. Apply stock movements only once. Test duplicate, delayed, interrupted and out-of-order delivery before adding more transports. Never require background discovery or a relay for the local workflow.
