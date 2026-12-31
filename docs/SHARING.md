# Relay, local sharing and large files

This document describes four functions that work between iPhones without internet and without a server.

| Function | Data | With whom | Code |
| --- | --- | --- | --- |
| Relay | Statuses and messages of the family | One trusted iPhone carries them to another trusted iPhone | [relay.rs](../Core/src/relay.rs), [Relay.swift](../Luchina/Data/Relay.swift), [CarrierView](../Luchina/Features/Exchange/CarrierView.swift) |
| Share nearby | Books with a permission, and bulletins | Each iPhone with Luchina on the same local network | [BookSharing](../Luchina/Features/Sharing/BookSharing.swift), [SharingView](../Luchina/Features/Sharing/SharingView.swift) |
| Large files | One file that the user selects | One trusted iPhone | [FileTransfer](../Luchina/Features/Sharing/FileTransfer.swift), [FilesView](../Luchina/Features/Sharing/FilesView.swift) |
| Bulletins | Short public texts with a signature | As a file or with Share nearby | [Bulletin](../Luchina/Data/Bulletin.swift), [BulletinsView](../Luchina/Features/Sharing/BulletinsView.swift) |

## Relay

The [family exchange](ARCHITECTURE.md#family-exchange) needs a meeting of the two iPhones. With the relay, a third person can carry the waiting messages.

### Rules

1. The carrier is an iPhone that the sender trusts, and that trusts the recipient. There are no strangers, no public feed and no search in the background.
2. The user of the carrier must turn on Carry messages for trusted iPhones. It is off by default.
3. The sender selects the carrier for the messages that wait for one recipient. The app never selects a carrier.
4. An envelope makes one step. The carrier takes an envelope only from its origin and gives it only to its recipient, so it cannot go from carrier to carrier. A longer chain would need a counter that a carrier can change, and it would show the family connections to more people.
5. The live connection of the exchange moves the envelopes. QR codes do not contain envelopes for other iPhones.

### Envelope

The clear part is `LUV1`, a random ID, a tag, a lock and an end time. The other part is sealed with HPKE (RFC 9180, X25519, SHA-256, ChaCha20-Poly1305) for the recipient. The seal also covers the clear part, so the recipient refuses an envelope with any change.

| Field | Purpose |
| --- | --- |
| ID | A random UUID. It finds repeats. |
| Tag | The first 16 bytes of HMAC-SHA256 over the ID and the recipient. Only the origin and the recipient can calculate the key, which HKDF derives from their X25519 keys. The recipient finds its envelopes by the tag. |
| Lock | The SHA-256 hash of a random proof in the sealed part. The recipient sends the proof to the carrier, so only the recipient can end the delivery. |
| End time | 72 hours after the start, rounded down to a full hour. |

The sealed part is the letter `LUY1`. It contains the same ID, the sender, the recipient, the same end time, the proof and the packets. The sender signs it with Ed25519. The app then fills it with zeros to 1, 2, 4, 8, 16, 32 or 64 KiB. The packets are the signed receipt and the signed events of the family exchange with their usual counters. Therefore the same event through a carrier and through a direct connection has one effect, and each protection of the exchange also applies here. The letter is the new schema with the end time. `LUE1` did not change.

A plan does not go through a carrier. It can be larger than an envelope, and its recipient must decide about it.

### Messages with the carrier

Each message starts with `LUM1` and goes through the Noise connection.

| Message | Direction | Effect |
| --- | --- | --- |
| Live | Origin to carrier | Names all envelopes that are still wanted. The carrier deletes the others of this origin. |
| Held | Carrier to origin | Names the envelopes that the carrier has or delivered. The origin then sends the missing ones, each one once for each connection. An accepted envelope stays at the carrier until the envelope that replaces it is in this list. |
| Give, Refused | Origin to carrier, carrier to origin | The carrier stores the envelope or states the reason: not wanted, full or expired. |
| Offer | Carrier to each trusted iPhone | IDs and tags of the envelopes from other origins |
| Fetch, Deliver | Recipient to carrier, carrier to recipient | One delivery of an envelope for each connection |
| Done | Recipient to carrier | The proof. The carrier deletes the sealed part and keeps the ID until the end time. The recipient does not send it if it refused an event or has no space, so the carrier can deliver the envelope again. |

After the delivery, the recipient makes an envelope for the same carrier. It contains only the receipt. Messages go to a carrier only after a choice of the user. The sender gets the receipt when it meets the carrier again. If the plan of the recipient is almost full, it reads only the receipt in an envelope.

### States

| Text | What this iPhone knows |
| --- | --- |
| Saved, not sent | The message is in the encrypted plan of the sender. |
| Waiting to meet the carrier | The sealed envelope is ready. No carrier has it. |
| Given to the carrier | The carrier confirmed that it has the envelope. This is not a delivery. |
| Received | A receipt with the signature of the recipient arrived. The carrier cannot make it. |

The app also shows a refusal, the end of the time, and an envelope that the carrier no longer has. The message then stays in the queue and can go directly or with another carrier.

### Limits

| Value | Limit |
| --- | --- |
| Life of an envelope | 72 hours. The carrier and the recipient also refuse an end time more than 96 hours in the future. |
| Deletion | At the end time while the exchange runs. A locked plan cannot change, so an old envelope goes at the next unlock. |
| Steps | One carrier |
| Clear content | 64 KiB. More messages need another envelope after the receipt. |
| Envelopes from one iPhone | 16 envelopes and 256 KiB |
| All envelopes on one carrier | 64 envelopes and 1 MiB. A replacement needs space beside the earlier envelope. If the carrier is full, the earlier one stays, and the replacement waits until space is free. |

### Threat model

| Person | What this person can learn or do | Protection and remaining risk |
| --- | --- | --- |
| Carrier | Learns who gave the envelope, its padded size, the time and, at the delivery, who took it. It can guess the recipient earlier if the family is small. | It cannot read the text, the type or the number of messages. The tag shows no recipient to it. |
| Carrier that lies | Says that it has an envelope and deletes it, delays it, repeats it or changes it. | It can only stop the delivery. A change breaks the seal, a repeat has a known counter, and a late envelope is refused. A receipt needs the key of the recipient. |
| Other trusted iPhone | Sees IDs and tags in the offer, thus the number of envelopes. | The tags are random for it. It cannot delete an envelope without the proof. It can ask for the sealed bytes, but it cannot open them. |
| Trusted iPhone that sends too much | Fills its own part of the storage. | The limits for one iPhone keep space for the others. The last 2 MiB of the plan stay free for the user. |
| Person near the iPhones | Sees that some iPhone uses Luchina, the time and the amount of data. | Noise encrypts all messages. This risk also exists without the relay. |
| Finder of a lost iPhone that carried | Has sealed bytes for other people. | They need the key of the recipient. Remove the iPhone, so that no iPhone connects to it. |
| Finder of a lost recipient iPhone | Can read an envelope that a carrier delivers. | Remove the iPhone on the iPhone of the sender. The next meeting takes the envelope from the carrier. A carrier that did not remove the lost iPhone can deliver before that meeting, so each family member must remove it. |
| Trusted person who writes a letter with another name | Can seal any bytes for the recipient. | The letter and each event need the signature of the named sender. |
| Person who later gets the keys of the recipient | Can open recorded envelopes. | HPKE has no forward secrecy for the recipient. The live connection has the same limit for its first message. |

The X25519 sealing key of an iPhone has three uses: codes, envelopes and the tags. HPKE and HKDF get a different text for each use, so a value of one use is not valid for another one. A separate key needs a new invitation for each family iPhone. No cryptographer reviewed this protocol.

## Private plan version 7

The optional field `relay` of the exchange contains the permission, the carried envelopes and the given envelopes. A version 5 or 6 plan opens without a change and without this field. A version 5 or 6 plan with this field is damaged. The next successful save writes the current version. A read failure never changes the stored row.

A backup and a family copy do not contain the envelopes. They depend on the keys of this iPhone, which a backup also does not contain, and they expire after 72 hours. The author still has each message in the queue.

## Share nearby

The user starts and stops the sharing. The screen shows that it is on, a random name, the list, the number of connections, and that each iPhone on the network can use it. The sharing stops when the app goes to the background, when the app sees a change of the Wi-Fi network, and when an offered book or bulletin changes or is removed. The app then shows the reason. An open plan is not necessary and the lock of the plan does not stop the sharing, because the server has no access to the plan.

- The app offers an installed book only if the signed manifest has `"redistribution": true`. A missing value means no. The receiving iPhone checks the same field, the signature, each size and each hash, and installs the book as a [download](PACKAGES.md#checks-and-installation).
- The Bonjour service is `_luchina-share._tcp` in the domain `local.`. Its name has five random characters and changes with each start. The list has only IDs, versions and sizes. Bonjour also publishes a host name. iOS makes it and it can contain the name of the iPhone, so the screen tells the user about it.
- The app sees another network by a lost connection or by another address of the router. If a network with the same address of the router replaces the first one without a lost connection, the app does not see it. The tests check the comparison of the addresses. Only an iPhone can show the reaction to a real change.
- The server accepts only an address in a subnet of the interface that the connection uses. It refuses point-to-point interfaces, which a VPN and mobile data use, also if their addresses are the same as in the home network. It closes other connections without an answer. The option `acceptLocalOnly` of iOS has the same purpose, but in the simulator it closes each local connection, so no test could check the server. The tests check the comparison of the addresses. No iPhone has tested a real VPN. Books do not use a direct connection between two iPhones, because LUC-080 asks for local Wi-Fi and the user must be able to know who can see the offer: the people in the network that the user joined. Without a router, two people can use large files or a drive.
- The connection has no encryption, because the data is public. A person on the network can see which books an iPhone copies. The signature protects the content.
- A request is `list` or a range of one file. The server makes a table of the permitted files at the start and never makes a path from a request. A range must be completely in the file and have at most 4 MiB. Each other request gets one refusal and ends the connection.
- The server gives data through 4 connections at the same time. A connection gets a place with its first readable request. Without a request, it ends after 15 seconds, and only 8 such connections can wait. The oldest one closes for a new one. A connection with a place ends after 60 seconds without a request. For books, a person on the same network can use all 4 places and thus stop the function for others. For a private file, this needs the key of the trusted iPhone. No data is at risk.
- An incomplete book is in the list with its size and a Remove button. Another start with the same offer continues it. An older version does not replace a newer incomplete one.

## Large files

The sender selects a file with the system dialog, also on a USB-C drive, and one trusted iPhone. The app calculates the SHA-256 hash and offers the name, the size and the hash. The other user taps Receive a file, sees the offer and accepts it.

- The service is `_luchina-file._tcp` with a random name for each start. Noise `IK` with the keys of the [trust](ARCHITECTURE.md#trust) protects the connection. Another iPhone gets no answer.
- The hash is the ID of the file. The received part stays after an interruption, the lock of the plan or a new start of the app. The sender selects the same file again, and the transfer continues after the last received byte. The app checks the complete hash at the end and deletes a file with an error.
- After a broken connection, the receiver shows it and searches again after one second. A new name of the same file has no effect. If the sender offers another file, the transfer ends and the received part stays. If the sender cannot read its file, its screen gives this reason. The receiver sees that the other iPhone does not offer the file now.
- The function works only with an open plan and in the foreground. The lock of the plan ends it.
- Received files are in `Application Support/Received`, outside the encrypted plan, because the plan has a limit of 16 MiB. They have complete file protection and are not in a backup. The names and the sizes are visible only with an open plan. The user saves a copy with the system dialog and then removes the file.
- The connection uses the local Wi-Fi network, and it can use a direct Wi-Fi connection of iOS without a router. No iPhone has tested the direct connection. [Wi-Fi Aware](#wi-fi-aware) is off.

### Wi-Fi Aware

Wi-Fi Aware connects two iPhones directly, but iOS must pair them first. It is off, because the signing team does not have the capability now. The owner wants it in the future. The code compiles and stays in [ShareChannel](../Luchina/Features/Sharing/ShareChannel.swift) and [FilesView](../Luchina/Features/Sharing/FilesView.swift). No person tested it, and a simulator cannot. The app hides the pairing while `Info.plist` has no Wi-Fi Aware service.

The [article from Apple](https://developer.apple.com/documentation/wifiaware/adopting-wi-fi-aware) requires the entitlement and the service. The pages that were read on 27 December 2026 do not say which accounts can use the capability or if Apple must approve it. The owner must check this in the developer account.

1. In the developer account, open the App ID of each configuration (release, `.debug`, `.beta` and `.rc`) and turn on Wi-Fi Aware. If the list does not show it, ask Apple Developer Support. Then create the provisioning profiles again.
2. Create `Luchina/Luchina.entitlements` with the array `com.apple.developer.wifi-aware` and the strings `Publish` and `Subscribe`. Set `CODE_SIGN_ENTITLEMENTS: Luchina/Luchina.entitlements` for the app in `project.yml`.
3. In `Luchina/Info.plist`, add the dictionary `WiFiAwareServices` with the key `_luchina-file._tcp`. Its value has two empty dictionaries, `Publishable` and `Subscribable`. Apple states that the framework ends the app if both keys are absent.
4. Run `xcodegen generate` and change the test `Wi-Fi Aware is off without its entitlement`.
5. On two iPhones, pair them in Large files. Turn off the router and send 5 GB with an interruption. Check that iOS shows the device names only during the pairing.

## Files and drives

The app has no driver. The system dialogs reach a USB-C drive that iOS can read. Save a copy writes a permitted book as a folder with `package.json` and `Files`. Add a book from a folder reads such a folder with all checks of a package and refuses a link in the place of a file. It follows a link in the place of a folder inside `Files`, for example on a drive that another person prepared. The signature and the hash still decide, so the app installs only the signed content.

## Bulletins

A bulletin is reference text. The screens say that it is not an urgent guide. It is not in Urgent, in the search or in notifications.

```json
{
  "format": 1,
  "id": "water.example",
  "version": 1,
  "title": { "en": "Title" },
  "text": { "en": "Text" },
  "published": "2026-12-27",
  "expires": "2027-01-05",
  "source": "Name of the source",
  "link": "https://example.com/"
}
```

The signature is Ed25519 over `Luchina bulletin 1`, one line feed and the exact bytes. The keys are the keys of the [packages](PACKAGES.md#create-a-key-and-sign). The different first line prevents the use of one signature for the other type. A title has at most 120 characters, a text 2000 characters and the life 366 days. The bulletin is valid until the end of its last day in UTC. A higher version replaces a lower one. The app keeps the highest signed version of each ID also after its removal, so an older text cannot come back. The app keeps 100 bulletins, shows an expired one with a warning and does not give it to other iPhones. The signature shows the publisher and not that the text is correct. The app accepts a future date of publication and shows it, because the clock of the iPhone can be wrong. This build has no production key, so it refuses each bulletin.

```sh
./scripts/package.sh sign-bulletin /Volumes/Keys/luchina-1.key bulletin.json signed.json
./scripts/package.sh verify-bulletin "public key" signed.json
```

## Tests

The Rust tests have three devices where the first and the last one never connect. A generated sequence contains late, repeated, reversed, changed and expired envelopes and a carrier that lies. `RelayTests` repeats these cases with the real keys and with three connected sessions. `SharingTests` checks paths, ranges, unknown requests, many connections, a wrong key, an interruption and a changed file. `FileTransferTests` sends a file between two sessions, breaks the connection and continues. Set `TEST_RUNNER_LARGE_FILE_MB=5000` to repeat it with 5 GB. This needs 10 GB of free space. Debug simulator builds accept `-simulateFile <path>` instead of the file dialog and `-secondPeer` for a second synthetic trusted iPhone.
