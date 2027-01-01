# Languages and regions

[AppLocale](../Luchina/App/AppLocale.swift) holds independent settings. A Russian speaker can live in Georgia, travel to Germany, read English guides and keep amounts in GEL. The current country sets the emergency profile. A change of language never selects a service or rewrites a household.

## Setup and settings

The first supported iPhone language is suggested. English is the fallback. Both country fields start at Worldwide. Choose the current and home countries and tap Continue. In Now → Settings, Save applies the entire draft and Cancel discards it. These controls work while the plan is locked.

Search by localized name or exact two-letter code. Swipe a country to save it for travel or remove it from the saved list. Selecting a destination is a separate action. Check the country shown on Urgent after travel. No location permission is needed.

| Setting | Behavior |
| --- | --- |
| Interface language | English, Russian, German, French, Spanish, Italian, Polish, Ukrainian, Georgian, Romanian, Portuguese, Greek, Hungarian, Czech, Uzbek, Kazakh, Lithuanian, Latvian, Estonian, Swedish, Danish, Finnish, Slovenian, Armenian, Azerbaijani, Kyrgyz, Tajik or Turkmen for controls, status labels and the SMS draft. The user can select another language for one SMS. The first choice is the language of the member. User text stays as entered. |
| Current country | Emergency contacts and guide, proposed currency for new cash and the regional sites of the network check. |
| Home country | A separate saved preference. It never overrides current emergency contacts. |
| Guide language | All interface languages. The same as the interface by default. Applies to guide titles, steps, search terms and the requested speech voice. A guide from an update package is in English if it has no translation. |
| Number and date formats | Use the interface language with the current country by default. A format override selects the typical locale for that region. |
| Home time zone | Select a named zone to see home time alongside local information. A country can have several zones. |
| Saved countries | Shortcuts in the country list. Saving a country does not download maps or change the active country. |

iOS selects the Home Screen name, permission strings, keyboard and system dialog language. Installed voices vary. The app cannot guarantee a particular offline voice.

Quantity fields accept Unicode decimal digits, including Arabic and Persian digits. Use the decimal separator for the selected format. Reject ambiguous grouping. A read-only amount in a batch or receipt comes from the saved number. The localized label cannot change its value.

The 0.1 preference `ru-GE` still works. It sets both home and current country to Georgia. `001` means Worldwide. Extended selections use a versioned value. Invalid preferences return to setup. The [architecture](ARCHITECTURE.md) describes migration and currency handling.

## Package labels

The interface and camera permission text have 28 localizations. Keep package codes, names, instructions and schedules in the original language. Do not translate recognized text from a package. Recognition depends on the scripts and models available on the device. It is independent of the country catalog. Manual entry must always work.

## Regional data

[Regions.json](../Luchina/Resources/Regions.json) maps countries to profiles. See [country support](COUNTRY_SUPPORT.md) for the list and evidence. See the [host register](CONNECTIVITY.md#hosts) for the sites of the network check.

## String catalogs

[Localizable.xcstrings](../Luchina/Resources/Localizable.xcstrings) holds the shared interface text. Put the text of a new feature in its own catalog in `Luchina/Resources/`, for example [Light.xcstrings](../Luchina/Resources/Light.xcstrings). Thus parallel changes do not edit the same file.

- Read a feature string with `app.text("Steady light", table: "Light")`. The table is the catalog file name without the extension. Write it as a string literal. Without a table, `app.text` reads `Localizable.xcstrings`.
- Use shared keys such as Close from `Localizable.xcstrings`. Do not move existing keys.
- Add all 28 languages with manual entries and the same placeholders. Use positions such as `%2$@` if a language needs a different word order. Write one literal key in each `text` call. For a condition, select between two calls. The [verifier](../scripts/verify-regions.py) checks every catalog and each key that is a literal in a `text` call. It cannot check a key in a variable or the type of an interpolated value. Test those lookups in Swift.

## Extend support

1. For a language, add an `AppLanguage` case and voice tag. Translate the manual keys in every catalog in `Luchina/Resources/`, including [InfoPlist.xcstrings](../Luchina/Resources/InfoPlist.xcstrings). Include search terms, errors and accessibility labels. Add the guide text as [a translation](GUIDE_TRANSLATIONS.md). Add the words for search and answers to [languages.rs](../Core/src/languages.rs) and [LanguageWords.json](../Luchina/Resources/LanguageWords.json). They count only in an interface with this language. Add the review record of the text near the steps. Update the language set in [the verifier](../scripts/verify-regions.py). See [Apple’s catalog guide](https://developer.apple.com/documentation/Xcode/localizing-and-varying-text-with-a-string-catalog).
2. For a country, check jurisdiction, network, source, conditions, license and date. Record the decision in the coverage register. Add the mapping and reviewed profile, then update the independent expected sets in the verifier and [matrix tests](../LuchinaTests/RegionalTests.swift). Keep unverified regions on general resources.
3. Check changes to probe hosts and the disclosure before any request. Keep family fields out of probes.
4. Run `python3 scripts/verify-regions.py` and the [integration and device checks](TESTING.md). Check every urgent translation with models from two vendors. The owner then decides. Test numbers through data assertions only.
