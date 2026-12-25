# Languages and regions

Users can combine any supported language with any region in the picker. For example, a Russian speaker in the UK can use Russian guides and enter new cash amounts in GBP. Selecting Russian never enables the Russian emergency guide by itself.

## First use and later changes

[AppLocale](../Luchina/App/AppLocale.swift) suggests the first supported language in the iPhone language list. It falls back to English. The initial region is Worldwide. Setup does not use GPS, the SIM, the time zone or the phone region to infer a country.

[Settings](../Luchina/Features/SettingsView.swift) shows each language in its own language. The region picker uses the two-letter entries in Foundation's ISO region list. Search accepts a localized name or an exact two-letter code. The draft changes the preview immediately. Continue or Save stores both values in one app preference. Cancel leaves the active selection unchanged.

| Selection | Controls | Does not change |
| --- | --- | --- |
| Language | Interface text, guide text, search terms, speech voice request, accessibility labels and the SMS template | Region, stored user text and numeric values |
| Region | Locale for dates and numbers together with the language, default currency for new cash, local guide and first probe host | Language, time zone, saved currency and meeting points |

The stored identifier combines a language and a region, for example `en-GE`, `ru-GB` or `en-001`. The code `001` means Worldwide. Missing or unsupported identifiers return to setup. Only the user can confirm a new selection.

English and Russian are available. The app requests an English or Russian speech voice from iOS. Installed voices vary by device. The system selects the language of the Home Screen name, permission text, system keyboards and parts of system dialogs. The in-app selection does not change iOS settings.

## Regional content

Every selection includes guides for meeting points and check-ins. The table lists the additional resources. The second site is always `www.apple.com`. The sites are prototype network targets. A response gives no evidence of the server's physical location.

| Region | Emergency guide and authority | First site |
| --- | --- | --- |
| Worldwide and all regions without a specific entry | No number or call link. The app explains the limit. | `www.wikipedia.org` |
| Georgia (`GE`) | [112 Georgia](https://112.gov.ge/?lang=en&page_id=1715) lists 112 for police, fire and rescue, and medical emergencies. A mobile call requires coverage. Describe the event and answer the operator's questions. | `www.tsu.ge` |
| Russia (`RU`) | [EMERCOM of Russia, Tatarstan office](https://16.mchs.gov.ru/deyatelnost/press-centr/vse-novosti/5544366) gives instructions for 112. In an emergency, give your name, describe the event and location, and answer the operator's questions. | `www.msu.ru` |

The source check date for both guides is 2026-12-25. The [guide steps](../Luchina/Features/KnowledgeView.swift) are bundled summaries. A source link needs a connection. The user must check the selected region after travel. The app does not verify physical presence or service availability.

## Stored values

Supply quantities keep their units. New cash entries store the currency code from Foundation or `XXX` for an unspecified unit. The original prototype used GEL and stored no code. [Household](../Luchina/Data/Household.swift) interprets an existing cash entry with no code as GEL. Editing it preserves GEL. Changing settings never converts the amount or daily use. The prototype has one cash entry and no currency exchange service.

## Extend support

1. For a language, add an `AppLanguage` case and a speech language tag. Translate every entry in [Localizable.xcstrings](../Luchina/Resources/Localizable.xcstrings) and [InfoPlist.xcstrings](../Luchina/Resources/InfoPlist.xcstrings). Keep interpolation types and argument order correct. Include search terms, validation errors and accessibility text. The app uses manual keys with `AppLocale.text`. See [Apple's string catalog guide](https://developer.apple.com/documentation/Xcode/localizing-and-varying-text-with-a-string-catalog).
2. For local information, check the responsible authority, jurisdiction, number, conditions and date. Record them in this table. Add an explicit region mapping in `AppLocale.resources`, the source and number in `RegionalResources`, and the steps in `Guide.catalog`. Supply each translation. Keep unverified regions on the general path. Medical content requires qualified review.
3. Review any new site and its disclosure before a manual probe. Never send household fields to a probe site.
4. Add crossed language and region cases to [LocalizationTests](../LuchinaTests/LocalizationTests.swift). Follow the [simulator and device checks](TESTING.md), including offline use and speech. Never place a test call.
