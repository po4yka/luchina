# Speech input

The user can speak in place of typing. The iPhone writes the speech as text with [TinyASR](https://github.com/dkaraush/tinyasr), without internet. The app has no model: the user downloads a package of type `speech`. Without a package for the language, the app does not show the button "Speak", and the keyboard works as before. No package is available now, see [Packages](PACKAGES.md#open-the-downloads).

## Screens

| Screen | Language of the speech | Result |
| --- | --- | --- |
| Ask a question | Interface | The question. The user starts the search. |
| Guides | Interface | The search words. An urgent word shows the same first card as a typed word. |
| Translation | The language "From" | The text to translate. The user starts the translation. |

For a talk with another person, use "Swap the languages" between the sentences. The translation uses the framework of iOS, see [Translation](TRANSLATION.md), so the screen has no field for a pair with Georgian. A translation with Gemma is not in the app, because no build has a library for a language model.

The urgent screen, the emergency cards and the fields for medicines have no speech input. The app never listens without a tap.

## Recording

1. The user taps "Speak". The first time, iOS asks for access to the microphone.
2. The app records until the user taps "Stop and write the text", but at most one minute. The sound is only in memory.
3. The core opens the model, writes the text and frees the memory of the model. The text goes into the field, and the app does not send it or start an action.

The app deletes the recording if the user leaves the screen or the app, opens Urgent, selects another language or removes the package. If a call takes the microphone or a headset connects or disconnects, the app deletes the recording and shows a message. If the core already writes the text, it finishes this work and frees the sound, and the app ignores the text.

A new recording replaces the text in the field. The recording does not hold off Auto-Lock: with a setting of 30 seconds, the iPhone can lock during a long recording and delete it.

## Package

| File | Content |
| --- | --- |
| `model.tzf` | One model of TinyASR, uncompressed. The project publishes `.tzf.gz`. |
| `vad.onnx` | Silero VAD (MIT), uncompressed. Each package has its own copy, because a package must work without other packages. |

Both files are necessary. `languages` is also necessary and has the codes of the model. These five packages have the nine languages of the interface. The sizes are for the two files, as the user downloads them.

| Model | Languages | Size |
| --- | --- | --- |
| `en-ru-uk` | English, Russian, Ukrainian | 40 MB |
| `fr-de` | French, German | 39 MB |
| `en-es-it-pt` | English, Spanish, Italian, Portuguese | 39 MB |
| `pl-cs-sk` | Polish, Czech, Slovak | 42 MB |
| `ka-hy` | Georgian, Armenian | 43 MB |

The license of the models is GPL-3.0-or-later. Name TinyASR, Silero VAD (MIT) and the training data [YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (CC BY 3.0) in `attribution`. The builder does this. The license text of Silero VAD is in the [licenses of the app](../scripts/licenses/silero-vad.txt).

## Build and publish

Only the owner signs and publishes. The app accepts no package before the [open points](PACKAGES.md#open-the-downloads) are complete.

1. Build the files and the manifests. The script downloads 169 MB from Hugging Face. It uses one revision and checks the hash of each file and the languages of each model.

    ```sh
    ./scripts/build-speech.py .build/speech-packages
    ```

2. Check that `minimumApp` in the script is the first released version with the type `speech`. An earlier app without this type shows the package as not valid.
3. Sign the packages into the output folder with the catalog of all packages.

    ```sh
    for package in .build/speech-packages/*/; do ./scripts/package.sh sign /Volumes/Keys/luchina-1.key "$package/manifest.json" "$package/files" output/; done
    ```

4. [Verify the output](PACKAGES.md#create-a-key-and-sign) with the public key.
5. Upload the folders `speech.*/1/` to the server first and `catalog.json` last. If the catalog is first, the app offers files that the server does not have.
6. Install each package on an iPhone and speak one sentence in each language.

For a new revision of the models, change `REVISION`, the hashes and `published` in [the script](../scripts/build-speech.py), and use `--version` with a higher number.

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
