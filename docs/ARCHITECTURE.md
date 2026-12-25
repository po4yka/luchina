# Luchina architecture

Luchina runs on one iPhone with iOS 27.3. SwiftUI owns the interface and navigation. Swift connects to iOS services and owns persistent state. Two pure Rust functions calculate supply coverage and interpret connectivity observations. The app has no server component.

## Runtime boundaries

```mermaid
flowchart TD
    Root[RootView] <-->|Language and region| Defaults[(App preferences)]
    Root --> Setup[SettingsView]
    Root --> Tabs[MainTabs]
    Setup --> Public[Guides and network check]
    Tabs --> Public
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
| [Features](../Luchina/Features/) | Present state, collect input, show validation errors and call platform services when requested. Editors hold drafts until save. |
| [Household](../Luchina/Data/Household.swift) | Define the stored value types. Prepare input for the supply calculation. Format a saved check-in for display or an SMS. |
| [Session and Vault](../Luchina/Data/Vault.swift) | Control access to the plan on the main actor. Authenticate, encrypt, load and save a snapshot. |
| [Rust core](../Core/src/lib.rs) | Validate numeric inputs and return typed results. It receives no contact, location, message, user preference or encryption key. |

## Startup and state lifetime

1. `RootView` reads `appLocale` from app preferences. An absent or invalid value opens [setup](../Luchina/Features/SettingsView.swift). An upgrade from the original prototype follows this same path. Setup does not open or replace the plan.
2. Setup previews the draft. Both the urgent guides and manual network check work before confirmation. Continue stores one identifier. Subsequent launches open Now with the plan locked.
3. In Settings, Save replaces the identifier. Cancel discards the draft. The app updates both environment values, resets navigation and discards the old network observations. This prevents a result for one host from appearing under another host.
4. The mode and network results live in memory. The lock action clears the private session and returns to Now. An inactive scene shows a privacy cover. Background entry locks the session. A generation check prevents a late authentication result from reopening it.

## Private data

Only an unlocked session exposes the plan to Family, Supplies and Map. Now can show a private summary after unlock. The plan contains household fields, meeting points, local check-ins and one stock entry per category. It stores stable status and category identifiers. Display strings are resolved when the user reads a record.

`Session.update` edits a copy. `Vault` encodes the full value as JSON, seals it with CryptoKit and writes one SwiftData row. The session publishes the copy only after the save succeeds. A failed save rolls the context back. A read error leaves the stored row intact. See [Security and privacy](SECURITY.md) for key access and recovery limits.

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
