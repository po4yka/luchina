# Verification

Use synthetic data, a dedicated simulator and temporary test keys. Do not place emergency calls or send messages. This page defines checks to run. It does not certify a release.

## Automated checks

Follow [Build on a Mac](../README.md) for the toolchain and first build. Run commands from the repository root. If `build-gate` is installed, prefix each top-level heavy run with `build-gate --` once. Run one heavy job at a time.

Run `python3 scripts/verify-regions.py` for regional resources, translations, call targets and guide consistency. The [CI workflow](../.github/workflows/check.yml) runs static checks and Rust tests on Linux and the integration script on an Xcode 27 runner.

For Rust changes, run the core tests without a simulator.

```sh
cargo fmt --manifest-path Core/Cargo.toml --check
cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast
```

For Swift changes with current bindings and project files, select an available iOS 27.3 simulator. Set `UDID` to its identifier.

```sh
xcrun simctl list devices available
export DESTINATION="platform=iOS Simulator,id=$UDID"
xcodebuild -project Luchina.xcodeproj -scheme Luchina \
  -destination "$DESTINATION" -derivedDataPath .build/DerivedData \
  -parallel-testing-enabled NO -only-testing:LuchinaTests test
```

For a complete integration check, run [scripts/check.sh](../scripts/check.sh). It checks the skill catalog and verifier, runs Rust formatting, Clippy and tests, builds both slices, generates the project and runs the Swift tests. It uses `DESTINATION` if set. Review the generated project diff. Shut down only the simulator you started.

| Suite | What it checks |
| --- | --- |
| [Core](../Core/src/lib.rs) | Daily rates, rounding, invalid and missing values, expiration caps and connectivity observations |
| [App tests](../LuchinaTests/LuchinaTests.swift) | Household changes, calendar dates, local search, decimal separators, a temporary encrypted snapshot, wrong key, damaged data, unlock cancellation, failure and retry |
| [Localization tests](../LuchinaTests/LocalizationTests.swift) | Preference parsing, language fallback, mixed selections, localized status and search, contact isolation, legacy cash units and mode title wrapping |
| [Regional tests](../LuchinaTests/RegionalTests.swift) | 80 country and language pairs, guide overrides, travel preferences, invalid resources, numeric and phone input, calendar dates, multiple balances and encrypted 0.1 migration |

## Simulator scenarios

1. On a fresh installation, open Urgent before setup. Confirm that Worldwide has two guides and no call action. Open the network screen without starting a check. Confirm that the site names are visible.
2. Select English and Russia. Check the preview, continue, then open Guides. Check the country, number and source without using the call link. Launch again with a different system language. The saved pair must remain active.
3. From Now, open Settings while locked. Change both values, then cancel. Check that nothing changed. Save Russian with Georgia. Check Russian search, local guide and site names. Switch to a region with no local content. Verify that the old number, guide and probe results disappear.
4. Check both appearances, accessibility text sizes, a long region name, a search with no matches, and an empty plan. At Accessibility Extra Large, check that the full mode title is visible in both languages. Open the menu and change the mode. All actions must remain reachable and values must wrap. Check that VoiceOver announces the selected region, guide steps and status.
5. In each language, open a locked tab and cancel the passcode prompt. Check that the Unlock action returns. Open another locked tab and Now. Neither screen should show a passcode error.
6. With a synthetic plan, save a cash entry, change region and reopen the editor. The currency and amount must stay the same. Verify that check-in text changes language and user-entered names do not. Check zero, missing data, expired supplies and a newly added pet.

## 0.2 travel and upgrade scenarios

- Use a 0.1 plan with synthetic data and an old currency field. Install 0.2 over it. Check both countries, contacts, status history, dates and amounts before and after the first save. Never downgrade the only copy.
- Select Georgia as home, Poland as current, Russian controls, English guides, German formats and a Tbilisi home time. Save a travel favorite. Cancel changes and relaunch. Check the country, guide text, speech language, currency and home time independently.
- Switch to Turkmenistan. Check the three mobile numbers and the separate landline text. Return to Worldwide. Verify that no number or earlier site result remains. Never activate a call.
- Enter amounts in two currencies and switch the active balance. Check the saved rates and remaining days. Test malformed grouping, decimal comma, a negative longitude, a time zone change and the last valid day.
- Check voice availability on device. Compare the spoken words and leading zeros with the source register. Record review status per language and country.

## Physical device checks

- Start offline with no cached content. Use setup, guides, local search, installed speech voices, private saves and the meeting point diagram. Verify network activity separately with a controlled trace. Opening a screen must not start a probe.
- Check passcode and biometric authentication, cancellation, manual lock, background lock, the app switcher and return from a system dialog. Use a dedicated device for destructive recovery tests with separate authorization.
- Check the SMS preview and cancel it. Test unavailable messaging. Never infer delivery from the composer.
- Use controlled network responses to check timeouts, redirects, cancellation, repeated checks and unknown results. Measure battery use on hardware.

Record the build, device, OS, language, region, observations and untested cases. Keep private data out of reports and captures.
