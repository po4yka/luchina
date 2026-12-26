# Luchina interface design

Luchina helps people use a household plan without internet access. On Now, the user can identify the current mode, find the next action and record a status. Keep these tasks usable in low light, with large text and with one hand.

Follow the [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/), [accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility) and [Liquid Glass guidance](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass) for iPhone on iOS 27.3.

## Setup and settings

Use the same native form for initial setup and later changes. Show the language in its own language. Show the current country and home country in the selected language. Keep formats, guide language, saved destinations and the home time zone independent. Let the user search by name or code and keep Worldwide easy to find. The preview shows the currency for new entries and the availability of regional information.

During setup, keep Urgent and the manual network check available. On Now, show Settings even when the plan is locked. Preview changes inside the form. Apply them on Continue or Save. Cancel must preserve the previous selection. Follow the [language and region rules](docs/LOCALIZATION.md) for fallback behavior.

## Navigation

Use five stable tabs with one `NavigationStack` per tab inside the system `TabView`. Keep locked tabs visible. Use large titles for root screens and inline titles for forms and individual steps. Communication opens from Now or setup.

| Screen | Information | Main action |
| --- | --- | --- |
| Now | Mode, next action, status, communication, supplies and family | Select a mode or record a status |
| Family | Next contact, state of each member with its age, meeting points, my updates and the plan | Enter a report, add a status, edit the plan or print it |
| Supplies | Target, limiting resource, daily needs and inventory | Record a batch, review purchases or update rates |
| Map | Coordinate diagram and list of all landmarks | Add or edit a meeting point |
| Guides | Regional information, search and offline steps | Open a guide and follow one step at a time |
| Communication | Check state, time, site responses and the user's observation about calls | Start a check |

Use `NavigationLink` for a detail view and system disclosure indicators. Change the selected tab for a cross-tab action. Present Urgent in a sheet so that the user can return to an unfinished form. Keep the call in the toolbar of each step, so that it stays on the screen. Put the sourced mobile numbers below the instruction, because rows above it push it off a landscape screen. Label each service and preserve leading zeros. Keep landline instructions separate. Include the region in the visible and spoken labels.

Give each link in a list its own row. Use a sheet with Cancel and Save for an edit. If the draft changed, ask before Cancel closes the sheet, and do not let a swipe close it. Keep the system appearance of authentication and message composition.

## Visual rules

| Element | Rule |
| --- | --- |
| Surfaces | Use the backgrounds, margins and separators of `List`, `Form` and `Section`. |
| Materials | Let iOS draw toolbars, tabs and sheets. Keep guide controls below the scrolling list so they cannot cover the instructions. Use `GlassEffectContainer`, `.glass` and `.glassProminent`. |
| Typography | Use system Dynamic Type styles. Use large title for the main value, title 2 for a mode or step, body or headline for a label, subheadline for detail and footnote for sources and dates. Use monospaced digits for changing values. |
| Color | Use primary and secondary text. Use system blue for actions, red for urgency or expiration, orange for attention and green for a confirmed site response. Repeat the meaning in text or a symbol. |
| Symbols | Use SF Symbols consistently for the same status. The sun shows normal mode. Do not use the flame from the app icon as a status symbol. |
| App icon | A thin vertical splinter (*luchina*) with one flame shows light that needs no electricity. Use a white background, an orange flame with a yellow core and a graphite splinter. In the dark appearance, use a near-black background and a light splinter. Keep the slanted cut on the splinter and the gap below the flame. The core must be the brightest part of the flame in all appearances. Edit `Luchina/AppIcon.icon` in Icon Composer and let the system draw highlights and shadows. |
| Build icons | Debug, Beta and RC builds use blueprint versions of the app icon: blue for Debug, orange with a BETA label for Beta and purple with an RC label for RC. Use one system hue for each build type, with a white drawing on a grid. In the dark appearance, use a near-black background and draw the lines in the build hue. If the flame or the splinter changes in `AppIcon.icon`, change it in `AppIconDebug.icon`, `AppIconBeta.icon` and `AppIconRC.icon` too. |
| Motion | Use system transitions. Respect Reduce Motion and Reduce Transparency. Avoid flashing, repeated pulses and automatic step changes. |

## Shared controls and states

Keep reusable controls in [Components.swift](Luchina/App/Components.swift).

- `DetailLabel` groups its title and detail for VoiceOver. Use `LabeledContent` for a value and label. Let names, addresses and times wrap.
- `EntryField` keeps a visible label after entry. Show units, limits and required fields where needed. A prompt supplies no value. `Editor` keeps the draft after a failed save and lets the user retry.
- `UnlockView` explains which data will become available. Show progress and allow a retry. Hide names, addresses, quantities and status history while locked.
- Use `ContentUnavailableView` for an empty diagram or search. Keep landmarks without coordinates in the list.
- Before completion, show the number of known categories. After completion, show progress toward the target. Distinguish a known zero from a missing estimate. Keep the date and units near the value.
- Distinguish an idle check, a pending check, a response, no response and insufficient evidence. Show hosts and the IP disclosure before the request.
- Distinguish a local check-in from an SMS draft. Never promise delivery or emergency assistance.

## Supply actions

When a category has a daily rate and no batch, show Add batch. Open the batch form with that category and its unit. The accessibility hint must describe the same action. After a change in household size, show Check daily use until the user confirms the individual rates. Keep saved purchases and their prices visible. Mark the uncovered quantity as a separate shortfall. Show the same quantities in the share preview, except for purchases already marked as bought.

## Medicine cabinet

Keep the household estimate in Daily needs. Open the private package list separately from Supplies. Use a searchable list, native forms and a destructive confirmation for removal. Show the source image with the proposed lines. Keep picture retention off until the user selects it. Show both values before replacement. The outage list puts the storage place and conditions next to the package name. Use text and symbols for warnings. Keep Urgent below the scrolling form in editors. It must not cover any field.

## Interface review

Check both appearances on a compact iPhone and a Pro Max. Test long translations and accessibility text sizes. Keep primary targets at least 44 × 44 points and keep the last row clear of the bottom bar. Use VoiceOver to check heading order, selected options, fields, coordinate labels and step changes. Hide decorative symbols from speech. Follow the [verification scenarios](docs/TESTING.md) for offline, locked and failure states.
