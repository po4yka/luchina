# Notices and signs

The tool "Read a notice" reads a paper notice, a sign, a letter or a timetable from a photo, a scan or a PDF. Open Now → Tools → Read a notice. It works without internet and while the family plan is locked. The guides "Warning about tap water", "Evacuation abroad" and "Accessible warnings and assistance" have a link to it. An urgent guide has no link.

## Behavior

1. The user takes a photo or selects one. The app asks for the camera only after a tap on "Take a photo".
2. [NoticeRecognition](../Luchina/Data/NoticeRecognition.swift) reads the text on the iPhone with `RecognizeDocumentsRequest` of Vision. It keeps the reading order, also for two columns. A table row stays together, because the time in one column belongs to the address in the other.
3. The screen shows the photo, the text in large letters that the user can select, and the found values. Two messages come first: compare the text with the photo, and check with an official source.
4. If the user asks, the iPhone reads the text aloud with an installed voice of the detected language. The user can correct the language. Without a voice, the screen tells it.

The app never tells if a notice is real or if the user must follow it.

## Documents and recordings

Open **Now → Tools → Read a notice**. Select a PDF or an image from Files, select photos in order or scan pages with the camera. A screenshot is an image. Use up to 20 pages and a PDF up to 20 MiB. Unlock the plan only if you want to save the result or open a saved document. To import audio from Files, select **Import audio** and choose the language in [Spoken announcements](SPEECH.md#spoken-announcements). The ten-minute limit and the separate storage of recordings apply.

You can also select one file in the iOS share sheet. Select Luchina and confirm the temporary copy. Open **Now → Received files** in Luchina. An audio file needs a second tap to import it as a recording. Swipe a file to remove it. The inbox holds five items. Each PDF can have 20 MiB, each image 64 MiB and each audio file 128 MiB. The original stays with the sender.

- The [reader](../Luchina/Data/NoticeReading.swift) prefers selectable PDF text. It groups cells on the same baseline. It reads image pages one at a time. Select Vision or an installed OCR language and tap the OCR button to read all pages as images. Do this if a page has both printed text and images, or the text layer differs from the visible page. Tables, fields, rotation, columns and handwriting can give a wrong order. Check the original page in full size. The reader does not fill in forms or follow embedded links.
- Choose the source language, translate and compare each block with the original. The page picker and search field take you to other pages. The search includes completed translations. Missing translations leave the source in place.
- [Source details](../Luchina/Data/TravelFacts.swift) include possible times, dates, telephone numbers, addresses, names, amounts, deadlines, restrictions, routes, gates and platforms. The extra rules focus on Georgian, English and Russian. They use the original words. They do not infer a deadline or give an instruction. A page and paragraph link takes you to the source. In recordings, use the time range to replay the source. Old recordings without times play from the start.
- Select a place to [search a map](TRAVEL.md#from-a-notice-to-a-place). Choose a result yourself. Edit the search if the wording is different. Recognition can confuse letters and numbers. A place name alone can refer to several places.
- Save to Documents to keep the PDF, recognized text and available translations together. Set a name and confirm. Reopen it from **Family → Documents**. Search the private list by name, source or translation. Use **Read a notice** to read an existing PDF or update its saved text. Each reading can have up to 4,000 blocks and 1 MiB of text. The limit for the encrypted plan also applies.

## Found values

[NoticeFacts](../Luchina/Data/NoticeFacts.swift) finds dates, times, phone numbers and addresses. It uses its own patterns and `NSDataDetector` of iOS. The unit tests cover English, Russian, Ukrainian, German, French, Spanish, Italian and Polish. Other languages have the month names and the numeric formats, but no tests.

- The app shows each value exactly as recognized, with the line from the notice. It does not calculate a date.
- A value such as "14.01" can be a date or a time. The app shows it with this note.
- A price, a tax number or a bank account is not a phone number or a time.
- The app can miss a value, and the screen says so.
- A call needs a tap on "Call", and iOS then asks again. The screen says that no one checked the number. The app never marks it as an emergency number. A number with less than seven digits, a number that the iPhone is not sure of and a number that breaks at the end of a line have no call button. For emergency numbers, use Urgent.

## Alphabets

For a live sign, menu, label or timetable, open [Camera translation](TRANSLATION.md#camera-translation). It includes Georgian recognition. The notice and document readers use the packages below.

Use Vision for automatic recognition. For Georgian, Armenian, Greek and Hebrew, install the [OCR package](TRAVEL.md). Select its language before taking the photo or select it afterwards to read the same photo again. The app gives Tesseract a grayscale image with a maximum side of 3000 pixels. It uses paragraphs, marks low confidence and keeps the selected language for translation. The table and area checks below apply to Vision.

Vision on iOS 27.3 does not read Georgian, Armenian, Greek or Hebrew. It can read a few Georgian letters as Latin ones and give a text without meaning. Thus the app also counts the areas with text in the photo:

| Photo | Screen |
| --- | --- |
| No areas with text | "No text found in this photo" |
| Areas with text, but no text or only an unsure one | "The app cannot read this text" |
| A part of the areas has no text, for example a sign in Georgian and English | The text that the app can read, and a message that there is more |

Vision can also fill every area with unrelated letters. If the mean confidence is below 0.5 and no line reaches 0.6, the app checks the language of each line with at least three letters. It does this only when there are at least two such lines. It shows the text only if it can identify a language for at least two lines. A blurred notice can fail this check even in a supported language. A single uncertain line stays visible with a warning.

A unit test reads the language list of iOS. If a later version adds Georgian, the test fails. Then change the messages.

## Translation

The app uses the same [local translators](TRANSLATION.md) as the text field. The initializer `TranslationSession(installedSource:target:)` works only with languages that are on the iPhone, see [the Apple documentation](https://developer.apple.com/documentation/translation/translationsession/init(installedsource:target:)). If they are not there, the user can start the download, and iOS asks first. If no local translator supports the pair, the screen says so.

The app translates each paragraph, including warnings and evacuation instructions. It shows the original above each translation. A label and a VoiceOver announcement warn that machine translation can contain errors. If iOS cannot translate a paragraph, the app keeps the original, marks the error and continues with the next paragraph.

## Privacy

The app keeps an unsaved reading in memory. It removes it on exit or background lock. It converts photos to images without the original metadata. A PDF can contain metadata. The app saves the original PDF only on request. [Documents and their text](RECOVERY.md#documents) are in the protected plan. Sharing a document sends the PDF. Sharing or copying text is a separate action. The privacy cover hides the screen in the app switcher.

The [share extension](../LuchinaShare/ShareViewController.swift) has no access to the plan. It puts temporary files in a [separate inbox](../Luchina/Data/NoticeInbox.swift) outside the plan with complete file protection, random names and no device backup. Anyone with access to the unlocked iPhone can open them. The app removes the temporary copy after it loads the document or imports the recording. The next inbox check removes files older than 24 hours. This check requires the app or extension to run.

### Build and sign

Enable the same App Group for the host and its share extension. Use the group ID `group.<host bundle ID>.notices` for each build configuration. The extension ID is `<host bundle ID>.share`. Keep Debug, Beta, RC and Release separate. The group holds the interface language and incoming files only. A device build needs provisioning profiles for both targets. Check sharing from Files, Photos and Voice Memos on a signed iPhone.

## Checks

[NoticeTests](../LuchinaTests/NoticeTests.swift) covers the values in eight languages, the states and the recognition of drawn notices. [NoticeFlowTests](../LuchinaUITests/NoticeFlowTests.swift) opens the tool with a locked plan. The simulator has no camera, so `-noticeStandIn` draws a synthetic notice in Debug builds. The recognition is real.

Not tested on a physical iPhone: the camera, a crumpled or badly lit paper, small print, handwriting, the speech, the translation and the time of the first recognition. On a Mac under load, the first recognition took about one minute, and the next ones less than one second.
