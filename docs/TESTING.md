# Verification

Use synthetic data, a dedicated simulator and temporary test keys. Do not place emergency calls or send messages. This page defines checks to run. It does not certify a release.

## Automated checks

Follow [Build on a Mac](../README.md) for the toolchain and first build. Run commands from the repository root. If `build-gate` is installed, prefix each top-level heavy run with `build-gate --` once. Run one heavy job at a time.

Run `python3 scripts/verify-regions.py` for regional resources, translations, call targets and regional instructions. Run `python3 scripts/verify-guides.py` for guide files and review records. Run `python3 scripts/guide-format.py compare` to see which guides and languages have changed words or only changed [markup](GUIDES.md#format-a-guide). The [CI workflow](../.github/workflows/check.yml) runs static checks and Rust tests on Linux. On an Xcode 27 runner it runs [scripts/check-app.sh](../scripts/check-app.sh), which builds the core and runs the app tests. `TEST_PART` selects them:

| Part | Tests | When CI runs it |
| --- | --- | --- |
| `guide-search` | All of `GuideSearchTests` | Each app run |
| `guide-withdrawals` | Search with each group of urgent guides withdrawn in all 28 languages, and `RegionalCoverageTests` for each language in each country | Each app run |
| `guide-content` | All of `AnswerFinderTests`, `GuideTranslationTests`, `GuideTopicsTests`, `FireGuideTests` and `WeatherGuideTests` | Each app run |
| `fast` | All other unit tests and five interface tests for urgent guides before setup and with a locked plan, a saved purchase, the lock of an open plan and the manual network check | Each ready pull request without the full suite |
| `unit` | All other unit tests | A push to `main`, or a pull request with the label `full-ui` |
| `urgent` | Weather, disaster shortcuts, urgent guides, startup and landscape instructions | The same |
| `access` | All other `AccessTests` | The same |
| `topics` | Topic names, outdoor guides and water safety in each interface language | The same |
| `safety` | Digital safety, first aid and personal safety in each interface language | The same |
| `communication` | The paper communication log in all 28 interface languages and a second region for Russian | The same |
| `emergency` | Communication, evacuation, gas leaks, food emergencies, injuries and first aid links in search | The same |
| `search` | All other `SearchFlowTests` | The same |
| `maps` | `MapFlowTests`, `ConnectivityFlowTests` and `DiscreetFlowTests` | The same |
| `plan` | Inventory, exchange and recovery | The same |
| `home` | Home plan, checklists and belongings | The same |
| `family` | Family screens and communication tools | The same |
| `tools` | Supply tools, notices, earthquakes and departure | The same |
| `water` | Water, water collection and containers | The same |
| `experience` | `ExperienceFlowTests` and `LeavingFlowTests` | The same |
| `gallery` | Gallery controls, pose comparisons and model sources | The same |
| `scenes` | All other `VisualizationFlowTests` | The same |
| `library` | `BookFlowTests` and `PackageFlowTests` | The same |
| `flows` | All other interface test classes | The same |

Both matrices run every unit test once. Each job has a 75-minute limit that includes the build. Run the four parts `unit`, `guide-search`, `guide-withdrawals` and `guide-content` for all unit tests. The [matrix test](../scripts/tests/test_check_app.py) checks both sets of filters.

Use `TEST_PART=search ./scripts/check-app.sh list` to see the Xcode filters for one part without a build. Without `TEST_PART` the script runs everything. Add the label `full-ui` before you merge a change of navigation, layout, locking or an interface test, because the default pull request jobs run only five interface tests. A change of only documentation or agent skills runs no app tests. If an app job fails, the run keeps its result bundle for seven days as `test-results-<part>`. A pull request can merge after the check `result` passes.

In a simulator on a virtual machine, such as a CI machine, the people in 3D scenes stand still in their rest pose. The virtual GPU of this machine stops for about 7 seconds when it bends the mesh of a person. The kernel then reports `GPU Timeout Error`. After two reports, macOS stops `SimMetalHost`, the process that draws for the simulator, and the app stops with it. We measured the adult CPR scene on a CI machine on 2027-01-01 and 2027-01-02, with a new start of the simulator for each run. All 17 runs with meshes that bend had a GPU timeout, also without shadows, without pictures on the surfaces, with a plain material, only with the skeleton or only with the shapes. The 4 runs without people or with people that do not bend had no timeout. This is a workaround for the CI machine: we do not know the fault in its virtual GPU. On a Mac, the same scene draws 60 frames per second. Thus CI does not show the poses of people. Unit tests check the poses, and you must check the picture in a simulator on a Mac or on an iPhone. [Issue 293](https://github.com/po4yka/luchina/issues/293) tracks this runner fault. Each job starts a new simulator. CI runs the tests once. A new crash report that identifies this simulator adds a diagnostic to the failed job. It cannot change the exit status. For each interface test, CI also requires a passing result in the result bundle of that run. Check the uploaded bundle before you report a runner fault.

### Code comments

Run `python3 -B scripts/verify-comments.py --base origin/main` before a pull request.
Use `--list` for the inventory. The default base is `HEAD` for local edits.
Set `COMMENT_BASE` for `./scripts/check.sh`. CI compares with the first parent of
the pull request merge or the previous tip on a push. A missing base fails the check.

Each file can retain only the same or fewer occurrences of each exact comment.
Removing one cannot pay for another. When a deletion reaches the base branch,
the next change cannot restore it. The check includes non-ignored new files.
It covers Swift, Rust, native code, Python, shell, YAML and TOML. It skips the
vendor tree and imported skill code. It checks local changes to LiteRT-LM
against the existing copy. Keep the upstream licenses and code intact.

Interpreter lines and the Swift package tools version are instructions. Keep
the existing inline Python dependency metadata and the import lint directive.
Python docstrings can supply command help. The scanner treats them and quoted
data as strings. Review embedded code manually, including JavaScript in Swift.
The [fridge review](fridge-review.json) covers the full Rust file and its string
catalog. Remove its remaining comments with the next review of those inputs.
Use [delete-comment](../.agents/skills/delete-comment/SKILL.md) for each finding.
See the [core and build](adr/0001-core-and-build.md), [app and data](adr/0002-app-and-data.md),
[features](adr/0003-feature-decisions.md), [tests](adr/0004-test-decisions.md)
and [public sources](adr/0005-public-sources.md) records.

### 3D guide coverage

Run `python3 -B scripts/verify-guide-scenes.py --compare origin/main` after you fetch `main`. The [verifier](../scripts/verify-guide-scenes.py) compares the bundled resources in the working tree with the specified commit. For a pull request, the Linux job compares the merge with its first parent. For a push to `main`, it uses the previous tip of the branch.

The job summary counts the six app guide models and the studies separately. Both sets also appear in guide steps. Check that each model has one button. Open the hiking kit from the outdoor collection and close the sheet. Check that the same step stays open. From urgent access, check that the first aid model opens inside the step. It lists new, restored, moved, hidden and lost scenes by guide, step and model ID. The check fails if a previously available model disappears from its guide, even if another model takes its place. A withdrawal of the bundled guide version hides the associated models without blocking the withdrawal. A test fails if a study is hidden and its guide is not withdrawn. Compare the study with the new text, or delete it. Before you renew a content code, compare the scene with the updated instructions in both languages. The report does not establish that an action agrees with the instructions.

[ScenePlaybackTests](../LuchinaTests/ScenePlaybackTests.swift) checks every base step in both guide languages, including steps with no model or two models. It also checks a regional replacement, an old open guide, a changed source and withdrawal. In [VisualizationFlowTests](../LuchinaUITests/VisualizationFlowTests.swift), open the first aid model before setup. In the road crash guide, switch models on step 1, play the second model, advance and go back. The step must return with the player closed.

### Local checks

[Recovery, documents, belongings and the medical card](RECOVERY.md#open-checks) lists the checks that need physical iPhones.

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

The scheme runs one unit test at a time, because all tests share one app process with its screen lock and notifications. `-parallel-testing-enabled NO` does not change this for Swift Testing.

For a complete integration check, run [scripts/check.sh](../scripts/check.sh). It checks the skill catalog and verifier, runs Rust formatting, Clippy and tests, builds both slices, generates the project and runs Swift Testing and the UI tests. It uses `DESTINATION` if set. Review the generated project diff. Shut down only the simulator you started.

| Suite | What it checks |
| --- | --- |
| [Core](../Core/src/lib.rs) | Daily rates, rounding, invalid and missing values, expiration caps and connectivity observations |
| [App tests](../LuchinaTests/LuchinaTests.swift) | Household changes, calendar dates, local search, decimal separators, a temporary encrypted snapshot, wrong key, damaged data, unlock cancellation, failure and retry |
| [Localization tests](../LuchinaTests/LocalizationTests.swift) | Preference parsing, language fallback, mixed selections, localized status and search, contact isolation, legacy cash units and mode title wrapping |
| [Regional tests](../LuchinaTests/RegionalTests.swift) | 360 country and language pairs, guide overrides, travel preferences, invalid resources, numeric and phone input, calendar dates, multiple balances and encrypted 0.1 migration |
| [Inventory tests](../LuchinaTests/InventoryTests.swift) | Legacy precision, rate review, linked quantities, local digits, reminder dates, file recovery and rollback after a rejected save |
| [Family tests](../LuchinaTests/FamilyTests.swift) | Migration from each earlier version, failed writes, unknown versions, size limit, IDs, clock changes in several zones, missed contacts, age of reports, confirmations and PDF content |
| [Contact alarm tests](../LuchinaTests/ContactAlarmTests.swift) | Exact moments across a clock change, contacts of other groups, generic text, renewal, refused permission and the limit of iOS |
| [Exchange rules](../Core/src/exchange.rs) | Property tests with random loss, copies and order of events, receipts in any order, plan versions, and random bytes. The files `link.rs` and `codes.rs` test the encrypted connection and missed frames. |
| [Exchange tests](../LuchinaTests/ExchangeTests.swift) | Invitations, removal, delivery states, repeated and late events, damaged data, conflicts, a backup without keys, an exchange in 20-byte radio pieces with a broken connection, and an exchange over the local network |
| [Backup check tests](../LuchinaTests/BackupCheckTests.swift) | Stored bytes before and after a check, a cancellation, a lock, an incorrect key and damaged files, the record of the newest and of another file, the comparison for each category |
| [Location tests](../LuchinaTests/LocationTests.swift) | The consent and its withdrawal, a status without its location, the time and accuracy in the SMS text, old and poor positions, the distance, the encrypted plan and the map after a lock. All positions are synthetic. |
| [Exchange UI tests](../LuchinaUITests/ExchangeFlowTests.swift) | A status from Now to a selected iPhone, a message, removal, invitation and codes, and large text |
| [Privacy UI tests](../LuchinaUITests/PrivacyFlowTests.swift) | The app switcher with an open dialog, an open menu and typed text. The tests read the picture, because the cover does not change the elements below it |
| [Guide tests](../LuchinaTests/GuideTests.swift) | Withdrawal in lists and search, the content code, invalid guide files, quantities, the CPR rhythm in two minutes of rendered audio, and an audio interruption |
| [Discreet guide UI tests](../LuchinaUITests/DiscreetFlowTests.swift) | No return from the background, quick close from the tabs, Urgent, a tool, the tour and the setup, the question before speech, and large text in English and Russian. The tests do not check that speech stops. |
| [Package tests](../LuchinaTests/PackageTests.swift) | Unsafe manifests, signatures, memory use for a file of 1 GB, installation, damaged, wrong and older packages, free space, pause, a changed file, recovery at each step and offline withdrawal. A local HTTP server supplies the files. |
| [Package UI tests](../LuchinaUITests/PackageFlowTests.swift) | The closed state in three languages, a background download that continues after the app ends, pause, a damaged file, missing space, an unavailable list and the speech package from the guides |
| [Book tests](../LuchinaTests/BookTests.swift) and [book UI tests](../LuchinaUITests/BookFlowTests.swift) | See [Books](BOOKS.md#checks). |
| [Search tests](../LuchinaTests/SearchTests.swift) and [search UI tests](../LuchinaUITests/SearchFlowTests.swift) | See [Search](SEARCH.md#checks). |
| [Answer tests](../LuchinaTests/AnswerTests.swift), [translation tests](../LuchinaTests/TranslationTests.swift) and [answer UI tests](../LuchinaUITests/AnswerFlowTests.swift) | See [Answers](ANSWERS.md#checks) and [Translation](TRANSLATION.md#checks). |
| [Departure rules](../Core/src/departure.rs), [departure tests](../LuchinaTests/DepartureTests.swift) and [departure UI tests](../LuchinaUITests/DepartureFlowTests.swift) | The published pace rules, unknown and invalid heights, units, a day with a change of the clock, midnight, polar day and night, a late start, an entered time after a change of the zone, denied location and large text in four languages |
| [Route tests](../LuchinaTests/RouteTests.swift) | Routes in Andorra against known roads, one reason for each failure, and a damaged file. |
| [Connectivity](../LuchinaTests/ConnectivityTests.swift), [energy](../LuchinaTests/EnergyTests.swift) and [UI tests](../LuchinaUITests/ConnectivityFlowTests.swift) | The [network check and energy](CONNECTIVITY.md) with a local server and a locked plan |
| [Map tests](../LuchinaTests/MapTests.swift) and [map UI tests](../LuchinaUITests/MapFlowTests.swift) | The [map](MAPS.md) without network requests, damaged files, the search in several scripts, the letters, and a hospital, a water point and a meeting point with a locked plan. |
| [Navigation tests](../LuchinaTests/NavigationTests.swift), [route tests](../LuchinaTests/RouteTests.swift) and the map UI tests | The address search with a real sample of Andorra la Vella and damaged files. The guidance and the way back with synthetic positions: turns, a wrong position, a deviation, a new route, a gap and the end. A track file with another key, an incomplete record and a changed byte. A recording during a lock and after a restart. Routes in Alderney with traffic on the left side. |
| [Experience tests](../LuchinaTests/ExperienceTests.swift) and [experience UI tests](../LuchinaUITests/ExperienceFlowTests.swift) | The [modes, tour, readiness check and simple view](EXPERIENCE.md), and the public lines with a locked plan |
| [Leaving tests](../LuchinaTests/LeavingTests.swift) and [leaving UI tests](../LuchinaUITests/LeavingFlowTests.swift) | The [steps for leaving](EXPERIENCE.md#leaving): the order, a correction, a restart, a full storage, a damaged file, all languages, a locked plan and large text |
| [Checklist tests](../LuchinaTests/ChecklistTests.swift) and [checklist UI tests](../LuchinaUITests/ChecklistFlowTests.swift) | The [checklists](CHECKLISTS.md), withdrawn guides, the marks with a locked plan, the next check, the shopping list, the version of the plan, lists of the user, the paper, the marks of the rehearsal and the satellite screen, and a damaged file |
| [Earthquake check tests](../LuchinaTests/QuakeTests.swift) | The geometry and rules with synthetic rooms, the list without a scan, marks after a new scan, own items and plans from earlier versions |
| [Satellite tests](../LuchinaTests/SatelliteTests.swift) | The lists of countries, damaged data, the models, the steps for the selected countries and the readiness line |
| [Phrasebook tests](../LuchinaTests/PhrasebookTests.swift) | Files and review records of 31 languages, suggested language, direction, fonts and voices |
| [Notice tests](../LuchinaTests/NoticeTests.swift) and [notice UI tests](../LuchinaUITests/NoticeFlowTests.swift) | Values in eight languages, unclear numbers, recognition of a drawn notice, Georgian text, a refused camera and a locked plan, see [Notices and signs](NOTICES.md#checks) |
| [Tool tests](../LuchinaTests/ToolTests.swift) | SOS pulse lengths, repeats, stop, plan lock, background entry, light failure and tool registration |
| [Family UI tests](../LuchinaUITests/FamilyFlowTests.swift) | Members, a report with its origin, contact times, plan confirmation, PDF preview, lock, the CPR rhythm over a private screen, and large text in three languages |
| [Shelter tests](../LuchinaTests/ShelterTests.swift) | Elapsed time after a relaunch, restart, clock change and time zone change, a future explosion time, period limits, generic reminders, a source for each step and a current review record |
| [Fridge tests](../LuchinaTests/FridgeTests.swift) | Time limits, doubtful answers, relaunch, restart, clock change, time zone change, the end of the power cut and agreement with the food guides |
| [System guide tests](../LuchinaTests/SystemGuideTests.swift) and [experience UI tests](../LuchinaUITests/ExperienceFlowTests.swift) | The guides that the search of the iPhone and Siri can open, no discreet guide and no instruction in the index, withdrawal, the second language and the screen that opens |
| [Timer tests](../LuchinaTests/LiveTimerTests.swift) and [experience UI tests](../LuchinaUITests/ExperienceFlowTests.swift) | The limits of the timers on the lock screen, doubtful times, the size of the data in each language, relaunch, a changed answer and the screen that opens |
| [People tests](../LuchinaTests/PeopleKitTests.swift) | Joint limits, planted feet, contacts, clothes and a constant number of people in the scenes with the detailed body |
| [UI tests](../LuchinaUITests/AccessTests.swift) | Public and locked screens, tools, light controls and shelter timer, batch entry, targets, purchases, withdrawal, reopen, backup controls and large text |

The live rhythm test needs two minutes and an audio output. Run it on request with `TEST_RUNNER_MEASURE_RHYTHM=1` before the `xcodebuild` test command.

### Scenes on a Mac

`scripts/render-scenes/` draws the 3D scenes on a Mac without an app build or a simulator. It compiles the scene code of the app with a small stand-in for the parts of iOS. The result shows geometry, movement and materials. It does not show the interface, and its times are not iPhone times.

```bash
scripts/render-scenes/build.sh
```

The command writes the program `.build/render-scenes/scenes`. Set `OUT` to use another folder. Run the program from that folder:

- `./scenes sheet out.png riseToSeat,iceLip+ 0,0.5,1 -,0:0.05,0:1.5` makes one contact sheet. The arguments are scenes, times and views. A `+` after a scene selects its comparison state. A view is `-` for the camera of the app, or `yaw:elevation:zoom` in radians. Set `MODE=dark` for the dark appearance.
- `./scenes skin riseToSeat 20 0` lists body parts that go into another body or below the floor, and hands that do not reach their goal. The arguments are the number of steps and the height of the floor. The values are in scene units, multiplied by 1000.
- `./scenes cost exitRehearsal` measures triangles, load time and the time of one pose. Compare two scenes in the same run on a quiet computer.

Run the geometry tests of the scenes with the names of their files:

```bash
scripts/render-scenes/test.sh PeopleKitTests StudyTests
```

This does not replace the app tests in the simulator. If a change of `SceneRenderer.swift` stops the build, update the replacements in `build.sh`.

## Simulator scenarios

1. On a fresh installation, open Urgent before setup. Confirm that Worldwide has two guides and no call action. Open the network screen without starting a check. Confirm that the site names are visible.
2. Select English and Russia. Check the preview, continue, then open Guides. Check the country, number and source without using the call link. Launch again with a different system language. The saved pair must remain active.
3. From Now, open Settings while locked. Change both values, then cancel. Check that nothing changed. Save Russian with Georgia. Check Russian search, local guide and site names. Switch to a region with no local content. Verify that the old number, guide and probe results disappear.
4. Check both appearances, accessibility text sizes, a long region name, a search with no matches, and an empty plan. At Accessibility Extra Large, check that the full mode title is visible in all languages. Open the menu and change the mode. All actions must remain reachable and values must wrap. Check that VoiceOver announces the selected region, guide steps and status.
5. In each language, open a locked tab and cancel the passcode prompt. Check that the Unlock action returns. Open another locked tab and Now. Neither screen should show a passcode error.
6. With a synthetic plan, save a cash entry, change region and reopen the editor. The currency and amount must stay the same. Verify that check-in text changes language and user-entered names do not. Check zero, missing data, expired supplies and a newly added pet.

## 0.2 travel and upgrade scenarios

- Use a 0.1 plan with synthetic data and an old currency field. Install 0.2 over it. Check both countries, contacts, status history, dates and amounts before and after the first save. Never downgrade the only copy.
- Select Georgia as home, Poland as current, Russian controls, English guides, German formats and a Tbilisi home time. Save a travel favorite. Cancel changes and relaunch. Check the country, guide text, speech language, currency and home time independently.
- Switch to Turkmenistan. Check the three mobile numbers and the separate landline text. Return to Worldwide. Verify that no number or earlier site result remains. Never activate a call.
- Enter amounts in two currencies and switch the active balance. Check the saved rates and remaining days. Test malformed grouping, decimal comma, a negative longitude, a time zone change and the last valid day.
- Check voice availability on device. Compare the spoken words and leading zeros with the source register. Record review status per language and country.

## Personal readiness checks for 0.3

[Inventory tests](../LuchinaTests/InventoryTests.swift) use synthetic records and temporary keys. The file test writes an encrypted backup to a temporary directory. It reads the file, attempts replacement in a read-only SwiftData store and checks the original payload, session and reopened store. It then restores into an empty store with a separate device key.

[AccessTests](../LuchinaUITests/AccessTests.swift) checks setup and locked access with the normal launch path. `InventoryFlowTests` uses the [isolated simulator store](SECURITY.md#simulator-test-isolation). It checks the selected unit, the purchase and share preview, receipt, lock, reopen, withdrawal and backup controls. It records the medicine and batch forms at large text sizes in each interface language. These tests turn off UIKit animations to save time. `AccessTests` run with animations. Use an authenticated iPhone for the system file picker, device lock and transfer between phones.

For the purchase regression, set water use to 2 L per day and record 0 L. Save a price for the 6 L suggestion. Select seven days. Expect 6 L plus 8 L in the preview. Receive the 6 L purchase once, lock and reopen. Expect 8 L missing. Use 1 L and expect 9 L missing.

For the date regression, use 8 January as the printed date. Check the list before and after local midnight on 2 January. Expect the warning at midnight and the alert at noon. Repeat in another time zone.

1. Open a 0.2 plan with two currency balances, a zero quantity, dated water and a meeting point. Check the old data before saving and after reopening. Unknown versions must leave the original row intact.
2. Set a 3-day target and a daily water rate of 2 L. A rate alone must yield unknown coverage. Add 40 L expiring today and 0.5 L without an expiry. Expect 1 complete day and 3.5 L missing. Check the result again with the lots in another order.
3. Mark the suggestion as bought. Check that stock did not change. Confirm receipt. Expect 3 days and no water suggestion. Record use and disposal. Reject an overdraft. Change the number of people with individual rates and check the missing state.
4. Search by place and item. Check a stale entry, an expired batch and the next expiry. Deny notifications and verify that review still works. Enable notifications and check the lock screen for generic text only. Change the interval and turn reminders off. Check the pending requests.
5. Export a test plan. Keep the recovery key separate. Check a wrong key, a changed byte, a truncated file, an invalid schema, a cancelled replacement and a failed write. Reopen the old plan. Restore on a different device with a fresh installation and compare the records. Check background lock during import.
6. Repeat with all nine interfaces. Check English guide fallback, explicit Russian guides, comma input, a trip between countries, narrow windows, large text and VoiceOver. Confirm that no names, stock values or recovery keys remain visible after locking.

## Supply scanner checks

[Label tests](../LuchinaTests/SupplyLabelTests.swift) cover dates in all interface languages, ambiguous dates, production dates, quantities and product numbers. [Scanner tests](../LuchinaTests/SupplyScannerTests.swift) cover the barcode memory, old plans, damaged records, encrypted recovery and synthetic photos. [SupplyFlowTests](../LuchinaUITests/SupplyFlowTests.swift) scan a synthetic label, answer the date question, scan the same product again and check that no earlier date returns. They also record the form with large text.

The simulator has no camera, and it cannot create the barcode detector of Vision. The synthetic label thus has the product number in a QR code. Do these steps on a physical iPhone:

1. Open Supplies → Scan package. Allow the camera. Photograph the front of a package with a barcode. Check that no field changes until you select a suggestion.
2. Photograph the printed date of the same package. Compare the suggestion with the package. Try a date on metal, on a curved bottle and in dot print.
3. Turn on the switch for the barcode and save. Scan the same product again. Check the name and the quantity. The expiration date must be empty.
4. Refuse the camera in Settings and scan again. Check the message, the button for Settings, the photo selection and manual entry.
5. Turn on airplane mode and repeat step 1. Lock the iPhone during a scan and check that the form closes.
6. Use VoiceOver. Check that the iPhone speaks the result of the scan and the source of each suggestion.

## Medicine cabinet checks for 0.4

[Medicine tests](../LuchinaTests/MedicineTests.swift) cover manual values, isolated confirmations, expiry, threshold boundaries, outage state, photo limits, encrypted recovery and version 3 migration. The image test generates a synthetic printed label and a QR code. The notification test checks the triggers and the generic content in all languages. It does not deliver alerts. [InventoryFlowTests](../LuchinaUITests/AccessTests.swift) checks the protected cabinet, generic name confirmation, cancelled edits, removal, storage checks and entry at large text sizes. [Layout tests](../LuchinaTests/LocalizationTests.swift) check that the Urgent button stays outside the form in every language.

1. With the network off and no camera permission, create a record manually. Keep a leading zero in its code. Enter or change a generic name. Confirm that Save requires a new verification. Cancel changes and reopen the previous record.
2. On an iPhone, deny camera access. Check manual entry and the picker. Then capture a synthetic package. Compare the code and text with the photo. Choose only one value and leave Keep photo off. Verify that the other fields stay empty. Try blurred text and an unsupported script. Repeat with multiple photos and check zoom, removal and background lock.
3. Check an unknown quantity, zero, the precise threshold and a quantity above it. Inspect the list before and after local midnight. Enable reminders on a dedicated device. Check the generic 09:00 alert, switch to Power outage and check the one-hour reminder. Exit the mode and check cancellation. Disable reminders and verify that no requests remain.
4. Upgrade an encrypted 0.3 plan. Compare its bytes before the first edit. Export a 0.4 plan with photos and restore it on a clean installation. Check an oversized edit and an invalid image. Neither failure may replace the previous plan.
5. Verify locked views, VoiceOver and the app switcher on a physical iPhone. Check the manual household estimate before and after a cabinet edit. It must stay the same.

## Family protocol checks for 0.5

[Family tests](../LuchinaTests/FamilyTests.swift) use synthetic records, fixed dates and temporary keys. The migration tests contain the exact field names of versions 1 to 4. They do not use the current encoder to make an old plan.

1. Upgrade an encrypted plan of an earlier version with several people, a contact, a contact time as text and individual rates. Check all values before and after the first save. The contact time text must stay visible in Family.
2. On two phones in different time zones, enter the same contact time and agreed zone. Compare the next contact. Repeat with dates before and after a clock change in each zone.
   On a physical iPhone, turn on Alarm at contact times and set a contact time a few minutes later. Lock the iPhone, turn on silent mode and a Focus, and close the app. Check that the alarm sounds and that the lock screen shows no name. Change the language and the contact time, and check that only the new alarm sounds. Refuse the permission and check the message. Turn the alarms off and check that none sounds. The simulator of iOS 27.3 cannot do this check. It refuses AlarmKit without a question, because its alarm service cannot show the permission. The interface tests use a stand-in for the alarms.
3. Enter a report with a time in the past. Check the author, creation, receipt, age and source. Wait for the selected limit or a missed contact. The state must change to Unknown and the last report must keep its age.
4. Confirm the plan, then change a meeting point. The confirmation must show the old version.
5. Remove values from the PDF selection and compare the preview. Print the A4 plan and the wallet card at actual size. Measure a card. Ask a relative without the app to find the next contact, the meeting point and the next step.
6. Repeat with English, Russian and Georgian at large text sizes. Check the locked and empty states.

## Family exchange checks for 0.6

### Two simulators

[Relay, local sharing and large files](SHARING.md#tests) has its own tests. Two simulators on one Mac use the local network of the Mac. A simulator has no Bluetooth and no camera. The debug launch argument `-simulateCodes` replaces the camera with a file.

1. Install a debug build on two simulators. Launch both with `-isolatedInventoryTests -simulateCodes /tmp/luchina-codes.txt`.
2. On the first simulator, enter a name for yourself, add a second member and open Family → Trusted iPhones → Invite a member. On the second, tap Scan a code → Simulate the camera → Trust this iPhone. On the first, tap Scan the answer → Simulate the camera → Trust this iPhone.
3. Save Safe in Now on the first simulator and send it to the second person. Tap Connect nearby on both. The state must be Received only after the second simulator shows the report.
4. Stop the exchange on the second simulator. Send a message. The state must not be Received. Start the exchange again and check that the message arrives once.

### Two physical iPhones

**No person has done these steps yet.** The automated tests check the Bluetooth framing without a radio. Use two iPhones with iOS 27.3 and synthetic data.

1. Install the same build on both iPhones and set a passcode. Turn on airplane mode on both, then turn on Bluetooth only. Keep Wi-Fi off.
2. Add each other with the camera as in the simulator steps. Refuse the camera first and check the explanation. Then allow it in the iPhone settings.
3. On iPhone A, send Safe from Now. Tap Connect nearby on both. Allow Bluetooth. Check that iOS asks only at this time. Record the time until Received. Compare the report on iPhone B.
4. Send the plan with 20 contacts and a message of 1000 characters. During the transfer, take iPhone B to another room until the connection ends. Come back. Each event must arrive once, and no state may be Received before iPhone B has the data.
5. Turn Bluetooth off on iPhone B and send a message from iPhone A. After 45 seconds the state must be Failed. Turn Bluetooth on. The message must arrive without a second send.
6. Lock iPhone A during a transfer. The exchange must stop and the lock screen must show no private data. Unlock, open the plan and connect again.
7. Turn Bluetooth off and Wi-Fi on without a router. Repeat step 3 and allow the local network.
8. Refuse Bluetooth and the local network. Check the explanation. Transfer a status and the plan with Show codes. Move the camera away during the series and continue. Then scan the code of the other iPhone and check Received.
9. Leave both iPhones locked and apart for one day after a change of each plan. Then connect them. Both must show the conflict, and no part of a plan may change before the decision.
10. Turn on the location choice in your own record on iPhone A. Add the location to a status indoors and outdoors, with precise location on and off. Refuse the access once and check the message. Send the status. On iPhone B, compare the coordinates, accuracy and time, open the position on a saved map and measure the distance. Turn the choice off while a second status waits. It must arrive without a location.
11. Remove iPhone B on iPhone A. Send from both. Nothing may arrive. Repeat step 3 with a third iPhone nearby that runs Luchina without trust.

Record the iPhone models, times and battery use. Check VoiceOver on the code, state and conflict screens.

## Tool checks

[Tool tests](../LuchinaTests/ToolTests.swift) replace the light and the waits, so they check the SOS timing without hardware. A simulator has no light. The Tools screen hides the flashlight there. Use the debug launch argument `-simulateLight` to show its controls. This argument does nothing on a device or in a release build.

[Device tool tests](../LuchinaTests/DeviceToolTests.swift) replace the speaker and the light. They check the whistle and Morse timing, interruptions and the lock of the plan. [Container tests](../LuchinaTests/ContainerTests.swift) check the form, the points, the camera states and the use of the saved water. The [container flow test](../LuchinaUITests/ContainerFlowTests.swift) measures by hand and saves both kinds of water. A simulator cannot track the world, so no test checks an AR measurement. The core tests check the calculations with known values. [Collected water tests](../LuchinaTests/WaterCollectionTests.swift) check missing and invalid input, the units and the linked guide steps. Each [household calculator](CALCULATORS.md) has a test file for the same subjects, and [calculator tests](../LuchinaTests/CalculatorTests.swift) check the rounding, the unit symbols and the search in the list of tools. The [calculator flow tests](../LuchinaUITests/CalculatorFlowTests.swift) enter values with a locked plan, and two of them use large text. Use the debug launch argument `-simulateSensors on` to show the compass, pressure, height and container tools with fixed readings in a simulator. Use `-simulateSensors denied` to show a refused permission. Use `-simulateSound YES` to start a signal without sound. These arguments do nothing on a device or in a release build.

[Water tool tests](../LuchinaTests/WaterToolTests.swift) compare the calculator with the guide and check missing, invalid and unsupported input. The [water flow tests](../LuchinaUITests/WaterFlowTests.swift) use the locked app with large text.

## Physical device checks

The [sky tests](../Core/src/sky.rs) compare the core with [published values](../Core/src/sky/reference.rs) of the U.S. Naval Observatory, read on 26 December 2026. The largest accepted differences are larger than the measured differences:

| Values | Published data | Accepted | Measured |
| --- | --- | --- | --- |
| Sunrise and sunset | 16 days in Quito, Tbilisi, Berlin, Tromsø and Sydney, with polar day, polar night and the days next to them. The table rounds to one minute. | 40 s | 30 s |
| Moon phase | 50 principal phases in 2026 | 0.02° and 90 s | In limits |
| Sun, Moon, planets and stars | More than 140 positions at five places and times | 0.05° | 0.03° |
| Second set, collected by the reviewer | 19 local days in Mumbai, Kathmandu, Berlin, Sydney, Kiritimati, Tromsø and McMurdo, with days of 23 and 25 hours and a day with two sunsets | 60 s, and 300 s in Tromsø | In limits |
| Second set, collected by the reviewer | 14 positions in Tbilisi and Sydney. Jupiter, Mars and Venus come from JPL Horizons. | 0.05° | In limits |

Other core tests check invalid coordinates and dates, the poles, ±180° and calls from eight threads at the same time.

[Sky tests](../LuchinaTests/SkyTests.swift) check the local day on a change of the clock, the polar states, the time zone warning, the chart and the names. [Sky flow tests](../LuchinaUITests/SkyFlowTests.swift) open the screens with the plan locked.

- In airplane mode with the plan locked, open each tool in Now → Tools. Refuse each permission and check the explanation. Then allow it in the iPhone settings and check the tool again.
- In [Spoken announcements](SPEECH.md#spoken-announcements), record a test announcement with and without a speech package. Check the draft before Stop and the complete text after Stop. Play the sound. Try a call, a headset change, Urgent and a lock. Deny microphone access and import a local stereo M4A file offline. Check the 10-minute limit, low storage, silence, a damaged file, another language and deletion after a restart. Check file protection and backup exclusion on the iPhone.
- Start the whistle with silent mode on. Check the warning before the first use, the loudness and the stop button. Receive a call, start music in another app, connect headphones, go back and press the side button. The sound must stop each time and must not start again. Then start the whistle with wired headphones connected, and again with Bluetooth headphones. Keep the headphones off your ears. The sound must not start, and the app must show how to disconnect them. Follow the message and start the whistle again. iOS must not ask for the microphone. Repeat with Morse code, light and sound. Compare the light and the sound, and decode the signal with an independent decoder.
- Compare the compass with a reference compass in portrait and landscape, near metal and after the figure eight. Compare the coordinates with a known point. Check the time of the position outdoors and indoors.
- At night in airplane mode, open Sun, Moon and stars. Compare the chart, the list and the direction of north with the sky and a reference compass. Check the red display outdoors, with the largest text and with VoiceOver. By day, compare the direction from the shadow with the reference compass. Repeat with location access off.
- In airplane mode with silent mode on, open Phrasebook. Play a phrase in each language that has a voice, also with headphones. For a language without a voice, check the message. Install a voice in the iPhone settings and check the card again. Let VoiceOver read a phrase.
- With the plan locked and the languages installed, turn on airplane mode. Translate a sample fire warning in the text field, in both directions of a conversation, on a printed notice and in a saved recording. Check that the original and the translation stay visible. Check the warning about possible errors with large text and VoiceOver. Use synthetic audio and text only.
- In airplane mode with the plan locked, open Read a notice. Take a photo of a printed notice, a letter with small print, a sign from an angle and a Georgian notice. Compare the text, the dates and the numbers with the paper. Play the text. Translate a notice in an installed language. Tap Call and cancel the question of iOS. Refuse the camera in the iPhone settings and check the message. Look at the app switcher.
- Compare the pressure with a nearby weather station and the altitude with a known height. Keep the screen open for more than 10 minutes, then come back an hour later. The change must show only the recorded period.
- Measure an object of known height and a surface of known angle. The known height must be inside the range. Check the angle with and without a case.
- In airplane mode with the plan locked, open Now → Tools → Collected water. Fill a bucket with a known volume and measure it. The known volume must be inside the range. Change the units and check that the sizes are empty.
- Fill a box or a bucket of known volume with water to the top, for example with a bottle of 1 L. Open Now → Tools → Water in a container with the plan locked and in airplane mode. Measure the inside sizes with a tape. The known volume must be inside the range. Then measure the same sizes with the camera, on an iPhone with LiDAR and on one without it. Write down the difference for each size. If a difference is larger than 3 cm, change `cameraError`. Pour out half of the water and repeat. Cover the camera, move the iPhone fast, and start a call during a measurement. The app must show the reason, block new points and keep the confirmed sizes. Refuse the camera and check the explanation.
- Time a recorded flash and its sound with a delay of 10 seconds. The result must be about 3.4 km.
- In airplane mode with the plan locked, open Now → Tools → Flashlight. Check the steady light and time several SOS cycles of 7.5 seconds. Leave the iPhone untouched for longer than its Auto-Lock time. The signal must continue. Stop it, then repeat and go back, open another app and press the side button. The light must turn off each time. Check that no camera permission appears. Turn off the steady light in Control Center and check that its control turns off. Start the light while another app uses the camera and check the message.
- Open Now → Tools → Shelter timer in airplane mode with the plan locked and start it. Lock the iPhone for one hour, change the clock by several hours, then change the time zone. The elapsed time must stay correct. Set the clock back to automatic and restart the iPhone. The timer must continue and ask you to check the explosion time. Refuse notifications and check the explanation. With an explosion time 23 hours and 58 minutes ago, allow notifications and check the message on the lock screen. It must not contain household data or say that it is safe to go outside.
- Open Now → Tools → Fridge without power in airplane mode with the plan locked and start it. Restart the iPhone. The tool must keep the start time and show no time left until you confirm it. Change the clock by several hours and check the same.
- In the same tool, set the fridge door to closed and show the timer on the lock screen. Lock the iPhone. Compare the time with the tool and tap the timer. Set the start to 3 hours and 58 minutes ago, close the app and wait. After the limit, the lock screen must show that the limit passed. Change the clock of the iPhone, then open the tool. Its timer must go away. Repeat the first steps with the departure tool, the largest text and VoiceOver.
- Start offline with no cached content. Use setup, guides, local search, installed speech voices, private saves and the meeting point diagram. Verify network activity separately with a controlled trace. Opening a screen must not start a probe.
- Check passcode and biometric authentication, cancellation, manual lock, background lock, the app switcher and return from a system dialog. Use a dedicated device for destructive recovery tests with separate authorization.
- [Map](MAPS.md) outdoors, in a safe place and with public roads. For the checks by car, a passenger must hold the iPhone.
  - Record a walk of 1 km or more, and go back along it. Compare the line with the real way, between high buildings and in a forest.
  - During the recording, lock the iPhone for 20 minutes, open another app, and turn on Low Power Mode. The track must have no gap. Then close the app fully, check the gap, and continue the track.
  - Lock the iPhone during a guidance and a way back. Check the spoken directions with music, with a podcast and during a call. The other sound must come back after each direction. The lock screen must show no address, street or meeting point.
  - After Stop and End the guidance, check that the sign of iOS for the position goes away.
  - Follow a route on foot and by car, with the voice, with VoiceOver and without sound. Check the time of each announcement, the side of the arrow, and a new route after a wrong turn.
  - Repeat a route by car in a country with traffic on the left side, with a roundabout.
  - Go through a tunnel or into a building, and check the message about the lost position.
  - Measure the battery during one hour of recording with a locked iPhone, one hour in Low Power Mode, and one hour of guidance with the screen on.
  - Search for ten known addresses in a new version of a map, and compare their positions.
- Check the SMS preview and cancel it. Test unavailable messaging. Never infer delivery from the composer.
- On an iPhone with LiDAR, do the [room scan checks](HOME_PLAN.md#verification).
- Use controlled network responses to check timeouts, redirects, cancellation, repeated checks and unknown results. Measure battery use on hardware.

Record the build, device, OS, language, region, observations and untested cases. Keep private data out of reports and captures.
