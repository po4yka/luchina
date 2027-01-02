# Product scope

Luchina helps a household prepare for disruptions and use its plan when the internet is unavailable. One person keeps a copy on an iPhone. Each household decides where to meet, how often to check in and when to take the next action.

This page describes the 0.10 development build. See the [specification](SPECIFICATION.md) and [roadmap](ROADMAP.md) for the full release scope. The [country register](COUNTRY_SUPPORT.md) lists local resources for 39 countries. The same core features remain available worldwide.

## What people can do

| Situation | Action | What the app can confirm |
| --- | --- | --- |
| First use or travel | Select the interface and guide language, current country and home country independently. Use Worldwide if a country is unknown. | The active settings and any local resources in the app bundle |
| Before a disruption | Enter a family plan, landmarks, alternative meeting points and supplies. Give others a separate copy of the plan. | The data saved on this phone and the estimates from those data |
| Weak or absent service | Choose a mode, read a guide or start a network check. | The selected mode, the last site observations and the user's report about calls |
| Time to check in | Save a status, then prepare an SMS and choose a recipient if necessary. | The local record only. Ask the recipient for confirmation. |
| An urgent situation | Open Urgent during setup or when the plan is locked. Check the country next to a call action. | The instructions supplied for the selected region. The phone cannot confirm that help will arrive. |

## Rules for all regions

- Startup, the family plan, supply estimates and built-in guides need no account or server. Access to private data requires device authentication.
- The same tools are available in every region. A regional extension can add verified local content and select a site for a manual network check. It cannot restrict the general tools.
- The user selects the mode. A network observation or a message from a public source cannot change the mode or prove the cause of an outage.
- This version gets no updates from public sources. When a later version does, the user turns them on and selects the sources. See the [rules](SPECIFICATION.md#public-sources).
- A missing value stays unknown. An estimate uses the last quantities entered. The user updates them after use. Only the household can estimate its medicine supply.
- A saved map shows streets, places and routes without internet. It has no live navigation and does not know if a road or a place is open.

## Personal readiness

Set a target and daily use. Enter batches by place and expiration date. Record consumption and disposal. Check shopping suggestions and confirm a purchase before adding it to the inventory. Review the inventory in the app or enable local reminders. Save an encrypted copy and keep its key separately. The file contains one snapshot, with no automatic updates.

Estimate the water in a container from its shape, sizes and water level. Enter the sizes, or measure them with the camera. The result is approximate and has a range. Use a printed volume if the container has one. Confirm the amount and the use before you save it. The app does not check the quality of the water or if the container is suitable.

### Scan a package

Open Supplies → Scan package, or scan in the form of an existing batch. Take a photo or select one. Add a photo of another side if a value is missing. Select each suggestion that agrees with the package, and type the other values. If the app cannot be sure about a date, it asks you. Turn on the switch below the form to remember the name and the quantity for the barcode. The next scan of that product suggests them, but you must read the new expiration date. The app cannot read Georgian text in a photo. It does not tell you if food is safe to eat.

## Medicine cabinet

Use one entry per package. Type the label or confirm individual values from a photo. Keep the original packaging for reference. You can save photos of the label and instructions, search by owner or code and correct the balance manually. Enter the printed date and your schedule yourself. The schedule is a note. It does not trigger dose reminders. The app cannot verify medicines or give treatment advice.

Use Review and reminders to enable local alerts. A balance at or below your threshold, or zero without a threshold, produces a replenishment reminder. Open Now → Power outage to check storage notes while the plan is unlocked. No permission is necessary for manual entry or in-app checks.

## Prototype limits

This version has no shared family account, automatic check-in, confirmation of SMS delivery or emergency dispatch integration. It does not include medical advice or a drug database. The [measured quality](ANSWERS.md#evaluation) of the answers to questions does not reach the targets. The [packages](PACKAGES.md) for download have a map only for Georgia, and no book. Recovery needs a trusted family iPhone and the code on paper, or a backup file and its key. The exchange between two physical iPhones is not verified. The app cannot replace a separate copy of the plan.

See [Architecture](ARCHITECTURE.md) for the implementation and [Verification](TESTING.md) for acceptance checks.
