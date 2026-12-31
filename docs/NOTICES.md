# Notices and signs

The tool "Read a notice" reads a paper notice, a sign or a letter from a photo. Open Now → Tools → Read a notice. It works without internet and while the family plan is locked. The guides "Warning about tap water", "Evacuation abroad" and "Accessible warnings and assistance" have a link to it. An urgent guide has no link.

## Behavior

1. The user takes a photo or selects one. The app asks for the camera only after a tap on "Take a photo".
2. [NoticeRecognition](../Luchina/Data/NoticeRecognition.swift) reads the text on the iPhone with `RecognizeDocumentsRequest` of Vision. It keeps the reading order, also for two columns. A table row stays together, because the time in one column belongs to the address in the other.
3. The screen shows the photo, the text in large letters that the user can select, and the found values. Two messages come first: compare the text with the photo, and check with an official source.
4. If the user asks, the iPhone reads the text aloud with an installed voice of the detected language. The user can correct the language. Without a voice, the screen tells it.

The app never tells if a notice is real or if the user must follow it.

## Found values

[NoticeFacts](../Luchina/Data/NoticeFacts.swift) finds dates, times, phone numbers and addresses. It uses its own patterns and `NSDataDetector` of iOS. The unit tests cover English, Russian, Ukrainian, German, French, Spanish, Italian and Polish. Other languages have the month names and the numeric formats, but no tests.

- The app shows each value exactly as recognized, with the line from the notice. It does not calculate a date.
- A value such as "14.01" can be a date or a time. The app shows it with this note.
- A price, a tax number or a bank account is not a phone number or a time.
- The app can miss a value, and the screen says so.
- A call needs a tap on "Call", and iOS then asks again. The screen says that no one checked the number. The app never marks it as an emergency number. A number with less than seven digits, a number that the iPhone is not sure of and a number that breaks at the end of a line have no call button. For emergency numbers, use Urgent.

## Alphabets

Vision on iOS 27.3 does not read Georgian, Armenian, Greek or Hebrew. It can read a few Georgian letters as Latin ones and give a text without meaning. Thus the app also counts the areas with text in the photo:

| Photo | Screen |
| --- | --- |
| No areas with text | "No text found in this photo" |
| Areas with text, but no text or only an unsure one | "The app cannot read this text", with Georgian as an example |
| A part of the areas has no text, for example a sign in Georgian and English | The text that the app can read, and a message that there is more |

Vision can also fill every area with unrelated letters. If the mean confidence is below 0.5 and no line reaches 0.6, the app checks the language of each line with at least three letters. It does this only when there are at least two such lines. It shows the text only if it can identify a language for at least two lines. A blurred notice can fail this check even in a supported language. A single uncertain line stays visible with a warning.

A unit test reads the language list of iOS. If a later version adds Georgian, the test fails. Then change the messages.

## Translation

The app uses only the Translation framework of iOS, with the same rules as [Translation](TRANSLATION.md). The initializer `TranslationSession(installedSource:target:)` works only with languages that are on the iPhone, see [the Apple documentation](https://developer.apple.com/documentation/translation/translationsession/init(installedsource:target:)). If they are not there, the user can start the download, and iOS asks first. If iOS does not support the pair, for example with Georgian, the screen says so.

Each paragraph shows the original and the translation below it. The label tells that it is a machine translation and that no person checked it.

A paragraph about a danger stays in the original language. An error in an urgent text is dangerous, so the [limits of the translation](TRANSLATION.md#limits) also apply here. The other paragraphs are translated. As a result, the most important part of an evacuation notice can have no translation. The screen tells the reason and asks the user to show the original to a person who reads the language.

The app checks the original and the translation for a danger. The words for a danger exist only in the nine languages of the interface, so the app can miss one. The screen tells the user not to rely on the translation in an emergency.

## Privacy

The photo and the text are only in memory. The app removes them when the user leaves the screen or the app, also for a call. It drops the metadata of the photo, such as the location, before the recognition. It writes no log. The text leaves the app only if the user copies it or taps "Share the text". The privacy cover hides the screen in the app switcher.

## Checks

[NoticeTests](../LuchinaTests/NoticeTests.swift) covers the values in eight languages, the states and the recognition of drawn notices. [NoticeFlowTests](../LuchinaUITests/NoticeFlowTests.swift) opens the tool with a locked plan. The simulator has no camera, so `-noticeStandIn` draws a synthetic notice in Debug builds. The recognition is real.

Not tested on a physical iPhone: the camera, a crumpled or badly lit paper, small print, handwriting, the speech, the translation and the time of the first recognition. On a Mac under load, the first recognition took about one minute, and the next ones less than one second.
