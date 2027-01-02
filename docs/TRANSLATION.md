# Translation

The tool Translation changes a text of the user into another language on the iPhone. It uses Apple Translation and the [local language packages](TRAVEL.md). LUC-078 is partial: no iPhone translated a text yet, see [Tested pairs](#tested-pairs).

## Behavior

The user selects two languages. Open **Translators** to set a primary and a second translator for this direction. The reverse pair has separate settings. Automatic selection uses the matching installed OPUS-MT package first, then asks iOS for the state of this pair. Select a large model only after installation. If a selected package is missing, the screen identifies the missing model and uses automatic selection. The [Georgia sets](TRAVEL.md#translator-sets) show which packages to install.

| State | Screen |
| --- | --- |
| The languages are on the iPhone | A field and the button "Translate" |
| iOS supports the pair, but the languages are not on the iPhone | A button that starts the download. iOS shows its own question first. |
| iOS does not support the pair | A message with both languages and a link to the phrasebook |

After the download, the translation works without internet. The result is in large text for another person. If the iPhone has a voice for the language, the app can speak it. Each result has a label: it is a machine translation, no person checked it, and it can contain errors. The app does not save the text. It translates at most 1000 characters. If the user changes the text or the languages, a result or a download for the old ones has no effect on the screen.

The user can also [speak](SPEECH.md) the text. The iPhone writes it into the field, and the user checks it before the translation.

## Camera translation

Open **Now → Tools → Camera translation**, or open it from Translation, Read a notice or Prepare for a trip. Choose the language on the sign and the language to read. A trip supplies its own pair. Changing the pair here does not change the region or interface.

Select **Live translation** to start the rear camera. Hold the iPhone steady. You can also choose a photo. For Georgian, select **Try a Georgian sign** to test recognition and translation without a camera. The example goes through the same reader as a photo. The app includes Georgian recognition and a small set of Georgian signs in Russian and English. For other text, use **Translators** to install and select a translator for this direction. Other scripts use Vision or an installed [OCR package](NOTICES.md#alphabets).

The app places a translation over the line it read. It leaves the original visible if there is no result. Select **Original** to hide all translations. Tap **Freeze** to stop capture and read the current frame again. Pinch or use **Zoom**, then drag the image. Zoom changes only the display. Tap **Resume** to start a new capture. The app processes up to 16 lines in a live frame and 64 in a still image. Move closer to read a section of a dense menu or timetable.

The list below the image shows both texts at the selected text size. Tap a line to stop the camera and check the source, possible changes to numbers or instructions, the translator and any intermediate English. Open **Translate** to edit the recognized text. Both recognition and translation can be wrong. Compare times, prices and warnings with the original. Movement, glare and small changes to a sign can leave a label in the wrong place. Freeze the image before you use the result.

Recognition and translation run on the iPhone. The camera supplies only video frames. The app drops old frames, checks for image changes before it displays results and discards the image and text on exit or when the app enters the background. The camera tool does not save photos or add them to the plan.

## Compare translations

Open **Compare with the original** from a result, a document paragraph, a notice, a conversation or a time-coded caption. Read the source and the result together. Choose another installed translator or translate the first result back. The star marks the preferred available translator. A comparison starts only when you select the engine. For two stages, compare the English text with both the source and the final result. The two routes through Tbilisi AI Lab share the same first step. A repeated error can make the results agree.

Live recognition continues while a translation runs. If the recognizer corrects a span, the app discards the outdated result. A long translation can delay the final save.

The app stores the engine and intermediate English with a saved caption or a protected document translation. Old entries can lack these fields. The comparison results stay on screen only. The preference stores engine IDs and language codes. No text goes to a model server.

## Conversation

"Talk with another person" is on the screen if the installed translators support the pair in both directions and TinyASR knows both languages. It opens a screen for two people:

1. Each person has a button "Speak" for their language. The button of the other person is in their language, if the app has it. Without a [speech package](SPEECH.md#package), the button offers the download.
2. The iPhone writes the speech, translates it and reads the translation aloud. If it has no voice for the language, or VoiceOver is on, the app does not read it. VoiceOver then reads it.
3. The screen shows the text of the speaker above the translation, the newest sentence first. The speaker compares it with their words and speaks again if it is wrong. Unlike the screen with the field, the translation starts without this check.

The label about the machine translation is in both languages, if the app has them. It is visible before the first recording and above the sentences. With large text, the list moves to the newest translation, and the label is below it. VoiceOver reads one message with the label, the text and the translation. The microphone stops the voice, and only one person can record at a time. The conversation is only in memory, and the app deletes it when the user leaves the screen or selects another tab. Urgent and the background stop the recording and the voice.

The Georgian pilot has no reverse translation package for conversation. A real conversation on a physical iPhone is not tested.

## Limits

The app translates emergency messages in the text field, in Conversation, in [printed notices](NOTICES.md#translation) and in [spoken announcements](SPEECH.md#spoken-announcements). Words that indicate danger in the original or the result do not block translation. Each screen shows the original and a warning about possible errors. VoiceOver includes the warning when it announces the result. The **Urgent** button still opens the emergency guides.

The selected language pair must be available on the iPhone. The text field and each turn in a conversation use the first 1000 characters and show a message for longer texts. For notices and announcements, the app translates long text in parts and joins the results.

## Georgian

The [Georgia pilot](TRAVEL.md) adds direct Georgian to Russian and Georgian to English packages. The translation can change a name or an instruction. Keep the recording or photo and check the original.

The app compares numeric sequences, time and date fields, some units, negations, directions and names. It shows possible differences next to the result. Changes in spelling or word order can give a warning. Missing warnings do not establish accuracy. The checks do not block any translation. Open the original in the text field to correct a recognition error and translate the corrected text.

Gemma 4 E2B translated these pairs before 29 December 2026. The project removed it, because its errors look like a correct text:

- **Into Georgian**, the words for "boil" and "tap" were wrong, also in the safety text "Do not drink water from the tap". One text had words in the Tamil and Burmese scripts.
- **From Georgian**, a test on 29 December 2026 had 36 short everyday texts and Russian as the target. The meaning was wrong in 10 of them: in 6 of 12 texts with a number in words, in 2 of the same 12 texts with digits, and in 2 of 12 texts without a number. "The train is 15 minutes late" became "5 minutes late", and "come on Thursday" became "come on Friday". A language model wrote the texts and judged the results. No speaker of Georgian checked them.

## Tested pairs

On 27 December 2026, a Mac with macOS 27.3 translated one text of two sentences in each of the 56 directions between English, Russian, German, French, Spanish, Italian, Polish and Ukrainian. Each direction gave a complete text. The first use of a pair needed up to 5 seconds, and most others about 1 second. No script or log of this test is in the repository. This is a test of the function, not of the quality: no speaker of the languages checked the results. All 16 directions with Georgian have the state "not supported".

The iOS 27.3 simulator (iPhone 18 Pro) cannot translate. It reports Russian to English as not supported, although the same pair works on the Mac. The app then shows "No translation for this pair" and the phrasebook, which is the correct result for this state. The language download, the translation, large text with a real translation and the speech need a check on a physical iPhone. This check is open.

A physical iPhone, the download of a language, and the translation in airplane mode are not tested.

## Checks

[TranslationTests](../LuchinaTests/TranslationTests.swift) covers the states, the urgent texts and the errors with a replacement for iOS. One test asks iOS about Georgian. The simulator supports no pair, so the test does not run there. [AnswerFlowTests](../LuchinaUITests/AnswerFlowTests.swift) opens the screen for an unsupported pair and in Russian. A stand-in in debug builds shows the screen of a result with its label, and an urgent text on this screen. The test of the conversation uses the same stand-in and a second one for the speech.
