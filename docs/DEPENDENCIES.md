# Dependencies and project license

This page selects libraries for the [roadmap](ROADMAP.md). The versions and licenses were checked on 25 December 2026. The owner approved the selected libraries on 26 December 2026. Astronomy Engine is in the app since that date. Version 0.6 adds snow and ur. CoreKiwix is in the app since the [offline library](BOOKS.md). MapLibre Native and valhalla-mobile are in the app since the [offline map](MAPS.md). TinyASR is in the app since the [speech input](SPEECH.md). LiteRT-LM and MLX are in the app since the [language models](MODELS.md). The [Georgia pilot](TRAVEL.md) adds the OCR library below. The owner approved psl, idna and unicode-security for the link check on 2 January 2027. Add each other library with the first feature that uses it. Pin its version, add its license text to the app and measure the change in app size. Version 0.6 with these two libraries and the family exchange adds 3.3 MB to the unsigned Release app for iPhone, from 14.6 MB to 17.9 MB. The compressed app grows by 0.9 MB, from 7.8 MB to 8.6 MB.

After a change of the libraries, run `./scripts/collect-licenses.py`. It writes the license texts of the Rust libraries and of [scripts/licenses](../scripts/licenses) to `Luchina/Resources/Licenses.txt`. The app shows them in Settings.

## Selected libraries

| Purpose | Library | License | Tasks | Notes |
| --- | --- | --- | --- | --- |
| Map display | [MapLibre Native](https://github.com/maplibre/maplibre-native) 7.1.0 | BSD-2-Clause | LUC-067, 068 | Opens a local PMTiles file. Its own offline packs do not work with PMTiles, so LUC-066 must manage the files. |
| Map style and data | [Protomaps basemaps](https://github.com/protomaps/basemaps), [PMTiles](https://github.com/protomaps/PMTiles) | Code BSD-3-Clause, OpenStreetMap data ODbL | LUC-067, 068 | Cut country and city packages on a Mac. Show the OpenStreetMap attribution. |
| Routes | [valhalla-mobile](https://github.com/Rallista/valhalla-mobile) 0.6.6 | MIT, Valhalla MIT | LUC-069 | Calculates walking and driving routes from local tiles. The version is below 1.0, so expect interface changes. The app uses the released binary through `Packages/RouteLibrary`, not the package of the project. |
| Books in ZIM format | [CoreKiwix](https://github.com/kiwix/kiwix-apple) 15.0.0 with libkiwix and libzim | GPL-3.0-or-later, GPL-2.0-or-later | LUC-072, 073, 075, 080 | Reads the book files of Kiwix and the search index inside them. The app does not read the [Kiwix catalog](BOOKS.md#books-and-packages). Requires the [project license](#project-license) to be GPL-3.0-or-later. |
| Books in EPUB format | [Readium](https://github.com/readium/swift-toolkit) 3.11.1 | BSD-3-Clause | LUC-073 | Add it only if the catalog contains EPUB books. |
| Local model | [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) 0.21.0 | Apache-2.0 | LUC-076, 077 | In the app, for the text of an answer and for the [search by meaning](ANSWERS.md#search-by-meaning). The released binary and copies of its Swift files are in [Packages/LanguageLibrary](../Packages/LanguageLibrary/Package.swift), because the package of the project needs a Git history of more than 500 MB. One file has a local change: `streamCallback` in `Conversation.swift` keeps its context after an error until the final chunk, and then releases it. Apply it again after an update. `ModelSync.swift` is not in the copy, because it downloads files. The framework has 51 MB. |
| Local models in the MLX format | [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) 3.33.0, [mlx-swift](https://github.com/ml-explore/mlx-swift) 0.33.1, [swift-transformers](https://github.com/huggingface/swift-transformers) 1.4.0 | MIT, MIT, Apache-2.0 | LUC-076 | In the app through [Packages/MLXLibrary](../Packages/MLXLibrary/Package.swift). The owner selected them on 29 December 2026. LiteRT-LM cannot read this format. They bring seven more libraries, which [mlx.txt](../scripts/licenses/mlx.txt) lists. The tokenizer library contains code for downloads from Hugging Face, but the app opens only local folders. The two packages make the unsigned release app 47 MB larger: 172 MB in place of 125 MB. |
| Printed text | [libtesseract 0.2.0](https://github.com/SwiftyTesseract/libtesseract/tree/0.2.0) | MIT, Apache-2.0, BSD and image library terms | [Notices](NOTICES.md) | Static Tesseract 4.1.0 and Leptonica 1.79.0. The [download script](../scripts/fetch-ocr.sh) checks the archive hash. See the [license texts](../scripts/licenses/tesseract.txt). |
| Speech recognition | [TinyASR](https://github.com/dkaraush/tinyasr) 0.1.0 | GPL-3.0-or-later | [Speech input](SPEECH.md) | In the app. Exact copy of `src`, `Cargo.toml` and `LICENSE` from commit `39021c5372df3d311c9968583c60331e03ab097b` in [Core/vendor/tinyasr](../Core/vendor/tinyasr), because the repository also contains the models. Do not edit it. It has no other libraries and no network code. The owner selected it on 28 December 2026. System dictation has no Georgian and had more errors in Russian. It was not compared with GigaAM. |
| Live connection between phones | [snow](https://github.com/mcginty/snow) 0.10.3 | Apache-2.0 or MIT | LUC-058, 079 | In the app since 0.6. Implements the Noise protocol in Rust. Trail of Bits audited an earlier version in 2024. |
| Transfer with several QR codes | [ur](https://github.com/dspicher/ur-rs) 0.5.2 | MIT | 0.6 QR transfer | In the app since 0.6. Restores the data when the camera misses some frames. The core checks the number of frames in a code before the library reads it, because the library reserves memory for that number. |
| End of a domain | [psl](https://github.com/addr-rs/psl) 2.1.284 | MIT or Apache-2.0, list MPL-2.0 | LUC-105 | In the app. Contains the [Public Suffix List](https://publicsuffix.org) as code, so the check works offline. The list is as old as the crate. Update the crate to get new endings. |
| International domain names | [idna](https://github.com/servo/rust-url) 1.1.0 | MIT or Apache-2.0, Unicode data Unicode-3.0 | LUC-105 | In the app. Converts a name to and from punycode as browsers do (UTS #46). |
| Similar letters | [unicode-security](https://github.com/unicode-rs/unicode-security) 0.1.4 | MIT or Apache-2.0 | LUC-105 | In the app. Finds mixed scripts and similar characters (UTS #39). |
| Sun, moon and planets | [Astronomy Engine](https://github.com/cosinekitty/astronomy) 2.1.19 | MIT | LUC-050, 055 | In the app. One C file in [Core/vendor/astronomy](../Core/vendor/astronomy). The last release was in 2023. See [Sky data](#sky-data). |
| Page for a phone without the app | [FlyingFox](https://github.com/swhitty/FlyingFox) 0.29.0 | MIT | LUC-080 | Serves a local web page over Wi-Fi. |

## Sky data

- **Library** — `astronomy.c`, `astronomy.h` and `LICENSE` are exact copies from the release archive [v2.1.19](https://github.com/cosinekitty/astronomy/releases/tag/v2.1.19), which has the SHA-256 code `ee466bca06c18bb0c54b30c0617c22a119c9ad9cf1fb8ae6f315824f49205fbe`. Do not edit them. The Rust binding package needs a binding generator and a compiler setting for the simulator. The app uses only 11 functions, so it declares them itself and compiles the file with the build tool `cc` 1.13.0 (MIT or Apache-2.0). `cc` is not in the app. The compiled library for iPhone has 155 KB before the linker removes the functions that the app does not use.
- **Star catalog** — [stars.rs](../Core/src/sky/stars.rs) has 68 stars. These are the 57 navigation stars of the Nautical Almanac, Polaris, and 10 stars that complete the Big Dipper, Cassiopeia and the Southern Cross. The names, positions (J2000) and visual magnitudes come from [Wikidata](https://www.wikidata.org/wiki/Wikidata:Licensing), read on 26 December 2026. Its data has the CC0 1.0 license, which agrees with GPL-3.0-or-later and has no terms against App Store distribution. The magnitudes of the double stars Acamar and Mizar are for both stars together and were entered by hand. The last two fields give [Hipparcos](https://heasarc.gsfc.nasa.gov/W3Browse/star-catalog/hipparcos.html) proper motion in milliarcseconds per Julian year along the east and north axes. The east component includes the cosine of declination. The values come from the [PyEphem catalog](https://github.com/brandon-rhodes/pyephem/blob/master/ephem/stars.py) and, for HIP 4427, 6686, 8886 and 59747, the [HYG v4.1 catalog](https://github.com/astronexus/HYG-Database/tree/main/hyg/CURRENT) by David Nash (CC BY-SA 4.0). The app uses linear space motion from J2000 with zero radial velocity. The reference test uses ERFA 2.0.1.5 `pmsafe` with the PyEphem J2000 positions, 0.01 arcsec parallax and zero radial velocity. At the start of 1900, J2000 and the last second of 2099 the direction must agree within 0.1 arcsec. This tolerance tests the motion calculation. Binary orbits, perspective acceleration and observational errors are outside that bound.
- **Names** — [Stars.xcstrings](../Luchina/Resources/Stars.xcstrings) has the names in all interface languages. If a language has no common name, it shows the international name. A person has not checked the names.
- **Not selected** — HYG 4.4 uses CC BY-SA 4.0, which does not permit technical protection such as that of the App Store. Its 120,000 stars are not necessary to find north.
- **Notices** — The app shows the license of Astronomy Engine and the source of the stars in Tools → Sun, Moon and stars → Sources and licenses.
- **Accuracy** — The core tests compare the results with the tables of the U.S. Naval Observatory. See [Tool checks](TESTING.md#tool-checks).

## Domain registries

[RegistryServers.json](../Luchina/Resources/RegistryServers.json) is an exact copy of the IANA file [dns.json](https://data.iana.org/rdap/dns.json), published on 2 December 2026 and read on 2 January 2027. IANA gives its protocol registries the [CC0 1.0](https://www.iana.org/help/licensing-terms) dedication. Replace the file to update the list. The app ignores servers without HTTPS. Many country endings, such as `.ge`, `.ru` and `.am`, have no server in the file.

## Body models

- **Source** — [adult.usdz](../Luchina/Resources/Bodies/adult.usdz), [helper.usdz](../Luchina/Resources/Bodies/helper.usdz), [second.usdz](../Luchina/Resources/Bodies/second.usdz), [child.usdz](../Luchina/Resources/Bodies/child.usdz) and [infant.usdz](../Luchina/Resources/Bodies/infant.usdz) come from the MakeHuman base mesh, body shapes, detail shapes of the head and face, default rig, skin weights and the picture mask for the fingernails in [Anny](https://github.com/naver/anny) v0.6.2, folder `src/anny/data/mpfb2`, revision `8f35dc2df1c4062fd2fae86734f9705de50c0c2b`. These files have the CC0 1.0 license. The [license text](../Luchina/Resources/MakeHuman-LICENSE.txt) is an exact copy. The closed eyes and the expressions come from the Face Units asset pack by Mika Suominen, folder `src/anny/data/faceunits01`, which has the same license.
- **Not used** — The code of Anny has the Apache 2.0 license, and its SMPL-X files permit only non-commercial use. The generator does not read or copy them. It uses the age and height positions that Anny calculates for an average person as numbers.
- **Generator** — [build-bodies.py](../scripts/build-bodies.py) makes the clothes, shoes, hair and correction shapes, gives the chest a plain surface, and writes the models and the JSON files with the joints. The three adults share one skeleton and [adult.json](../Luchina/Resources/Bodies/adult.json), so one movement fits each of them. Their hands and knees are the same, and the mouth, nose, chin and forehead of the patient stay within 2 mm of the shared figure, because the scenes touch these places. The child and the infant have their own proportions and their own skeletons in [child.json](../Luchina/Resources/Bodies/child.json) and [infant.json](../Luchina/Resources/Bodies/infant.json). The infant is 66.7 cm long and its head has the size for six months, from the [WHO growth standards](https://www.who.int/tools/child-growth-standards/standards). [body_faces.py](../scripts/body_faces.py) shapes and colors the five faces and combines the Face Units into one shape for each expression: attention, effort, speech and rescue breath for the helpers, and a relaxed face for the patient, the child and the infant. [body_textures.py](../scripts/body_textures.py) draws the color and surface pictures of the skin, eyes, cloth and hair. Do not edit the output by hand.

## System frameworks

Use the system before a library for this work.

| Purpose | Framework |
| --- | --- |
| Light, sound, compass and pressure | AVFoundation, Core Location and Core Motion |
| Package downloads | Background `URLSession`. Check each hash and signature with CryptoKit. |
| Short messages nearby | Core Bluetooth and the Network framework over local Wi-Fi. Keep the exchange in the foreground. |
| Large files nearby | The Network framework over local Wi-Fi, with a resume after an interruption. Wi-Fi Aware is off until the App IDs have the capability. One setting in `project.yml` turns it on. See [Wi-Fi Aware](SHARING.md#wi-fi-aware). |
| Messages for an absent device | Sign with Ed25519 and encrypt for each device with HPKE (RFC 9180). CryptoKit provides both. |
| Translation | Translation framework |
| PDF and printing | PDFKit and UIKit |

Do not use Multipeer Connectivity. Apple deprecated it in 2026 and recommends the Network framework in [TN3151](https://developer.apple.com/documentation/technotes/tn3151-choosing-the-right-networking-api).

## Language gaps

The table shows the first nine interface languages. The 19 languages from December 2026 are not in it. System results come from macOS 27.3. Repeat the check on an iPhone.

| Function | Works | Does not work |
| --- | --- | --- |
| System translation from Russian | English, German, French, Spanish, Italian, Polish, Ukrainian | Georgian |
| System dictation (`DictationTranscriber`) | English, Russian, German, French, Spanish, Italian, Polish, Ukrainian | Georgian |
| Apple language model | English, German, French, Spanish, Italian | Russian, Polish, Ukrainian, Georgian |

For Georgian, keep the phrasebook available alongside [OPUS-MT](TRAVEL.md). The model can change the meaning of a message.

## Not selected

| Library | Reason |
| --- | --- |
| [Tantivy](https://github.com/quickwit-oss/tantivy) 0.27.0 for search | Adds 4.86 MB to the test library and has no word forms for Polish, Ukrainian and Georgian. The search uses `Core/src/search.rs`. See the [comparison](SEARCH.md#decision-no-tantivy). |
| [zim](https://github.com/dignifiedquire/zim) for Rust | Reads ZIM files under MIT or Apache-2.0, but does not search the index inside them. It uses an old `memmap` library. Keep it as the replacement if the app must remove GPL code. |
| [bitchat](https://github.com/permissionlesstech/bitchat) | Use its public domain Bluetooth code as a reference. Its fixed device ID lets a nearby radio recognize a phone. Do not copy that part. |
| [OpenMLS](https://github.com/openmls/openmls) | Encrypts large groups. A family needs only a separate key for each device. |
| [Ferrostar](https://github.com/stadiamaps/ferrostar) | Adds turn-by-turn navigation. The app has its own small [guidance](MAPS.md#guidance) with the position of iOS, so it does not need this library. |
| MapLibre SwiftUI DSL | A small wrapper around the map view is enough. |
| Meshtastic | GPL-3.0 code for external radios. Decide in 2.0. |

## Project license

The project uses GPL-3.0-or-later with an [additional permission for App Store distribution](../README.md#license). It replaced MIT on 25 December 2026. All selected libraries can be combined with GPL-3.0.

- **Reason** — CoreKiwix and TinyASR need this license. CoreKiwix reads the book files of Kiwix and searches them without a separate server or index.
- **Effect** — Anyone who receives the app can get its source code, change it and distribute it under the same license. A closed version with these libraries is not possible. Selling the app is allowed.
- **Earlier versions** — Published revisions remain available under MIT.
- **Other authors** — Imported skills and libraries keep their own licenses. The additional permission covers only Luchina code.
- **App Store risk** — The Free Software Foundation considers the App Store terms incompatible with the GPL. Kiwix and Nomad Pocket distribute apps with these libraries there. This is a precedent, not a guarantee. A rights holder can still object. Keep the reader behind one small Swift interface so that it can be removed. TinyASR has the same license and also gives no additional permission for the App Store.
- **In the app** — **Settings → Licenses** shows the license of Luchina with the additional permission, a link to the source code, and the library notices. `collect-licenses.py` takes the wording from the README. Before a release, publish a tag for the source code of that version.
- **Content** — Books and maps keep their own licenses. iFixit uses CC BY-NC-SA, which does not permit commercial use.

## Checks and gaps

A separate test project compiled Tantivy, snow, ur, zim and Astronomy Engine for iPhone and the ARM64 simulator. On a Mac, it found a Russian sentence by other word forms, completed an encrypted exchange and restored 3,000 bytes after the loss of every second QR frame.

These checks do not cover a physical iPhone, the app size with the other libraries, memory use, a build with all libraries together or Kiwix search in Russian and Georgian. Do each check before the related feature is accepted.
