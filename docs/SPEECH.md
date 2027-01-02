# Speech input

The user can speak in place of typing. The iPhone writes the speech as text with [TinyASR](https://github.com/dkaraush/tinyasr), without internet. The app has no model: the user downloads a package of type `speech`. Without a package for the language, the screens in the table show "Download speech recognition" in place of the button "Speak", and the keyboard works as before. The tap gets the list of packages, starts the download and shows its progress. Before the tap, the app sends nothing to the server.

The app has a fixed list of the languages of the published packages, because it must know them without a connection. Change `SpeechModels.languages` when you publish a package with a new language. The app shows no offer for other languages, on the urgent screen, or in the guides while the search field has words.

## Screens

| Screen | Language of the speech | Result |
| --- | --- | --- |
| Ask a question | Interface | The question. The user starts the search. |
| Guides | Interface | The search words. An urgent word shows the same first card as a typed word. |
| Translation | The language "From" | The text to translate. The user starts the translation. |
| Conversation | The language of each person | The translation starts at once, and the app reads it aloud. |

For a talk with another person, use the [conversation](TRANSLATION.md#conversation). Both directions need an installed [translator](TRANSLATION.md). The Georgian pilot covers one direction only.

The urgent screen, the emergency cards and the fields for medicines have no speech input. The app never listens without a tap.

## Spoken announcements

Open **Tools → Spoken announcements**. Select the language that you hear. This selection is independent of the interface and the region. With the [TinyLID package](TRAVEL.md), select **Detect language** to see the likely languages. A short or noisy sample can give the wrong language. Select the correct one and transcribe the saved audio again. Download the package before a trip if possible.

- Tap **Record** and allow the microphone. Tap **Stop recording** to save. The app stops after 10 minutes. It stops the microphone and keeps the audio received so far if you leave the screen, open Urgent or receive a call. Wait for the recording to appear before you lock the phone.
- Tap **Import audio** to select a file that iOS can decode, for example WAV or M4A. Select a local file for offline use. A file provider can need a connection to get a remote file. The app refuses files longer than 10 minutes. Cancel an import to discard the new copy. The original file does not change.
- With an installed package, the screen shows the latest words during recording and import. These words can change. The model can omit words or whole phrases, even in a clear recording. Check the complete text against the saved sound, especially numbers, names and places. The app cannot establish that the announcement is authentic.
- Without the package, save the audio now. Open **Recordings**, select the recording, download the package and tap **Transcribe**. You can also select a different language and try again. A successful transcription replaces the old text. An error or empty result keeps it.
- **Live translation** translates confirmed phrases to the interface language. Draft words can change. The app saves the original phrase, time interval and translation with the recording. If translation fails, you can still read or replay the original. Tap a time to play that phrase. Select 0.75× for slower playback.
- Use **Play** to hear the recording. If the announcement is in a different language, tap **Translate** to read it in the interface language. The app also translates emergency messages. The original stays visible. The [translation](TRANSLATION.md) can contain errors. Check names, numbers and instructions against the recording.
- **Delete recording and text** removes the local copy after confirmation. The files are outside the family plan and remain accessible when the plan is locked. See [Security](SECURITY.md).

[AnnouncementAudio](../Luchina/Features/Speech/AnnouncementAudio.swift) converts input to mono at the sample rate of TinyASR. Each recording has one WAV file with 16-bit samples and a separate record with its date, language, duration and text. Ten minutes use about 19 MB. The app publishes the directory only after it closes the audio file and writes the record.

[LiveSpeech](../Core/src/speech.rs) owns a channel to one worker. The worker keeps the model and the session that borrows it on the same thread. It accepts one chunk at a time. A partial result replaces only the draft. A commit adds words to the confirmed text. The final result excludes the draft. Closing the channel releases the session and model. An error in the worker leaves the audio available.

## Recording

These rules apply to the **Speak** button in text fields.

1. The user taps "Speak". The first time, iOS asks for access to the microphone.
2. The app records until the user taps "Stop and write the text", but at most one minute. The sound is only in memory.
3. The core opens the model, writes the text and frees the memory of the model. The text goes into the field, and the app does not send it or start an action. Only the conversation translates it at once.

The app deletes the recording if the user leaves the screen or the app, opens Urgent, selects another language or removes the package. If a call takes the microphone or a headset connects or disconnects, the app deletes the recording and shows a message. If the core already writes the text, it finishes this work and frees the sound, and the app ignores the text.

A new recording replaces the text in the field. The recording does not hold off Auto-Lock: with a setting of 30 seconds, the iPhone can lock during a long recording and delete it.

## Package

| File | Content |
| --- | --- |
| `model.tzf` | One model of TinyASR, uncompressed. The project publishes `.tzf.gz`. |
| `vad.onnx` | Silero VAD (MIT), uncompressed. Each package has its own copy, because a package must work without other packages. |

Both files are necessary. `languages` is also necessary and has the codes of the model. The table lists the five original packages. See the [additional packages](TRAVEL.md). The sizes are for the two files, as the user downloads them.

| Model | Languages | Size |
| --- | --- | --- |
| `en-ru-uk` | English, Russian, Ukrainian | 40 MB |
| `fr-de` | French, German | 39 MB |
| `en-es-it-pt` | English, Spanish, Italian, Portuguese | 39 MB |
| `pl-cs-sk` | Polish, Czech, Slovak | 42 MB |
| `ka-hy` | Georgian, Armenian | 43 MB |

The license of the models is GPL-3.0-or-later. Name TinyASR, Silero VAD (MIT) and the training data [YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (CC BY 3.0) in `attribution`. The builder does this. The license text of Silero VAD is in the [licenses of the app](../scripts/licenses/silero-vad.txt).

To build and publish the packages, see [Models](MODELS.md).

## Accuracy

The [model card](https://huggingface.co/TelegramMessenger/TinyASR) gives these rates of incorrect words for the test set FLEURS: English 7.8 %, Russian 5.1 %, Ukrainian 6.5 %, German 7.7 %, French 8.8 %, Spanish 5.7 %, Italian 4.9 %, Polish 7.0 %, Georgian 13.2 %.

On 28 December 2026, a Mac with an M2 Pro processed a part of this set with the published models: 184 Russian and 194 Georgian recordings.

| Recording | Russian | Georgian |
| --- | --- | --- |
| Clean | 5.9 % | 13.6 % |
| Other voices, 10 dB quieter | 8.7 % | 20.6 % |
| Other voices, 5 dB quieter | 20.8 % | 37.9 % |

System dictation of Apple had 11.4 % for the same clean Russian recordings. No script or log of these measurements is in the repository. The Georgian model lost or changed a number in at least 22 of 40 recordings with digits, for example 25 in place of 35. So the screen always asks the user to check the numbers.

A physical iPhone, a real microphone, memory and heat are not tested. On the Mac, the process used 135 to 230 MB at its peak.
