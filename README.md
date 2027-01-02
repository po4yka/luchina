# Luchina

Luchina is an offline preparedness app for families who use an iPhone with iOS 27.3. You can start the app without an account, a server, or a content download.

## First use

Select the interface language, current country and home country. Tap **Continue**. You can use English, Russian, German, French, Spanish, Italian, Polish, Ukrainian, Georgian, Romanian, Portuguese, Greek, Hungarian, Czech, Uzbek, Kazakh, Lithuanian, Latvian, Estonian, Swedish, Danish, Finnish, Slovenian, Armenian, Azerbaijani, Kyrgyz, Tajik or Turkmen and choose any region in the system list or **Worldwide**. Guides use the same language by default. The app does not detect your location. Open **Now → Settings** to change these choices, save travel destinations, select a guide language or format region and show home time. Tap **Save** to apply the draft.

All regions have the same planning tools and general guides. The current country determines the [local emergency profile](docs/COUNTRY_SUPPORT.md) and suggested currency for new cash. The development build bundles data for 39 countries. Other regions and Worldwide show no call target. Check the selected country after travel. Home and saved countries do not change emergency contacts.

## Documentation

- [Product specification](docs/SPECIFICATION.md) defines the international requirements and release criteria.
- [Development roadmap](docs/ROADMAP.md) sets the priorities from 0.2 through 2.0.
- [Country support](docs/COUNTRY_SUPPORT.md) records the regional evidence and remaining checks.
- [Product scope](docs/PRODUCT.md) describes the main tasks and prototype limits.
- [Architecture](docs/ARCHITECTURE.md) describes component boundaries, state and data flow.
- [Interface design](DESIGN.md) defines the native iPhone controls and accessibility rules.
- [Languages and regions](docs/LOCALIZATION.md) lists the regional sources and the steps to add support.
- [Security and privacy](docs/SECURITY.md) explains the storage and disclosure risks.
- [Dependencies](docs/DEPENDENCIES.md) selects libraries for planned features and explains the choice of license.
- [Guides](docs/GUIDES.md) explains the guide format, the content review and withdrawal.
- [Checklists](docs/CHECKLISTS.md) describes the ready-made checklists, the marks and the storage.
- [Packages](docs/PACKAGES.md) specifies the package format, downloads, signing and hosting.
- [Maps](docs/MAPS.md) describes the map packages, the places, the routes and their limits.
- [Books](docs/BOOKS.md) describes the library of reference books.
- [Home plan](docs/HOME_PLAN.md) describes the rooms, the ways out and the shared room layer.
- [Recovery](docs/RECOVERY.md) describes the recovery with a family iPhone, the documents, the record of belongings for insurance and the medical card.
- [Phrasebook](docs/PHRASEBOOK.md) lists the languages and explains the phrase selection and the checks.
- [Water treatment](docs/WATER.md) lists the sources, limits and rules of the water calculator.
- [Household calculators](docs/CALCULATORS.md) lists the sources, limits and assumptions of the calculators for backpacks, cooking fuel, car fuel, heating, wind chill and heat, hygiene water and solar panels.
- [Notices and signs](docs/NOTICES.md) describes how to read a photo, a scan or a PDF and find a place from a notice.
- [Verification](docs/TESTING.md) separates automated checks from simulator and device checks.

## Build on a Mac with Apple silicon

Install Xcode 27.3 with the iOS 27.3 SDK and simulator runtime, the Metal Toolchain (`xcodebuild -downloadComponent MetalToolchain`), XcodeGen 2.49.1, and rustup. `rust-toolchain.toml` specifies the Rust version. `Core/Cargo.lock` pins UniFFI and its transitive dependencies. Cargo needs network access on the first run unless its cache contains all required dependencies. XcodeGen also downloads the pinned CoreKiwix library (62 MB) on the first run and checks its SHA-256. Xcode downloads the map and route libraries.

Run these commands from the repository root. If your Mac has `build-gate`, use `build-gate -- ./scripts/build-core.sh` for the second command.

```sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
./scripts/build-core.sh
xcodegen generate
open Luchina.xcodeproj
```

Select the **Luchina** scheme in Xcode. To run the app on a physical iPhone, select your signing team. The device must have a passcode to protect personal data. If system authentication is unavailable, you can still read the action cards and check the network.

Each build type has its own app icon and bundle identifier, so you can install all of them on one iPhone.

| Build | Scheme | Icon | Bundle identifier |
| --- | --- | --- | --- |
| Debug | **Luchina** → Run | Blue blueprint | `io.github.po4yka.luchina.debug` |
| Beta | **Luchina Beta** → Run or Archive | Orange blueprint with a BETA label | `io.github.po4yka.luchina.beta` |
| RC | **Luchina RC** → Run or Archive | Purple blueprint with an RC label | `io.github.po4yka.luchina.rc` |
| Release | **Luchina** → Archive | App icon | `io.github.po4yka.luchina` |

Each installed build has its own family plan and encryption key. To move the plan to a different build, use Supplies → Backup and restore.

TestFlight needs a separate App Store Connect app record for each bundle identifier. Make the App Store archive with the **Luchina** scheme.

Rebuild the core after you change the Rust code. The build script writes the Swift bindings and a static XCFramework for the iPhone and the ARM64 simulator to `.build/`. Run `xcodegen generate` again after you add, remove, or move files or change the project settings in `project.yml`.

## Run checks

You can test the Rust core on Linux or macOS without Xcode or an iPhone.

```sh
cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast
```

Use Python 3.9 or later to check the [project skills](docs/skills.md) with `./scripts/verify-skills.py`. This check works offline. Run `python3 scripts/verify-regions.py` to validate the region catalog and translations.

On a Mac, run `./scripts/check.sh` or `build-gate -- ./scripts/check.sh` to check the core and the app. The script checks skills, translations, regional data and verifier tests first. It then checks Rust formatting, runs Clippy and the core tests, builds the device and simulator libraries, generates the Xcode project, and runs the app tests with Swift Testing.

The default destination is an iPhone 18 Pro Max simulator with iOS 27.3. Set the `DESTINATION` environment variable to select a different simulator.

## Current features

- **Now** — Select one of five modes to change the suggested next action. Buttons open the light, the compass and other functions that this iPhone has. The readiness check shows missing or old data. The satellite screen shows which satellite functions Apple lists for your countries and what to prepare before a trip. The earthquake check lists things in your rooms to look at and fix, from a room scan or from your answers. The simple view shows large rows for a status, a call, a meeting point and the urgent guides. A widget, a control and a Siri phrase open the same public functions. The search of the iPhone and Siri also open the guides, except the guides that have Quick close, for example about violence, threats, suicide and access to accounts. The app reads the battery level from the device and saves your status only after you confirm it.
- **Tools** — Open Now → Tools without unlocking the plan. Use a steady light or a repeating SOS light signal, a loud whistle, or your own text in Morse code. See the compass with your coordinates, the air pressure with its recorded change, and an estimated altitude. See sunrise, sunset, the remaining daylight and the Moon phase for your position or for coordinates that you enter. Find north with the Sun, the Moon or the stars. Estimate the time of a walk, the latest departure before sunset or a time that you enter, and the time to turn back. Estimate a height, a slope, the distance to a storm or the water in a container, and convert units. Estimate the [water](docs/ARCHITECTURE.md#collected-water) from rain on a roof, or in a bath or container, and the days that it lasts. Get a boiling time or a bleach dose for drinking water, with the sources. Show or play phrases in 31 languages. No person has checked the translations. The compass needs location access for coordinates, and the pressure tool needs motion access. The app hides a tool if the iPhone does not have the hardware. Use a timer and an instruction card for sheltering after a nuclear explosion. See the time limits for a closed fridge and freezer after a power cut. Show the fridge limit or the latest departure for a walk on the lock screen. The app never says that food is safe. Calculate the weight of each backpack, the days that cooking gas or firewood lasts, the fuel for an evacuation by car, wind chill and heat index, water for washing and the toilet, and the energy of a solar panel.
- **Family** — Record members with roles, languages, time zones and responsibilities, and pets, groups and trusted contacts. Set a primary, an alternate and an out-of-town meeting point. Agree on repeated contact times in one time zone and on the steps after a missed contact. Turn on an optional alarm at the contact times. It also sounds in silent mode. The app sets up to 20 alarms and renews them when you open the plan. Enter reports from family members and see their author, source, time and age. An old report changes to Unknown. Confirm the current plan version. Print or share an A4 plan or a wallet card after a preview, with an optional QR code. Draw a [home plan](docs/HOME_PLAN.md) of one floor on any iPhone, or scan the rooms with LiDAR. Mark two ways out of each room, the exits, a fire extinguisher and the shutoffs, and print the plan. The app does not calculate a route and does not call a way safe. The scan is not verified on a physical iPhone yet. Keep encrypted scans, PDF files and photos of documents with their renewal dates, and share only the ones that you select. Give a sealed copy of the plan to a trusted family iPhone and write the recovery code on paper. An entry notifies nobody until you send it. Open Family → Trusted iPhones to connect two iPhones in person with QR codes. Then send a status, a message or the plan without internet over Bluetooth, local Wi-Fi or QR codes. The app shows Received only after the other iPhone confirms it. Bluetooth between two physical iPhones is not verified yet. You can also prepare an SMS. You select the recipient and the language and confirm in the system composer. The SMS is plain text and the app cannot verify its delivery.
- **[Prepare for a trip](docs/TRAVEL.md)** — Open Now → Tools. Save destinations, select languages and check offline resources. Georgia is the pilot. New downloads need the owner to sign and publish the packages.
- **Read a notice** — Open Now → Tools → Read a notice. Take a photo, scan several pages or open a PDF or screenshots. For Georgian, Armenian, Greek or Hebrew images, install the OCR package and select the language. Check details against the original page or recording. Select a place on the offline map and show the address to a driver. Save a document or a favorite in the locked plan only if you need it. See [import and temporary copies](docs/NOTICES.md#documents-and-recordings).
- **Communication tools** — Open Family → Communication tools. Write a short update and save it for a brief connection. Select one draft, choose a recipient in Messages and confirm the send. Record attempts, replies, alerts and cancellations. Set radio times with a backup channel. Choose the contacts and times for a printable card. Estimate the runtime of communication equipment separately from other appliances. The battery screen also has a temporary calculator when the plan is locked.
- **Supplies** — Set your target and daily rates. Add batches of water, food and energy. Record use, disposal and storage places. Estimate the water in a canister, barrel, bucket or tank from its sizes and save the confirmed amount. Water for other uses does not count as drinking water. Check shopping suggestions, record purchases and add them to inventory after confirmation. Review expiry dates and enable optional local reminders. You can keep several cash balances. Only the selected one contributes to the estimate. No currency conversion occurs. You can enter quantities with up to three decimal places. An expiration date limits the estimate to the number of calendar days through that date, inclusive. For medicines, enter the number of days the supply will last for the entire household. The app does not calculate doses. It shows the overall estimate once you complete all five categories. Review consumption rates and the medicine estimate when your household changes.
- **Supply scanner** — Open Supplies → Scan package. The iPhone reads the barcode, the text and possible expiration dates without internet. Select each value to use it. The app asks about an ambiguous date and does not save the photo. It can remember the name and the quantity for a barcode, but never the date. It cannot read Georgian text in a photo.
- **Medicine cabinet** — Open Supplies → Medicine cabinet. Enter a package manually, scan it with the camera or choose a photo. Check each line against the package, select a field and confirm the copy. Keep a photo only if needed. Save the import, then save the record. Enter your own schedule and replenishment threshold. Power outage mode links to saved storage conditions after unlock. The app has no medicine database.
- **Map** — Open a downloaded area with streets and paths while the plan is locked. Search hospitals, pharmacies, water and other places, and see their distance and the data date. Search for a street or a house number, find a route on foot or by car, and follow it with spoken directions. The address search, the routes and the guidance need a map with address and road data. No published map has this data yet. Record a track, also with a locked iPhone, and go back along it. The app does not know about closed roads or danger. The meeting points show only while the plan is unlocked. The maps and the satellite images of 25 countries are available for download, without a road network for routes.
- **Books** — Open Now → Tools → Books to select a set of reference books for your storage limit and read them without internet. No book is available for download yet.
- **Medical card** — Open Settings → Medical card to enter data that a helper can read without authentication. The card is off at first and separate from the plan.
- **Guides** — Open [Browse guides](docs/GUIDES.md#browse-guides) to select a topic, place, person, stage or unavailable resource. Select **Evacuation, family and communication** in the menu to find guides for a family task. Use one search field to find guides, records of the unlocked plan, saved map places and pages of books without internet. Have the device read a guide aloud. Speech needs a voice for the selected language. You can open **Urgent** during setup. Never make a test call to an emergency number.
- **[Spoken announcements](docs/SPEECH.md#spoken-announcements)** — Open Tools. Select the language of the announcement or install TinyLID to detect it. With a local translator, you can read and save translated captions and replay each phrase. Record up to 10 minutes or import audio. With a speech package, read the text as the iPhone processes the audio. Play the recording to check the words and numbers. Audio and text are available even when the family plan is locked.
- **Network** — Start a check manually. The app sends at most five requests to the [reviewed sites](docs/CONNECTIVITY.md#hosts). The sites can see your IP address, and your network can see their names. The result cannot establish the cause of a restriction or the location of a server. You can report whether calls, SMS and card payments work.
- **Energy** — See the charge history, the estimated time left and a daily budget with your external batteries. iOS gives only an approximate battery level.

## Data storage and limitations

The modules in `Core/src` calculate how long supplies and the battery will last, and interpret network checks. The app uses SwiftUI and Observation for the interface. Swift code handles storage and access to system APIs.

Language, format, home and current countries, travel favorites and home zone are visible outside the protected plan. SwiftData stores one encrypted snapshot of the family plan and supplies in a local SQLite database. The app uses CryptoKit for AES-GCM encryption. The key stays in the device keychain and requires user presence. The app locks the private section when it enters the background. Cloud sync is off, and the app excludes the data directory from backups.

**Keep a separate copy of your family plan.** The app saves a plan in format 8. A plan with local communication records uses format 9. Earlier builds cannot open format 9. Backup files and family copies exclude these records. A restore removes them. To save a copy, open Supplies → Backup and restore. Keep the recovery key separate from the exported file. The encrypted file contains the cabinet, the selected photos and the documents. The limits are 16 MiB for the plan and 100 MiB for the documents. Restore replaces the entire private plan after confirmation. A 0.3 backup has no cabinet. Earlier versions cannot open it. Review old expiration dates if you changed time zones since entry. The prototype cannot recover a lost key or a lost recovery code. If you remove the device passcode, you can lose access to your data. The storage tests use a temporary database to check encryption. Keychain access, locking, SMS, offline operation, and power consumption still require tests on a physical iPhone.

Eighty-six signed packages are available for download: the maps and the satellite images of Armenia, Austria, Azerbaijan, Belarus, Belgium, Bulgaria, Croatia, Cyprus, Czechia, Denmark, Estonia, France, Georgia, Germany, Hungary, Italy, Kyrgyzstan, Latvia, Lithuania, Luxembourg, Malta, Moldova, the Netherlands, Poland, Romania, six parts of Russia (Central, North Caucasus, Northwest, South, Ural and Volga), Slovakia, Slovenia, Spain, Tajikistan, Turkmenistan, Ukraine and Uzbekistan, speech recognition for groups of languages, four language models and search by meaning. No other map, no road network for routes and no book is available yet. Settings → Offline packages shows this state. The answers to questions do not reach their targets. In the last measurement, the correct urgent guide was first for about 60% of the urgent questions, and the target is 95%. See [Answers](docs/ANSWERS.md#evaluation). Only the answers use the language model. The model did not run on an iPhone yet. Storage, recovery and data exchange have not undergone an external audit.

## License

Copyright (C) 2026 Nikita Pochaev

Luchina is free software. You can redistribute it and modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License or, at your option, any later version. Luchina is distributed without any warranty, including the implied warranties of merchantability and fitness for a particular purpose. See the [full license](LICENSE).

**Additional permission under section 7 of the GNU GPL version 3** — You may convey Luchina, or a work based on it, in object code form through the Apple App Store or TestFlight under the terms that Apple requires for that distribution, even if those terms conflict with the license. You must meet all other conditions of the license. In particular, make the complete Corresponding Source available to every recipient under the license without the Apple terms. This permission covers only the parts of Luchina whose copyright holders grant it. It does not cover third-party libraries or content.

Libraries, imported project skills and content from other authors keep their own licenses. Revisions published before this change remain available under the MIT License.
