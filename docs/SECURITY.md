# Security and privacy

The private plan can contain package photos, medicine names, schedules, a city, names, phone numbers, languages, time zones, contact details, meeting coordinates, check-in history and supplies. The design limits exposure on a locked phone and protects the saved payload against disclosure or modification. It depends on iOS and the device passcode.

## What stays on the phone

| Data | Storage and lifetime |
| --- | --- |
| Languages, formats, home and current country, travel favorites and home zone | App preferences under `appLocale`. Available before authentication. These choices can reveal travel preferences. The private directory's backup exclusion does not cover these preferences. |
| Household | One versioned JSON snapshot including members, contacts, reports, messages, the [home plan](HOME_PLAN.md#storage-and-privacy), device IDs, trusted iPhones, the private keys of the exchange and balances, sealed with AES-GCM in the SwiftData row `EncryptedPlan.payload`. The database is in `Application Support/Private/Plan.store`. |
| Documents, photos of belongings, family copies and the medical card | See [Recovery, documents, belongings and the medical card](RECOVERY.md). |
| Recorded tracks | One file for each track in `Application Support/Private/Tracks`, excluded from backups. [TrackStore](../Luchina/Data/Tracks.swift) seals each group of points with HPKE (X25519, HKDF-SHA256, ChaCha20-Poly1305). The private key comes from the key of the plan, so a track opens only after the plan. While the plan is locked, a recording has only the public key and can write but not read. The files have the protection `completeUnlessOpen`: on a locked iPhone, the app can write to the file that is open, but cannot open a closed track. The protection of the other private files does not change. The file name is a random ID. The file size and its dates are visible in the folder and can show the length and the time of a recording. A family exchange, a plan backup and the logs do not contain tracks. |
| State of a recording and the voice choice | App preferences `trackRecording` (the random ID of a track, only during a recording) and `guidanceSilent`. They contain no position. |
| Encryption key | A random 256-bit symmetric key. The Keychain item uses the app bundle identifier as its service and `plan.v1` as its account. Access requires user presence and `kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly`. |
| Shelter timer | The time since the explosion, clock readings and the reminder choice are in the app preferences under `shelterTimer`. They are available before authentication and can enter a device backup. They contain no household data or location. The user deletes them with Stop the timer. |
| Fridge without power | The start and end of the power cut, clock readings and the answers about the doors and the freezer are in the app preferences under `powerCut`. They are available before authentication and can enter a device backup. They contain no household data or location. The user deletes them with Clear the entry. |
| Timers on the lock screen | The user starts a timer in the fridge or the departure tool. iOS keeps its times and texts and shows them on the locked iPhone. They contain no data of the plan |
| Communication tools | The encrypted plan on this iPhone holds the drafts, logs, radio schedule and equipment worksheet. The devices do not exchange this data. Backups and family copies exclude it. Restoring a plan removes it. |
| Contact alarms | iOS keeps up to 20 alarm times and a generic text outside the plan. A person who sees an alarm learns the contact time, but no name, method or group. The switch is in the app preferences under `contactAlarms`. The alarms are off until the user turns them on. |
| Battery and service reports | Charge history, external batteries and reports about calls, SMS and cards are in protected files outside the plan and backups. They are available before authentication. See [storage](CONNECTIVITY.md#storage). |
| Packages | Public files in `Application Support/Packages`, outside backups. They are readable after the first unlock of the iPhone, also with a locked plan. The IDs can reveal a selected country or book. The signed description of a removed package stays, so an older version cannot replace it. The permission for mobile data is in the app preferences. |
| Backup record | The date of the last saved backup file, the date of the last successful check and the SHA-256 values of these two encrypted files are in the app preferences. They are available before authentication and can enter a device backup. They contain no data of the plan and no key. A person who has the encrypted file can find that this iPhone saved or checked it. |
| Mode and network results | In memory. The app discards results when the selected language or region changes. |

[Vault](../Luchina/Data/Vault.swift) creates the private directory with complete file protection, excludes it from backup and disables CloudKit for the store. Encryption covers the payload. File names, size, database structure and modification times can still reveal information. The [privacy manifest](../Luchina/Resources/PrivacyInfo.xcprivacy) declares access to the app's own preferences, the free space, which the packages screen shows and checks before a download, the time since boot, which the shelter timer uses to measure elapsed time, and the size of files in the app container, which the book library reads.

## Access and failure

- The app requests device owner authentication before it opens the store. It can create a key only if the store is empty and the item is absent.
- An empty store produces a new plan. Multiple rows, a missing key for an existing row, an authentication failure, damaged ciphertext or an incompatible payload prevent access. Never replace unreadable data with an empty plan.
- A manual lock or background transition drops session references to the plan and key. The privacy cover limits exposure while inactive. It has its own window above dialogs, menus and system sheets, and it does not close them. These controls do not prevent screenshots of an unlocked screen or guarantee memory erasure.
- **Keep a separate copy of the plan.** There is no recovery of the device key. An exported file and its separate key can restore a saved plan on a new installation. Removing the passcode or losing the phone can make the plan inaccessible.

See [versioned local data](ARCHITECTURE.md#versioned-local-data) before upgrading or moving a plan. Reading a plan of an earlier version does not rewrite it. A successful save changes the format.

### Simulator test isolation

Only a Debug simulator build accepts `-isolatedInventoryTests`. That mode uses an empty in-memory SwiftData container and a temporary key for the life of the test app process. Lock drops the session. Unlock reads a new context in the same test container. This mode cannot open the private database or read the device key. It does not schedule reminders. Device builds and Release builds exclude the test store. These tests do not verify device authentication. With `-trustedPeer`, the test store starts with a synthetic trusted iPhone. With `-sampleRooms`, it starts with two synthetic rooms. With `-simulateCodes <file>`, a Debug simulator build writes the text of its QR codes to that file and can read it as the camera of a second simulator. Use only synthetic data with it.

## Medicine labels

The camera permission prompt follows a scan request. The system photo picker supplies only the selected image. The app does not save a camera capture to Photos. A selected original stays in the user’s library. An image that is available only in cloud storage may be unavailable offline. Use a local image, the camera or manual entry.

The app reads codes and text locally. It never opens a scanned URL or sends label content to a product service. Vision can make errors. Confirm each value against the source. Only explicitly retained, resized images enter the encrypted plan. Visible details in a photo can still identify a person. Images and personal notes are excluded from shopping lists, messages and notification text.

## Supply labels

The iPhone reads the photo of a supply package without internet. The app does not save the photo or the text. The barcode, the name and the quantity stay in the encrypted plan only if the user turns on the switch for that barcode. They are also in an encrypted backup and in a sealed copy of the plan. The user can remove each barcode in Supplies → Items and history → Saved barcodes. The app does not open a link from a code. In a Debug simulator build, `-labelStandIn` gives the path of a synthetic label, because the simulator has no camera.

## Family records

A member record can contain the data of another person. Ask that person before you enter it. The choice to share a location is off by default. It is only a note for a later version. The app does not request a location for it and stores no position of a member.

Member and device IDs are random. They contain no name, phone number or hardware identifier. They are not keys and give no access. The user of this iPhone enters some reports about other people. The app cannot verify them. A report from a trusted iPhone has a checked signature. This proves the iPhone, not the person who held it. An acknowledgement or a plan confirmation is only a local record. It does not show delivery.

## Family exchange

The [protocol](ARCHITECTURE.md#family-exchange) has no server. The app sends data only to an iPhone that the user trusted in person, and only after the user sends a status, a message, the plan or a [recovery copy](RECOVERY.md).

| Threat | Protection | What remains |
| --- | --- | --- |
| A stranger near the family records Bluetooth or Wi-Fi | Noise encrypts each connection with temporary keys. The app uses no name, no ID and no fixed value of the device in its advertisement. A bundle of codes is sealed for one iPhone. | The stranger can see that some iPhone uses Luchina, the time and the amount of data. An observer who later gets the keys of the receiving iPhone can open recorded codes and recognize the calling iPhone in a recorded connection. |
| A stranger sends data or repeats recorded data | Unknown devices get no answer. Each event has a signature, a recipient and a counter. A repeated event changes nothing. | The stranger can disturb the radio and stop the delivery. The sender then sees Failed or no receipt. |
| Damaged or very large data | The app checks the size before it reads the data, then the signature, then each value. A rejected event leaves the plan unchanged. | A new version of the event schema needs an app update on both iPhones. |
| Another person shows a false invitation | The app adds a device only from the camera, shows the names and asks for a confirmation. | The app cannot recognize a person. The user must see the code on the screen of the correct person. |
| A trusted iPhone is lost, or its user becomes hostile | Remove the iPhone on each family iPhone. New data does not go to it and its data is refused. What waited for it is deleted from the queue and does not go out after a new trust. Its user cannot send the own status of another person, change stored reports or replace the plan without a decision. | It keeps the plan, the reports and the messages that it already received. Until the removal it can send false reports about itself, and reports about others with the source that it states, such as a phone call. The details show the iPhone that sent the report. If the finder can unlock the plan, change the meeting points and contact times. |
| A trusted iPhone sends a false history of its plan | The app takes the history of another plan only when the user saves a part of that plan. Equal content changes nothing. The same version ID with different content is a conflict. | The app cannot check which earlier plans the sender names. After the user saves such a plan, the app does not offer a plan that the sender named as replaced. |
| A person can open this iPhone and its plan | Device authentication, the encrypted plan and the lock in the background | A person with the passcode can read the plan and send as its owner. |
| A copy of a backup | A backup has no keys and no trusted iPhones. | It has the reports that arrived before the backup. |

A receipt proves that the trusted iPhone stored the event. It does not prove that a person read it. The app shows Sent when iOS accepted the data for an open connection.

The keys exist only inside the encrypted snapshot and in memory while the plan is open. Locking the plan stops the search, closes the connections and hides the messages. iOS asks for the camera, Bluetooth and local network only after the user taps Scan a code, Connect nearby or Send. After a refusal, the other radio, the codes and SMS continue to work.

[Relay, local sharing and large files](SHARING.md#threat-model) has the threat model of the carrier, the storage of received files and the public server for books.

The exchange uses CryptoKit and the `snow` library. No independent person reviewed this protocol or its implementation. Get such a review before you rely on it against a capable attacker.

## Location and motion

The container tool uses the camera and the motion sensors only while its camera screen is open. It asks for the camera after the user taps Measure with the camera. It keeps no image and no map of the room. Only the amount that the user confirms goes into the encrypted plan.

The compass and the sky tool use the location only while their screens are open. They keep the position in memory and do not save or send it. The sky tool does not save the coordinates that the user enters. A user can also add a location to their own status. This needs a choice in the member record and a tap for each status. The app reads the location once and saves the coordinates, accuracy and time in the encrypted plan. They go to the iPhone or the SMS that the user selects for this status. A switch on the send screen can keep them out. If the user withdraws the consent, the app removes the location from each status that has no receipt. It cannot delete a copy that another iPhone, a carrier or Messages already has. A carrier cannot read its copy and deletes it when it meets this iPhone. The recipient can measure the distance from their own position. This position stays in memory, and the app does not send it. The mark of a family position on the map goes away when the plan locks. The app does not use a location to select a country. The pressure tool saves readings with their times in the app preferences. It ignores readings older than 24 hours and deletes them when it saves the next one. They contain no position, but they show when the tool was open. They are outside the encrypted plan and a device backup can include them. The user can delete them on the screen. The height and slope tool saves nothing. If the user refuses a permission, the magnetic compass and all the other tools still work.

The [map](MAPS.md) reads the location once after a tap and keeps it in memory. The app refuses each network request of the map library. During a [guidance](MAPS.md#guidance) or a [recording](MAPS.md#tracks), the app reads the location again and again until the user ends it, also while the iPhone is locked. iOS shows its sign for the use of the position. The app has only the permission While Using the App. It saves only the points of a recorded track. The user can delete each track. After a lock, the line and the list of tracks are not in memory. If the iPhone locks during a way back or a guidance to a meeting point, this way stays in memory until the user ends it, because the voice needs it. The screen does not show it before the plan is open. A lock with the button or the quick close ends it. Spoken directions can tell other persons near the user where the user goes. The panel has a button that turns them off.

The app starts the microphone only when the user taps **Speak** or **Record**. The [spoken announcements](SPEECH.md#spoken-announcements) tool saves the audio and text locally for playback and transcription. The Record button starts a recording of up to 10 minutes. Import does not need the microphone. Each recording has a random identifier. The directory is excluded from backups and the files use complete iOS file protection. Anyone who can use the unlocked iPhone can open these recordings, even when the family plan is locked. The user can delete each recording with its text. The app does not upload the sound or text.

The Speak button stops the recording after one minute at most. The sound is only in memory. The app deletes it after it writes the text, and when the user leaves the screen or the app. See [Speech input](SPEECH.md#recording). The whistle and Morse code use an audio category that can only play sound.

## Another person picks up the phone

An aggressor can take the phone while the reader has a guide about violence open, or soon after. The author of such a guide marks it as [discreet](GUIDES.md#discreet-guides).

| Threat | Protection | What remains |
| --- | --- | --- |
| Someone sees a search, including an empty result | Quick close is available with a query and in the digital collection with discreet guides. The app clears the query on background entry. | The keyboard, operating system and monitoring software are outside this protection. |
| The person opens the app after the reader left it | The app closes a discreet guide in the background and does not keep its place. It shows the start screen. The app switcher shows the privacy cover. | The app itself, its name and the list of guides stay visible. The person can find the same guide in the list. |
| The person comes near while the guide is open | A nonempty search, the violence collection and each discreet guide have Quick close. It needs one tap and no confirmation. It removes the guide, the search text and the open plan from the screen. | The person can see the screen before the tap. A screenshot or a screen recording keeps the text. |
| People nearby hear the guide | The app asks before it reads a step aloud. Quick close stops speech. | VoiceOver reads the screen without this question. |
| The person looks for calls | Each discreet step warns about call history. Digital guides also warn about browser history and microphones. | The app cannot remove a call from the history. Other devices with the same Apple Account and the bill of the operator can also show it. |
| The person looks in the search of the iPhone, Siri or Shortcuts | The app does not give the names of discreet guides to the system. See [the rules](EXPERIENCE.md#guides-in-the-search-of-the-iphone-and-in-siri). | The other guides show that the app is on the iPhone. The iPhone can keep the text that the reader typed in its search. |
| The person looks at the browser | None. A source link opens only after a tap. | The browser can keep the page in its history. |

This mode does not hide the app and does not remove all traces. It gives no protection against a person who watches the phone with other software or who can unlock it and read other apps.

## User-controlled backups and reminders

Only the unlocked private plan can create or restore a file. The file includes personal history, contact details, coordinates, the home plan, inventory, purchases, cabinet records and saved label photos. A new random key protects each export. Record the key separately before saving the file. A clipboard, a screenshot or a shared password manager can expose it. Anyone who obtains the file and key can read that snapshot. Losing the key prevents recovery. File providers may sync the encrypted file outside this phone. Use local storage for an offline exercise.

A [check](RECOVERY.md#check-without-a-replacement) compares a file with the plan and never writes to the plan. Its result has only counts, dates and format numbers, and only the unlocked plan shows it. Review the summary before replacement. The file can contain older data. The app does not prove recency or who created a file. A confirmed restore replaces all current private records, including newer entries. Keep a separate copy first. Recovery cannot overwrite a store that failed to open. Test on a fresh destination. See [the format and limits](ARCHITECTURE.md#reminders-and-recovery).

The local reminder preference is outside the plan. iOS can see the schedule and a generic message. Timing can reveal a review or expiry date. Names, places, quantities, balances and medicine data stay out of notification text.

## What can leave the phone

- A user starts the [network check](CONNECTIVITY.md#requests). The sites can see the IP address, the time and the connection parameters, but no household value.
- The [link check](ARCHITECTURE.md#tools) reads a link on the iPhone and does not open it. The text is only in memory. If the user taps **Ask the registry**, the app sends one request to the registry of the domain. The registry and the network can see the IP address, the time and the domain, but not the full link or a household value. The request has no cookies, follows no redirect to another host and accepts an answer of up to 256 KB. The app does not save the answer.
- A user checks for [packages](PACKAGES.md) or starts a download. The server can observe the IP address, the selected package and the time. The app sends no household values and no cookies. The app installs only files that a trusted key signed. The key list is empty now, so the app cannot start a request.
- A user allows a [public source](PUBLIC_SOURCES.md) and taps to update it. For official warnings, this is the Finnish Meteorological Institute at `alerts.fmi.fi`. The host and the network can see the IP address and the time. The request is for all of Finland and has no position, household value or cookie. It contains the version tag and the date of the last saved list, which can show the host that the same iPhone asked before. There is no request before consent or after the user turns it off. The saved warnings are outside the encrypted plan, with file protection and without a backup.
- A [book](BOOKS.md#untrusted-content) cannot use the network. The app shows its links as plain text and does not save the pages or the search text.
- A [question](ANSWERS.md#rules-for-a-generated-text) and a [translation](TRANSLATION.md#limits) stay on the iPhone. The app can keep translations with a saved document or recording. A language model gets no record of the plan. Text in a book is data for the model, and the app removes each sentence that no passage supports. iOS downloads the languages for a translation after its own question.
- A [notice](NOTICES.md#privacy) stays in memory unless the user saves it in Documents. An incoming share uses a temporary inbox outside the plan. An outgoing share can include the selected text or the original PDF.
- The shopping list preview contains unpurchased item names and amounts. Share sends this plain text to the system share sheet. The recipient can keep a copy. Prices and storage places are omitted.
- A source link opens an external site. A call link hands a number to iOS. The app does not dispatch help.
- A status, a message or the plan goes to one trusted iPhone after the user sends it. The recipient keeps a copy. See [Family exchange](#family-exchange).
- For a brief connection, the app saves each attempt before it shows Messages. Only the selected draft text goes to Messages. The recipient note stays private. The user selects the actual recipient and confirms the send. Cancellation returns one draft to the queue. A failure stays in the log. An interruption requires a manual check. The original draft can differ from the text the user edits in Messages. A submitted message has no confirmed delivery. The app never sends or retries in the background.
- The system message composer receives a plain text status, an optional place, optional coordinates with their accuracy and time, and a timestamp. The user selects the recipient and confirms sending. The message can remain in Messages and on the recipient's devices. The plan's encryption does not cover those copies.
- The user can print or share a PDF of the family plan or a contact card. The card includes selected radio times and message rules. Neither PDF contains the logs or queue. The user selects the contacts, points, times and numbers and sees the final document first. The file and the paper are not encrypted. Anyone who gets them can read them. The share sheet writes a copy to the temporary folder of the app. The app deletes the files in this folder when the plan locks and when the app starts. A printer, a print service or the target app can keep a copy. The PDF contains no supplies, medicines, reports or city.
- The user can print or share a separate PDF of the [home plan](HOME_PLAN.md#storage-and-privacy). It shows the rooms and, if the user selects them, the ways out, shutoffs, notes and the name of the meeting point. The same limits apply to the file and the paper.
- Reading a guide aloud can reveal it to people nearby. The app asks first if the guide is discreet. The app does not read the private plan through this action.

The design assumes an uncompromised operating system. It cannot protect a plan from someone who can authenticate as the device owner. The prototype has no independent security audit. Check Keychain behavior and lifecycle transitions on a physical device before release. Follow [Verification](TESTING.md) and use only synthetic records.
