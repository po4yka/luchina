# Luchina architecture

Luchina runs on one iPhone with iOS 27.3. SwiftUI owns the interface and navigation. Swift connects to iOS services and owns persistent state. Pure Rust functions calculate supply coverage and interpret connectivity observations. The app has no server component.

This document describes the 0.5 development build. See the [specification](SPECIFICATION.md) for product requirements and the [roadmap](ROADMAP.md) for planned milestones.

## Runtime boundaries

```mermaid
flowchart TD
    Root[RootView] <-->|Locale and travel preferences| Defaults[(App preferences)]
    Root --> Setup[SettingsView]
    Root --> Tabs[MainTabs]
    Setup --> Public[Guides and network check]
    Tabs --> Public
    Tabs --> Tools[Public tools]
    Tools --> Light[SignalLight]
    Tools --> Sound[SignalSound]
    Tools --> Sensors[Location and motion sensors]
    Tools --> Shelter[ShelterTimer]
    Shelter -->|Generic message| Local
    Public --> Catalog[Bundled regional catalog]
    Setup --> Catalog
    Tabs --> Session[Session]
    Session --> Vault[Vault]
    Vault --> Auth[LocalAuthentication and Keychain]
    Vault --> Store[(SwiftData encrypted payload)]
    Session --> Plan[Household]
    Plan --> Inventory[Inventory and movement history]
    Plan --> Cabinet[Private medicine cabinet]
    Input[Camera or selected photo] --> Vision[Local text and code recognition]
    Vision -->|User confirms each value| Cabinet
    Vision -->|User confirms each value| Inventory
    Cabinet -->|Generic message and time| Local[Local notifications]
    Inventory -->|Generic message and time| Local
    Plan -->|Explicit export| Backup[PlanBackup]
    Backup --> Files[Encrypted file]
    Files -->|Verify then confirm| Session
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
| [RichText](../Luchina/App/RichText.swift) | Read the [text format](TEXT_FORMAT.md) of a guide step into blocks. Foundation finds the structure. The type writes the blocks back as markup and refuses a text that is different from the result. A text without markup is not parsed. |
| [RichBlockView](../Luchina/Features/RichTextView.swift) | Draw one block and give its text for VoiceOver. [RichTableView](../Luchina/Features/RichTableView.swift) draws a table. |
| [RegionalCatalog](../Luchina/App/RegionalCatalog.swift) | Decode the offline contact profiles. Reject incomplete or unsafe data. No network access. |
| [RegionalValues](../Luchina/Data/RegionalValues.swift) | Read and write calendar days. Parse ungrouped input and explicit international numbers. |
| [Features](../Luchina/Features/) | Present state, collect input, show validation errors and call platform services when requested. Editors hold drafts until save. |
| [Tools](../Luchina/Features/Tools/) | Present the public offline tools that open from Now. A tool does not read the plan. |
| [Household](../Luchina/Data/Household.swift) | Define the stored value types and the current snapshot. Prepare input for the supply calculation. |
| [Family](../Luchina/Data/Family.swift), [ContactWindow](../Luchina/Data/ContactWindow.swift) and [CheckIn](../Luchina/Data/CheckIn.swift) | Define members, devices, contact windows and reports. Derive the next contact, missed contacts and current states. |
| [LegacyPlan](../Luchina/Data/LegacyPlan.swift) | Decode versions 1 to 4 and convert them. Do not change its fields. |
| [Session and Vault](../Luchina/Data/Vault.swift) | Control access to the plan on the main actor. Authenticate, encrypt, load and save a snapshot. |
| [Rust core](../Core/src/lib.rs) | Validate numeric inputs and return typed results. It receives no contact, location, message, user preference or encryption key. |

## Startup and state lifetime

1. `RootView` reads `appLocale` from app preferences. An absent or invalid value opens [setup](../Luchina/Features/SettingsView.swift). A valid 0.1 pair retains the language and sets both countries to its region. Setup does not open or replace the plan.
2. Setup previews the draft. Both the urgent guides and manual network check work before confirmation. Continue stores one identifier. Subsequent launches open Now with the plan locked.
3. In Settings, Save replaces the identifier. Cancel discards the draft. The app updates both environment values, resets navigation and discards the old network observations. This prevents a result for one host from appearing under another host.
4. The mode and network results live in memory. The lock action clears the private session and returns to Now. An inactive scene shows a privacy cover. Background entry locks the session. A generation check prevents a late authentication result from reopening it.

## Regional resolution

The [country table](../Luchina/Resources/Regions.json) contains a schema version, a common review date, a country-to-profile map and a profile dictionary. Version 1 maps 27 explicit codes to a common EU profile, twelve to individual profiles and 001 to the general profile. A country outside the map resolves to general resources. A missing or invalid catalog falls back to the general guides without call targets. The bundle is the only accepted distribution channel in 0.4.

Each regional profile lists ordered service and number pairs, the source URL, steps per guide language and up to two sites for the network check. Store dial strings as text. Keep separate numbers for mobile and landline instructions. The view constructs call links only from validated mobile entries. The app has no automatic dialing path. See the [source register](COUNTRY_SUPPORT.md).

The interface locale controls labels. The optional format override changes displayed dates and quantities. All 28 interface languages share each string catalog. A feature can have its own catalog, as [Languages and regions](LOCALIZATION.md#string-catalogs) describes. Only English and Russian are eligible for guides. General and medical guides come from [one file per guide](GUIDES.md). `GuideLibrary` leaves out only withdrawn and invalid guides. Use English when the interface has no guide and the user has no override. The guide selection controls text, search and speech. The active country controls the profile and default currency. Saved destinations, home zone and home country never silently change those values. No setting modifies the private plan. The legacy preference combines language and country. Extended state uses a `v2:` prefix and JSON under the same key. A validation failure returns to setup.

## Private data

Only an unlocked session exposes the plan to Family, Supplies and Map. Now can show a private summary after unlock. The plan contains members, pets, groups, trusted contacts, contact windows, meeting points, reports, device records, private medicine records, the [home plan](HOME_PLAN.md) and the [inventory](../Luchina/Data/Inventory.swift). Stock records contain daily rates for physical resources, a household medicine estimate and an active cash balance. It can hold additional balances by currency. It stores stable status and category identifiers. Display strings are resolved when the user reads a record.

`Session.update` edits a copy. `Vault` encodes the full value as JSON, seals it with CryptoKit and writes one SwiftData row. The session publishes the copy only after the save succeeds. A failed save rolls the context back. A read error leaves the stored row intact. See [Security and privacy](SECURITY.md) for key access and recovery limits.

## Versioned local data

The SwiftData row and Keychain identity remain unchanged. After authentication and decryption, the decoder accepts the flat 0.1 household or a version 2 to 12 envelope with a plan. [LegacyHousehold](../Luchina/Data/LegacyPlan.swift) reads versions 1 to 4 with their original field names. Convert each old physical stock into one batch in memory. Keep the expiry and review time. For versions 1 and 2 only, multiply each quantity and rate by 1000. Accept a distance of at most 0.00025 from the nearest integer, as in the old Rust input check. Divide that integer by 1000. This rule also applies to inactive cash balances. Reject values outside the original range. If a positive rate per person rounds to zero and the pet rate is positive, keep the balance and require a rate review before calculating coverage. New input and snapshots from version 3 onward must already use exact thousandths. Keep only the consumption rate in the category record. Versions 3 and 4 require inventory data. Version 4 also requires a medicine array. Version 5 requires all family fields. Version 6 adds optional [documents and family recovery](RECOVERY.md). Version 7 adds optional [envelopes of the relay](SHARING.md#private-plan-version-7). Version 8 adds the optional [record of belongings](RECOVERY.md#belongings-for-insurance). Version 8 adds optional rooms and the optional [home plan](HOME_PLAN.md#storage-and-privacy). Earlier versions start with an empty cabinet. Reject unknown versions and malformed records. Do not change the original bytes on read. A save writes version 8 for a plan without a [communication book](../Luchina/Data/Communication.swift). Only version 9 contains this book. The decoder rejects a book in an older plan or a missing book in version 9. This prevents a version 8 reader from discarding the data on the next save. A plan with [checklists](CHECKLISTS.md#storage) uses version 10, also if it has the private book. The decoder rejects checklists in an older plan or missing checklists in version 10 or later. Version 11 adds the interval of a checklist. Version 12 adds the name of a list that the user made. Older builds cannot read the new format. Do not downgrade a device that holds the only copy.

- Old cash with no currency means GEL. New unspecified cash uses XXX. Selecting another balance moves the previous amount, rate and expiration into the other balances. Only the active balance enters the Rust calculation. No exchange rate is applied.
- New expiration values store Gregorian year, month and day. Derive the local calendar day at evaluation and count the inclusive distance in calendar days. An old absolute timestamp has no original zone. Interpret it in the device zone at read until the next successful save. Ask users who moved time zones to check old labels.
- A check-in remains an instant. Display home time in the chosen named zone. A phone number with a plus prefix must be a valid international number. A local number stays as typed. The international check accepts an explicit plus prefix, removes display separators and checks basic digit syntax. It cannot verify allocation or reachability.

### Family fields in version 5

Convert each earlier plan in memory. Do not guess a value.

| Earlier field | Version 5 |
| --- | --- |
| Number of people and pets | One member or pet record without a name for each. All members use the household supplies. |
| Contact and international phone | One trusted contact in another region with the original text as its name |
| Contact window text | `windowNote`. Family shows the text until the user clears it. The app does not read a time from it. |
| Wait time and next step | One missed contact rule. No rule if the step is empty and the wait is the old default of 6 hours. |
| Meeting points | The same records. Their purpose is not set. |
| Check-ins | Reports with the source `earlier`. The author, member and receipt stay empty. |
| Individual rates | Rate *n* belongs to member *n* or pet *n* if both counts match and no review is pending. Otherwise `unlinked` keeps the old lists, the category needs a review and the rate form shows the old values. |
| Medicine owner | The same text. The conversion creates no link. Only the user selects a member or a pet as the owner. An equal name does not create a link, because it can belong to another person. |

The conversion creates random IDs. They become permanent with the first successful save. With one person, that member owns this iPhone. With more people the owner is not set, and the user selects it.

## Supply calculation

Each batch stores a stable ID, an item with a group and unit, a storage place, an optional expiration day, a review time and an ordered movement history. The first movement is the receipt. Use and disposal cannot exceed the balance. The ledger uses integer thousandths to subtract quantities. Replenishment adds a batch. Review can update the label, place and date. A zero balance keeps its history.

[Supplies](../Luchina/Features/StocksView.swift) collects a rate and a target. The Swift adapter maps water, food and energy to litres, servings and watt-hours. No batch means unknown. With pets, the common rate must specify a pet value, which may be zero. Each individual rate refers to the ID of a member or a pet. Only members who use the household supplies count. A change in the set of these members or of the pets sets the optional `needsReview` flag on each saved set of individual rates. Persist this flag in the private snapshot. A missing flag in older version 3 records means no recorded change. Exclude the category if the flag is set or the IDs of the rates differ from the current people and pets. Saving the rate form replaces that set of rates and clears its flag. Restoring an entire snapshot keeps its own flags. The adapter sends only numbers, resource types and inclusive remaining calendar days through UniFFI.

Rust accepts one estimate per base category. It calculates total daily use in thousandths. In order of earliest expiry, add each lot to the usable amount and cap the running sum at demand through that lot’s last day. Undated lots come last. Divide only the final amount to find whole days. The gap in thousandths is the positive difference between target demand and usable stock. Cash uses one balance. Medicine uses the household’s whole days. Other groups never change the minimum. Invalid or duplicate entries are unknown. The minimum requires all five valid estimates.

[Shopping](../Luchina/Features/ShoppingView.swift) derives suggestions from physical gaps. Editing or marking a suggestion saves a linked row with its own ID. Subtract all linked quantities in that resource from the current gap in thousandths. Stop at zero. Show the remainder as one new suggestion. Keep saved amounts, prices and purchase marks when the target changes. Manual rows stay separate. The preview includes all unpurchased rows, including the remainder. The receipt action consumes one marked row and adds its batch in the same session update. If a gap remains it appears again. Prices are line estimates grouped by currency. No exchange rate or deduction from cash is implied.

## Supply scanner

[SupplyScanner](../Luchina/Features/SupplyScanner.swift) reads one or more photos for the batch form. It uses [label recognition](../Luchina/Data/LabelRecognition.swift) and the photo buttons of the medicine import. It keeps the text and the codes only while the form is open. It does not keep a photo.

[SupplyLabel](../Luchina/Data/SupplyLabel.swift) finds possible values in the text. It is a pure function of the lines and the current date, so tests need no photo.

- **Dates** — It accepts numbers, month names in all interface languages, a month with a year and dates without separators. It keeps every reading of an ambiguous date. `03/04/27` can be 3 April or 4 March. `26.03.27` can start with the day or the year. Points show that the day is first, but not after words such as `EXP` or `BEST BY`, because packages from the United States can put the month first. A month without a day gives the last day of that month, and the form says so.
- **Meaning** — Only words before the date on the same line give it a meaning. Between that word and the date, the parser accepts only known connecting words, such as `до`, `bis` or `avant le`. The meaning is unknown for all other text, for a line with words for both dates before one date, for a period such as 12 months and for a line that starts with a date. Thus, `Haltbar ab 01.02.2026` is a question.
- **Quantities** — Values change to litres, kilograms, pieces, servings or watt-hours in whole thousandths. `1.500 ml` is ambiguous, so the app does not suggest it. A unit that the category does not use gives only a note.
- **Barcodes** — `ProductCode` accepts EAN-8, EAN-13, UPC-A, UPC-E and GTIN-14 numbers with a correct check digit. UPC-A, EAN-13 and GTIN-14 forms of one number are equal. The app does not remember the numbers that shops give to their own goods, because another shop can use the same number.

`Inventory.products` is an optional list of `KnownProduct` with a code, an item and a quantity. The type has no date. The form saves it with the batch in one session update. A plan without the field opens as before. The snapshot version stays at 7. An earlier build that reads such a plan ignores the list and removes it at the next save. No other data changes.

## Medicine cabinet

[Medicine](../Luchina/Data/Medicine.swift) stores a stable package ID, the original text, a separate confirmation for the generic name and optional label photos. The editor changes a draft. Only a successful session update publishes the record. A package code is opaque text. The owner is a text label with an optional link to a member or a pet. The label follows the name of the linked record. It stays if the record is removed. A schedule is a user note. No cabinet field supplies a Rust input.

[Label import](../Luchina/Features/MedicineImport.swift) accepts a camera image or one system picker selection. [Label recognition](../Luchina/Data/LabelRecognition.swift) normalizes the orientation, reduces the image and creates a new JPEG without copying source metadata. Vision reads codes and text locally. If it returns no code, Core Image also checks for a QR code. Each proposal needs an explicit destination and confirmation. Code proposals can populate only the code field. The user must opt in separately to retain the picture. Discard the other results on dismissal. Never query a product service.

[The cabinet](../Luchina/Features/MedicineCabinet.swift) shows the saved storage text and current flags. Search stays local. Zero is empty. An absent quantity is unknown. A positive balance can reach a user-entered replenishment threshold. The device schedules generic reminders only with the existing inventory preference. Reconcile on changes to the unlocked plan, mode or preference. Power outage mode is selected by the user. A reminder cannot detect a power failure.

A reminder for low stock repeats at 09:00 local time while any package is low. A power outage schedules a single check in one hour for packages with a positive or unknown balance. An existing pending check keeps its time. The next reconciliation after delivery can schedule another check if the mode still applies. Leaving outage mode cancels the check. The reminder body is the same generic review text for every category. This mechanism uses no background task. The schedule field never triggers a notification.

The JPEG is limited to 1800 pixels on its longest side and 900 KiB. The importer accepts up to 32 MiB of source data. The decoder checks the image format, dimensions and content. The plan and images share the encrypted snapshot. Before each write, check that the encoded snapshot plus backup framing fits in 16 MiB. The recovery reader accepts authenticated version 3 to 5 plans. Version 3 has an empty cabinet.

## Family protocol

[Family.swift](../Luchina/Data/Family.swift) holds the identities. An ID identifies a record. It does not prove who made the record. The keys and the signatures of the [family exchange](#family-exchange) do that.

| Record | Identity and ownership |
| --- | --- |
| Member | A random UUID. It never changes and a new person never receives it. The name, role, language, time zone, phone and responsibilities can change. `sharesLocation` is off by default. It enables the button that adds a location to my own report, and the app sends a location only while it is on. The app never sends this choice. |
| Pet | A random UUID with an optional caregiver |
| Group | A random UUID and a list of member IDs. A member can belong to several groups. |
| Device | A random UUID for one installation and an optional owner. A member can own several devices. `thisDevice` selects the record of this iPhone. |
| Report | A random UUID, the member it describes, its author, the recording device, the source, creation, receipt, an optional location and the order from the sender. A report never changes. The app only adds acknowledgements. |
| Plan revision | A random UUID, a number, a date and the UUIDs of up to 64 earlier versions. A confirmation refers to this UUID. |

Removing a member clears each link to that member. Reports keep the old ID, and Family lists them under a former member. A restored plan always gets a new device ID, because a backup can be older than events from its device. If the current iPhone is in the backup, the new record keeps its owner and the old record gets a `replaced` date and the ID of its successor. The successor lets a second restore of the same backup find this iPhone. Otherwise the user selects the owner. A backup of version 3 or 4 names no iPhone, so its converted device record is not active. `restoredDate` marks the restore. The iPhone does not know the reports that came after the backup. Therefore earlier good news becomes unknown, and missed contacts count only from the restore. The exchange uses the device ID for its counters and never reuses a replaced ID.

A contact window stores a clock time, weekdays and one agreed IANA time zone. `next` uses the Gregorian calendar in that zone. The device zone and calendar do not change the result, so two phones with the same values get the same instant. A clock time that a clock change skips moves to the end of the gap. A repeated clock time uses its first occurrence. A list for each other member zone shows the local time and its changes for one year. The two phones must have the same time zone data. An unknown zone stays readable, but it gives no time.

[ContactAlarms](../Luchina/Features/Family/ContactAlarms.swift) sets optional system alarms with AlarmKit at the start of each contact time of the owner of this iPhone. A weekly alarm of iOS follows the zone of the iPhone and not the agreed zone. Thus the app sets exact moments, 20 at most, and renews them each time the plan opens or a contact time changes. The ID of an alarm comes from its time and text, so a renewal changes only what is different. If iOS has no space for more alarms, the app keeps the earliest ones. The last alarm asks the user to open the plan, because the app cannot read it while it is locked. If an update fails, Family shows a warning. The switch belongs to one iPhone and is not part of the plan.

For each member, take the first window that starts after the last report from that member. The window is missed when it ends without a newer report. A report during the window counts, and also a report up to 15 minutes before its start. The tolerance is short, because a longer one hides a missed contact for longer. It is a constant and not part of the plan. Rules count hours from the end of the first missed window. The app only shows the step. A change of the schedule or the group starts a new count, but `missed` keeps a contact that is already missed until there is a newer report. An open window that keeps its start still counts. Only the removal of the contact time clears it. An earlier report does not count for that window. The window records when a person joins it later, and that person is not late for earlier times. The app shows no missed contact until the user selects who uses this iPhone, because the missing person could be the user.

A report is current for the selected number of hours, 6 by default, and only until a missed window. After that, the state is Unknown and the last report shows its age. A request for help and a loss of contact stay visible with their age. The app never sets a loss of contact itself. For order and age, use the earlier of the creation and the receipt. Thus a wrong clock cannot make a report newer than its receipt. A creation time more than 5 minutes in the future is not current. A request for help from a trusted iPhone that arrives after all other reports is an exception: it stays visible until the next report, because the clock of that iPhone can be slow. It can also be an old request that arrived late. Another report from an iPhone with a clock that is slow by the selected number of hours stays Unknown, because the app cannot tell it from a late report. Reports without a receipt time keep the order in which this iPhone saved them. For the status of the user of a trusted iPhone, the order from that iPhone decides, because its clock can go back. Lists and details mark each report that does not describe the current state as an earlier report.

`Session.update` makes a new plan revision when members, pets, groups, contacts, points, windows, rules or the city change. Reports, supplies and device records do not change it. An earlier confirmation then shows its old version number.

[PaperPlan](../Luchina/Features/Family/PaperPlan.swift) builds an A4 document or cards of 85.6 × 54 mm on an A4 sheet. Only the values that the user selected reach the text. Long content continues on more cards and pages. The PDF stays in memory. The preview shows the same bytes that the user prints or shares.

## Family exchange

Two iPhones exchange reports, short messages and the plan without internet and without a server. The rules for events are in Rust: [exchange.rs](../Core/src/exchange.rs) for the format, order, receipts and plan versions, [link.rs](../Core/src/link.rs) for the live connection, and [codes.rs](../Core/src/codes.rs) for the QR series. [Exchange.swift](../Luchina/Data/Exchange.swift) stores the trust, the events and the keys in the encrypted plan. [Agreement.swift](../Luchina/Data/Agreement.swift) compares and joins plans.

### Trust

Each installation makes three key pairs with the first use of the exchange: Ed25519 to sign, X25519 to open data for an absent device, and X25519 for the live connection. One key never has two purposes.

1. The host adds the guest as a member and shows an invitation as a QR code. It contains the device ID, the public keys and the name of the host, the member ID of the guest, a random token and an end time after 10 minutes. The key in the invitation signs the invitation.
2. The guest checks the names and accepts. The iPhone of the guest shows an answer with its own ID and keys, the same token and a signature.
3. The host scans the answer and confirms. The answer is valid only for the invitation on the screen and only until its end time. After one answer, the invitation closes.

The security comes from the meeting: each person sees the screen of the other person. A signature in the invitation proves only that the code is complete and that its author has the key. The app has no other way to add a device. A known device ID with other keys is refused. The user must check it with the owner. After a restore, an iPhone has a new ID and new keys, so the family makes a new invitation.

### Event schema

An event goes from one device to one other device. A report to three iPhones makes three events with the same item ID. This gives each pair of devices its own sequence without intentional gaps, and one device never learns what another device received.

| Field | Meaning |
| --- | --- |
| `LUE1` | Schema 1. Another value is refused without a change of the plan. |
| ID | Random UUID of the event |
| Sender, recipient | Device IDs. The recipient refuses an event for another device. |
| Kind | Status, message, plan or withdrawn. A withdrawn event has no body and changes nothing. |
| Counter | Position in the sequence from this sender to this recipient. The first is 1. |
| Order | Lamport clock for this pair of iPhones. One iPhone cannot disturb the order with another one. An answer always has a higher order than the event that it answers. |
| Creation | Milliseconds since 1970 from the clock of the sender. Only for display and for the age of a report. |
| Body | JSON for the kind, at most 128 KiB |
| Signature | Ed25519 over all earlier bytes |

A status contains the report ID, state, place, creation, source, optional location, member and author. An empty member means the person who uses the sending iPhone, because two plans can have different IDs for one person. A status of that person also has its position among the reports of the sending iPhone. A plan contains the city, members, pets, groups, contacts, points, contact times and rules with the revision and its earlier UUIDs. It contains no supplies, medicines, reports, device records, keys, location choices or choices about who uses the supplies. The last two choices belong to each iPhone, and a plan from another iPhone does not change them. A person who is new in the plan uses the supplies until the user changes this.

Schema 1 has no expiry and no relay. A trusted iPhone can carry its events only in a sealed [envelope](SHARING.md#relay) with an end time. An old report changes to Unknown on the receiving iPhone by its age, so an expiry of the event would only hide the last known report. A report from a trusted iPhone cannot be sent again. Each person sends their own report to each iPhone.

### Location in a status

[LocationView](../Luchina/Features/Exchange/LocationView.swift) reads and shows the positions. One position belongs to one status.

- **Consent** — The choice in my own member record shows the button. If the user turns it off, the app removes the location from each status that has no receipt. The event keeps its ID and counter, so the recipient accepts only one version. The app also seals the waiting [envelopes](SHARING.md#relay) again. A carrier keeps the earlier envelope until it meets this iPhone. Saved statuses keep their location on this iPhone, but the app does not send it.
- **Reading** — The app reads only after a tap. It refuses a position that is older than 60 seconds. It stops at an accuracy of 50 m. After 10 seconds it uses the best position that it has, and after 30 seconds it stops. A refused access and a missing position have different messages.
- **Before sending** — The user can remove the position or read it again in the editor. The send screen has a switch for the location. The switch applies to the exchange and to the SMS text.
- **Recipient** — The report shows the coordinates, accuracy, time and age of the position. The time of the position is not the time of the status. It cannot be later than the receipt. From an error of 100 m, a warning tells that the position is approximate.
- **Distance** — After a tap, the app reads the position of the recipient once and keeps it in memory. It shows the distance in a straight line. It shows a direction only if the distance is larger than the sum of the two errors.
- **Map** — The report can put the position on the saved map. The mark has the name and the time. A tap on the mark opens the route. The map tells if the position is outside its area. A lock removes the mark and the position of the map.

The SMS text has the coordinates and the accuracy. It also has the time of the position if it differs from the status by one minute or more. The lists of reports, the notifications and the PDF files have no position of a person. A position never selects a country.

### Order and duplicates

- Apply an event once. The receiver stores the counters that it applied: all up to a number, and up to 1024 separate ones after it. A repeated event changes nothing and gets the receipt again.
- Events can arrive in any order. Messages sort by order, then sender, then counter, so both iPhones show the same list. The last position in the reports of the sending iPhone is the current status of its user. Thus an older status that the user sends later does not replace a newer one. For reports about other people, the time decides.
- Refuse an event more than 1024 counters after the first gap, or more than 1,000,000 orders after the local clock. Thus one bad event cannot use the full range of numbers.
- Nobody can change a stored report. A report with an ID that another source already uses gets a new ID. An event about the user of the receiving iPhone changes nothing, because only that person reports their own status. The sender also refuses to send such an event, so it never shows a receipt for it.

### Receipts and delivery states

A receipt (`LUR1`) is a signed copy of the counters that the receiver stored. It also shows the gaps, so the sender knows what to send again. Receipts can arrive late or in any order. The sender joins them and never removes a counter. A receipt for a counter that the sender did not use is refused.

| State | Condition |
| --- | --- |
| Saved | The event is in the encrypted plan of the sender. |
| Sent | iOS accepted the event for an open and authenticated connection. Showing a QR code does not set this state. |
| Received | A signed receipt from the selected iPhone contains the counter. Nothing can change this state. |
| Failed | The iPhone was not found in 45 seconds, the connection ended, or the user removed it before the event was sent. The event stays in the queue, and the next connection sends it. After a removal, only the user can send the item again. |

A receipt comes from the iPhone, not from its user. It never makes an acknowledgement or a plan confirmation.

### Conflicts

Each plan version knows up to 64 earlier versions. The receiver compares the two versions.

- **Same or older** — No change and no question. If another plan has the same ID but different content, the app shows it as a conflict. The missing record of an older plan cannot restore a deleted contact, so the app keeps no list of deleted records.
- **Newer** — The app offers the plan and shows the differences. The user saves it or keeps the current plan.
- **Conflict** — Both plans changed separately. The user selects one side for each part: people and contact times, trusted contacts, meeting points, and rules. The result is a new version that replaces both. The other iPhone then gets it as a newer plan.
- **Same content with different IDs** — Two people made the same change. There is no question. Each iPhone keeps its own version and does not take the version history of the other iPhone. Otherwise a trusted iPhone could send the same content with a false history and hide a newer plan from another person. The next change on one iPhone can then appear as a conflict on the other one.

The app never replaces a part of the plan before the user saves the selection. A plan without the user of this iPhone cannot replace the people. A new installation with an empty plan gets the first plan as a newer one, and its user takes the member ID from the invitation.

### Removal

Removing a trusted iPhone ends the exchange in both directions on this iPhone. It refuses new events, receipts, codes and connections from the removed device, marks unsent events as failed and deletes open plan offers. It also replaces each event without a receipt with a withdrawn event. The withdrawn event has the same counter, so the sequence has no gap after a new invitation and nothing from the time before the removal goes out. Removing a member, or taking a plan without that member, also removes their iPhones. The removed iPhone keeps the copies that it already received. The removal is local. Each family member must remove the device, because schema 1 has no event that removes a device for others. A new invitation can add the same iPhone again. If another person starts to use an iPhone, that iPhone gets a new device ID and deletes its keys, trusted iPhones, waiting events and messages. Otherwise the others would read the new status as a status of the earlier user. Old reports without a member stay with the earlier user.

### Transports

Each transport moves the same signed bytes. Trust and content do not depend on it.

- **QR codes** — A bundle has a receipt and the waiting events for one iPhone. HPKE (RFC 9180, X25519, SHA-256, ChaCha20-Poly1305) seals it for that iPhone. A series uses the `ur` format with redundant frames of 180 bytes, so the camera can miss frames and continue later. A bundle has at most 200,000 bytes and a series at most 1200 frames. Larger queues need several bundles or a live connection. The receiver shows a bundle with its receipt as the answer. If the receiver refuses an event of the bundle, the screen names its kind instead of the message that the data is saved.
- **Live connection** — [Nearby.swift](../Luchina/Features/Exchange/Nearby.swift) runs only after the user starts it, only with an open plan and only in the foreground. Both iPhones search and accept connections at the same time through the small `Carrier` and `PacketLink` interfaces. [WiFiCarrier](../Luchina/Features/Exchange/WiFiCarrier.swift) uses the Network framework over local or direct Wi-Fi and never uses cellular data. [BluetoothCarrier](../Luchina/Features/Exchange/BluetoothCarrier.swift) uses one Core Bluetooth characteristic and cuts packets into pieces. The screen stays on while an iPhone is connected and for 45 seconds after the user starts a search or sends an item. Then the search continues, but the iPhone can lock itself. At most 8 incoming connections can wait for their first readable packet. A new one closes the oldest of them.
- **Session keys** — Noise `IK_25519_ChaChaPoly_SHA256` protects each connection. The caller must know the key of the other iPhone, so it tries its trusted iPhones one after the other. The start value of the handshake names the purpose, exchange or file. Thus a connection for a file cannot reach the exchange with the same keys. The answering iPhone sends nothing private before the first readable packet, because a recorded first message can be repeated.
- **SMS** — The text stays readable for a person without the app. It has no signature and no receipt, and the app never shows it as sent or received.

### Limits

| Value | Limit |
| --- | --- |
| Message | 1000 characters and 4000 bytes |
| Place | 200 characters and 800 bytes |
| Name in an invitation | 100 characters |
| Packet | 256 KiB |
| Waiting events, received messages and received reports for one iPhone | 2000 each |

The complete plan must also fit in the 16 MiB snapshot. If an event does not fit, the saved plan stays as it was and the sender gets no receipt. Data from another iPhone cannot use the last 2 MiB, so the user can always save their own changes. An iPhone without a selected user refuses all events. When a new message or report arrives after the limit of 2000, the app deletes the oldest one from the same iPhone. It keeps the reports that give the last status of each member. The counters still know a deleted item, so a repeated delivery gets its receipt and does not bring the item back. The messages of a removed iPhone stay and use space.

A backup contains the reports but no keys, trusted iPhones, messages or queues, because two iPhones must never use one identity.

## Packages

[Packages](PACKAGES.md) specifies the format, the checks and the recovery. `PackageManifest` contains the rules, and the signing tool compiles the same file. `PackageFolder` does each change on the disk and has no network code. `PackageTransfers` receives the events of the background sessions and moves each file. `PackageStore` holds the state for the screens and runs the actions for one package in order. The state on the disk is the source after a restart. The note `stopped.json` separates a pause or an error from an interrupted transfer.

[Maps](MAPS.md) describes the files of a map package, the display and the list of places. The map tab holds no part of the plan except the meeting points of an unlocked session.

`GuideLibrary` joins the bundled guides with installed guide updates and withdrawals. `GuideDocument.render` always returns plain text, so search, answers, scenes and links do not see markup. Only the guide screen uses the blocks. The app checks the markup of an installed update when it loads the guide. The tests and the verifier check the markup of the bundled guides, because this check would make the start slower. The guide list reads the library again when `PackageStore.guideRevision` changes.

[Books](BOOKS.md) describes the offline library, its reader and the protection against untrusted pages.

[Search](SEARCH.md) describes the search in guides, the plan, maps and books.

[Answers](ANSWERS.md) describes the passages for a question and the optional language model. [Translation](TRANSLATION.md) describes the translation of a text with iOS. [Speech input](SPEECH.md) describes how the core writes speech as text.

## Reminders and recovery

[Review](../Luchina/Features/ReviewView.swift) checks the last review time and the next seven local calendar days, including today. The warning starts at local midnight six days before the printed date. Schedule the alert at local noon on that first day. If that time has passed, use noon on the expiry date if it is still in the future. Refresh visible lists each minute. Device opt-in is independent of the plan. The app schedules a general review and the next expiry alert with generic text. Permission denial does not prevent local review. Recompute after plan and language changes and on unlock. No background scan is assumed.

[PlanBackup](../Luchina/Data/PlanBackup.swift) creates an independent 256-bit random key for each export. The version header is authenticated as additional data with the AES-GCM box. Verify the sealed file in memory before export. The recovery code represents the key in Base64. Never include the code or device key in the file. The [recovery screen](../Luchina/Features/RecoveryView.swift) reads a regular file up to the limit in [Recovery, documents and the medical card](RECOVERY.md#backup-files), which specifies the current format. Reject oversize files, invalid headers, failed authentication and invalid snapshots. Show a summary before replacement. A confirmed import uses the same session transaction and the destination device key. Replacement does not merge records or change country settings. Restore on an unlocked fresh installation if the original device is lost.

## Communication

[Network check and energy](CONNECTIVITY.md) describes the checks, the hosts, the conclusions, the battery estimate and the storage of these values.

[SendReportView](../Luchina/Features/Exchange/SendReportView.swift) sends a saved report to one selected iPhone after a confirmation, or prepares a text for the system message composer. The user selects the SMS recipient and the language of the text and confirms in the composer. The language of a member is the first choice. The app cannot receive SMS. Only the [family exchange](#family-exchange) receives data.

## Tools

[ToolsView](../Luchina/Features/Tools/ToolsView.swift) opens from Now while the plan is locked. `Tool.all` is the registry. Define a tool as a static `Tool` value in the file of its screen, then add one line to the registry. The value supplies the labels, the hardware check and the screen. The list hides a tool if its hardware check fails. A tool must not read the private plan. A [boundary test](../scripts/tests/test_tools.py) checks the source files in `Tools/`. When the app enters the background, Now returns to its first screen. Keep the state that must continue, such as a running timer, outside the screen of the tool.

[SignalLight](../Luchina/Features/Tools/SignalLight.swift) owns the device light. It accepts a steady signal or a repeating list of timed pulses, so another tool can supply its own pulses. [LightView](../Luchina/Features/Tools/LightView.swift) only starts and stops a signal. The timing follows ITU-R M.1677-1: a dash lasts three dots, one dot separates flashes and seven dots separate repeats. SOS is one group without letter gaps. A dot lasts 250 ms, thus a cycle lasts 7.5 seconds and the light flashes at most twice per second.

[ShelterTimer](../Luchina/Features/Tools/ShelterTimer.swift) holds the time since a nuclear explosion as elapsed time plus one reading of the device clocks. While the iPhone runs, only its monotonic clock adds time. Thus a change of the clock or the time zone has no effect. A new boot session resets that clock, so the timer then adds the difference of the wall clock and asks the user to check the explosion time. The app records a new reading each time it becomes active, enters the background or receives a clock change. If the clock changes after the last reading and the iPhone then restarts, the app cannot detect the error. The elapsed time never decreases. The value is in `UserDefaults`, outside the private plan. It contains no location or household data.

[ShelterGuide](../Luchina/Features/Tools/ShelterGuide.swift) holds the card text in the two guide languages with a source for each step. The limits of 24 and 48 hours in `ShelterPeriod` come from these sources. The app does not calculate a dose. The end of a period only asks the user to check official instructions. Two optional local notifications use the same generic message. If notifications are not available, the timer and the card still work. [ShelterReview.json](../Luchina/Resources/ShelterReview.json) records the models and findings for one exact content, identified by a digest. The digest covers the card, the sources, the period limits and the interface text in all languages. The Tools screen always shows the timer. A test fails if the digest does not match or if `open` still names a difference, so finish the check before the merge. Complete the [content review](SPECIFICATION.md#medical-content-review) before you change the card.

[PowerCut](../Luchina/Features/Tools/PowerCut.swift) holds the start of the power cut and the answers of the user. It uses the same clock readings as the shelter timer, but it selects the longer possible time. After a restart or a clock change of more than two minutes, the result stays doubtful until the user confirms the start time. A tool lists in `Tool.guides` the guides that link to it. [GuideView](../Luchina/Features/KnowledgeView.swift) shows this link in the first step. A test compares the limits with the values of these guides. `Tool.terms` holds other words for the search field of the list.

A screen that uses the light applies `managesLight`. It turns the light off when the user leaves the screen or the app enters the background. The Urgent sheet does not stop it. Auto-Lock is off while the light is on, because a locked iPhone would stop the signal. Therefore `managesLight` locks the private plan when the light starts. The private tabs then return to the locked screen, and the tool stays open. A device error stops the signal and shows a message. If Control Center or iOS turns off the steady light, the control also turns off. Light control needs no camera permission.

The calculations of the other tools are in Rust, one module for each tool. Each function returns no value for input outside its limits. The screens show this as an error and not as zero.

| Tool | Core module | Method and limits |
| --- | --- | --- |
| [Morse code](../Luchina/Features/Tools/MorseView.swift) | [morse](../Core/src/morse.rs) | Encodes the characters of ITU-R M.1677-1. An unsupported character blocks the signal and appears on the screen. A unit lasts 250 ms, the same as in SOS. Thus the speed is about five words per minute. |
| [Link check](../Luchina/Features/Tools/LinkView.swift) | [inspector](../Core/src/inspector.rs) | Reads an address as a browser does: backslashes, `@`, percent codes, full-width letters, numbers in octal or hexadecimal form and punycode. It finds the registrable domain with the Public Suffix List and compares letters with the Unicode confusables. It reads at most 16 KB and 10 links. It never returns a result that says that a link is safe. |
| [Pressure](../Luchina/Features/Tools/PressureView.swift) | [pressure](../Core/src/pressure.rs) | Compares the first and last recorded readings if at least 10 minutes separate them. A difference below 1 hPa is not a clear change. The altitude uses the International Standard Atmosphere. |
| [Height and slope](../Luchina/Features/Tools/MeasureView.swift) | [measure](../Core/src/measure.rs) | Uses the horizontal distance and two angles up to 80°. The range combines an error of 5% in the distance and 1° in each angle. |
| [Water in a container](../Luchina/Features/Tools/ContainerView.swift) | [container](../Core/src/container.rs) | Uses sizes from 1 cm to 1000 cm and the height of the water. See [Water in a container](#water-in-a-container). |
| [Official warnings](../Luchina/Features/Alerts/AlertsView.swift) | [alerts](../Core/src/alerts.rs) | Reads the feed and applies changes, cancellations and the period of validity. See [Public sources](PUBLIC_SOURCES.md). |
| [Distance to a storm](../Luchina/Features/Tools/StormView.swift) | [storm](../Core/src/storm.rs) | Uses 343 m/s for a delay of up to 120 seconds. |
| [Fridge without power](../Luchina/Features/Tools/FridgeView.swift) | [fridge](../Core/src/fridge.rs) | Uses 4 hours for a fridge, 48 hours for a full freezer and 24 hours for a half full freezer, with closed doors. An open door, an unknown answer or a doubtful start time gives no time left. |
| [Collected water](../Luchina/Features/Tools/WaterCollectionView.swift) | [collection](../Core/src/collection.rs) | Gives a range for a roof, a rectangular container, an upright cylinder or a bath, and whole days for a number of people. See [Collected water](#collected-water). |
| [Sun, Moon and stars](../Luchina/Features/Tools/SkyView.swift) | [sky](../Core/src/sky.rs) | Uses Astronomy Engine and 68 stars. Each function accepts the years 1900 to 2099. |
| [Departure time for a walk](../Luchina/Features/Tools/DepartureView.swift) | [departure](../Core/src/departure.rs) | Accepts up to 100 km and 10,000 m of ascent and descent in one direction. See below for the method. |
| [Unit converter](../Luchina/Features/Tools/UnitsView.swift) | [units](../Core/src/units.rs) | Uses the exact definitions. The factors in Foundation are rounded and change the sixth digit of some results. |
| [Water treatment](../Luchina/Features/Tools/WaterView.swift) | [water](../Core/src/water.rs) | Uses the CDC and EPA tables for 1 to 30 litres and gives no dose for an unknown or different concentration. See the [sources and rules](WATER.md). |
| [Backpack weight](../Luchina/Features/Tools/PackView.swift), [cooking fuel](../Luchina/Features/Tools/CookingFuelView.swift), [evacuation by car](../Luchina/Features/Tools/CarFuelView.swift), [firewood and heating](../Luchina/Features/Tools/HeatingView.swift), [wind chill and heat](../Luchina/Features/Tools/FeltTemperatureView.swift), [water for washing and toilet](../Luchina/Features/Tools/HygieneWaterView.swift), [solar panel](../Luchina/Features/Tools/SolarView.swift) | [pack](../Core/src/pack.rs), [fuel](../Core/src/fuel.rs), [drive](../Core/src/drive.rs), [heating](../Core/src/heating.rs), [weather](../Core/src/weather.rs), [hygiene](../Core/src/hygiene.rs), [solar](../Core/src/solar.rs) | See [Household calculators](CALCULATORS.md) for the sources, the limits and the assumptions. |

[SignalSound](../Luchina/Features/Tools/SignalSound.swift) repeats a generated sound through the iPhone speaker for the [whistle](../Luchina/Features/Tools/WhistleView.swift) and Morse code. The playback audio category ignores silent mode. The sound does not start, or stops, when another audio output is connected, because a loud signal in headphones can damage hearing. The message tells the user to unplug the headphones or to turn off Bluetooth. The app does not select the speaker itself, because iOS permits that only in an audio category that can record. An interruption stops the sound. Only the user can start it again. After the signal stops, the app restores the default audio category for guide speech. Morse code uses the pulses of `SignalLight` for the light and the volume of the sound, so both have the same timing.

[CompassSensor](../Luchina/Features/Tools/CompassView.swift) shows true north if Core Location supplies it and magnetic north if not. The magnetic heading needs no permission. The screen asks for location access because coordinates and true north need it. It never changes the current country. [PressureLog](../Luchina/Features/Tools/PressureView.swift) keeps at most one reading for each 10 minutes of the last 24 hours in the app preferences. The altimeter needs motion access. The tilt sensor does not.

A tool applies `runsWhileVisible` to stop its hardware and `keepsAwake` to hold off Auto-Lock while a signal, a sensor or a storm timer runs. `keepsAwake` also locks the private plan, as `managesLight` does. The Urgent sheet covers the stop button, so it stops the sound. A light signal continues. If the light or the sound of Morse code fails, the other output continues and the screen shows the problem.

The sky tool sends the limits of the local day to Rust. Swift calculates them in the time zone of the place, so a day with a change of the clock has 23 or 25 hours. Rust returns every sunrise and sunset in this interval. Polar day and polar night are separate states without times. The next event after a polar period has a date. Coordinates do not give a time zone without a map of the zones. Thus the user selects the zone, and the screen shows a warning if its offset differs from the solar time by more than 3.5 hours.

The departure tool gives a range for the time of a walk. The short end is the distance at the selected pace and 1 minute for each 10 m of ascent. This is the rule of [Mountaineering Scotland](https://www.mountaineering.scot/safety-and-skills/essential-skills/navigation/planning-and-following-a-route). The long end uses 20 minutes for each 100 m of ascent and 15 minutes for each 100 m of descent from the [New Zealand Mountain Safety Council](https://www.mountainsafety.org.nz/assets/230419.MSC.One-pager-infosheets-navigation.pdf). It also uses one third more time for the distance. That margin is our decision and has no source. The latest departure and the time to turn back use the long end, and Rust rounds them down to 5 minutes. An empty height stays unknown through UniFFI, and the screen tells the user that the result does not include it. The daylight of a day starts at its first sunrise and can end after midnight. If the Sun stays up for more than a day, the tool gives no departure time for sunset. The screen asks for the location only after the user selects the sunset at their position. A walking route on the map opens the tool with its distance, but a route to a private meeting point does not.

[StarsView](../Luchina/Features/Tools/StarsView.swift) gives the direction of north from an object that is visible at this time: the shadow of the Sun, Polaris, the Moon, or the brightest planet or star at a useful height. Polaris needs a darker sky than the brightest stars. In daylight, at least about half of the Moon must be lit, because a crescent is hard to see and close to the Sun. For a selected time, a warning tells the user not to use the direction now. The chart follows the compass only if the direction is from true north, its accuracy is 20° or better, and the chart shows the current place and time. In all other cases, the screen gives the reason, and the user selects the direction. In the dark, the screen opens with a red display. The user can turn it off.

[engine.rs](../Core/src/sky/engine.rs) declares the C functions of the library by hand, so the build needs no binding generator and no separate compiler setting for the simulator. `cc` compiles the file in [Core/vendor/astronomy](../Core/vendor/astronomy) for each target. The library does not check coordinates, so [sky.rs](../Core/src/sky.rs) rejects invalid coordinates and dates before the first call. The core does not declare the functions that change global tables or can stop the process.

[Phrasebook](../Luchina/Features/Tools/Phrasebook.swift) reads one file for each language. [PhraseSpeaker](../Luchina/Features/Tools/PhrasebookView.swift) uses the playback audio category while it speaks and then restores the default category. See [Phrasebook](PHRASEBOOK.md) for the files and the review.

The link check compares a domain with the hosts of the emergency and support sources in [Regions.json](../Luchina/Resources/Regions.json). It ignores the probe hosts of the network check. [DomainRegistry](../Luchina/Data/DomainRegistry.swift) can ask the registry of a domain for its registration date (RDAP). The server comes from the bundled file [RegistryServers.json](../Luchina/Resources/RegistryServers.json). The request starts only after a tap on a screen that shows the domain and the server. See [ADR 0003](adr/0003-feature-decisions.md#tools-timing-and-language).

[NoticeReader](../Luchina/Features/Tools/NoticeView.swift) keeps one photo and its text in memory. [NoticeRecognition](../Luchina/Data/NoticeRecognition.swift) reads the photo with Vision, and [NoticeFacts](../Luchina/Data/NoticeFacts.swift) finds the dates, times, phone numbers and addresses. See [Notices and signs](NOTICES.md).

The CPR rhythm also turns off Auto-Lock. A lock at the start could close the card during CPR, because an editor below it closes. Therefore the app covers the private screens when the rhythm starts and locks the plan when the card closes. A call sends the app to the background, which locks the plan and rebuilds all screens. The app then opens the same step of the guide and keeps its timer. The user must start the rhythm again. Only `KeepAwake` changes Auto-Lock. It keeps Auto-Lock off until the light, the rhythm and all tools stop. Thus the rhythm in the Urgent sheet continues if a tool below it stops, and the tool continues if the rhythm stops.

The audio session can block its thread for many seconds. Therefore the rhythm, the whistle and Morse code do all audio work on `SoundActor`, one background queue that keeps the order of starts and stops. The visible beat starts at once. If the sound does not start in one second, the card says that there is no sound. A stop cancels a start that is not complete, so no sound follows.

### Collected water

[WaterCollectionView](../Luchina/Features/Tools/WaterCollectionView.swift) opens from Tools and from one step of each guide in `guideSteps`. It needs no open plan and no network. The user enters the number of people and the daily rate. The tool does not read these values from the plan, because a tool must not read the private plan. The result does not change the supplies or the readiness estimate.

- **Rain** — The maximum is 1 litre for 1 mm of rain on 1 m² of horizontal area. The range is 75% to 90% of the maximum. This is the [typical system efficiency](https://www.energy.gov/cmei/femp/rainwater-harvesting-systems-technology-review) of the U.S. Department of Energy. It includes the first flush. The screen tells the user that a light shower or a simple barrel can give less.
- **Container** — The range assumes an error of 1 cm in each inside dimension. This is an assumption and not a sourced value.
- **Bath** — The low value uses an ellipse and the high value uses a rectangle. The screen calls the result an approximation.
- **Days** — The core divides the volume by the total daily use and rounds down. The screen shows a value below one day as less than 1.

An empty field gives no result. Zero rainfall or zero depth gives a known zero. A change of units clears the sizes and the daily rate, because the same digits then have a different meaning. The measurement system of the format region selects US or metric units at the start.

The guides tell the user not to drink water from a rain barrel. Therefore the first warning has no exception. The US CDC lists rainwater as a possible emergency source after treatment. The screen shows this difference near the end, with its conditions. It gives no treatment quantity and opens the guide “Make water safer”.
### Water in a container

[ContainerView](../Luchina/Features/Tools/ContainerView.swift) opens from Now → Tools with a locked plan, and from the water part of Supplies. The user selects a box, an upright cylinder, a cylinder on its side, or a round container with different diameters at its ends. The shapes on the side and with two diameters are separate, because the level of the water in them is not proportional to the volume. The user must select the water level. The app does not assume a full container.

[container.rs](../Core/src/container.rs) calculates the full volume and the water. The user selects the possible error of each size. The range has the smallest and the largest volume that such errors can give. The core rounds to two significant digits of the estimate, the low end down and the high end up. A size outside 1 cm to 1000 cm, or a water level above the container, gives no result. The range does not contain the walls, the handles and the rounded edges, because the app does not know them. The screen tells the user that the real volume can be below the low end, and to use a printed volume if the container has one.

[ContainerCamera](../Luchina/Features/Tools/ContainerCamera.swift) measures a size as the distance between two points that the user puts on the container. For a height, the app uses only the vertical part of this distance, because a line along a curved or slanted wall is longer. ARKit finds the surface in the middle of the screen. LiDAR is not necessary. If the iPhone has it, ARKit also uses the shape of the room. Apple publishes no accuracy for this method, so the app shows none. After a camera measurement, the possible error is at least 3 cm. This value is an assumption of the app, and the screen tells the user how to check it. The user confirms each size. Poor tracking blocks a new point. An interruption removes the points of the current size and keeps the confirmed sizes. The screen keeps no image. It does not turn off Auto-Lock, because `keepsAwake` locks the plan and would close the tool in Supplies. `ContainerDraft` keeps the sizes in memory until the app ends, so they stay after the iPhone locks and the screens are built again. They are not part of the plan.

[WaterSaver](../Luchina/Features/WaterSaver.swift) is outside `Tools/`, because it writes to the plan. It asks to unlock the plan only when the user saves. It suggests the low end of the range, and the user must select the use of the water. Drinking water becomes a batch in Water. Water for other uses becomes a batch in Other, which has no part in the supply estimate. The app does not check the water or the container. The tool links to the guides about containers, stored water and uses of water.

## Build boundaries

[project.yml](../project.yml) defines the app and test targets. [build-core.sh](../scripts/build-core.sh) produces Swift bindings and a static XCFramework with ARM64 device and simulator slices. Keep both outputs together under `.build/`. Regenerate them after a Rust change. Regenerate the tracked Xcode project with XcodeGen after a file list or settings change. See [Verification](TESTING.md).

## Planned boundaries

These interfaces describe work after the 0.6 family exchange. No backup service exists in this build.

| Boundary | Design rule |
| --- | --- |
| SwiftUI and iOS adapters | Keep authentication, protected storage, user permission, location, Bluetooth, messaging, speech, notifications and energy observations in Swift. Keep the five native tabs. |
| Rust and UniFFI | Move independently testable domain rules into Rust as they appear. Split domain, readiness, family, events, sync, network, regions, content, search and FFI into workspace crates only as each gains real behavior. Keep the ABI small and typed. |
| Protected data | Separate household records, event log and private attachments from public packages, maps, indexes, model files and preferences. Never put secrets in the package catalog. |
| Device recovery | Extend local file recovery to trusted family devices. Keep the last durable plan if authentication, validation or storage fails. Test recovery without the source device. |

The [family exchange](#family-exchange) sends the whole plan to each trusted iPhone. Access for a group and shared stock movements need a new event schema. Never require background discovery or a relay for the local workflow.
