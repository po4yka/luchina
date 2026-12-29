# Guides

Each guide is one file in [Luchina/Resources/Guides](../Luchina/Resources/Guides). The file name is the ID. Xcode copies the folder, so a new guide does not change the project file. [GuideLibrary](../Luchina/App/GuideLibrary.swift) reads the files at first use. It leaves out an invalid file and keeps the others. The [verifier](../scripts/verify-guides.py) applies stricter rules in the script tests, which CI runs.

The regional emergency call guide stays in [Regions.json](../Luchina/Resources/Regions.json), because its text must agree with the numbers of the region. [Helplines](COUNTRY_SUPPORT.md#helplines) are in the same file. Each line names the IDs of its guides, so a guide file contains no helpline.

## Browse guides

In **Guides**, select **Browse guides**. The menu starts at **By topic**. You can also select a place, a person, a stage or a resource that is not available. Select a row to see its guides in order of urgency. Go back to change the selection. The selection does not limit [search](SEARCH.md). The regional call and the full list stay on the first screen. **Urgent** opens that list directly, including during setup.

[GuideTopics](../Luchina/App/GuideTopics.swift) groups only the guides that the current catalog can show. A guide can occur once in each of several collections. The number on a row counts only those guides. Empty collections do not appear. The regional call is separate. A new guide from a package without a topic appears under **Other guides**. [GuideBrowser](../Luchina/Features/Search/GuideBrowser.swift) reads the catalog again after a package change. The app does not save a history of selections.

Select **Evacuation, family and communication** in the menu to find guides by task. You can act now, find each other, contact your family, leave the danger area, check what to do after evacuation or prepare as a family. A task can include guides from different topics. The **Evacuation** and **No internet** modes on **Now** also show relevant guides with the plan locked.

A step can link to a guide by its exact title in the language of the steps. Some steps also offer related actions by ID for that version of the guide. [GuideView](../Luchina/Features/KnowledgeView.swift) resolves each link in the current library. It omits a hidden or withdrawn target. Back returns to the previous step. Keep the first action in the text even if a link is available. A link must never be necessary to start an emergency action.

**Water, hygiene and sanitation** has six shortcuts under **What happened?** and five sections. Each guide in this topic belongs to one section. A shortcut repeats a guide from a section. Add each new ID to `WaterSection.ids` as well as to `GuideTopics.membership`. Check that the shortcuts and sections show only guides from the current catalog.

### Extreme weather

[WeatherGuides](../Luchina/Features/WeatherGuides.swift) groups 27 guides under storms, heat, cold, floods, visibility and preparation or recovery. The situation menu filters these groups for home, street, car, nature or a person who needs help. Other topic lists still include the same guides. Browse by topic, Urgent and setup show the shortcut only if the current catalog has a weather guide. No plan data, location or connection is necessary.

Weather steps give the action before the scope. Each related link opens the first step. The current step keeps its position and timer when the reader goes back. A title in quotation marks in the instruction has priority over other related guides. The list excludes unavailable and discreet targets. Check both guide languages, the restricted catalog and all interface languages with `WeatherGuideTests`. Use `AccessTests/testWeatherFromLockedScreen` for the route through Urgent.

### Water and ice safety

Select **By topic → Water and ice safety** or open the shortcut in **Urgent**. The shortcut requires a visible guide. The five sections in `WaterSafetySection` distinguish self-rescue, help for another person, care after a rescue, boats and vehicles, and prevention. The place **On the water** also includes other topics, such as floods. The language of the interface determines the section labels. The guide language determines the instructions, choices and voice.

In a Debug build, start with `-showHiddenGuides` to review all 34 guides. Check the first spoken action and the Stop control. For an ice rescue, take both paths after the attempt to climb out. For a child out of the water, compare the paths before and after the initial breaths. Check [the scene review](guide-scenes/README.md) separately. In a normal build the approval and withdrawal rules apply to each guide and destination.

### Maintain the collections

- For each new bundled ID, add one entry to `GuideTopics.membership`. Select one main topic. The shared guide `sinking-car` belongs to both natural disasters and water safety. Both topics open the same instructions. Add places, people and unavailable resources only if the guide applies to them. Check the scope and the steps in both languages.
- The catalog supplies **Immediate danger** for `immediate` and **Prepare in advance** for `plan`. Select at least one applicable stage for a `soon` guide. A stage helps people find a guide. It must not change the urgency or the order of the instructions.
- To add a collection, add a `GuideGroup` case, put it in one ordered list in `GuideGrouping.groups`, and add a symbol and a title. Translate the title in [GuideBrowser.xcstrings](../Luchina/Resources/GuideBrowser.xcstrings). Use the interface language for navigation and the selected guide language for the instructions. Keep navigation labels outside the catalogs that the approval covers.
- Run `python3 scripts/verify-regions.py` and `python3 scripts/verify-guides.py`. Check [GuideTopicsTests](../LuchinaTests/GuideTopicsTests.swift) and the browser flows in [SearchFlowTests](../LuchinaUITests/SearchFlowTests.swift). Check the published subset and the full list separately. Use `-showHiddenGuides` only for the full list in Debug.

## Approval gate

The app hides a guide until the owner approves it. The list, search and speech get guides only from `GuideLibrary`. A guide is visible when all these conditions are true:

- Models from two or more vendors checked this exact content.
- Each finding in the record has a resolution, also a finding on an earlier text.
- The owner's decision is `approved` for this exact content.
- The withdrawal list does not contain this version.

The review record is a separate file with the same name in [Guides/Reviews](../Luchina/Resources/Guides/Reviews). A content code identifies the content. It covers all bytes of the guide file and the text of [Guides.xcstrings](../Luchina/Resources/Guides.xcstrings) in all languages, because a wrong warning or button near a step is as dangerous as a wrong step. For a discreet guide, the code also covers the text of [DiscreetGuides.xcstrings](../Luchina/Resources/DiscreetGuides.xcstrings), which only these guides show. A change of that catalog does not affect the codes of the other guides. The app and the verifier calculate the code independently. After any change of the covered content, the old checks and the old decision do not count. Put interface text that is not on a card in another catalog.

The guides `meeting-point` and `share-status` explain the app. Their bundled versions are exempt. A version from a package needs a review record. Do not add an ID to this exemption. A development build shows hidden guides with the launch argument `-showHiddenGuides`. A release build ignores it.

## Add a guide

1. Copy a similar file and set a new ID with lowercase letters and hyphens. Use version 1.
2. Find a current official source for each step. Record its title, publisher, HTTPS link, region, publication date, date checked and license. `published` is the date that the page prints for its last update or review. If the page prints no date, use the date from the server or the site map. If that date is not available or changes each day, use the date checked. In the pull request, name the pages with such a technical date.
3. Write each step in your own words, in English and Russian. In `support`, name the source and the section that contains the passage. Do not copy a passage into this public repository if the license does not permit it.
4. Put each time, rate, age and quantity in `values`. Write `{name}` in the text. The verifier rejects a digit in the text. Add a `quote` of fewer than 15 words that contains the number. For a value inside a published range, add `within`. Do not calculate a value and do not state a medicine dose. The verifier compares each amount with its quote.
5. Add the review record with `content`, an empty list of `checks` and `null` as the `decision`. Run `python3 scripts/verify-guides.py`. It gives the code for `content`.
6. Complete the content review below. Put the guide in the pull request under "Needs the owner's decision".

| Field | Content |
| --- | --- |
| `urgency` | `immediate` for a threat to life, `soon` for other urgent help, `plan` for preparation. The list uses this order. A new `immediate` guide also needs a place in `GuideLibrary.urgentOrder`: first by how fast the condition kills, then by how much a helper can do. |
| `medical` | Always `true`. The card then shows "Not reviewed by a medical professional." |
| `discreet` | Optional. `true` for a guide that can put the reader in danger if another person sees it open, for example about violence at home. An absent field means `false`. See [Discreet guides](#discreet-guides). |
| `scope` | The people and conditions that the guide applies to. Format 1 shows it above the first action except in weather guides, which show it below. Format 2 puts the action first on every step and reads the scope after the first action. |
| `terms` | Search words, including common spelling variants |
| `anchor` | Optional stable name for a step. Use lowercase ASCII letters and single hyphens between words. Each name must be unique in the guide. |
| `links` | Optional list of links to other guides. Use `guide-id` for the first step or `guide-id#anchor` for a named step. Give at least one link and remove duplicates. Use both languages of the target title in the review. The app shows links only to available guides. The verifier checks explicit links and titles in the text before approval. |
| `choice` | Optional label in both guide languages. It starts a group of steps for one alternative. |
| `speech` | Optional text for a step if the voice reads the normal text incorrectly |
| `timer` | Optional name of a value in minutes or seconds. The step shows a countdown. |
| `timerEnd` | Optional message in both guide languages. It replaces the default visual and spoken timer alert when a minimum wait can differ from the full wait. |
| `rhythm` | Optional name of a value per minute. The step shows the sound and the visible beat. |
| `shortcuts` | Optional list of actions. Each item has a bilingual `label` and a distinct later `step` number in the same branch. The first step is 1. Next still reads the full sequence. Back returns to the step that contained the shortcut. |
| `regional` | Optional map from current country code to bilingual `text` and `support`. The default text applies elsewhere. Do not use the default speech, image or study for a regional instruction. |
| `illustration` | Optional `name` of an image set, a `label` in both languages and the `sha256` of the files in the set. The content code covers this value, so a new image needs a new review. The verifier prints the value. |

## Routes within a guide

Use format 2 when the first action depends on the situation. Keep the format 1 fields `choice` and `shortcuts` separate from format 2 routes. The first step must give any action that cannot wait for a choice. Keep all essential instructions in the guide. A link can disappear after a withdrawal.

- A step can have a list of `choices`. Each entry has a `label` in English and Russian and one destination. Use `step` for a later step number, starting at one, or `guide` for a related guide ID. Include at least two distinct labels and at least one step in the same guide. The reader must select a route before continuing.
- Set `end` to `true` on the last step of an early branch. Back follows the selected route. The verifier rejects unreachable steps and cycles within a guide.
- Use `links` for optional guide IDs. Only visible guides can open. Discreet guides cannot send or receive links. A reference in prose or speech still requires the target to have approval.
- For a non-discreet format 2 guide, add `callWarning` in both guide languages when using a phone could cause harm or delay escape. The warning stays near the call control and precedes each spoken action. The app does not make a call automatically.
- The industrial and transport collection in `GuideTopics.incidentGroups` spans several topics. Keep one primary topic for each guide. Show a section only if it has a visible guide. Use the same ID for all entry points.

### Links and choices

Use a link to a named step only if the reader can start there safely. Put the conditions and warnings at that step. For example, [diaper-change](../Luchina/Resources/Guides/diaper-change.json) links to `hygiene-without-water#wash`. Keep the name when you move the step. If its meaning changes, check each guide that links to it. The verifier rejects links to the same guide, unknown guides and missing steps. [KnowledgeView](../Luchina/Features/KnowledgeView.swift) checks the current catalog again after an update. It omits a link if the guide is hidden or discreet, or if the step is missing. Back returns to the source guide.

For alternatives, give the common safety instructions in the first step. Put the first `choice` on the second step. Supply at least two choices. A path ends before the next choice or at the end of the guide. Back from the start of a path returns to the choices. In [tap-water-notice](../Luchina/Resources/Guides/tap-water-notice.json), the reader can select an unknown notice, a boil water notice, a ban on drinking or a ban on all use. Check each path separately in both languages. Check that Next cannot enter a different path.

For water, hygiene and sanitation, speech includes the scope and the selected choice before the instruction. [AnswerFinder](../Luchina/Features/Answers/AnswerFinder.swift) searches all steps but returns the scope and the first step. This keeps a quantity or a timer with its safety conditions. Check both the written and spoken instructions. Keep the source for each unit and quantity. For a mixture, check that the quantities refer to the same product, strength, volume and use. Keep the [container cleaning instructions](../Luchina/Resources/Guides/water-containers.json) separate from [drinking water treatment](../Luchina/Resources/Guides/safer-water.json).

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

## Step navigation

Format 2 uses explicit destinations. It cannot mix these choices with the format 1 choice or shortcut fields. Steps in the files start at 1. Keep an immediate instruction complete if a related guide is unavailable.

| Step field | Rule |
| --- | --- |
| `choices` | Supply at least two different labels in both guide languages. Give each choice one later `step` or another `guide`. At least one choice must lead to a step in this guide. Choices replace Next. |
| `end` | Use `true` to end a path before the last step. Do not combine it with choices. |
| `links` | List optional guide IDs. Hide a link if the target is unavailable or discreet. |
| `continuations` | Supply a bilingual `label`, a target `guide`, its `step` and its exact `content` code. Review the target before approval. A change to the target hides the shortcut until the author checks the destination again. |

The verifier rejects unreachable steps. Back follows the steps the reader visited. A continuation starts a new path at the specified step. A search answer cannot quote a later step in isolation if the guide has choices. The first step of an immediate format 2 guide presents and reads the action before the scope. Stop, a new step, leaving the screen and the background event cancel pending speech.

## Discreet guides

Use `discreet` if the reader can be in danger because another person sees the guide. The app then changes these things:

- It does not open the guide again after the app was in the background, also after a call. It does not keep the step or a timer. Other guides open at the same step. An ordinary guide that waits below a discreet guide also closes.
- Each step shows Quick close. One tap stops speech, closes all screens, locks the plan and shows the start screen without the search text. Unsaved text in an open editor or in Settings is lost. The question before reading also has this button.
- The app asks before it reads a step aloud.
- Each step warns about call history. The call needs no additional tap. A discreet guide can supply a more specific `callWarning` in all nine interface languages. Cite the source in the first step. The content code includes the warning. If the field is absent, the screen uses the shared warning.
- A widget, Siri or the Action button replaces the guide without a question, because a fast close is safer here.
- The card shows "Not reviewed by a specialist in support for victims of violence." below the medical line.

The list and the search show the title of a discreet guide as usual. The mode does not hide the app and does not remove all traces. Do not promise this in a guide. See [the limits](SECURITY.md#another-person-picks-up-the-phone).

To test the mode, start a Debug simulator build with `-showHiddenGuides -discreetGuide burns`. The second argument marks one bundled guide as discreet. Device builds and Release builds ignore it.

## Content review

Give each model the card and the source passages only. Do not include your conclusions or the answer of another model. Ask for missing steps, changed order, changed limits, unsupported claims, differences between the languages and unclear wording. Keep passages that you cannot publish outside the repository.

Resolve each finding from the source, not by a vote. If a resolution changes the content, increase the version if the previous version was released, and ask the models to check the changed card. Include the interface text around the steps in the check. Add one entry for each model. The verifier and the app accept only the vendor names in their fixed list, so one vendor cannot count twice:

```json
{
  "vendor": "Vendor name",
  "model": "Exact model version",
  "version": 1,
  "date": "2026-12-26",
  "content": "Content code of the text that the model checked",
  "findings": [{ "text": "What the model found", "resolution": "What the source shows and what changed" }]
}
```

Use `null` as the resolution of an open finding. Add an entry only for a check that took place. The app counts each entry as a check by its vendor. If a model is not available, add nothing: the guide stays hidden without the second vendor.

The owner reads the card, the sources and the findings, then decides. Only record a decision that the owner made. This is a change of data only:

```json
"decision": { "result": "approved", "by": "owner", "date": "2026-12-26", "version": 1, "content": "Content code" }
```

A later change of the content hides the guide in the app, and the verifier fails. Remove the decision and repeat the review. The verifier requires each target of an approved guide to be available. Approve the target first. If guides link to each other, complete the review for each and record the owner's decisions in the same change. A card in the bundled withdrawal list counts as hidden, so correct or withdraw each card that names it in the same change. The app itself does not hide the first card, because a missing link is less dangerous than a missing stroke card. Use `rejected` to record a refusal.

## Withdraw a guide

Add the ID, versions, date and reason to [GuideWithdrawals.json](../Luchina/Resources/GuideWithdrawals.json). The app hides these versions without a connection. A corrected guide needs a higher version. If the list is not readable, the app hides all guides from files and keeps the emergency call. A signed package can also withdraw a version. The app keeps this withdrawal offline. See [Guide updates and withdrawal](PACKAGES.md#guide-updates-and-withdrawal).

```json
{ "id": "burns", "versions": [1], "date": "2026-12-26", "reason": "Wrong cooling time" }
```
