---
license: other
license_name: per-model-licenses
license_link: README.md
tags:
- speech-recognition
- litert-lm
---

# Models for Luchina

Luchina is an offline preparedness app for iPhone. This repository has the models that the app can download, as signed packages. The app checks the signature, the size and the hash of each file before it uses a package.

This is not a project of Google, Telegram or the Silero Team. If you want the models for your own work, use the original repositories below.

## Content

| Folder | Model | Languages | License |
| --- | --- | --- | --- |
| `model.gemma-4-e2b` | Gemma 4 E2B for LiteRT-LM | many | Apache-2.0 |
| `speech.en-ru-uk` | TinyASR, Silero VAD | English, Russian, Ukrainian | GPL-3.0-or-later, MIT |
| `speech.ka-hy` | TinyASR, Silero VAD | Georgian, Armenian | GPL-3.0-or-later, MIT |
| `speech.fr-de` | TinyASR, Silero VAD | French, German | GPL-3.0-or-later, MIT |
| `speech.en-es-it-pt` | TinyASR, Silero VAD | English, Spanish, Italian, Portuguese | GPL-3.0-or-later, MIT |
| `speech.pl-cs-sk` | TinyASR, Silero VAD | Polish, Czech, Slovak | GPL-3.0-or-later, MIT |

`catalog.json` has the signed manifests of all packages. Each `<package>/<version>` folder has the files.

## Sources and changes

- **Gemma 4 E2B** by Google, in the [version of the LiteRT community](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/tree/c6a1202a829ddd234650c1adaebfa7215c935c8b). The file `gemma-4-E2B-it.litertlm` has the new name `model.litertlm`. Its content is the same. SHA-256: `3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415`.
- **TinyASR** from the [original repository](https://huggingface.co/TelegramMessenger/TinyASR/tree/7a22af6ecb5b28aab96afb92be6b528b079a4d7d), with the [source code](https://github.com/dkaraush/tinyasr). The model files are decompressed and are not changed. Training data: YODAS v3, ESPnet, CC BY 3.0.
- **Silero VAD** by the [Silero Team](https://github.com/snakers4/silero-vad), from the same repository as TinyASR. The file is decompressed and is not changed.

The complete license texts are in the folder `licenses`.

## Limits

The models make mistakes. Do not use their output as medical or safety advice. The app does not translate into Georgian with Gemma, because a test showed dangerous errors.
