# Digital safety review

Review date 2026-12-29. The [guides](../Luchina/Resources/Guides) contain English and Russian instructions.
The interface and search vocabulary support nine languages. Region selection is independent of language.

## Changes and repeat checks

| Situation | Result to check | Primary evidence |
| --- | --- | --- |
| A partner may see phone activity | Use a safer device. Plan for retaliation before changing access. Preserve evidence first when safe. Distinguish Safety Check from erasing a phone. | [Safety Net](https://www.techsafety.org/spyware-and-stalkerware-phone-surveillance), [Apple Safety Check](https://support.apple.com/guide/personal-safety/safety-check-iphone-ios-16-ips2aad835e1/web) |
| An unknown item travels with the reader | Avoid a private destination. Record details before disabling anything. Check the system requirements. No alert cannot rule out other trackers. | [Apple tracking alerts](https://support.apple.com/en-us/119874) |
| A person threatens to share an intimate image | Plan before blocking. Do not copy sexual images of minors. Use age at capture. Check the original device for safety. Give the report route even when no file is available. | [NCMEC](https://takeitdown.ncmec.org/faq/), [StopNCII](https://stopncii.org/faq/), [eSafety](https://www.esafety.gov.au/key-topics/domestic-family-violence/collecting-evidence-safely) |
| A phone, account or payment is at risk | Give recovery and payment actions separately. Check existing sessions, forwarding rules and recovery access. A stolen device must stay in Find My. | [Apple theft response](https://support.apple.com/en-us/120837), [FTC account recovery](https://consumer.ftc.gov/articles/how-recover-your-hacked-email-or-social-media-account), [FTC payment recovery](https://consumer.ftc.gov/articles/what-do-if-you-were-scammed) |

## Catalog

| Group | Guide IDs |
| --- | --- |
| Tracking | phone-surveillance, hidden-tracker, location-sharing, hidden-camera, car-tracking, smart-home-access |
| Devices and accounts | lost-phone, account-access, email-access, messenger-access, known-passcode, sim-takeover |
| Threats | intimate-image-threats, intimate-images-shared, child-blackmail, doxxing, forced-unlock |
| Fraud | suspicious-link, bank-fraud, impersonation |
| Planning | digital-evidence, leaving-safely-online, phone-preparation |

The 23 files contain 183 steps. Each step has a source reference. The files reference 41 distinct source URLs.
The immediate danger of forced access puts that guide ahead of all five sections.
Related links use the visible catalog. A related guide opens at the start. A reader can go back to a previous step.
Quick close does not clear the call log, the browser, the keyboard or monitoring software.
VoiceOver can read the text without the in-app speech confirmation.

The [search checks](../LuchinaTests/SearchTests.swift) use 131 English and 131 Russian example queries.
These include the original 48 questions. The two questions about a son now refer to the child guide.
The [regional checks](../LuchinaTests/GuideTopicsTests.swift) distinguish the emergency call, abuse support and help with fraud.
At least one digital guide has a support line in 36 of 39 countries.
Armenia has a shelter contact for safe departure. Belarus, Tajikistan, Turkmenistan and Worldwide have no verified digital support line in this set.
See the [regional register](COUNTRY_SUPPORT.md#digital-safety). No test calls a number.

## Release status at review

The three changed guides have version 2. The other 20 have version 1.
The [review records](../Luchina/Resources/Guides/Reviews) retain earlier checks. Findings from the first draft are grouped by cause.
Read the content code of each check before using it. Earlier checks do not approve a changed file.
The model check is not a professional review. A check from a second vendor and the owner's decision are pending for all 23 files.
Merging in this state would hide the three previously approved guides as well as the new ones.
For simulator review only, use the [Debug preview](GUIDES.md#approval-gate).
The fingerprint and separate-device studies are Debug previews. The new guides use text.
