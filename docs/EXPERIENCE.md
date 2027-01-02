# Preparedness experience

This document describes the modes, the shortcuts, the tour, the optional setup, the readiness check and the simple view. The code is in `Luchina/Features/Experience/` and `Luchina/Features/NowView.swift`.

## Modes

The user selects one of five modes on Now. The app never changes the mode. The mode stays after a restart, because a reset would be a change that the user did not make. The [specification](SPECIFICATION.md#modes-and-interaction) has the table of the priorities, and `Mode.priorities` contains the same table.

| Mode | Lines with a locked plan | Lines that need the plan |
| --- | --- | --- |
| Normal | Readiness check, package updates | Review of supplies, medicines and documents, plans to check |
| Preparation | [Checklists for a threat](CHECKLISTS.md), battery, offline packages | Next contact time, cash, plan confirmation |
| No internet | Communication | Trusted iPhones, family status, trusted contacts, meeting points |
| Power outage | Battery, [household power budget and six guide groups](POWER.md) | Water, food, medicine storage |
| Evacuation | The [steps for leaving](#leaving), guides, when the library has a reviewed evacuation guide, [things to take](CHECKLISTS.md) | Meeting point, expected people, route, documents |

- With a locked plan, one line gives the names of the hidden subjects and unlocks the plan. It shows no value from the plan.
- The line for package updates shows only if the build can download packages.
- The app shows a guide only if the guide library has it. A withdrawn guide has no line, so a mode can have no guide lines.
- The route needs a meeting point with coordinates and a saved map. The line opens the route on the Map tab. If the map has no data for routes, the screen gives the reason.
- The battery line is the [battery budget](CONNECTIVITY.md). It shows one time in each mode and works with a locked plan.

## Suggestions

- Each mode has one suggested action. "Not now" hides it until the user selects a mode again or starts the app again.
- The app suggests "No internet" only if the user started a network check and iOS reported no usable connection, no site answered, or iOS found no address for the site names. An inconclusive check gives no suggestion. "Not now" hides the suggestion for this check. Power outage and Evacuation get no such suggestion.
- "Not now" for "Get ready" hides the invitation on Now. The readiness check keeps the link.

## Leaving

**We are leaving** connects the functions for an evacuation in three stages. The row is on Now in the Evacuation mode. After the start, it stays in each mode and in the simple view until the user finishes the steps. The code is in [LeavingView.swift](../Luchina/Features/Experience/LeavingView.swift) and [Leaving.swift](../Luchina/Data/Leaving.swift).

| Stage | With a locked plan | With an unlocked plan |
| --- | --- | --- |
| Before you leave, no time | The guide to leave home, other guides, **We left** | The same |
| Before you leave, time to prepare | The [list](CHECKLISTS.md) for leaving home, guides | Documents, meeting point, route |
| On the way | Guides for a blocked route and a separated family, **We arrived** | Meeting point, route, status, [track](MAPS.md#tracks) |
| After you arrive | Guides, the end of a recording | Status, expected people |

- The guides come first until the user selects **There is time to prepare**. Without time, the screen has no list and no other preparation.
- The screen has no instructions of its own. The guides and the note of the checklist have them, with their sources. A withdrawn guide does not show.
- The app starts no recording, changes no mode and sends no status. The user does each of these.
- The route needs a saved map with a [road network](MAPS.md#packages-that-need-a-new-version). The published maps do not have one yet.
- **Go back one step** corrects a wrong touch. **Finish** clears the steps. The statuses, the marks of the list and the track stay.
- A [protected local file](../Luchina/Data/LocalFile.swift) outside backups has only the selection and the times of the steps. A person who holds the unlocked iPhone can see them, and the screen tells the user. If the file cannot be written, the steps continue until the app closes, and the screen tells this too.
- After the app was in the background, Now opens again. The row shows the current stage.

## Quick access

Now has buttons for light, compass, water, hospital and phrases. Each button also works with a locked plan.

| Button | Condition |
| --- | --- |
| Light | The iPhone has a flash |
| Compass | The iPhone has a heading sensor |
| Phrases | The phrasebook has an available language |
| Water, Hospital | The map that opens has a list of places. If the map is open, its list must contain a place of this kind. Water that is not for drinking does not count. A map that did not open gives no buttons |

A button for places opens the Map tab with the list, on the map that the user selected last. The list shows the distance from the center of the map, a selected point or a position that the user requested. The app does not start location services from Now.

## Tour

The tour starts after the first setup. Each step has Skip and Urgent. The last step has a button for the optional setup. The tour is also in Settings. An update of the app does not start the tour. The step for maps shows only if the build can download packages or a map is installed.

## Optional setup

"Get ready" has six steps in any order: household members, a contact in another region, the first meeting point, the package size, a second iPhone and an offline rehearsal. With a locked plan, the steps of the plan show "Locked" and not "Not done".

The package size is a budget from the [storage targets](SPECIFICATION.md#content-and-storage-targets). It changes only the storage line of the readiness check. It downloads nothing.

The rehearsal is a list of steps. The user can finish it only if all steps are marked and iOS reports no connection. The app cannot check that the user did a step. The rehearsal starts no network request.

"Get ready" also has a link to the [satellite screen](#satellite-connection). It is not a step, because many countries do not have these functions. The [earthquake check](EARTHQUAKE_CHECK.md) of the rooms is another link.

## Satellite connection

The screen shows before a trip which satellite functions Apple lists for the current country and the travel destinations: Emergency SOS, Messages and roadside assistance. It works offline and with a locked plan. The lists are in [Satellite.json](../Luchina/Resources/Satellite.json) and have the date of the check and a link to each source. [Country support](COUNTRY_SUPPORT.md#satellite-functions) records the review.

- "Not in the list of Apple" is not proof that no satellite service exists. A carrier can have its own service.
- The app reads only the model of the iPhone. It cannot see the country of purchase, the end of the free period or a satellite signal. The screen says so for the country of purchase.
- On an iPhone without these functions, the screen tells the user not to rely on satellite SOS and gives no satellite instructions.
- Find My by satellite is not on the screen, because Apple gives no list of countries for it.
- The user marks the steps before the trip. The app cannot check them. The steps depend on the functions of the selected countries.
- The app does not start SOS or the demo, and it sends nothing. The screen tells the user to call the local emergency number first.

## Readiness check

Each line shows its evidence or "Unknown". The check reads only the iPhone and does not prove that the household is ready.

| Line | Evidence | Needs attention |
| --- | --- | --- |
| Supplies | Categories with an estimate, the date of the oldest entry and items for review | A missing category or an item for review |
| Checklists | The date of the nearest [next check](CHECKLISTS.md#next-check) | A saved check that is due. Without a saved date, the line is only information |
| Voice for guides | An installed voice for the guide language | No voice |
| Voices for phrases | Languages with an installed voice | Never, because iOS has no voice for some languages |
| Saved maps | Name and publication date | No map, if the build can download packages |
| Free storage | The value from iOS | Less than the remaining budget and a reserve of 200 MB |
| Backup | The time when this iPhone saved the last file | Older than the review interval, or the agreed plan changed later |
| Exchange | The last contact with a trusted iPhone | A trusted iPhone without a contact, or a contact older than the review interval |
| Offline rehearsal | The time of the last rehearsal | Older than the review interval. No rehearsal is only information |
| Satellite connection | The functions in the lists of Apple for the current country and the travel destinations | Never. The line is only information, because many countries do not have these functions and the app cannot check the steps |
| Not available now | Tools, SMS, downloads and withdrawn guides | Never |

The review interval is the one that the user selected for the supplies. A date in the future shows as unknown, because the clock was wrong. A checklist with such a date needs a new check. A checklist can have its own interval.

With a locked plan the backup shows as unknown, because the app cannot compare the file with the plan. The app has no date for a change of the supplies, medicines or documents, so the line asks the user to save a new file after such a change.

The app records the date of a backup when iOS confirms the export. It does not know if the file still exists. A backup from a version before 0.11 shows as unknown.

## Simple view

The simple view shows the mode, the two status buttons, a call to a trusted person, the meeting point and the urgent guides in large rows. The user turns it on and off on Now.

A status is a local record. The user selects the recipient and confirms each message. A call uses a `tel:` link, and iOS asks before it starts the call. The app calls nobody without the user.

A call link shows only if the phone number is clear. The app accepts a national or an international number, and an extension after it. Letters, two numbers, a network code or "(0)" in an international number give no link. The list then shows the text and tells the user to check it.

## Urgent

Each screen that opens from Now has Urgent. The rhythm for CPR hides the plan. The plan locks after Urgent closes, because a lock removes the private screen below Urgent. An unlock that ends while Urgent is open has no effect. The app also locks the plan when it goes to the background.

## System functions

One widget, one control and one action open eight public functions: the urgent guides, the light, the compass, water, hospital, phrases, the fridge without power and the departure time for a walk. The user selects the function. The widget has a small size and two sizes for the lock screen. The control is available in Control Center, on the lock screen and for the Action button. Siri, Spotlight and the Shortcuts app show the action "Open a function".

An action only opens a screen. It turns nothing on, saves nothing and sends nothing. It works with a locked plan and does not ask for the plan. It opens the app, so the user must first unlock the iPhone. The function replaces the open screens and locks the plan. If the plan, a guide or a sheet is open at that time, the app asks first, because unsaved text and a running rhythm would be lost. This occurs if the app stayed in the foreground, for example with Control Center. It can also occur after a return from the background, if Settings, the tour or a guide is open again. If the urgent guides are already open, a request for them changes nothing.

A request for the urgent guides that starts the app or brings it back shows no question, because the background already closed the plan and stopped each rhythm. An unsaved choice in Settings is lost. If a guide returned after a call, the urgent guides replace it, and its step opens again when the user closes them. This rule applies until five seconds after the app becomes active, because the system can send the request before or after that moment.

A request waits until the app is active. It expires after 30 seconds, so the app does not open an old request.

The app registers no URL scheme, so only its own widgets can send a link. It accepts only the eight exact links.

Before the first setup, the urgent guides, the light, the compass and the phrases open above the setup. A request for water or a hospital then shows that there is no saved map.

No widget, control, action or notification contains data of the plan. The extension has no app group and no access to the Keychain, so it cannot read the plan. The widget shows only the name and the symbol of the function that the user selected. The two timers below show times of a public tool.

The system uses the language of the iPhone for these names. The language that the user selected in the app applies only in the app.

The values `urgent`, `light`, `compass`, `water`, `hospital`, `phrases`, `fridge` and `departure`, the name `OpenFunctionIntent` and the kinds `function` and `function.control` are in the saved shortcuts and widgets of the user. Do not change them.

### Guides in the search of the iPhone and in Siri

The search of the iPhone, Siri and the Shortcuts app can open a guide. The action is "Open a guide". The app gives the system the titles and the search words of the guides, not the instructions. An instruction without its conditions can cause harm, and a withdrawal must remove it at once. The index stays on the iPhone. It does not show which guides the user opened.

The [discreet guides](GUIDES.md#discreet-guides) are not in the index, in the suggestions or in the search of the action. The search history of the iPhone could show them to another person. If a discreet guide is the best result for a text in the action, the action finds nothing. The collections about violence, personal safety and digital safety tell the user about this limit.

The titles use the guide language. If the iPhone uses another supported language, a guide also has its title and words in that language, because Siri listens in the language of the iPhone. Siri learns the 50 most urgent titles for its phrases. The search of the iPhone and the action find the other guides.

The app replaces the whole index when the titles, the words or the language change, for example after a guide update or a withdrawal. The app must start for this. A request for a guide that is withdrawn opens no guide.

A request for a guide obeys the rules for the urgent guides: it shows no question if it starts the app or brings it back and no rhythm runs. If a guide returned after a call, the requested guide replaces it, and the first guide opens again at its step after the user closes the requested guide. If the request is for the same guide, the guide keeps its step. If the guide is already on the screen, a request for it changes nothing.

The names `OpenGuideIntent` and `GuideEntity` and the IDs of the guides are in the saved shortcuts of the user. Do not change them.

### Timers, notifications and Live Activities

The app keeps its two local notification groups: the supply review and the shelter timer. Their text contains no names and no quantities. Optional [contact alarms](ARCHITECTURE.md) use AlarmKit and not notifications, because an alarm also sounds in silent mode and with a Focus.

Two tools can show a timer on the lock screen and in the Dynamic Island as a Live Activity. The user starts each timer in the tool and can remove it there.

| Timer | Shown | Not shown |
| --- | --- | --- |
| Fridge without power | The time to the 4-hour limit and the clock time of the limit | If the door was opened or its state is unknown, if the start is doubtful, or after the power is back |
| Departure time for a walk | The time to the latest departure, its clock time and the latest time to turn back | If it is too late, or if the last time is more than 8 hours away |

[iOS ends a Live Activity after a maximum of eight hours](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities). Thus a longer limit has no timer. This applies to the freezer, with 24 or 48 hours, and to the shelter timer, with at least 24 hours. A shelter countdown that disappears before the period ends can look like a permission to go outside.

After the end, the timer shows that the limit passed. The clock time of the limit stays visible at all times. The fridge tool corrects or removes its timer when the user changes an answer or the start, or clears the entry. The departure tool does not save its entries. Thus it offers an update if the result is different from the timer. If the new result has no possible timer, the tool tells the user to remove the old one. An update does not extend the eight hours, so the app replaces a timer that would end too early.

iOS counts with the clock of the iPhone. The app corrects the fridge timer after a clock change only when the user opens the tool. iOS can remove a timer at any time. The tool tells the user about these limits. A timer holds no data of the plan, but each person who sees the iPhone can see it.

The app writes the texts of a timer in the language that the user selected. After a change of the language, the fridge timer keeps the old language until its tool opens. The departure timer keeps it until the user replaces it.

### Signing

The extension has the bundle identifier of the app with the suffix `.widgets` in each build type: `io.github.po4yka.luchina.debug.widgets`, `io.github.po4yka.luchina.beta.widgets`, `io.github.po4yka.luchina.rc.widgets` and `io.github.po4yka.luchina.widgets`. A build for the simulator needs no signing. For a physical iPhone, each used build type needs an App ID and a provisioning profile for the extension from the same team as the app. Automatic signing in Xcode can create them. No capability is necessary.

## Data

The mode, the tour, the simple view, the package size, the date of the last rehearsal and the date of the last backup are in `UserDefaults`. The marks on the steps of the rehearsal are in the [public file of the checklists](CHECKLISTS.md#storage). They contain no part of the plan. The plan format has no change.

## Open checks

Check the battery states, the voices, the free storage, the light, the compass and the question before a call on a physical iPhone. The simulator does not have these functions or simulates them.
