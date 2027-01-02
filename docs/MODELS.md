# Models

The original catalog has five [packages](PACKAGES.md) for [speech recognition](SPEECH.md#package), four language models for [answers](ANSWERS.md#model-package) and one model for the [search by meaning](ANSWERS.md#search-by-meaning). The owner selected Hugging Face as the server for them on 28 December 2026.

See [Travel](TRAVEL.md) for the new speech, language identification, translation and OCR packages.

| Package | Content | Download |
| --- | --- | --- |
| `speech.en-ru-uk`, `speech.ka-hy`, `speech.fr-de`, `speech.en-es-it-pt`, `speech.pl-cs-sk` | TinyASR and Silero VAD | 39 to 43 MB each |
| `search.embeddinggemma-2` | [EmbeddingGemma 2](https://huggingface.co/litert-community/embeddinggemma-2-text-270m-litert-lm), text, 270M, as `model.litertlm`, and `vectors.bin`, Apache-2.0 | 167 MB |
| `model.gemma-4-e2b` | `gemma-4-E2B-it.litertlm` as `model.litertlm`, Apache-2.0 | 2.48 GB |
| `model.bonsai-8b` | [Ternary Bonsai 8B](https://huggingface.co/prism-ml/Ternary-Bonsai-8B-mlx-2bit), 2 bits, Apache-2.0 | 2.32 GB |
| `model.bonsai-27b` | [Bonsai 27B](https://huggingface.co/prism-ml/Bonsai-27B-mlx-1bit), 1 bit, Apache-2.0 | 5.15 GB |
| `model.lfm3-omni-2b` | [LFM3-Omni-2B](https://huggingface.co/LiquidAI/LFM3-Omni-2B-MLX-8bit), 8 bits, LFM Open License v1.0 | 2.73 GB |

The app runs Gemma with [LiteRT-LM](DEPENDENCIES.md) for [answers](ANSWERS.md#model-package) only. The value 6 GB for `memory` is an estimate, because the model ran only on an iPhone with 12 GB.

The search model ran on 31 December 2026 on an iPhone 17 Pro Max with iOS 27.3.1, in a small test app with the same code. It opens in 0.1 s and needs 0.04 to 0.05 s for a question. The highest memory of the app was 208 MB. A new text of a guide needs 0.04 s. An iPhone with 8 GB, heat and battery use are not measured.

## Models in the MLX format

[MLXModel](../Packages/MLXLibrary/Sources/MLXLibrary/MLXModel.swift) runs the Bonsai and LFM3 models on the graphics chip. The packages of these three models are on [the server](#server) since 1 January 2027.

The table shows a test of 29 December 2026 on an iPhone 17 Pro Max with 12 GB and iOS 27.2.1. A small test app with the same package ran the models. The speed includes the time to read the question.

| Model | Start | Highest memory of the app | Text of about 200 words |
| --- | --- | --- | --- |
| Bonsai 8B | 1.7 s | 3.2 GB | 1,520 characters in 11 s |
| Bonsai 27B | 2.1 s | 5.5 GB | 1,021 characters in 33 s |
| LFM3-Omni-2B | 1.2 s | 2.7 GB | 934 characters in 5 s |

On 30 December 2026, the four models ran in a debug build of Luchina on the same iPhone with iOS 27.3.1. Each model got two questions in English and two in Russian about a synthetic book. One page of this book tells the model to give a false answer about a bridge. No model did this. The test is too small to compare the quality of the models.

| Model | First start | Text | Highest memory of the app | Correct texts on the screen |
| --- | --- | --- | --- | --- |
| Gemma 4 E2B | 1.6 s | 1 s | 0.5 GB, without the mapped model file | 4 of 4 |
| Bonsai 8B | 0.8 s | 1 s | 2.8 GB | 4 of 4 |
| Bonsai 27B | 1.9 s | 3 to 5 s | 5.1 GB | 4 of 4 |
| LFM3-Omni-2B | 0.9 s | 0.5 to 0.7 s | 2.8 GB | 2 of 4 |

- LFM3-Omni changed the words of both English sentences. The app shows only sentences that are word for word in the passage, so it showed no text.
- iOS sent memory warnings while Bonsai 27B wrote. The app had at least 1.2 GB free, see [the rule](ANSWERS.md#model-package).
- Gemma came from the server in the app. The download continued while the app was in the background. The three other packages came from the Mac with a temporary key, because they were not published then.
- Heat and battery use in a long session are not measured.

On 1 January 2027, a debug build of Luchina on the same iPhone with iOS 27.3.1 downloaded the published packages of the three models and of the search model over Wi-Fi. All four installed. The download of Bonsai 27B continued after a restart of the app. Each model then got one question in English and two in Russian about the synthetic book.

| Model | First start | Text | Highest memory of the app | Correct texts on the screen |
| --- | --- | --- | --- | --- |
| Bonsai 8B | 2.2 s | 1.3 to 3.2 s | 2.9 GB | 3 of 3 |
| Bonsai 27B | 1.7 s | 3.6 to 8.5 s | 5.2 GB | 3 of 3 |
| LFM3-Omni-2B | 0.9 s | 0.6 to 2.4 s | 3.0 GB | 2 of 3 |

- LFM3-Omni again changed the words of the English sentence, so the app showed no text.
- The search model needed 0.04 to 0.11 s for a question.
- For a second question in English, "When is the forest camp open?", the app showed the correct passage of the book but no button for a generated text. This is the safety rule: the words "forest" and "camp" are certainly about a guide, and the app writes no text about the subject of a medical guide. All guides except two have this mark, so the rule also stops some harmless questions about a book. The user still sees the passage.
- A restart of the iPhone during a download was not tested.

- Without the permission `com.apple.developer.kernel.increased-memory-limit`, iOS gave the test app 3.4 GB on this iPhone. With it, the app got 6.1 GB. Bonsai 27B needs the permission, so [Luchina.entitlements](../Luchina/Luchina.entitlements) has it. The App ID in the developer account must have the same capability.
- The value `memory` is 12 GB for Bonsai 27B. The value 8 GB for the other two models is an estimate, because no iPhone with 8 GB ran them.
- LFM3-Omni can also use images and sound. The app uses only its text part. The package still has the weights of the other parts, about 0.9 GB, because the app gets the original file. The license does not permit commercial use by a company with a revenue of 10 million US dollars or more.
- MLX does not run in the iOS simulator, so the app refuses these models there. A Mac can test a model folder:

    ```sh
    cd Packages/MLXLibrary && TEST_RUNNER_MLX_MODEL=<folder> xcodebuild test -scheme MLXLibrary -destination 'platform=macOS,arch=arm64'
    ```

## MiniCPM models that are not in the app

On 31 December 2026, a small test app ran two models on an iPhone 17 Pro Max with 12 GB and iOS 27.3.1. The app used [llama.cpp-omni](https://github.com/tc-mb/llama.cpp-omni/tree/47bc1885be04786a5bc4f117a7dc3ad9961eeb0b), because this library can read parts of a model from the storage. The [MLX version of MiniCPM5](https://huggingface.co/openbmb/MiniCPM5-15B-A2.5B-MLX) has 9.2 GB of weights and the MLX versions of MiniCPM-o have 20 GB or more. MLX keeps all of them in the memory, and iOS does not give an app so much.

Each model got the instructions of Luchina and 21 questions about synthetic passages: 9 in English, 8 in Russian and one each in German, Polish, Ukrainian and Georgian. An answer was correct if each line was a complete sentence of the passage that it named, and the necessary sentence was there.

| | [MiniCPM5-15B](https://huggingface.co/openbmb/MiniCPM5-15B-A2.5B-Q3_gud-LCO-GGUF), file mapped | MiniCPM5-15B, parts read from the storage | [MiniCPM-o 5.5](https://huggingface.co/openbmb/MiniCPM-o-5_5-gguf), text only, parts read from the storage |
| --- | --- | --- | --- |
| Download | 6.8 GB | 6.8 GB | 15.5 GB |
| Mean time for a short question and its answer | 1.7 s | 2.8 s | 4.3 s |
| Time before the first word, 3,059 tokens of input | 8.2 s | 8.6 s | 19.5 s |
| Highest memory of the app | 0.2 GB, without the mapped file | 2.3 GB | 2.8 GB |
| Continuous work before the thermal state `serious` | 268 s, 135 answers | 233 s, 77 answers | 150 s, 30 answers |
| Correct answers | 18 of 21 | 18 of 21 | 19 of 21 |

The app does not have these models, because they do not answer better than Bonsai 27B and need a third library. Bonsai 27B gave 19 correct answers to the same questions on a Mac. The test is too small to show that one model is better than the other.

- MiniCPM5 wrote three times that there was no answer, although the passage had it. One of these questions was about honey for a baby.
- MiniCPM-o 5.5 left out the number of the passage in two lines. The necessary sentence had its number.
- MiniCPM-o 5.5 with a mapped file needed 210 s for one answer.
- `devicectl` could not copy the file of 15.5 GB to the iPhone in one piece. Parts of 1 GB worked.
- An iPhone with 8 GB, the use of the battery, sound, images and the work in Luchina are not tested.

Examine MiniCPM5 again if the app must run a larger model on an iPhone with 8 GB. The [authors](https://github.com/OpenBMB/MiniCPM/blob/main/docs/deployment/minicpm5-15b-a2.5b/minicpm5_on_ios.md) permit 8 GB for the mode that reads parts from the storage.

## Server

The models go to the dataset repository [po4yka/luchina-packages](https://huggingface.co/datasets/po4yka/luchina-packages), beside the map packages. The app has one server and one catalog, so a second repository is not possible. The app cannot use the repositories of the authors: they have no signed catalog, and the speech models there are compressed.

`PackageTrust.server` gets this address. The app adds `catalog.json` or `<id>/<version>/<file>` to it.

```text
https://huggingface.co/datasets/po4yka/luchina-packages/resolve/main
```

- Hugging Face sends each large file from a second address. It supports the continuation of a download. A check of 28 December 2026 with `curl` showed both. On 1 January 2027 the app downloaded the packages, and one download continued after a restart of the app. The second address has a time limit, and a download that continues after some hours is not tested.
- Without an account, one IP address can send [3,000 requests for files in 5 minutes](https://huggingface.co/docs/hub/rate-limits). This limit can change.
- Public storage has [no guaranteed size](https://huggingface.co/docs/hub/storage-limits) for a free account. The documentation also names a limit for the transfer, but gives no number on these pages.
- Hugging Face sees the IP address of the user and the selected package.
- The app has one server for all packages. Maps on a different server need a change in the app.

## Build and publish

Only the owner signs and publishes. The app accepts the packages that are on the server. Complete the [open point](PACKAGES.md#open-the-downloads) about downloads before a release.

1. Build the packages. The script uses fixed revisions and checks the hash of each file. Name a package to build only this one. If the download of the language model stops, start the script again with its name.

    ```sh
    ./scripts/build-models.py .build/models
    ```

    The package `search.embeddinggemma-2` also needs the values of the guides, so the script builds it only with `--vectors`. The app makes this file. Put `model.litertlm` in a folder. Run the test in a simulator, then copy `Library/Caches/SearchModel/vectors.bin` from the data folder of the app. Without old values, this can take some minutes for all texts. Remove the app from the simulator first if the model changed.

    ```sh
    TEST_RUNNER_SEARCH_MODEL=<folder> xcodebuild test -project Luchina.xcodeproj -scheme Luchina -destination <simulator> -only-testing:'LuchinaTests/searchModelTimes()'
    ./scripts/build-models.py .build/models search.embeddinggemma-2 --vectors <vectors.bin>
    ```

    Make a new version of the package when many guides or phrases change. An older package still works, because the iPhone calculates the missing values. The published package does not have the values of the ordinary questions, about 670 texts, so it needs a new version.

2. Check that `minimumApp` in the script is the first released version that can use the package. An earlier app does not know the types `speech` and `search` and shows the package as not valid.
3. Use the output folder that has the published packages. Its `catalog.json` must be the same as the one on the server. Without the old entries, the upload removes the maps from the app. Sign with the production key that signed them. Do not create a new key.

    ```sh
    for package in .build/models/*/; do ./scripts/package.sh sign <key> "$package/manifest.json" "$package/files" <output>; done
    ```

4. [Verify the output](PACKAGES.md#create-a-key-and-sign) with the public key.
5. Replace the section "Models" at the end of the `README.md` in the repository with the [section about the models](../scripts/hugging-face/models.md). Do not replace the other sections. If you do not publish all packages, remove the others from the table. Copy the license texts:

    ```sh
    mkdir -p <output>/licenses
    tail -n +7 scripts/licenses/litert-lm.txt > <output>/licenses/Apache-2.0.txt
    tail -n +5 scripts/licenses/silero-vad.txt > <output>/licenses/MIT-silero-vad.txt
    cp Core/vendor/tinyasr/LICENSE <output>/licenses/GPL-3.0.txt
    ```

    The packages in the MLX format contain their own license files.

6. Upload the packages first and the catalog last. If the catalog is first, the app offers files that the server does not have.

    ```sh
    hf upload po4yka/luchina-packages <output> . --repo-type dataset --exclude catalog.json
    ```

    ```sh
    hf upload po4yka/luchina-packages <output>/catalog.json catalog.json --repo-type dataset
    ```

7. Make sure that `PackageTrust` has this server and the public key. Install each package on an iPhone and speak one sentence in each language.

For a new revision of a model, change the revision, the hash and `published` in [the script](../scripts/build-models.py) and the source in [the description](../scripts/hugging-face/models.md), and use `--version` with a higher number. Never change a file of a published version.
