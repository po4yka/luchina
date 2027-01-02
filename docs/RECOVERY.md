# Recovery, documents, belongings and the medical card

This page specifies how a person gets the plan back after the loss of an iPhone, how the app stores documents and the record of belongings, and how the medical card stays apart from the plan. [Security and privacy](SECURITY.md) covers the plan itself and [Family exchange](ARCHITECTURE.md#family-exchange) covers trust and transport.

## Recovery with a family iPhone

The owner makes a recovery code and writes it on paper. The app seals a copy of the plan with a key from this code. A trusted family iPhone, the helper, keeps the sealed copy. After a loss, the owner meets the helper, makes trust between the new iPhone and the helper in person, gets the copy and enters the code.

Two separate things are necessary: the sealed copy, which only the helper has, and the code, which only the owner has. The helper must also select the new iPhone and confirm that the person is present.

### Threats

| Threat | Protection | What remains |
| --- | --- | --- |
| The family iPhone is stolen, and the thief can unlock it | It has only the sealed copy. The code has 128 random bits, so nobody can guess it. The code is never sent, and the family iPhone never shows a field for it on a kept copy. | The thief sees the name of the owner, the date and the size of the copy. |
| The owner removed the family iPhone, or its user became hostile | It gets no later copy. The earlier copy stays closed without the code. | The earlier copy stays there. If that person also knows the code, they can read that copy. A new code protects only later copies. |
| The lost iPhone is in the hands of a finder | The plan needs the device authentication. The family removes the lost iPhone. The kept copy stays after this removal. | Before the removal, a person who can unlock the lost iPhone can read the plan and replace the kept copy with another one. |
| Somebody finds the paper with the code | The code opens nothing without a copy. The helper gives a copy only to an iPhone that it trusts, after a confirmation. | A person who has the paper and also convinces the helper gets the plan. The helper must look at the person, not only at the iPhone. |
| A wrong helper, or a copy of another person | The new iPhone shows the name, the helper and the date. The code does not open a copy of another owner. | None for the plan. The user must find the correct helper. |
| A hostile iPhone sends a copy that nobody asked for | An iPhone keeps copies only for the iPhones that its user selected. The end of the trust also ends this selection. It accepts a returned copy only while the recovery screen waits for it. The limits for size apply before the transfer. | A selected iPhone can use up to the size limit for one copy. |
| The copy is damaged or changed | The signed offer contains the size and the SHA-256 value. AES-GCM authenticates the plan and each document when the code opens the copy. A damaged transfer never replaces an earlier copy. | A copy that the owner's iPhone made incorrectly fails only at recovery. The app opens each copy once before it sends it. |
| The copy is old | The date of the copy is inside the authenticated data. The new iPhone shows it before the plan is replaced. A helper refuses a copy that is older than the one it has. The new iPhone keeps one returned copy from each helper, so a wrong or old copy does not remove the correct one. | Changes after that date are lost. The app cannot know how many. |
| The connection breaks | The new part continues at the last complete position while both apps stay open. A lock starts the transfer again. Nothing changes before the complete copy is checked. | A large copy over Bluetooth can take many minutes. |
| The helper deleted the copy | The owner sees only the date of the last confirmed copy. | The owner gets no message. Ask the helper, and use more than one helper. |
| The recovery fails or stops | The code, the complete copy and the documents are checked first. One transaction then replaces the plan, its documents and its photos. An error, such as full storage, cancels the complete transaction. | None. The earlier plan stays. |

### Decision

| Option | Result |
| --- | --- |
| The helper keeps the copy and the key | Rejected. A stolen family iPhone opens the plan. |
| The helper keeps a copy sealed with a password that the owner selects | Rejected. A thief can try passwords without a limit. CryptoKit has no slow password function. |
| Several helpers keep parts of the key | Rejected. CryptoKit has no secret sharing, and a family with two iPhones cannot use it. |
| The helper keeps a sealed copy and the owner keeps a random code on paper | Selected. It needs both parts, and it uses only random bytes, HKDF and AES-GCM from CryptoKit. |

The owner can lose the code together with the iPhone. Then nobody can open the copy, and the app says this before it makes a code. Keep the paper away from the iPhone and do not give it to the helper.

### Format

- The code has 16 random bytes, shown as eight groups of four hexadecimal digits. Case, spaces and hyphens have no effect. HKDF-SHA256 with the text `Luchina.recovery.1` makes the 256-bit key.
- The copy is a [backup file](#backup-files). It never contains the code, the keys of the exchange, the trusted iPhones or the copies of other people.
- The plan of the owner stores the code, so that a later copy opens with the same paper. A person who can unlock the plan can show the code.
- The helper stores the copy in its private database. The record in its plan has the name, the dates, the size and the SHA-256 value.

### Transfer

The copy uses the live connection between trusted iPhones. Each control packet starts with `LUC1` and has the Ed25519 signature of its sender, the sender and the recipient. A part starts with `LUC2` and has the ID of the copy, the position and at most 60,000 bytes. Noise encrypts all packets.

1. The sender offers a copy with its purpose, name, date, size and SHA-256 value.
2. The receiver refuses it or asks for the part at a position. After each part it asks for the next one.
3. The receiver checks the size and the SHA-256 value, saves the copy in one transaction and confirms it. Only this confirmation makes the sender show the copy as stored.

The helper can also save the closed copy as a file, for example if the connection does not work. The restore screen of the new iPhone opens this file with the same code.

If the helper deletes a copy that waits to go back, the transfer stops.

An event queue is not used, because a copy can be larger than the complete plan.

After the recovery the new iPhone has the member of the lost iPhone, and the lost device record is marked as replaced. The trust stays with each iPhone whose person is a member of the recovered plan. The others need a new invitation. All other family iPhones must remove the lost iPhone and trust the new one.

## Documents

A document has a type, a name, an optional person or pet, an optional renewal date and a PDF. Types are identity, insurance, prescription, authorization, child, pet and other. The app converts a scan or a photo to a PDF. This removes the location and the other metadata of the photo. An imported PDF stays as it is and can contain metadata.

### Storage

The plan has only the record of a document. The PDF is in a separate row of the same database, sealed with AES-GCM and its own random key. The key is in the record, thus in the sealed plan. One transaction saves the plan and adds or deletes the rows, so a record without a file and a file without a record cannot occur.

This decision follows a measurement on 26 December 2026 with a release build on a Mac, SwiftData on disk and random data. It shows the time for one save of the plan.

| Documents | PDF data inside the plan | Separate rows |
| ---: | ---: | ---: |
| 0 MB | 0.6 ms | 0.5 ms |
| 1 MB | 4.5 ms | 0.7 ms |
| 10 MB | 77 ms | 0.7 ms |
| 50 MB | 384 ms | 0.6 ms |

The app saves the plan for each status, message and receipt, so data inside the plan is not acceptable. The times on an iPhone are not measured.

| Value | Limit |
| --- | --- |
| One document | 20 MiB |
| All documents | 100 MiB and 200 records |
| Plan without documents | 16 MiB |

Version 13 of the snapshot adds optional [readings](NOTICES.md#documents-and-recordings) and saved map places. A plan without these fields keeps its earlier format. A reading is part of the encrypted document record. It counts towards the 16 MiB plan limit. The separate PDF has its own size limit. The private search reads the record only while the plan is open. Removing a document also removes its reading. Saved places are part of plan backups and sealed recovery copies.

A document with a renewal date is in the review list from 60 days before this date. The optional reminder uses the same date, and its text names no document.

### Exposure

- The private folder is outside device backups and has complete file protection. The app puts nothing into Spotlight, writes no log about a document and covers the screens in the app switcher.
- Sharing from the list starts with an empty selection, and sharing from an open document starts with that document. The user selects the documents and confirms a list. The app then writes the selected PDF files to its temporary folder for the share sheet. The files there are not encrypted. The app deletes them after the share sheet closes, when the plan locks and when the app starts. The recipient keeps a copy.
- The family exchange never sends documents. A recovery copy contains them only if the user turns this on.

## Belongings for insurance

The record has rooms with general photos and things with a name, photos, a serial number, a purchase date, a price, photos of the receipt and a note. Only the name is necessary. [Belongings.swift](../Luchina/Data/Belongings.swift) contains the rules.

- A missing price stays missing. The app shows a sum for each currency and the number of things without a price. It does not convert currencies.
- The app reads text from a photo and suggests serial numbers. A number goes into the form only after the user confirms it.
- A room can have a plan from a LiDAR scan or a drawing. The scan is optional. The app keeps the plan of the room with the household, thus each feature uses the same room. Photos and lists work on each iPhone. The user can delete the plan in the form of the room. A family copy always has the room plans of the household.
- After an event, the user adds new photos and selects a condition for each thing: unknown, undamaged, damaged or lost. The two sides of the comparison show the photos from before and after the event. The app does not judge damage, estimate a value or promise that an insurer accepts the record.
- If the user deletes the comparison, the new photos, the conditions and the damage notes go. The record from before the event stays.

### Photos

The app makes a JPEG with at most 1800 pixels on the longer side. The new file has no location and no other metadata. The app keeps the date from the original photo as a separate value, if there is one. It shows this date as "taken" and the date of the import as "added". It cannot check these dates.

Each photo is a sealed row with its own key, as for a [document](#storage). The plan opens without the photos. A screen opens a photo when it is visible.

| Value | Limit |
| --- | --- |
| One photo | 500 KiB |
| All photos | 150 MiB and 500 photos |
| Photos of one type for one room or thing | 12 |
| Rooms and things | 100 and 1000 |

The screen shows the number of photos and the storage in use.

### Copies and the PDF

- The record is not in iPhone backups. A backup file from the app includes the record and all photos. A recovery copy includes them only if the user turns this on. The family exchange does not send them.
- A restore replaces the record. The restore screen shows a warning if this iPhone has one.
- After the first entry, the app recommends a copy outside the home and shows the backup screen. This message goes away when the user closes it and does not come back.
- For the PDF, the user selects the rooms, things and types of data. Receipts and notes are off at first. The user sees the PDF before the share button. The PDF has the dates of the photos and the date of creation. It is not encrypted, and the screen says this. An unreadable photo stops the export.

## Backup files

Version 2 of the file has the text `Luchina.backup.2` and a line break, the length of the sealed plan as 4 bytes, the sealed plan the sealed documents and the sealed photos of belongings, in the order of the plan. The header and the length are authenticated with the plan. Each file has its own tag and its size is in the plan, so a shortened, extended or changed file is refused. The app still reads version 1, which has no documents.

Each file backup has its own random recovery key. The key has the same format as the recovery code: 16 random bytes, shown as eight groups of four hexadecimal digits. Case, spaces, line breaks and hyphens have no effect. HKDF-SHA256 with the text `Luchina.export.1` makes the 256-bit key of the file. The text is different from the text of a family copy, so the restore screen can find which of the two it opened. A file backup never changes the family recovery code of the iPhone.

Earlier file backups have a Base64 key with 44 characters. The app continues to open them. The last `=`, spaces, line breaks and hyphens are not necessary in these keys. An earlier build cannot open a file with a new key.

**Copy the key** puts the complete key on the clipboard of this iPhone for 10 minutes. The clipboard does not send it to other devices. The app locks when it goes to the background, and an export that is not saved is then lost. Save the file before you leave the app to paste the key. After the save, the key stays on the screen until the user selects **Done** or leaves the screen. The key text itself cannot be selected, because the system action can copy only a part of it.

### Check without a replacement

The backup screen has two separate actions. **Choose a file to check** compares a file with the current plan and never changes the plan. **Choose and verify file** is the first step of a replacement. The check also opens from the tools.

- The check reads the complete file, opens the plan with the key and authenticates each document and photo. It does not keep the opened files in memory.
- The result shows the state date of the copy, the format of the file, the format of the plan and the number of records for each category: the same, only on this iPhone, only in the copy, older in the copy or different. "Older" appears only for records that have their own date: meeting points, supplies, batches and checklists. All fields without their own category are compared together as other data of the plan.
- The comparison ignores the identity of the iPhones, the restore date and the revision number, because a restore always changes them. It also ignores the closed advice about a copy of the belongings.
- After a successful check, the app keeps the date and the SHA-256 value of the encrypted file in the app preferences. An export keeps the SHA-256 value of the saved file in the same way. The readiness check shows the file as checked only if the two values are equal. A check of another file does not replace the record of a checked newest file.
- A file from an earlier app version or from another iPhone has no saved value. The app then says that it cannot confirm that the file is the newest one.
- The readiness check reads the saved dates again each time it opens, because a check changes no observed data.
- A lock, a cancellation or an exit from the screen discards the result and records nothing. An incorrect key or a damaged file also records nothing.
- The check proves that this file opens now with this key. It does not prove that the file stays available.

## QR code on paper

The A4 plan and the wallet card can have a QR code. It is off at first. It contains readable text with only the selected contacts, the phone numbers of the selected members and the selected meeting points. The screen shows this text before the print. A phone without the app can read it, so it protects nothing. The text has at most 600 bytes, because a camera must read the code from a wallet card. If the text is longer, the last lines stay out and the screen says this. Coordinates are off at first on paper and in the code.

## Medical card

The medical card is for a helper who does not know the user. It is off at first. It is not a part of the plan: the app stores it as a separate file, and nothing copies data between the two.

- Before the user turns it on, the app says that anyone who holds the unlocked iPhone can read it in Luchina without Face ID or the passcode. A preview shows the public view.
- To read the card needs no authentication. To change it or turn it off needs the device authentication if the iPhone has a passcode. Unsaved text is deleted when the app goes to the background.
- The app shows only the text that the user typed, with a label for each field. It adds no advice, no dose and no check of the content.
- The app cannot show the card on the lock screen of the iPhone. The screen recommends the Medical ID of the Health app, which can do this.
- The file has complete file protection and is outside device backups. It is not encrypted with the key of the plan. It is not in backup files or recovery copies.
- To turn off the card deletes the file. The app keeps no copy. If the app cannot read the file, the editor says that the card is damaged and lets the user delete it.

## Open checks

Two physical iPhones are necessary for a transfer over Bluetooth and Wi-Fi, a broken connection, the document camera, photos of belongings with the camera, printing, the file protection of a locked iPhone and the time of a large copy. No independent person reviewed this design or its implementation.
