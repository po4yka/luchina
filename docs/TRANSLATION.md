# Translation

The tool Translation changes a text of the user into another language on the iPhone. It uses the Translation framework of iOS. LUC-078 is partial: no iPhone translated a text yet, see [Tested pairs](#tested-pairs).

## Behavior

The user selects two languages. The app then asks iOS for the state of this pair:

| State | Screen |
| --- | --- |
| The languages are on the iPhone | A field and the button "Translate" |
| iOS supports the pair, but the languages are not on the iPhone | A button that starts the download. iOS shows its own question first. |
| iOS does not support the pair | A message with both languages and a link to the phrasebook |

After the download, the translation works without internet. The result is in large text for another person. If the iPhone has a voice for the language, the app can speak it. Each result has a label: it is a machine translation, no person checked it, and it can contain errors. The app does not save the text. It translates at most 1000 characters. If the user changes the text or the languages, a result or a download for the old ones has no effect on the screen.

The user can also [speak](SPEECH.md) the text. The iPhone writes it into the field, and the user checks it before the translation.

## Conversation

"Talk with another person" is on the screen if iOS translates the pair in both directions and TinyASR knows both languages. It opens a screen for two people:

1. Each person has a button "Speak" for their language. The button of the other person is in their language, if the app has it. Without a [speech package](SPEECH.md#package), the button offers the download.
2. The iPhone writes the speech, translates it and reads the translation aloud. If it has no voice for the language, or VoiceOver is on, the app does not read it. VoiceOver then reads it.
3. The screen shows the text of the speaker above the translation, the newest sentence first. The speaker compares it with their words and speaks again if it is wrong. Unlike the screen with the field, the translation starts without this check.

The label about the machine translation is in both languages, if the app has them. It is above the sentences. With large text, the list moves to the newest translation, and the label is below it. VoiceOver reads one message with the label, the text and the translation. An urgent text is not translated: the screen shows the text and the emergency call, also after the call. The microphone stops the voice, and only one person can record at a time. The conversation is only in memory, and the app deletes it when the user leaves the screen or selects another tab. Urgent and the background stop the recording and the voice.

There is no conversation with Georgian, because iOS does not translate it. A real conversation on a physical iPhone is not tested.

## Limits

[Spoken announcements](SPEECH.md#spoken-announcements) can include emergency messages. When the user taps **Translate**, the app translates the transcript of a recording or an imported file even if the source or the translation mentions danger. It keeps the original above the result and warns that machine translation can contain errors. The selected language pair must be available on the iPhone.

In the Translation tool and in Conversation, an urgent subject stops the translation. The app shows the emergency call and the phrasebook. This check uses the words of [Search](SEARCH.md) in the language of the text, in the language of the interface and in English. The words exist only for the languages of the interface. A text in another language, or with words that the search does not know, can pass. Thus the screen always says that it is not for urgent help. No guide and no urgent screen has a link to this tool. [Notices](NOTICES.md#translation) use the same check for each paragraph. It does not use the example phrases of [Answers](ANSWERS.md), because they also mark some ordinary texts, and a mark stops the translation completely.

## Georgian

iOS does not support Georgian, and it supports all pairs of the other eight languages of the interface. Thus the app translates no text from Georgian or into Georgian. The screen offers the phrasebook, which has Georgian phrases.

Gemma 4 E2B translated these pairs before 29 December 2026. The project removed it, because its errors look like a correct text:

- **Into Georgian**, the words for "boil" and "tap" were wrong, also in the safety text "Do not drink water from the tap". One text had words in the Tamil and Burmese scripts.
- **From Georgian**, a test on 29 December 2026 had 36 short everyday texts and Russian as the target. The meaning was wrong in 10 of them: in 6 of 12 texts with a number in words, in 2 of the same 12 texts with digits, and in 2 of 12 texts without a number. "The train is 15 minutes late" became "5 minutes late", and "come on Thursday" became "come on Friday". A language model wrote the texts and judged the results. No speaker of Georgian checked them.

## Tested pairs

On 27 December 2026, a Mac with macOS 27.3 translated one text of two sentences in each of the 56 directions between English, Russian, German, French, Spanish, Italian, Polish and Ukrainian. Each direction gave a complete text. The first use of a pair needed up to 5 seconds, and most others about 1 second. No script or log of this test is in the repository. This is a test of the function, not of the quality: no speaker of the languages checked the results. All 16 directions with Georgian have the state "not supported".

The iOS 27.3 simulator (iPhone 18 Pro) cannot translate. It reports Russian to English as not supported, although the same pair works on the Mac. The app then shows "No translation for this pair" and the phrasebook, which is the correct result for this state. The language download, the translation, large text with a real translation and the speech need a check on a physical iPhone. This check is open.

A physical iPhone, the download of a language, and the translation in airplane mode are not tested.

## Checks

[TranslationTests](../LuchinaTests/TranslationTests.swift) covers the states, the urgent texts and the errors with a replacement for iOS. One test asks iOS about Georgian. The simulator supports no pair, so the test does not run there. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) opens the screen for an unsupported pair and in Russian. A stand-in in debug builds shows the screen of a result with its label, and an urgent text on this screen. The test of the conversation uses the same stand-in and a second one for the speech.
