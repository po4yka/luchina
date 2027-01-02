# Guides

Each guide is one file in [Luchina/Resources/Guides](../Luchina/Resources/Guides). The file name is the ID. Xcode copies the folder, so a new guide does not change the project file. [GuideLibrary](../Luchina/App/GuideLibrary.swift) reads the files at first use. It leaves out an invalid file and keeps the others. The [verifier](../scripts/verify-guides.py) applies stricter rules in the script tests, which CI runs.

The regional emergency call guide stays in [Regions.json](../Luchina/Resources/Regions.json), because its text must agree with the numbers of the region. [Helplines](COUNTRY_SUPPORT.md#helplines) are in the same file. Each line names the IDs of its guides, so a guide file contains no helpline.

## Browse guides

In **Guides**, select **Browse guides**. The menu starts at **By topic**. You can also select a place, a person, a stage or a resource that is not available. Select a row to see its guides in order of urgency. Go back to change the selection. The selection does not limit [search](SEARCH.md). The regional call and the full list stay on the first screen. **Urgent** opens that list directly, including during setup. It also has a shortcut to **Fire and smoke** if the catalog has a visible guide for that topic.

[GuideTopics](../Luchina/App/GuideTopics.swift) groups only the guides that the current catalog can show. A guide can occur once in each of several collections. The number on a row counts only those guides. Empty collections do not appear. The regional call is separate. A new guide from a package without a topic appears under **Other guides**. [GuideBrowser](../Luchina/Features/Search/GuideBrowser.swift) reads the catalog again after a package change. The app does not save a history of selections.

**Personal safety and self-defence** has seven sections. Immediate danger opens first. The other sections cover the street and transport, violence and coercion, stalking and digital safety, self-defence and conflict prevention, children and helping others, and help after an incident. A section can also show a related guide from another topic, including domestic and sexual violence. Quick close is available in the list and in discreet guides. The topic count includes each visible ID once. A section with no visible guide stays hidden.

**Injuries, wounds and bites** follows **Health and first aid**. The topic has no row when the catalog has no available injury guides. The severe allergy guide stays under Health and first aid. A link to it can appear in bite and sting guides when both guides are available.

An injury guide puts the first action before the scope on screen and in speech. A shortcut goes to a step of the same guide. A related guide opens at its first step. Use Back to return to the previous step and its timer. The app omits unavailable and discreet guides from these links. Country instructions refer to the place of the incident. Do not infer it from the interface language.

Select **Evacuation, family and communication** in the menu to find guides by task. You can act now, find each other, contact your family, leave the danger area, check what to do after evacuation or prepare as a family. A task can include guides from different topics. The **Evacuation** and **No internet** modes on **Now** also show relevant guides with the plan locked.

**Communicate without the internet** (`offline-communication`) is the start of a group of thirteen guides. Its choices tell what still works: calls, Wi-Fi, some sites or nothing. The other guides cover preparation, walkie-talkies, messengers for phones nearby, LoRa radio, satellite devices, a local network, radio news, amateur radio, file transfer, privacy, practice and the exchange between iPhones with Luchina. Keep these rules when you change the group:

- Do not tell the user why a network does not work. Do not give a method to bypass a block.
- Do not promise a range, delivery or privacy. A test between the user's own addresses is the only useful measure of range.
- Tell the user to check the local law before the user buys or turns on a transmitter. Use `regional` for a country only when the source is about that country.
- `trusted-iphones` explains the exchange of the app. When you change the family exchange, the relay or large files, compare the guide with [ARCHITECTURE.md](ARCHITECTURE.md#family-exchange) and [SHARING.md](SHARING.md).
- Apple changes the country lists for satellite functions. Check them again when you update `satellite-communication`.

The offline mode also has three starting points for the twenty guides about coordination. The first step of `offline-communication` links to all three. Keep the existing choice of a communication method available.

- [Send a short update](../Luchina/Resources/Guides/short-message.json) covers a family message. Follow the links for a schedule, a messenger, a paper log, a written note, radio procedure and contact with neighbours. A message that a messenger accepts and a reply from the recipient are separate events.
- [Check an emergency alert](../Luchina/Resources/Guides/verify-alert.json) covers the source, area and time of an alert. Related guides cover conflicting reports, updates and cancellations, identity checks, scams, public posts and borrowed phones. Do not delay an urgent protective action to compare reports.
- [Prepare your phone](../Luchina/Resources/Guides/offline-phone.json) covers downloads and offline tests. The other preparation guides cover account access, a spare phone, a communication kit, a reference library and power. Never disconnect a device that someone needs for calls, alerts, medical equipment or alarms.

The log and the note are examples to copy on paper. These guides do not save contacts, send messages or check alerts online. The separate tools are in Family → Communication tools.

The first steps of `offline-library` and `local-network` link to [Share an offline library](../Luchina/Resources/Guides/shared-offline-library.json). The instructions use a separate Kiwix Hotspot. Luchina does not start a file server. The group can use local reference books, maps and notices. Check the source and date before sharing. Keep the iPhone for emergency calls available.

Some steps open a function of the app, for example Trusted iPhones. [GuideFunctions.swift](../Luchina/Features/GuideFunctions.swift) has the guide IDs and steps. If you add, remove or move a step in one of these guides, change this table. A function with private data opens in the Family tab, because Knowledge has no privacy cover. The links are not in urgent access or above the search results.

A step can link to a guide by its exact title in the language of the steps. Some steps also offer related actions by ID for that version of the guide. [GuideView](../Luchina/Features/KnowledgeView.swift) resolves each link in the current library. It omits a hidden or withdrawn target. Back returns to the previous step. Keep the first action in the text even if a link is available. A link must never be necessary to start an emergency action.

**Water, hygiene and sanitation** has six shortcuts under **What happened?** and five sections. Each guide in this topic belongs to one section. A shortcut repeats a guide from a section. Add each new ID to `WaterSection.ids` as well as to `GuideTopics.membership`. Check that the shortcuts and sections show only guides from the current catalog.

### Outdoor survival

Open **Guides → Outdoor survival** or **Browse guides → By topic → Outdoor survival**. The section is also available from urgent access before setup and with a locked plan. These routes use the same catalog. The ten subjects include related guides from first aid, supplies and disasters. **Immediate action** lists each urgent guide once. The top-level count is the number of distinct guides. If the catalog has no matching guides, the entry is absent. A blank search restores the entry. The emergency list still opens directly.

A step can offer a choice such as self-rescue or help from the bank. **Previous step** follows the choices that the reader made. A link to another guide opens it on the navigation stack. Use the navigation bar to return to the original step. Speech includes the scope at the start. The guide language applies to all choices. For the studies see [Outdoor survival studies](guide-scenes/README.md#outdoor-survival-studies).

### Extreme weather

[WeatherGuides](../Luchina/Features/WeatherGuides.swift) groups 27 guides under storms, heat, cold, floods, visibility and preparation or recovery. The situation menu filters these groups for home, street, car, nature or a person who needs help. Other topic lists still include the same guides. Browse by topic, Urgent and setup show the shortcut only if the current catalog has a weather guide. No plan data, location or connection is necessary.

Weather steps give the action before the scope. Each related link opens the first step. The current step keeps its position and timer when the reader goes back. A title in quotation marks in the instruction has priority over other related guides. The list excludes unavailable and discreet targets. Check both guide languages, the restricted catalog and all interface languages with `WeatherGuideTests`. Use `AccessTests/testWeatherFromLockedScreen` for the route through Urgent.

### Digital safety

The communication topic has five groups for digital safety and one group for the other communication guides.
An optional `digitalSection` value selects `tracking`, `accounts`, `threats`, `fraud` or `protection`.
These guides require `discreet: true`. See [review notes](DIGITAL_SAFETY.md).
The review code also covers the [digital warnings](../Luchina/Resources/DigitalSafety.xcstrings).
Use the `version` unit for an iOS release such as 17.5. Keep the dot in all languages. It is a version identifier.

The water and food collection has five [food sections](FOOD.md). It uses the interface language for the section names. It omits empty sections and keeps the other guides in urgency order.

### Water and ice safety

Select **By topic → Water and ice safety** or open the shortcut in **Urgent**. The shortcut requires a visible guide. The five sections in `WaterSafetySection` distinguish self-rescue, help for another person, care after a rescue, boats and vehicles, and prevention. The place **On the water** also includes other topics, such as floods. The language of the interface determines the section labels. The guide language determines the instructions, choices and voice.

Review all 34 guides. Check the first spoken action and the Stop control. For an ice rescue, take both paths after the attempt to climb out. For a child out of the water, compare the paths before and after the initial breaths. Check [the scene review](guide-scenes/README.md) separately. All builds include these guides. Check each destination again after a withdrawal.

### First aid

Open **First aid** from the guide list, also when the plan is locked. The first group contains urgent situations. The other groups include related guides from family, outdoor safety and other topics. The list only shows groups with available guides. Add each first aid ID once to `FirstAidSection` in [GuideBrowser](../Luchina/Features/Search/GuideBrowser.swift). Keep its main topic in `GuideTopics`.

A shortcut opens a step. **Back** returns to the step that had the shortcut. The reader keeps up to 64 previous steps in memory. It does not link to or from discreet guides. A timer belongs to one guide version and step. Select the time that has already passed before starting it. Select the countdown to see active timers and their instructions. Timers have no sound.

The gallery shows a study only for a guide with the same content code and step number. Check the scope, the text and the image together. See [the review records](../Luchina/Resources/Guides/Reviews) for the exact text that each model checked.

### Maintain the collections

- For each new bundled ID, add one entry to `GuideTopics.membership`. Select one main topic. The shared guide `sinking-car` belongs to both natural disasters and water safety. Both topics open the same instructions. Add places, people and unavailable resources only if the guide applies to them. Check the scope and the steps in both languages.
- For a safety guide, also add its ID to at least one list in `SafetySection.ids`. Put urgent action first. Keep the primary topic of a related guide.
- The catalog supplies **Immediate danger** for `immediate` and **Prepare in advance** for `plan`. Select at least one applicable stage for a `soon` guide. A stage helps people find a guide. It must not change the urgency or the order of the instructions.
- To add a collection, add a `GuideGroup` case, put it in one ordered list in `GuideGrouping.groups`, and add a symbol and a title. Translate the title in [GuideBrowser.xcstrings](../Luchina/Resources/GuideBrowser.xcstrings). Use the interface language for navigation and the selected guide language for the instructions. Keep navigation labels outside the catalogs that the approval covers.
- Run `python3 scripts/verify-regions.py` and `python3 scripts/verify-guides.py`. Check [GuideTopicsTests](../LuchinaTests/GuideTopicsTests.swift) and the browser flows in [SearchFlowTests](../LuchinaUITests/SearchFlowTests.swift). Check the list with a withdrawn guide too.

### Psychological support and crises

The following guides cover psychological support and crises. For help with abuse, see `help-someone-abused` in Domestic and sexual violence. Each guide has its own review and withdrawal record.

| Situation | Guides |
| --- | --- |
| Immediate danger | `suicidal-thoughts`, `suicide-concern`, `suicide-risk` (first aid for a witness), `self-harm-risk`, `frozen-or-unresponsive` |
| Fear and distress | `panic-attack`, `crisis-anxiety`, `acute-distress` |
| Children | `frightened-child`, `explain-crisis-to-child` |
| Recovery and continuing support | `after-disaster-support`, `bereavement`, `living-with-uncertainty`, `caregiver-exhaustion` |

Before the merge, check the references from `frozen-or-unresponsive` to `cpr-adult` and `recovery-position`. Test the call with and without a verified regional number. Do not place a real call. Check the first step, Quick close and the prompt before speech in both guide languages. The [scene register](guide-scenes/) keeps these instructions in text. The app does not play a scene for these steps.

## Publication check

The app shows each bundled guide in each build type. The list, search and speech get guides only from `GuideLibrary`, which leaves out an invalid file and a version on the withdrawal list. There is no approval flag and no launch argument for hidden guides.

The quality check is before the merge. `python3 scripts/verify-guides.py` runs in CI and fails in these cases:

- The review record is missing, its `wording` is not the code of the current wording, or its `content` is not the code of the current file.
- A finding has no resolution, also a finding on an earlier text.
- Models from fewer than two vendors checked the current wording, and [guide-review-gaps.json](../scripts/guide-review-gaps.json) does not name this text. The same rule applies to the shelter card.
- A guide has markup, and models from fewer than two vendors checked the markup of the exact current file.
- A link has an old code of the other guide.
- A card names a withdrawn card.

`python3 scripts/guide-format.py compare --base origin/main` also runs in CI. It fails if the pull request removes an earlier check or changes its model, version, date, codes or findings, or if one text has new markup and new words but the English words are the same.

The gap list contains the texts that did not have checks by two vendors when this rule started on 31 December 2026. Each entry has the SHA-256 code of its guide without markup, so a change of the wording or the data ends the gap. A change of the markup keeps the gap, but the markup still needs its own checks. Do not add an entry for a new or changed guide. Remove an entry when the two checks are complete. If a change of Guides.xcstrings makes the checks of many guides old, the owner decides between new checks and new entries.

The review record is a separate file with the same name in [Guides/Reviews](../Luchina/Resources/Guides/Reviews). It has two codes. `wording` identifies what the checks cover: all data of the guide file without its [markup](TEXT_FORMAT.md), and the interface text. In a link to another guide, the text of that guide takes the place of its file code. `content` identifies the exact file, and the app compares this code. Both codes cover the text of [Guides.xcstrings](../Luchina/Resources/Guides.xcstrings) in all languages, because a wrong warning or button near a step is as dangerous as a wrong step. For a discreet guide, the codes also cover the text of [DiscreetGuides.xcstrings](../Luchina/Resources/DiscreetGuides.xcstrings), which only these guides show. A change of that catalog does not affect the codes of the other guides. The app uses the same code to match a 3D study to its guide. A check counts if its `wording` is the current wording code. A check from before this rule has no `wording` if its text was already old. Two checks of the same file must have the same `wording`, so a copy of an old check does not count. After any change of the wording, a model must check it again before its entry counts for the new text. Put interface text that is not on a card in another catalog.

The app guides `meeting-point` and `share-status` explain the app and need no review record. Thus they cannot have markup. Do not add an ID to this exemption.

### German interface review on 1 January 2027

For [issue 294](https://github.com/po4yka/luchina/issues/294), OpenAI GPT-6 and Anthropic
Claude Opus 5.6 checked the changes relative to `3f8170903`. The scope of the two
new checks in each of 383 records is the shared interface change. The search prompt
now says “Versuch es mit einem anderen Wort.” The muted rhythm cue says “Kein Ton.
Folge dem sichtbaren Takt.” Both use the singular informal imperative. Neither
changes a step, a rate or a warning. These were model checks of the differences.
The earlier checks remain the evidence for the unchanged instructions.

The verifier checked the parent records before the change. All guide files have
the same bytes except the five destination codes in `after-drowning` and
`marine-injury`. The destinations and step numbers are the same. The scene
references use the new codes. The 112 entries in the gap list remain unchanged.
Neither interface check counts as a missing review of a guide in that list.

The [German catalog test](../scripts/tests/test_german_address.py) checks the
table, English key and complete German value of each [third-person use](../scripts/tests/german-third-person.json).
A new or changed sentence needs a context check. Use an explicit subject when
a reader can mistake the pronoun for an instruction. The review identified this
risk for an automatic shock, the other person's code, satellite functions, two
furniture warnings and a withdrawn guide. The German text now names the subject.
The shock sequence tells the reader to check that nobody touches the person
immediately before the description of the automatic device.

## Add a guide

1. Copy a similar file and set a new ID with lowercase letters and hyphens. Use version 1.
2. Find a current official source for each step. Record its title, publisher, HTTPS link, region, publication date, date checked and license. `published` is the date that the page prints for its last update or review. If the page prints no date, use the date from the server or the site map. If that date is not available or changes each day, use the date checked. In the pull request, name the pages with such a technical date.
3. Write each step in your own words, in English and Russian. Add [the translations](GUIDE_TRANSLATIONS.md) for the other languages. In `support`, name the source and the section that contains the passage. Do not copy a passage into this public repository if the license does not permit it.
4. Put each time, rate, age and quantity in `values`. Write `{name}` in the text. The verifier rejects a digit in the text. Add a `quote` of fewer than 15 words that contains the number. For a value inside a published range, add `within`. Do not calculate a value and do not state a medicine dose. The verifier compares each amount with its quote.
5. Add the review record with `content`, an empty list of `checks` and `null` as the `decision`. Run `python3 scripts/verify-guides.py`. It gives the code for `content`.
6. Complete the content review below and resolve each finding before the merge. The guide is visible to users as soon as the change merges.

| Field | Content |
| --- | --- |
| `format` | Use 1 for linear steps or groups of alternatives. Use 2 for explicit step destinations. |
| `urgency` | `immediate` for a threat to life, `soon` for other urgent help, `plan` for preparation. The list uses this order. A new `immediate` guide also needs a place in `GuideLibrary.urgentOrder`: first by how fast the condition kills, then by how much a helper can do. |
| `medical` | Always `true`. The card then shows "Not reviewed by a medical professional." |
| `discreet` | Optional. `true` for a guide that can put the reader in danger if another person sees it open, for example about violence at home. An absent field means `false`. See [Discreet guides](#discreet-guides). |
| `scope` | The people and conditions that the guide applies to. Format 1 shows it above the first action except in weather guides, injury guides, discreet guides and immediate or soon family guides, which show it below. In landscape, the first action comes before the scope in all guides, because a low screen has no space for both. Format 2 puts the action first on every step and reads the scope after the first action. |
| `terms` | Search words, including common spelling variants |
| `anchor` | Format 1 only. Optional stable name for a step. Use lowercase ASCII letters and single hyphens between words. Each name must be unique in the guide. |
| `next` | Format 1 only. Optional number of a later step in this branch. The first step is one. Back returns to the step before the jump. |
| `entries` | Format 1 only. To open a numbered step in another guide, give the `guide` ID, one-based `step` above one, exact target `content` code and a `label` in both languages. Check this step again if the code changes. A hidden, withdrawn, discreet or changed target has no button. Prefer named steps when available. |
| `links` | Use one link format per step. Use `guide-id` for the first step in either format. Only format 1 accepts `guide-id#anchor` for a named step and requires at least one entry if this field is present. Remove duplicates. Review both languages of each target title. The app shows links only to available guides. For a link to a specific version, use labelled shortcuts. Each has a bilingual `label`, a target `guide`, its exact `version` and a one-based `step`. Include essential instructions in the step itself. A shortcut cannot make a withdrawn guide available. |
| `choice` | Format 1 only. Optional label in both guide languages. It starts a group of steps for one alternative. |
| `choices` | Format 2 only. Optional list of labelled destinations in place of Next. |
| `end` | Format 2 only. Set to `true` to finish a path. |
| `category` | Optional label in both guide languages. The reader can select another step in the same uninterrupted group of labelled steps. Put required safety checks before the group. |
| `speech` | Optional text for a step if the voice reads the normal text incorrectly. A step with a table must have it. Without this field, the voice reads the plain text. |
| `timer` | Optional name of a value in seconds, minutes or hours. The step shows a countdown. The timer does not detect when care starts or ends. |
| `timerEnd` | Optional message in both guide languages. It replaces the default visual and spoken timer alert when a minimum wait can differ from the full wait. |
| `timerAction` | Optional reminder in English and Russian. Include the event that starts the interval and the action at the end. The content code also covers the elapsed time control. |
| `rhythm` | Optional name of a value per minute. The step shows the sound and the visible beat. |
| `shortcuts` | Format 1 only. Optional list of actions. Each item has a bilingual `label` and a distinct later `step` number in the same branch. The first step is 1. Next still reads the full sequence. Back returns to the step that contained the shortcut. |
| `regional` | Both formats. Optional map from the current two-letter country code to bilingual `text` and its own `support`. Use the default text elsewhere. A regional instruction keeps the step destinations. The app does not use the default speech or study for it. It shows a picture only if the regional text places the picture. |
| `illustrations` | Optional list of pictures. Each entry has the `name` of an image set, a `label` in both languages and the `sha256` of the files in the set. The text gives the place of a picture, as [Text format](TEXT_FORMAT.md#pictures) tells. The app shows a picture that the text does not place after the text. The content code covers this value, so a new image needs a new review. The verifier prints the value. |

## Routes within a guide

Use format 2 when the first action depends on the situation. Keep the format 1 fields `choice` and `shortcuts` separate from format 2 routes. The first step must give any action that cannot wait for a choice. Keep all essential instructions in the guide. A link can disappear after a withdrawal.

- A step can have a list of `choices`. Each entry has a `label` in English and Russian and one destination. Use `step` for a later step number, starting at one, or `guide` for a related guide ID. Include at least two distinct labels and at least one step in the same guide. The reader must select a route before continuing.
- Set `end` to `true` on the last step of an early branch. Back follows the selected route. The verifier rejects unreachable steps and cycles within a guide.
- Use `links` for optional guide IDs. Only visible guides can open. Discreet guides cannot send or receive links. A reference in prose or speech must not name a withdrawn guide.
- For a non-discreet format 2 guide, add `callWarning` in both guide languages when using a phone could cause harm or delay escape. The warning stays near the call control and precedes each spoken action. The app does not make a call automatically.
- The industrial and transport collection in `GuideTopics.incidentGroups` spans several topics. Keep one primary topic for each guide. Show a section only if it has a visible guide. Use the same ID for all entry points.
- Use `continuations` for a reviewed entry step in another guide. Supply a bilingual `label`, a target `guide`, its `step` and its exact `content` code. Back cannot return to earlier steps of that guide. A change to the target hides the shortcut until the author checks the destination again.
- For format 2, the reader sees and hears the first action before the scope. Stop, a new step, leaving the screen and the background event cancel pending speech. For guides with choices, search can match a later step but must show the first step.

Before merge, check every guide title in the instructions, speech, labels and regional text.
The verifier checks each named guide, including the second title in a pair.
A guide that the text names must be available even if the button for it is optional.

The guide language controls step text and shortcut labels. The region controls which local instructions appear in the guide, search and answers. The review code covers these fields. In a discreet guide, speech and answer excerpts include the scope after the action. A link from a discreet guide keeps quick close and speech confirmation active until the reader returns. The app does not save this route.

## Children, older adults and pets

The family topic includes the guides for a missing child and a missing relative. See the [roadmap](ROADMAP.md#children-older-adults-and-pets) for the complete count. Speech includes the scope of each family guide. Keep the first action short. Give the conditions for that action in the step itself.

To link to a related guide, put its exact title in curly double quotes in English and in « » in Russian. The app looks for a title in the current step and in the scope on the first step. A target must be in the current library. Keep the immediate action in the original guide in case the link is unavailable.

For animal care, use the ID `pets` or the prefix `pet-`. Give the veterinary action in the text. Hide the regional call button for veterinary care. Keep it on the first step of `pets` and `pet-evacuate`, where a person must call the fire service. In `pet-breathing`, keep the airway check before the links to compressions and rescue breaths. A bite to a person still needs the human first aid guide.

### Links and choices

Use format 1 for linear guides and groups of alternatives, including water, hygiene and sanitation.
Do not use `choices` or `end` in format 1. Before merge, verify that each link
from the guide goes to a valid guide that has not been withdrawn.

Use a link to a named step only if the reader can start there safely. Put the conditions and warnings at that step. For example, [diaper-change](../Luchina/Resources/Guides/diaper-change.json) links to `hygiene-without-water#wash`. Keep the name when you move the step. If its meaning changes, check each guide that links to it. The verifier rejects links to the same guide, unknown guides and missing steps. [KnowledgeView](../Luchina/Features/KnowledgeView.swift) checks the current catalog again after an update. It omits a link if the guide is hidden or the step is missing. Only personal safety and discreet routes can open a discreet target. Back returns to the source guide.

For format 1 alternatives, give the common safety instructions in the first step. Put the first `choice` on the second step. Supply at least two choices. A path ends before the next choice or at the end of the guide. Back from the start of a path returns to the choices. In [tap-water-notice](../Luchina/Resources/Guides/tap-water-notice.json), the reader can select an unknown notice, a boil water notice, a ban on drinking or a ban on all use. Check each path separately in both languages. Check that Next cannot enter a different path.

For drinking water, hygiene and sanitation, speech includes the scope and the selected choice before the instruction. [AnswerFinder](../Luchina/Features/Answers/AnswerFinder.swift) searches all steps but returns the scope and the first step. This keeps a quantity or a timer with its safety conditions. Check both the written and spoken instructions. Keep the source for each unit and quantity. For a mixture, check that the quantities refer to the same product, strength, volume and use. Keep the [container cleaning instructions](../Luchina/Resources/Guides/water-containers.json) separate from [drinking water treatment](../Luchina/Resources/Guides/safer-water.json).

### Conditional steps

Use format 2 for explicit destinations, as in [Fire at home](../Luchina/Resources/Guides/home-fire.json).
A reader that cannot follow these branches must reject format 2.
Do not use `choice`, `anchor`, `shortcuts` or links to named steps in this format.

- `choices` replaces Next. Supply at least two distinct labels in English and
  Russian. For each choice, set either `step` (a later step, counted from one)
  or `guide` (an optional guide ID). Keep at least one route within the guide.
- `end: true` finishes a path even when more steps follow. Do not include
  choices on that step. Without either field, continue in order. All steps must
  be reachable from the start. Previous follows the steps that the reader took.
- `links` and external choices use plain guide IDs. Each target must exist
  and must not be discreet. Do not repeat a target on the same step. The app
  omits a button when the target is unavailable. Keep each path complete
  without buttons for withdrawn guides.
  Keep an urgent action in the text even if the next guide explains it in detail.
- Read the scope with the first instruction. Open a conditional guide at the
  first step when the reader comes from an answer. A later step can apply only
  to a person who made a specific choice.

### Dates for water and sanitation sources

The following sources use technical dates in `published`. Use the source keys in the guide files to find the URLs. For other sources, check the date on the page or document.

| Date | Basis | Source keys and publishers |
| --- | --- | --- |
| 2024-06-06 | PDF metadata | `oregon` (Oregon Department of Emergency Management) |
| 2024-07-18 | PDF metadata | `nj` (New Jersey Department of Health) |
| 2024-11-29 | PDF file name. The leaflet gives only the month and year. | `scotland` in [emergency-laundry](../Luchina/Resources/Guides/emergency-laundry.json) (NHS Scotland) |
| 2026-12-26 | Date checked | `dohtoilet` in [no-running-water](../Luchina/Resources/Guides/no-running-water.json) (Washington State Department of Health) |
| 2026-12-29 | Date checked | `dohtoilet` in the other guides (Washington), `kctoilet` (King County), `seattle`, `portland`, `sewer` (Sunnyvale), `livonia`, `sanj` (San Joaquin County) |
| 2026-12-29 | Date checked | `phila` (Philadelphia Water Department), `frost` (Henrico County), `station` (Alaska), `ge` (United Water Supply Company of Georgia) |
| 2026-12-30 | Date checked | `firecall` ([North Yorkshire Fire and Rescue Service](https://www.northyorksfire.gov.uk/contact/making-a-999-call/)) in [gas-cylinder](../Luchina/Resources/Guides/gas-cylinder.json) and [gas-cylinder-fire](../Luchina/Resources/Guides/gas-cylinder-fire.json) |

## Discreet guides

Use `discreet` if the reader can be in danger because another person sees the guide. The app then changes these things:

- It does not open the guide again after the app was in the background, also after a call. It does not keep the step or a timer. Other guides open at the same step. An ordinary guide that waits below a discreet guide also closes.
- Each step shows Quick close. One tap stops speech, closes all screens, locks the plan and shows the start screen without the search text. Unsaved text in an open editor or in Settings is lost. The question before reading also has this button.
- The app asks before it reads a step aloud.
- Each step warns about call history. The call needs no additional tap. A discreet guide can supply a more specific `callWarning` in the first nine interface languages. The translation files have it for the other languages. Cite the source in the first step. The content code includes the warning. If the field is absent, the screen uses the shared warning.
- The search of the iPhone, Siri and the Shortcuts app do not show the guide and cannot open it.
- A widget, Siri or the Action button replaces the guide without a question, because a fast close is safer here.
- The card shows "Not reviewed by a specialist in support for victims of violence." below the medical line, except for `suicidal-thoughts`, `suicide-concern` and `self-harm-risk`. These three guides use the same privacy controls and keep the medical notice.

The violence collection and a nonempty search also offer Quick close. A related link uses the visible catalog and keeps the next guide discreet, even for first aid. The warning before online links covers call, message and browser history. The [country register](COUNTRY_SUPPORT.md#help-without-speaking) separates emergency text services from support.

The list and the search show the title of a discreet guide as usual. The mode does not hide the app and does not remove all traces. Do not promise this in a guide. See [the limits](SECURITY.md#another-person-picks-up-the-phone).

To test the mode, start a Debug simulator build with `-discreetGuide burns`. The argument marks one bundled guide as discreet. Device builds and Release builds ignore it.

## Content review

Give each model the card and the source passages only. Do not include your conclusions or the answer of another model. Ask for missing steps, changed order, changed limits, unsupported claims, differences between the languages and unclear wording. Keep passages that you cannot publish outside the repository.

Resolve each finding from the source, not by a vote. If a resolution changes the content, increase the version if the previous version was released, and ask the models to check the changed card. Include the interface text around the steps in the check. Add one entry for each model. The verifier and the app accept only the vendor names in their fixed list, so one vendor cannot count twice:

```json
{
  "vendor": "Vendor name",
  "model": "Exact model version",
  "version": 1,
  "date": "2026-12-26",
  "content": "Content code of the file that the model checked",
  "wording": "Wording code of the same file",
  "findings": [{ "text": "What the model found", "resolution": "What the source shows and what changed" }]
}
```

Use `null` as the resolution of an open finding while you work. The verifier fails until each finding has a resolution. Add an entry only for a check that took place. If a model is not available, add nothing and name the missing check in the pull request.

The owner can read the card, the sources and the findings at any time and record a decision. The record is optional and does not control visibility. Only record a decision that the owner made:

```json
"decision": { "result": "approved", "by": "owner", "date": "2026-12-26", "version": 1, "content": "Content code" }
```

After a later change of the content, remove the decision, update `content` and `wording`, and repeat the review. A card in the bundled withdrawal list is not visible, so correct or withdraw each card that names it in the same change. The app itself keeps the first card, because a missing link is less dangerous than a missing stroke card. To take a card away from users, withdraw it.

## Format a guide

Markup can change only how a step looks. [TEXT_FORMAT.md](TEXT_FORMAT.md) has the syntax. Change the words in a different pull request. Do not change `version` or `updated` for markup, because the wording code covers them.

1. Add the same markup in English, in Russian and in the 26 translations.
2. Run `python3 scripts/guide-format.py compare --markup`. It shows each changed guide and language and fails if a word or other data changed. Add the IDs of the formatted guides if the branch also has other changes. The base is `origin/main`. Use `--base` for a different commit.
3. Run `python3 scripts/guide-format.py refresh`. It updates the codes in the review records, the links, the translations, [StudySources.json](../Luchina/Resources/StudySources.json), [GuideScenes.json](../Luchina/Resources/GuideScenes.json) and the [scene registers](guide-scenes/). It changes a code only if the code was correct in the base and the wording is the same.
4. Run `python3 scripts/guide-format.py prompt burns` for each guide and give the output to models from two vendors. Give no other context. The answer is JSON with the content code and the findings.
5. Run `python3 scripts/guide-format.py record burns OpenAI exact-model-name < answer.json` for each answer. The command refuses an answer about an earlier file. Write a resolution for each finding in `formatting`. If a finding changes the markup, repeat steps 2 to 5.
6. Run `python3 scripts/verify-guides.py` and the script tests.

A change of the markup also changes the file of each guide that links to it. If that guide has markup, repeat its markup checks too.

## Withdraw a guide

Add the ID, versions, date and reason to [GuideWithdrawals.json](../Luchina/Resources/GuideWithdrawals.json). The app hides these versions without a connection. A corrected guide needs a higher version. If the list is not readable, the app hides all guides from files and keeps the emergency call. A signed package can also withdraw a version. The app keeps this withdrawal offline. See [Guide updates and withdrawal](PACKAGES.md#guide-updates-and-withdrawal).

```json
{ "id": "burns", "versions": [1], "date": "2026-12-26", "reason": "Wrong cooling time" }
```
