# Models

The app downloads two kinds of models as [packages](PACKAGES.md): five packages for [speech recognition](SPEECH.md#package) and one language model for [answers](ANSWERS.md#model-package). The owner selected Hugging Face as the server for them on 28 December 2026.

| Package | Content | Download |
| --- | --- | --- |
| `speech.en-ru-uk`, `speech.ka-hy`, `speech.fr-de`, `speech.en-es-it-pt`, `speech.pl-cs-sk` | TinyASR and Silero VAD | 39 to 43 MB each |
| `model.gemma-4-e2b` | `gemma-4-E2B-it.litertlm` as `model.litertlm`, Apache-2.0 | 2.48 GB |

The app runs the language model with [LiteRT-LM](DEPENDENCIES.md) for [answers](ANSWERS.md#model-package) and for the [translation](TRANSLATION.md#pairs-without-ios) of pairs that iOS does not have. A release hides the answers, so it uses the model only for the translation. The value 6 GB for `memory` is an estimate, because the model did not run on an iPhone for this project.

## Server

The models go to the dataset repository [po4yka/luchina-packages](https://huggingface.co/datasets/po4yka/luchina-packages), beside the map packages. The app has one server and one catalog, so a second repository is not possible. The app cannot use the repositories of the authors: they have no signed catalog, and the speech models there are compressed.

`PackageTrust.server` gets this address. The app adds `catalog.json` or `<id>/<version>/<file>` to it.

```text
https://huggingface.co/datasets/po4yka/luchina-packages/resolve/main
```

- Hugging Face sends each large file from a second address. It supports the continuation of a download. A check of 28 December 2026 with `curl` showed both. A download in the app is not tested. The second address has a time limit, so test a download that continues after some hours.
- Without an account, one IP address can send [3,000 requests for files in 5 minutes](https://huggingface.co/docs/hub/rate-limits). This limit can change.
- Public storage has [no guaranteed size](https://huggingface.co/docs/hub/storage-limits) for a free account. The documentation also names a limit for the transfer, but gives no number on these pages.
- Hugging Face sees the IP address of the user and the selected package.
- The app has one server for all packages. Maps on a different server need a change in the app.

## Build and publish

Only the owner signs and publishes. The app accepts no package before the [open points](PACKAGES.md#open-the-downloads) are complete.

1. Build the packages. The script uses fixed revisions and checks the hash of each file. Name a package to build only this one. If the download of the language model stops, start the script again with its name.

    ```sh
    ./scripts/build-models.py .build/models
    ```

2. Check that `minimumApp` in the script is the first released version that can use the package. An earlier app does not know the type `speech` and shows the package as not valid.
3. Use the output folder that has the published packages. Its `catalog.json` must be the same as the one on the server. Without the old entries, the upload removes the maps from the app. Sign with the production key that signed them. Do not create a new key.

    ```sh
    for package in .build/models/*/; do ./scripts/package.sh sign <key> "$package/manifest.json" "$package/files" <output>; done
    ```

4. [Verify the output](PACKAGES.md#create-a-key-and-sign) with the public key.
5. Add the [section about the models](../scripts/hugging-face/models.md) to the end of the `README.md` in the repository. Do not replace the file. If you do not publish all packages, remove the others from the table. Copy the license texts:

    ```sh
    mkdir -p <output>/licenses
    tail -n +7 scripts/licenses/litert-lm.txt > <output>/licenses/Apache-2.0.txt
    tail -n +5 scripts/licenses/silero-vad.txt > <output>/licenses/MIT-silero-vad.txt
    cp Core/vendor/tinyasr/LICENSE <output>/licenses/GPL-3.0.txt
    ```

6. Upload the packages first and the catalog last. If the catalog is first, the app offers files that the server does not have. An external disk can have files of macOS that start with `._`. The second pattern leaves them out.

    ```sh
    hf upload po4yka/luchina-packages <output> . --repo-type dataset --exclude catalog.json --exclude "*._*"
    ```

    ```sh
    hf upload po4yka/luchina-packages <output>/catalog.json catalog.json --repo-type dataset
    ```

7. Make sure that `PackageTrust` has this server and the public key. Install each package on an iPhone and speak one sentence in each language.

For a new revision of a model, change the revision, the hash and `published` in [the script](../scripts/build-models.py) and the source in [the description](../scripts/hugging-face/models.md), and use `--version` with a higher number. Never change a file of a published version.
