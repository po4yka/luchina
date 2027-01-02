# Offline travel

Open **Now → Tools → Prepare for a trip**. Swipe a destination to add it to the saved countries in Settings. Save transit countries in the same way. These choices do not change the home country, current region, emergency contacts or interface language. The list and language preferences are outside the locked plan.

Select the destination, the local language and the language you understand. Basic selects recognition, OCR and translation into that language. Travel adds language identification and a map. Residence also selects available images and the other direction for speech and translation. Change the selection before starting a download.

The local check uses installed packages and system capabilities. It checks file sizes, opens the map and checks address and route data separately. It does not send text, a photo, audio or coordinates to a server. A voice or an Apple language pair can be missing even with all Luchina packages installed. Test the tools in airplane mode before a trip. Availability alone cannot establish recognition or translation quality.

Tap **Check for packages** to get the signed catalog. The list shows matching offers, their total size and free storage. The app reserves 200 MB. This total excludes any separate system downloads. Only the selected packages start when you tap the download button. Use **Offline packages** to manage transfers, updates and removal. A missing entry can mean that the owner has not published that package yet.

## Georgia

[Camera translation](TRANSLATION.md#camera-translation) includes the 2,524,769-byte Georgian recognition file from the same revision as `ocr.ka`. The [build script](../scripts/fetch-ocr.sh) verifies its SHA-256 digest before project generation. The camera uses the installed package first. Download the package for printed notices and documents. The camera example works without a package for Georgian to Russian and English.

For a Russian interface in Georgia, select **Georgian → Russian**. The existing speech package is `speech.ka-hy`. Version 2 of `map.georgia` adds house numbers, road tiles and traffic side to the map and places from version 1. Version 3 adds other names to the places and Latin spellings to the address index. Version 1 still opens. It cannot supply routes or addresses. See the [road cuts](MAPS.md#road-tiles) and limits of the [address data](MAPS.md#address-data).

| Package | Data | Consumer |
| --- | --- | --- |
| `language-id.tinylid` | TinyLID and Silero VAD | [Spoken announcements](SPEECH.md#spoken-announcements) |
| `speech.*` | 13 additional TinyASR models, with language variants from the model headers | Speech input, recordings and imports |
| `ocr.ka`, `ocr.hy`, `ocr.el`, `ocr.he` | [tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast/tree/88169441a5a6de8aa40939d709b3db1ab4270774) | [Printed notices](NOTICES.md) |
| `opus.ka-ru`, `opus.ka-en` | [Georgian to Russian](https://huggingface.co/Helsinki-NLP/opus-mt-ka-ru/tree/d8978e02034d87533ed81f57bd96fa3f4fbb1280) and [Georgian to English](https://huggingface.co/Helsinki-NLP/opus-mt-ka-en/tree/0bd609a06966ed96bc87d7615716cb41e86ca62f) | [Translation](TRANSLATION.md), notices and captions |

OPUS-MT uses the installed package for one direction. A complete phrasebook match or a known sign uses its local wording. Other texts use a Marian transformer on the CPU with Accelerate. The app uses the source piece scores, a unigram tokenizer, greedy decoding and a cache of decoder keys and values. It keeps one set of weights at a time. Each package has about 228 MB. The Python tools run only during package preparation. The app loads no Python or downloaded executable code.

The models can produce fluent but unrelated text. In a check of the raw model with Georgian inputs, the Russian result kept the negation in “არ შეხვიდეთ შენობაში.” but changed the verb. The English model changed “თბილისი” and removed the colon in “15:30”. A wider beam also gave wrong results. The exact sign lookup covers some short texts. It cannot correct general sentences. Always compare the original, time, location and instructions. No person has reviewed the translations.

## From a notice to a place

Open [Read a notice](NOTICES.md#documents-and-recordings) or a saved recording. Select a place in the original text. Check the town and house number in the results. Where the data has them, the detail screen shows the local name and the name in the interface language. The Latin spelling of Georgian is approximate. Read aloud needs a local voice. Show to the driver displays the address and coordinates in large type. It does not show a document or recording.

The app uses a saved map for the search. For a Georgian query it prefers a map of Georgia if one is installed. Change the map in the map options when necessary. Select the start of the route or ask for your position. Choose walking or driving. A missing house number is not a match. Check the street and the map before using a route. Map data cannot tell you whether a road is open now.

Unlock the plan to save a place. Under Map → Places, swipe a saved place to remove it. The list shows the places for the open map. The plan keeps them when you remove a map. A plan backup contains the saved places. A lock clears private routes.

See the [comparison of Georgian translators](TRANSLATOR-EVALUATION.md). The name in the translation can be wrong even when the numbers are correct.

## Local checks

On 2 January 2027 on a Mac, the Swift implementation and a separate PyTorch calculation gave the same raw text on five inputs per direction. The checks above describe some errors. This comparison tests the conversion and calculation. It does not establish translation quality.

TinyLID returned English first for synthetic English audio. TinyASR omitted the first short sentence but kept platform 12 and time 5. A test with four rendered city names and the number 12 read the Georgian, Greek and Hebrew lines correctly. It changed a letter of the Armenian name. All four readings kept 12. The confidence check did not mark the incorrect name. Check the photo even when the app shows no warning.

The checks on a Mac do not establish camera or microphone quality, battery use, download recovery or acceptable live latency on an iPhone.

## Translator sets

In **Prepare for a trip**, select Georgia and open **Translators**. Compact has both OPUS-MT packages (454,843,762 bytes). Extended adds TranslateGemma (3,763,547,746 bytes total). Maximum adds Tbilisi AI Lab and MADLAD (7,056,476,382 bytes total). Change the selection before download. Only available, compatible files enter the download total. Maps, speech and OCR remain separate. The [package manager](PACKAGES.md) handles updates, pause, resume and removal.

| Package | Direction | Bytes | Minimum RAM setting |
| --- | --- | ---: | ---: |
| translation.translategemma | All pairs between ka, ru and en | 3,308,703,984 | 6 GB |
| translation.tbilisi | ka to en | 1,630,341,343 | 4 GB |
| translation.madlad | All pairs between ka, ru and en | 1,662,587,293 | 4 GB |

The memory settings are initial device limits. They are not measurements of peak memory. The CPU code maps one large package at a time. It checks the file length and digest before reading the tensor offsets. It decodes only the text weights. Each package has weights.bin, index.json and LICENSE. The Tbilisi and Gemma packages also have a Notice. The app checks the exact model, language list, memory setting, size and both data hashes. A new weight file or index needs a matching app update.

Use Python 3.11 and a local cache with these files. See [model revisions](TRANSLATOR-EVALUATION.md#candidates-and-distribution) and the [builder](../scripts/build-translators.py) for the expected hashes.

- Put the Tbilisi model.safetensors, tokenizer/encoder/tokenizer.json, tokenizer/decoder/tokenizer.json and THIRD_PARTY_NOTICES.txt under georgian-english-translation.
- Put MADLAD model-q4k.gguf and tokenizer.json under round2 as madlad.gguf and tokenizer.json.
- Use the model and license layers of [TranslateGemma 4B](https://ollama.com/library/translategemma:4b) as round2/tg.gguf and round2/tg.license. The manifest disables redistribution. Before any publication the owner must check the applicable terms, notice and use restrictions.

Run the builder with a new output directory. On macOS keep the cache and the output on the same APFS volume. The probe checks the unsigned manifests and payloads locally. It does not check signatures. Signing and publication stay with the owner.

```bash
set -eu
out="$HOME/luchina-georgia-p12"
work=.build/translator-eval
python3.11 scripts/build-translators.py "$out" "$work" .build/DerivedData/SourcePackages/checkouts/swift-transformers/LICENSE
t=Luchina/Features/Translation
clang -DACCELERATE_NEW_LAPACK -fblocks -O3 -c "$t/TranslationMath.c" -o "$work/math.o"
swiftc -parse-as-library -swift-version 6 -O -import-objc-header "$t/TranslationMath.h" \
  Luchina/Data/Packages/{TravelModel,PackageManifest}.swift "$t"/{TranslationNetwork,TravelInference}.swift \
  scripts/translation-model-probe.swift "$work/math.o" -framework Accelerate -o "$work/models"
"$work/models" "$out" scripts/translator-cases.json no-entry platform
```

## Prepare unsigned packages

Use Python 3.11 on a Mac with Apple silicon. Select a new output directory. Keep model files and weights outside Git. The scripts verify downloaded input hashes. The OPUS converter uses the restricted weights reader. Keep the listed version of PyTorch for these legacy files.

```bash
out="$HOME/luchina-georgia-pilot"
python3.11 -m venv .build/travel
.build/travel/bin/pip install --only-binary=:all: torch==2.8.0 sentencepiece==0.2.1 numpy
.build/travel/bin/python scripts/build-travel.py "$out" .build/travel-cache
.build/travel/bin/python scripts/build-models.py "$out" language-id.tinylid \
  speech.tr-az speech.kk-ky speech.uz speech.tg speech.tk speech.el speech.ro-sq \
  speech.lt-lv speech.hu-fi-et speech.bg-sr-hr-bs-sl-mk speech.ar speech.he speech.nl-sv-no-da-is-af
```

Use the same Georgia extract of 27 December 2026 as the map. Check the map and place file hashes against version 1. Follow [Maps](MAPS.md) to build `addresses.sqlite`, `routes.tar` and `roads.json` with region GE. Put the five files under `map.georgia/files`. For version 3, use the current scripts for places and addresses. Join the new aliases to the version 1 places by OSM ID, name and coordinates. Keep the version 1 area, types and coordinates. Reuse version 2 road files only for the same extract. Keep the source and data date in the manifest. Check the side of traffic, cut lines and sample routes before publication.

Only the owner signs and publishes. Follow the [signing procedure](PACKAGES.md#create-a-key-and-sign) with a copy of the current catalog. Preserve unrelated packages. Publish files before the updated catalog. Confirm installed versions, removal and a fresh offline launch on an iPhone. No new model is bundled with the app.
