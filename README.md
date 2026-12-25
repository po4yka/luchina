# Luchina

Luchina is an offline preparedness app for families who use an iPhone with iOS 27.3. You can start the app without an account, a server, or a content download.

## First use

Select a language and a region, then tap **Continue**. The app offers English and Russian. You can select any region in the system list or keep **Worldwide**. The app does not detect your location. To change either setting, open **Now → Settings** and tap **Save**. You can do this while the family plan is locked.

All regions have the same planning tools and general guides. The selected region affects formats, the currency for new cash entries and optional local information. Russia and Georgia have an additional emergency guide. Other regions show no emergency number. When you travel, check the selected region before you use local information.

## Documentation

- [Product scope](docs/PRODUCT.md) describes the main tasks and prototype limits.
- [Architecture](docs/ARCHITECTURE.md) describes component boundaries, state and data flow.
- [Interface design](DESIGN.md) defines the native iPhone controls and accessibility rules.
- [Languages and regions](docs/LOCALIZATION.md) lists the regional sources and the steps to add support.
- [Security and privacy](docs/SECURITY.md) explains the storage and disclosure risks.
- [Verification](docs/TESTING.md) separates automated checks from simulator and device checks.

## Build on a Mac with Apple silicon

Install Xcode 27.3 with the iOS 27.3 SDK and simulator runtime, XcodeGen 2.49.1, and rustup. `rust-toolchain.toml` specifies the Rust version. `Core/Cargo.lock` pins UniFFI and its transitive dependencies. Cargo needs network access on the first run unless its cache contains all required dependencies.

Run these commands from the repository root. If your Mac has `build-gate`, use `build-gate -- ./scripts/build-core.sh` for the second command.

```sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
./scripts/build-core.sh
xcodegen generate
open Luchina.xcodeproj
```

Select the **Luchina** scheme in Xcode. To run the app on a physical iPhone, select your signing team. The device must have a passcode to protect personal data. If system authentication is unavailable, you can still read the action cards and check the network.

Rebuild the core after you change the Rust code. The build script writes the Swift bindings and a static XCFramework for the iPhone and the ARM64 simulator to `.build/`. Run `xcodegen generate` again after you add, remove, or move files or change the project settings in `project.yml`.

## Run checks

You can test the Rust core on Linux or macOS without Xcode or an iPhone.

```sh
cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast
```

Use Python 3.9 or later to check the [project skills](docs/skills.md) with `./scripts/verify-skills.py`. This check works offline.

On a Mac, run `./scripts/check.sh` or `build-gate -- ./scripts/check.sh` to check the core and the app. The script verifies the skills and tests the verifier first. It then checks Rust formatting, runs Clippy and the core tests, builds the device and simulator libraries, generates the Xcode project, and runs the app tests with Swift Testing.

The default destination is an iPhone 18 Pro Max simulator with iOS 27.3. Set the `DESTINATION` environment variable to select a different simulator.

## Current features

- **Now** — Select one of five modes to change the suggested next action. The app reads the battery level from the device and saves your status only after you confirm it.
- **Family** — Record your city, household members and pets, meeting points, check-in times, and a contact in another region. Specify what to do if someone misses a check-in. The log contains only your own updates. The app opens the system SMS composer with no recipient selected. The message includes your status and location in plain text. The app does not verify delivery.
- **Supplies** — Enter one estimate per category and your daily consumption rates. You can enter quantities with up to three decimal places. An expiration date limits the estimate to the number of calendar days through that date, inclusive. For medicines, enter the number of days the supply will last for the entire household. The app does not calculate doses. It shows the overall estimate once you complete all five categories. Review consumption rates and the medicine estimate when your household changes.
- **Map** — View an offline diagram of the meeting points you entered and a list of landmarks. The diagram has no road map. Do not use it for navigation.
- **Guides** — Search the built-in guides or have the device read them aloud. Speech needs a voice for the selected language. You can open **Urgent** during setup. Never make a test call to an emergency number.
- **Network** — Start a check manually. If the network path permits, the app sends HTTPS `HEAD` requests to the [two sites for your region](docs/LOCALIZATION.md). The sites can see your IP address. The responses cannot establish the cause of a restriction or the physical location of a server. You report whether voice calls work.

## Data storage and limitations

`Core/src/lib.rs` calculates how long supplies will last and interprets network checks. The app uses SwiftUI and Observation for the interface. Swift code handles storage and access to system APIs.

The app stores the language and region in local preferences outside the protected plan. SwiftData stores one encrypted snapshot of the family plan and supplies in a local SQLite database. The app uses CryptoKit for AES-GCM encryption. The key stays in the device keychain and requires user presence. The app locks the private section when it enters the background. Cloud sync is off, and the app excludes the data directory from backups.

**Keep a separate copy of your family plan.** The prototype cannot recover the encryption key. If you remove the device passcode, you can lose access to your data. The storage tests use a temporary database to check encryption. Keychain access, locking, SMS, offline operation, and power consumption still require tests on a physical iPhone.

The prototype does not yet support signed synchronization, QR or Bluetooth transfers, medicine package scanning, reminders, printing, map packages, separate DNS and captive portal checks, a content library, or AI models. Medical cards require expert review and are not included. Storage and data exchange have not undergone an external audit.
