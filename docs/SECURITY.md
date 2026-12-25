# Security and privacy

The private plan can contain a city, contact details, meeting coordinates, check-in history and supplies. The design limits exposure on a locked phone and protects the saved payload against disclosure or modification. It depends on iOS and the device passcode.

## What stays on the phone

| Data | Storage and lifetime |
| --- | --- |
| Languages, formats, home and current country, travel favorites and home zone | App preferences under `appLocale`. Available before authentication. These choices can reveal travel preferences. The private directory's backup exclusion does not cover these preferences. |
| Household | One versioned JSON snapshot including balances and the optional international contact number, sealed with AES-GCM in the SwiftData row `EncryptedPlan.payload`. The database is in `Application Support/Private/Plan.store`. |
| Encryption key | A random 256-bit symmetric key. The Keychain item uses the app bundle identifier as its service and `plan.v1` as its account. Access requires user presence and `kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly`. |
| Mode and network results | In memory. The app discards results when the selected language or region changes. |

[Vault](../Luchina/Data/Vault.swift) creates the private directory with complete file protection, excludes it from backup and disables CloudKit for the store. Encryption covers the payload. File names, size, database structure and modification times can still reveal information. The [privacy manifest](../Luchina/Resources/PrivacyInfo.xcprivacy) declares access to the app's own preferences.

## Access and failure

- The app requests device owner authentication before it opens the store. It can create a key only if the store is empty and the item is absent.
- An empty store produces a new plan. Multiple rows, a missing key for an existing row, an authentication failure, damaged ciphertext or an incompatible payload prevent access. Never replace unreadable data with an empty plan.
- A manual lock or background transition drops session references to the plan and key. The privacy cover limits exposure while inactive. These controls do not prevent screenshots of an unlocked screen or guarantee memory erasure.
- **Keep a separate copy of the plan.** There is no key recovery, remote copy or restore flow. Removing the passcode or losing the phone can make the plan inaccessible.

See [versioned local data](ARCHITECTURE.md#versioned-local-data) before upgrading or moving a plan. Reading a 0.1 plan does not rewrite it. A successful save changes the format.

## What can leave the phone

- A user starts the [network check](../Luchina/Features/NetworkView.swift). The [selected sites](LOCALIZATION.md) can observe the IP address and request metadata. The app sends HTTPS `HEAD` requests without household values, uses ephemeral sessions, disables cookie acceptance and refuses redirects. The request timeout is five seconds and the resource timeout is seven seconds per site.
- A source link opens an external site. A call link hands a number to iOS. The app does not dispatch help.
- The system message composer receives a plain text status, an optional place and a timestamp. The user selects the recipient and confirms sending. The message can remain in Messages and on the recipient's devices. The plan's encryption does not cover those copies.
- Reading a guide aloud can reveal it to people nearby. The app does not read the private plan through this action.

The design assumes an uncompromised operating system. It cannot protect a plan from someone who can authenticate as the device owner. The prototype has no independent security audit. Check Keychain behavior and lifecycle transitions on a physical device before release. Follow [Verification](TESTING.md) and use only synthetic records.
