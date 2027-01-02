# Digital safety review

Review dates 2026-12-29 and 2026-12-30. The [guides](../Luchina/Resources/Guides) contain English and Russian instructions.
The interface and search vocabulary support 28 languages. Region selection is independent of language.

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

The 23 files contain 190 steps. The [translations](GUIDE_TRANSLATIONS.md) make all steps available in all interface languages. Each step has a source reference. The files reference 49 distinct source URLs.
The immediate danger of forced access puts that guide ahead of all five sections.
The guide `suspicious-link` opens the [link check](ARCHITECTURE.md#tools). The tool explains an address and does not open it.

Related links use the visible catalog. A related guide opens at the start. A reader can go back to a previous step.
Quick close does not clear the call log, the browser, the keyboard or monitoring software.
VoiceOver can read the text without the in-app speech confirmation.

The [search checks](../LuchinaTests/SearchTests.swift) use 138 example queries in each language.
A complete phrase selects a guide in all of them. The Answers index uses only English and Russian.
These include the original 48 questions. The two questions about a son now refer to the child guide.
The [regional checks](../LuchinaTests/GuideTopicsTests.swift) distinguish the emergency call, abuse support and help with fraud.
At least one digital guide has a support line in 36 of 39 countries.
Armenia has a shelter contact for safe departure. Belarus, Tajikistan, Turkmenistan and Worldwide have no verified digital support line in this set.
See the [regional register](COUNTRY_SUPPORT.md#digital-safety). No test calls a number.

## Repeat audit and publication

Phone surveillance and hidden trackers have version 2. Image threats have version 4. Forced access has version 2. The other 19 guides have version 1.
The [review records](../Luchina/Resources/Guides/Reviews) retain earlier checks.
Read the content code of each check. Only checks for the current text and warnings apply.

OpenAI gpt-6.3-astra and Anthropic claude-opus-5-6 checked all 23 current content codes.
Neither model reported a remaining finding for those codes.

The repeat audit changed the order of actions in several guides.
It puts urgent bank contact before evidence collection and keeps a private recovery method before sign-out.
It also separates the phone plan from the car service and warns that a screenshot can notify the sender.
The messenger guide gives separate instructions for WhatsApp, Signal and [Telegram](https://telegram.org/faq). It distinguishes account recovery from reporting a compromised account.
The text and speech distinguish current age from age at capture.
The [StopNCII eligibility questions](https://stopncii.org/) require a person over 18 now and at least 18 at capture.
The [FAQ](https://stopncii.org/faq/) uses different wording for the age at capture.
The guides follow the two separate questions on the service entry page.
Image threats have one main topic, domestic and sexual violence. Forced access belongs to personal safety. The digital collection shows both guides when available.

The [publication check](GUIDES.md#publication-check) runs before merge.
Each build shows valid bundled guides unless the version is withdrawn.
The owner can record a separate decision. The model checks do not give professional assurance.
The two existing studies still illustrate a separate device and an image fingerprint.
The new guides use text.
