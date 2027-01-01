## Models

The app also downloads these models for speech recognition, search, answers and translation. This is not a project of Google, Prism ML, Liquid AI, Telegram or the Silero Team. If you want the models for your own work, use the original repositories below.

| Package | Model | Languages | License |
| --- | --- | --- | --- |
| `model.gemma-4-e2b` | Gemma 4 E2B for LiteRT-LM | many | Apache-2.0 |
| `model.bonsai-8b` | Ternary Bonsai 8B for MLX | many | Apache-2.0 |
| `model.bonsai-27b` | Bonsai 27B for MLX | many | Apache-2.0 |
| `model.lfm3-omni-2b` | LFM3-Omni-2B for MLX | 23, with Russian and Polish | LFM Open License v1.0 |
| `search.embeddinggemma-2` | EmbeddingGemma 2 for LiteRT-LM | used for English and Russian | Apache-2.0 |
| `speech.en-ru-uk` | TinyASR, Silero VAD | English, Russian, Ukrainian | GPL-3.0-or-later, MIT |
| `speech.ka-hy` | TinyASR, Silero VAD | Georgian, Armenian | GPL-3.0-or-later, MIT |
| `speech.fr-de` | TinyASR, Silero VAD | French, German | GPL-3.0-or-later, MIT |
| `speech.en-es-it-pt` | TinyASR, Silero VAD | English, Spanish, Italian, Portuguese | GPL-3.0-or-later, MIT |
| `speech.pl-cs-sk` | TinyASR, Silero VAD | Polish, Czech, Slovak | GPL-3.0-or-later, MIT |

### Sources and changes

- **Gemma 4 E2B** by Google, in the [version of the LiteRT community](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/tree/c6a1202a829ddd234650c1adaebfa7215c935c8b). The file `gemma-4-E2B-it.litertlm` has the new name `model.litertlm`. Its content is the same. SHA-256: `3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415`.
- **EmbeddingGemma 2** by Google, in the [version of the LiteRT community](https://huggingface.co/litert-community/embeddinggemma-2-text-270m-litert-lm/tree/9be6e8b90982095dc05c2bd162e4b954ee4dbac7). The file `embeddinggemma-2-text-270m.litertlm` has the new name `model.litertlm`. Its content is the same. SHA-256: `2d079ee2f6f066b1f368e8d7c819f55214eaef1d0513b312321901f30ab286fb`. The file `vectors.bin` has the values of the model for the guides of the app.
- **Bonsai 8B** and **Bonsai 27B**: created using Bonsai by Prism ML. The files come from [Ternary-Bonsai-8B-mlx-2bit](https://huggingface.co/prism-ml/Ternary-Bonsai-8B-mlx-2bit/tree/9260b24298e4211e804663e9f519962cf59f34be) and [Bonsai-27B-mlx-1bit](https://huggingface.co/prism-ml/Bonsai-27B-mlx-1bit/tree/ef22f239c670078e1507f9769bcaa66657332b96) and are not changed. Files that the app does not need are not in the packages.
- **LFM3-Omni-2B** by [Liquid AI](https://huggingface.co/LiquidAI/LFM3-Omni-2B-MLX-8bit/tree/e9c83fbc175e559fd3692cb1bf7e372a05659fc2). The files are not changed. The app uses only the text part, so the audio codec is not in the package.
- **TinyASR** from the [original repository](https://huggingface.co/TelegramMessenger/TinyASR/tree/7a22af6ecb5b28aab96afb92be6b528b079a4d7d), with the [source code](https://github.com/dkaraush/tinyasr). The model files are decompressed and are not changed. Training data: YODAS v3, ESPnet, CC BY 3.0.
- **Silero VAD** by the [Silero Team](https://github.com/snakers4/silero-vad), from the same repository as TinyASR. The file is decompressed and is not changed.

The complete license texts are in the folder `licenses`.

### Limits

The models make mistakes. Do not use their output as medical or safety advice. The app does not translate into Georgian with Gemma, because a test showed dangerous errors.
