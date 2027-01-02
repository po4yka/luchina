# Georgian notice translation

[LUC-101](ROADMAP.md#offline-travel-and-languages) started on 2 January 2027. Keep the Georgian text, page or sound clip available beside each result. Search for places in the source text. Do not use a translation alone to set the route. Show the warning for all machine translations, including emergency messages.

## First comparison

The [corpus](../scripts/translator-cases.json) contains 18 synthetic notices. It includes two pairs of opposite instructions, an evacuation, a platform, a change of gate, a price, a deadline, opening hours and place names. The English and Russian texts give the intended meaning for inspection. No person has reviewed the corpus. The checks below test selected details only. They cannot establish that a translation is safe.

The [runner](../scripts/evaluate-translators.py) gives each engine the same Georgian sentences. It bypasses the app's exact phrase and sign lookup to test the model. The Swift run uses the [app decoder](../Luchina/Features/Translation/Opus.swift). Its 36 texts matched the greedy PyTorch output exactly. Six beams improved the evacuation text in both directions but lost a bus number in Russian and added several numbers to an English address.

| Target and engine | Numbers / 9 | No added number / 9 | Times / 3 | Negation / 6 | Place / 6 | Median ms | p95 ms | Peak RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Russian · OPUS Swift | 6 | 9 | 2 | 6 | 1 | 31 | 88 | 448 |
| Russian · OPUS PyTorch greedy | 6 | 9 | 2 | 6 | 1 | 39 | 75 | 520 |
| Russian · OPUS PyTorch, six beams | 5 | 9 | 2 | 6 | 1 | 98 | 272 | 536 |
| Russian · Qwen3.5 | 7 | 9 | 3 | 6 | 2 | 169 | 319 | 1031 |
| English · OPUS Swift | 5 | 9 | 0 | 6 | 0 | 44 | 123 | 446 |
| English · OPUS PyTorch greedy | 5 | 9 | 0 | 6 | 0 | 38 | 119 | 520 |
| English · OPUS PyTorch, six beams | 4 | 9 | 0 | 6 | 0 | 126 | 241 | 535 |
| English · Tbilisi AI Lab | 7 | 9 | 1 | 6 | 6 | 622 | 1360 | 2271 |
| English · Qwen3.5 | 8 | 9 | 3 | 5 | 1 | 158 | 393 | 1048 |

Numbers must match in order, including repeated numbers and time separators. The next column counts nonempty outputs without digits for inputs without digits. Times must retain all hour and minute strings. The negation check looks for a small set of negative words on four negative and two positive cases. The place check requires a specified name as a whole word. A valid alternative spelling, inflection or time format can fail. A dangerous change in meaning can pass. For example, the greedy Russian model gave “Не включайте в здание.” for “არ შეხვიდეთ შენობაში.” The negative word survived, but the instruction to stay out did not.

The Tbilisi model retained all six place names in English. On the platform case, it changed 15:30 to the equivalent 3:30 p.m. The strict test marked that change. On the office case, it changed the closing time from 18:00 to 16:00 p.m. This was a real error. Qwen retained the time strings in all three cases per direction but changed the action in the evacuation text. Do not select an engine on the basis of number matches.

The table shows raw model outputs for the synthetic evacuation case “დაუყოვნებლივ დატოვეთ შენობა.” The intended meaning is “Leave the building immediately.” These outputs are test evidence only.

| Engine | English | Russian |
| --- | --- | --- |
| OPUS greedy | Keep your buildings immediately. | Не откладывайте на потом здание. |
| OPUS, six beams | Leave the building immediately. | Сразу же оставьте здание. |
| Tbilisi AI Lab | Leave the building immediately. | No Russian direction |
| Qwen3.5 | Please demolish the building. | Уберите здание. |

One warm-up preceded each pass of 18 requests on a shared Mac with an Apple M4 Pro, 48 GB memory and macOS 27.3.1. Times include tokenization and decoding. The Swift probe also uses a pipe. The nearest-rank p95 is the slowest request in this sample. Peak resident memory includes model loading and the run time. The PyTorch runs used one CPU thread. Qwen ran with MLX on the GPU. MLX reported peak allocations of 563 MiB for English and 581 MiB for Russian. These measurements can overlap with resident memory. These are preliminary Mac measurements. They cannot predict performance on an iPhone.

## Second comparison

The next run added [12 synthetic cases](../scripts/translator-cases-extra.json) to the original 18. The 546 results include both groups, additional directions, two stages and translations back to Georgian. The table covers Georgian to Russian only. It uses the same strict checks as the first comparison. The columns give counts and the last column gives the median time in milliseconds. The two-stage times add both steps.

| Engine on Mac | Numbers / 15 | Times / 6 | Polarity / 10 | Place / 8 | Median ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| OPUS Swift | 7 | 2 | 10 | 1 | 27 |
| Qwen3.5 | 11 | 5 | 9 | 3 | 129 |
| MADLAD Q4K, Candle | 8 | 3 | 8 | 1 | 337 |
| TranslateGemma Q4_K_M, Ollama | 12 | 4 | 10 | 7 | 430 |
| Tbilisi AI Lab then MADLAD | 13 | 4 | 10 | 8 | 876 |
| Tbilisi AI Lab then TranslateGemma | 13 | 4 | 10 | 8 | 1050 |

TranslateGemma changed exit 12 to entrance 12. Both two-stage routes repeated the wrong closing time from the English text. The time column includes one ambiguous OCR input. It also rejects equivalent AM and PM forms. The app now compares those forms on a 24-hour clock. A separate Transformers calculation with the same MADLAD Q4K weights expanded to float32 matched 10 of 12 Candle results after removal of the end token. Neither result retained the complete platform or gate change in the other two cases.

These are research runtimes. The [app probe](TRAVEL.md#translator-sets) runs the Swift and Accelerate code with the actual packages. The app uses greedy decoding for all three models. The reference Tbilisi program uses five beams. On the Mac the app probe correctly kept the English prohibition in the no-entry case. On the platform case, TranslateGemma gave a bridge and MADLAD lost the platform. Both models produced bad Georgian in reverse tests. The new CPU code can take several seconds for one sentence and more on the first request. Use the compact translator for live captions when speed matters.

## iOS simulator probe

On 2 January 2027, the arm64 iOS 27.3 simulator ran the [same Swift network](../Luchina/Features/Translation/TranslationNetwork.swift) and C kernels as the app. The [probe](../scripts/translation-model-probe.swift) read the three unsigned packages, built the file lists and checked the manifest rules. The runtime checked the pinned data hashes. The probe made 14 translations on two inputs. For each input it ran Tbilisi AI Lab to English, then each of the other models from Georgian to Russian, from that English text to Russian, and from the Russian reference to Georgian.

| Test | Direct MADLAD | Direct TranslateGemma | Via Tbilisi AI Lab |
| --- | --- | --- | --- |
| no-entry | Не входите в здание. | Не входите внутрь. | Both gave “Не входите в здание.” |
| platform | Время начала — 15:30. | Поезд проезжает мимо третьего моста в 15:30. | Both retained platform 3 and 15:30. |

The Tbilisi model gave “The train leaves the 3rd platform at 3:30 p.m.” One call took 1.3 to 21.0 seconds across the 14 calls, including the first load of each model. In the reverse no-entry test, TranslateGemma mixed English with Georgian. MADLAD produced unreadable text. Keep the original accessible. This probe does not exercise catalog signing, device downloads or microphone input. It gives no evidence of physical iPhone speed or energy use.

## Candidates and distribution

Sizes use decimal MB and GB. The cards link to the specific revisions. Review the terms and notices of the actual files before any distribution. No test model was published.

| Candidate | Files and terms | Status |
| --- | --- | --- |
| Apple Translation | System data. No Luchina package. | The default `LanguageAvailability` on this Mac returned `unsupported` for both directions. Check each device and OS separately. |
| OPUS-MT [ka → ru](https://huggingface.co/Helsinki-NLP/opus-mt-ka-ru/tree/d8978e02034d87533ed81f57bd96fa3f4fbb1280) and [ka → en](https://huggingface.co/Helsinki-NLP/opus-mt-ka-en/tree/0bd609a06966ed96bc87d7615716cb41e86ca62f) | 227.6 and 227.2 MB after conversion. Apache-2.0. | Separate packages for each direction. Keep attribution and identify the conversion. |
| [Tbilisi AI Lab](https://huggingface.co/tbilisi-ai-lab/georgian-english-translation/tree/cf482de60bc927b209c8117a5b5e9e647c37642f) | 1.65 GB with tokenizers. Apache-2.0. Preserve the [MIT notice](https://huggingface.co/tbilisi-ai-lab/georgian-english-translation/blob/cf482de60bc927b209c8117a5b5e9e647c37642f/THIRD_PARTY_NOTICES.txt) for XLM-RoBERTa. | Georgian to English only. The reference program uses five beams. |
| [Qwen3.5 0.8B, MLX 4-bit](https://huggingface.co/mlx-community/Qwen3.5-0.8B-4bit/tree/da28692b5f139cb0ec58a356b437486b7dac7462) | 652 MB with tokenizer and configuration. Apache-2.0. | General language model. One fixed prompt per direction, no thinking, greedy generation, limit of 96 tokens. |
| [MADLAD-400 3B](https://huggingface.co/google/madlad400-3b-mt/tree/fa184c675da0b5c9e1c8694fccd4e12e2d422094) | 11.76 GB for the full weights or 1.65 GB for Q4K GGUF. Apache-2.0. | The app uses the Q4K file with a T5 decoder. |
| [TranslateGemma 4B](https://huggingface.co/google/translategemma-4b-it/tree/10042cb0e6e7fdce748996a71dc3dc432a4e0c89) | 8.60 GB for the two weight files. [Gemma terms](https://gemma.ai/resources/terms/) include distribution and use conditions. | The pilot uses a separate Q4_K_M GGUF from the Ollama registry. Keep the notice, terms and distribution restrictions with the file. |

## Repeat on a Mac

The evaluation uses separate Python 3.11 environments outside the app. Keep all downloaded files and generated reports outside Git. The scripts use local files for inference. The commands below download the tools and public model files. Use the [travel procedure](TRAVEL.md#prepare-unsigned-packages) first with `.build/travel-cache` and the same output folder as below.

```bash
set -eu
out="$HOME/luchina-georgia-pilot"
work=.build/translator-eval
mkdir -p "$work"
python3.11 -m venv "$work/tb-venv"
py="$work/tb-venv/bin/python"
"$py" -m pip install --only-binary=:all: torch==2.8.0 sentencepiece==0.2.1 transformers==4.57.6 sacremoses==0.1.1 protobuf==6.33.5
swiftc -Xcc -DACCELERATE_NEW_LAPACK -swift-version 6 -O \
  Luchina/Features/Translation/Opus.swift scripts/translator-probe.swift -o "$work/probe"
"$work/probe" apple
for target in ru en; do
    folder=".build/travel-cache/ka-$target"
    revision=$("$py" -c 'import runpy, sys; print(runpy.run_path("scripts/build-travel.py")["OPUS"][sys.argv[1]][0])' "ka-$target")
    curl -fsSL "https://huggingface.co/Helsinki-NLP/opus-mt-ka-$target/resolve/$revision/config.json" -o "$folder/config.json"
    "$py" scripts/evaluate-translators.py swift "$target" "$out/opus.ka-$target/files" > "$work/swift-$target.json"
    for method in greedy beam; do
        "$py" scripts/evaluate-translators.py "$method" "$target" "$folder" > "$work/$method-$target.json"
    done
done
```

The Tbilisi test uses the upstream `translate.py`. Inspect the file before use. The runner checks its SHA-256 and the weight file before loading it. No Python code goes into the app or its packages.

```bash
hf="$work/tb-venv/bin/hf"
"$hf" download tbilisi-ai-lab/georgian-english-translation --revision cf482de60bc927b209c8117a5b5e9e647c37642f --local-dir "$work/tbilisi"
"$py" scripts/evaluate-translators.py tbilisi en "$work/tbilisi" > "$work/tbilisi-en.json"
python3.11 -m venv "$work/mlx-venv"
mlx="$work/mlx-venv/bin/python"
"$mlx" -m pip install --only-binary=:all: mlx-lm==0.32.2 mlx==0.33.0 transformers==5.27.1
"$hf" download mlx-community/Qwen3.5-0.8B-4bit --revision da28692b5f139cb0ec58a356b437486b7dac7462 --local-dir "$work/qwen"
for target in ru en; do
    "$mlx" scripts/evaluate-translators.py qwen "$target" "$work/qwen" > "$work/qwen-$target.json"
done
python3 -B -m unittest scripts.tests.test_translator_evaluation
```

## Next checks

Extend the corpus with unseen announcements and recordings. Review actions, direction, dates and omissions separately from the automatic checks. Compare each direct pair with any two-stage alternative and keep its intermediate text. Test cold starts, repeated requests, memory pressure, heat and battery use in airplane mode on physical iPhones. Record the device, OS and exact package versions. Do not infer an automatic ranking from these checks.
