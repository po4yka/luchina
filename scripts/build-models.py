#!/usr/bin/env python3
"""Makes the files and the manifests of the packages for speech recognition, for the language models and for the search. See docs/MODELS.md."""

import argparse
import gzip
import hashlib
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REVISION = "7a22af6ecb5b28aab96afb92be6b528b079a4d7d"
MODELS = "https://huggingface.co/TelegramMessenger/TinyASR"
VOICE_DETECTOR = ("silero_vad.onnx.gz", "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13")
PACKAGES = {
    "en-ru-uk": ("English, Русский, Українська", "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53"),
    "ka-hy": ("ქართული, Հայերեն", "28977ea8f4dae34968e1bc8f717dc8c34773fdbad97e5991c4fa369e22e5d73b"),
    "fr-de": ("Français, Deutsch", "bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226"),
    "en-es-it-pt": ("English, Español, Italiano, Português", "7f2dcfcf16abd076769291aff538afa48ae08697c1ec69b90c7b9896f28b2e20"),
    "pl-cs-sk": ("Polski, Čeština, Slovenčina", "66ecf9a7b787e9dc77e8b1eb56357e38f309101ea8c531825b34961f8da891fd"),
    "tr-az": ("Türkçe, Azərbaycan", "8c24de3262e4615cb0734a32be7ebf9e48eaddf60d9a9bfd4f95d16bb0691a78"),
    "kk-ky": ("Қазақша, Кыргызча", "9af0bc3bb49824d7c5e02a9f81118b19d5d8984af75479a8ab18e8e0ccc7bd12"),
    "uz": ("Oʻzbekcha", "28593eb4d94907077162a508c3953913e25ee1ae7e1c49888812e86e4a955546"),
    "tg": ("Тоҷикӣ", "362f72d70df36b7c7dfeb78b440165d2c3035468dcb39eed0997aa371ebe2f69"),
    "tk": ("Türkmençe", "17c8a03f92f6a80f3d20536fea81b685b8fe801f7b2226c767cf0f27fb27c967"),
    "el": ("Ελληνικά", "d3f8672c1908d2bcc34c92ee33b32ea89deea0c0e94559b923d5b4a7f3cc2361"),
    "ro-sq": ("Română, Shqip", "3ded1e7a2330cf38ebabbf1521d90f91ab6f3c32fbf01be009910fc190546d91"),
    "lt-lv": ("Lietuvių, Latviešu", "908d833e27a77289c20ff114b9567e45836d33eb7b79af037df649906b7d6991"),
    "hu-fi-et": ("Magyar, Suomi, Eesti", "1a9748a89206e1dd0d34111d36e9c26e6ce81118da9258287601adcaaebca353"),
    "bg-sr-hr-bs-sl-mk": ("Български, Српски, Hrvatski, Bosanski, Slovenščina, Македонски", "5a0818f88129b4ca15a6e5684901329a056661d9b8b8025d69ac8bb242d9d189"),
    "ar": ("العربية", "ab77dcb6a17fd2b4b0d0ecf1534f6b1147ab28dbabcd6e5a4c4340bdd5eeb4e3"),
    "he": ("עברית", "dcda824d137c690816796803af6dfccaab82beb3a1d9387e446803b12aa2d365"),
    "nl-sv-no-da-is-af": ("Nederlands, Svenska, Norsk, Dansk, Íslenska, Afrikaans", "f3953e13b986071c11fc333ae6d9ca973fc0a67e9364fb5203e4ac7082e8d234"),
}
LANGUAGE_ID = ("tinylid.bin.gz", "40237963d6012b31ac8a62a3efe887f0a1a1a07ed6dd99bf0b3e48b739029876")
GEMMA = {
    "address": "https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm",
    "revision": "c6a1202a829ddd234650c1adaebfa7215c935c8b",
    "file": "gemma-4-E2B-it.litertlm",
    "sha256": "3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415",
}
LANGUAGE_MODEL = "model.gemma-4-e2b"
SEARCH = {
    "address": "https://huggingface.co/litert-community/embeddinggemma-2-text-270m-litert-lm",
    "revision": "9be6e8b90982095dc05c2bd162e4b954ee4dbac7",
    "file": "embeddinggemma-2-text-270m.litertlm",
    "sha256": "2d079ee2f6f066b1f368e8d7c819f55214eaef1d0513b312321901f30ab286fb",
}
SEARCH_MODEL = "search.embeddinggemma-2"
VECTOR_SIZE = 8 + 256
MLX_MODELS = {
    "model.bonsai-8b": {
        "name": "Bonsai 8B",
        "address": "https://huggingface.co/prism-ml/Ternary-Bonsai-8B-mlx-2bit",
        "revision": "9260b24298e4211e804663e9f519962cf59f34be",
        "published": "2026-04-18",
        "license": "Apache-2.0",
        "attribution": "Created using Bonsai by Prism ML. Built from Qwen3-8B, Alibaba Cloud.",
        "memory": 8,
        "files": {
            "config.json": "c9a8bbb4b2b682d0e2d2bf4f537d699e1a569d757b2918c480e82a0c77b060ba",
            "model.safetensors": "f43270cbae86830b7eecb25bb8a0a0a005a81f180b68868dc39c755cebfff362",
            "model.safetensors.index.json": "178ab2bf39b603d669f730e569045e69886e117a392f4c75cd148f1733add0b4",
            "tokenizer.json": "be75606093db2094d7cd20f3c2f385c212750648bd6ea4fb2bf507a6a4c55506",
            "tokenizer_config.json": "579073f506a3f85caed232bb91617cfb93028408d1f43ffaf66f3fc1aee9a9af",
            "chat_template.jinja": "30a75d10e60b57e2f260420163dd59720dacf9f63b9a8de070d65dd80a7b30f7",
            "LICENSE": "69849221bfb90053de2134ef5e6d540287b4b98062326492f1f96f5da685524b",
            "NOTICE.txt": "7334e66ce48a4ee267ee936c7d2a4f16bd865c766c60ba56b9e04526fae33e0b",
        },
    },
    "model.bonsai-27b": {
        "name": "Bonsai 27B",
        "address": "https://huggingface.co/prism-ml/Bonsai-27B-mlx-1bit",
        "revision": "ef22f239c670078e1507f9769bcaa66657332b96",
        "published": "2026-07-14",
        "license": "Apache-2.0",
        "attribution": "Created using Bonsai by Prism ML. Built from Qwen3.6-27B, Alibaba Cloud.",
        "memory": 12,
        "files": {
            "config.json": "cbda96bcc09d6c3333810093d20b394cd15393eee3cd5be22da1f87d1720eee7",
            "model.safetensors": "7e464b0ae06d249026fb9e81d183cdc0de5b998ea1aa243f9b09a244835643a5",
            "model.safetensors.index.json": "90cf4963944951462c8b647fdf6a76b91e337148d0a8b2f26c9bfb68ea29b15e",
            "tokenizer.json": "87a7830d63fcf43bf241c3c5242e96e62dd3fdc29224ca26fed8ea333db72de4",
            "tokenizer_config.json": "83febe739ecefd99f984f546dfdc10149cedf293b9ee0291b99894341188b613",
            "chat_template.jinja": "e84f32a23fdda27689f868aa4a1a5621f41133e51a48d7f3efcbea2839574259",
            "LICENSE.txt": "69849221bfb90053de2134ef5e6d540287b4b98062326492f1f96f5da685524b",
            "NOTICE.txt": "cef33f95425f9802de78b7b22db0faca84d2216661432a9afcf9620949c21f7e",
        },
    },
    "model.lfm3-omni-2b": {
        "name": "LFM3 Omni 2B",
        "address": "https://huggingface.co/LiquidAI/LFM3-Omni-2B-MLX-8bit",
        "revision": "e9c83fbc175e559fd3692cb1bf7e372a05659fc2",
        "published": "2026-12-23",
        "license": "LFM Open License v1.0",
        "attribution": "LFM3-Omni-2B, Liquid AI.",
        "memory": 8,
        "files": {
            "config.json": "4e2803b6c2738b3a3d5081bf29282a4533c2c414ca0ace6ae2ef2b9831286a27",
            "model.safetensors": "3a6b0836c6c84caa6e479ce650389bea27cb4dba2f56e593e4f78f294bdeba97",
            "model.safetensors.index.json": "b358abc8010ac593d58cf89ee63a130b748db8db7597ed2b7c85f616182056bc",
            "tokenizer.json": "41927bd314d17d7d7fadb44e10cd0919f7b71528d7741596d8cbd15c6945ec44",
            "tokenizer_config.json": "ee4860abad5b84284f816d2812fc23a7477ce827ed6b4708af9a02c68ed00c7c",
            "chat_template.jinja": "b7d180820051154eac8587b02c4044665bf8b6acef9984a559f1139bce8605e8",
            "LICENSE": "4d28ca14dedc0b3d0fcc2b3339f0e79931faa33874f3d24f522183a8fc70068c",
        },
    },
}


def unpack(data, sha256):
    if hashlib.sha256(data).hexdigest() != sha256:
        raise ValueError("A downloaded file does not have the expected hash")
    return gzip.decompress(data)


def check_languages(data, model):
    """A model names its own languages. The app selects a package by the codes of the manifest."""
    variants = {
        "uz": ["en", "uz-Latn", "uz-Latin-Russian", "uz-Cyrl"],
        "bg-sr-hr-bs-sl-mk": ["bg", "sr", "sr_latn", "hr", "bs", "sl", "mk"],
        "nl-sv-no-da-is-af": ["nl", "sv", "no-Bokmål", "no-Nynorsk", "da", "is", "af"],
    }
    for index, code in enumerate(variants.get(model, model.split("-"))):
        if f"lang.{index}".encode() + bytes([len(code.encode()), 0]) + code.encode() not in data:
            raise ValueError(f"The model {model} does not have the language {code}")


def download(name, sha256):
    address = f"{MODELS}/resolve/{REVISION}/models/{name}"
    return unpack(subprocess.run(["curl", "-fsSL", "--retry", "3", address], check=True, capture_output=True).stdout, sha256)


def has_hash(path, sha256):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest() == sha256


def download_large(model, name, sha256, target):
    """A file has up to 5 GB, so it does not go through the memory. A second start continues an interrupted download."""
    if target.exists() and has_hash(target, sha256):
        return
    address = f"{model['address']}/resolve/{model['revision']}/{name}"
    subprocess.run(["curl", "-fL", "--retry", "3", "-C", "-", "-o", target, address], check=True)
    if not has_hash(target, sha256):
        raise ValueError(f"The file {name} of the language model does not have the expected hash")


def fill_mlx(files, model):
    for name, sha256 in model["files"].items():
        download_large(model, name, sha256, files / name)


def mlx_manifest(name, version):
    model = MLX_MODELS[name]
    return {
        "format": 1,
        "id": name,
        "type": "model",
        "version": version,
        "minimumApp": "0.10.0",
        "name": {"en": model["name"]},
        "published": model["published"],
        "license": model["license"],
        "attribution": model["attribution"],
        "source": f"{model['address']}/tree/{model['revision']}",
        "memory": model["memory"],
    }


def gemma_manifest(version):
    return {
        "format": 1,
        "id": LANGUAGE_MODEL,
        "type": "model",
        "version": version,
        "minimumApp": "0.10.0",
        "name": {"en": "Gemma 4 E2B"},
        "published": "2026-12-17",
        "license": "Apache-2.0",
        "attribution": "Gemma 4 E2B, Google. LiteRT-LM version by the LiteRT community.",
        "source": f"{GEMMA['address']}/tree/{GEMMA['revision']}",
        "memory": 6,
    }


def fill_search(files, vectors):
    data = vectors.read_bytes()
    if not data or len(data) % VECTOR_SIZE:
        raise ValueError(f"{vectors} is not a file with the values of the guides")
    download_large(SEARCH, SEARCH["file"], SEARCH["sha256"], files / "model.litertlm")
    (files / "vectors.bin").write_bytes(data)


def search_manifest(version):
    texts = json.loads((ROOT / "Luchina/Resources/Packages.xcstrings").read_text())["strings"]["Search by meaning"]["localizations"]
    return {
        "format": 1,
        "id": SEARCH_MODEL,
        "type": "search",
        "version": version,
        "minimumApp": "0.10.0",
        "name": {language: text["stringUnit"]["value"] + ": EmbeddingGemma 2" for language, text in texts.items()},
        "published": "2026-10-06",
        "languages": ["en", "ru"],
        "license": "Apache-2.0",
        "attribution": "EmbeddingGemma 2, Google. LiteRT-LM version by the LiteRT community.",
        "source": f"{SEARCH['address']}/tree/{SEARCH['revision']}",
    }


def write(output, text, fill):
    """The folder of a package appears only when it is complete."""
    target = output / text["id"]
    if target.exists():
        raise FileExistsError(f"{target} exists")
    folder = output / f".{text['id']}.part"
    (folder / "files").mkdir(parents=True, exist_ok=True)
    fill(folder / "files")
    (folder / "manifest.json").write_text(json.dumps(text, ensure_ascii=False, indent=2) + "\n")
    folder.rename(target)
    print(text["id"], sum(file.stat().st_size for file in (target / "files").iterdir()), "bytes")


def fill_speech(files, model):
    data = download(f"{model}.tzf.gz", PACKAGES[model][1])
    check_languages(data, model)
    (files / "model.tzf").write_bytes(data)
    (files / "vad.onnx").write_bytes(download(*VOICE_DETECTOR))


def manifest(model, version):
    texts = json.loads((ROOT / "Luchina/Resources/Speech.xcstrings").read_text())["strings"]["Speech recognition"]["localizations"]
    return {
        "format": 1,
        "id": f"speech.{model}",
        "type": "speech",
        "version": version,
        "minimumApp": "0.10.0",
        "name": {language: f"{text['stringUnit']['value']}: {PACKAGES[model][0]}" for language, text in texts.items()},
        "published": "2026-12-23",
        "languages": model.split("-"),
        "license": "GPL-3.0-or-later",
        "attribution": "TinyASR, GPL-3.0-or-later. Silero VAD, © Silero Team, MIT. Training data: YODAS v3, ESPnet, CC BY 3.0.",
        "source": f"{MODELS}/tree/{REVISION}",
    }


def fill_lid(files):
    (files / "tinylid.bin").write_bytes(download(*LANGUAGE_ID))
    (files / "vad.onnx").write_bytes(download(*VOICE_DETECTOR))


def lid_manifest(version):
    return {
        "format": 1, "id": "language-id.tinylid", "type": "languageID", "version": version,
        "minimumApp": "0.10.0", "name": {"en": "TinyLID"}, "published": "2026-12-23",
        "license": "GPL-3.0-or-later", "attribution": "TinyLID, Telegram. Silero VAD, © Silero Team, MIT.",
        "source": f"{MODELS}/tree/{REVISION}",
    }


def main():
    names = [f"speech.{model}" for model in PACKAGES] + ["language-id.tinylid", LANGUAGE_MODEL, SEARCH_MODEL, *MLX_MODELS]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="the folder for the packages")
    parser.add_argument("packages", nargs="*", metavar="package", help=f"all packages, or some of: {', '.join(names)}")
    parser.add_argument("--version", type=int, default=1, help="the version of the packages")
    parser.add_argument("--vectors", type=Path, help=f"the values of the guides for {SEARCH_MODEL}")
    options = parser.parse_args()
    if unknown := set(options.packages) - set(names):
        parser.error(f"unknown package: {', '.join(sorted(unknown))}")
    if options.vectors is None:
        if SEARCH_MODEL in options.packages:
            parser.error(f"{SEARCH_MODEL} needs --vectors")
        names.remove(SEARCH_MODEL)
    for name in options.packages or names:
        if name == "language-id.tinylid":
            write(options.output, lid_manifest(options.version), fill_lid)
        elif name == LANGUAGE_MODEL:
            write(options.output, gemma_manifest(options.version), lambda files: download_large(GEMMA, GEMMA["file"], GEMMA["sha256"], files / "model.litertlm"))
        elif name == SEARCH_MODEL:
            write(options.output, search_manifest(options.version), lambda files: fill_search(files, options.vectors))
        elif name in MLX_MODELS:
            write(options.output, mlx_manifest(name, options.version), lambda files: fill_mlx(files, MLX_MODELS[name]))
        else:
            model = name.removeprefix("speech.")
            write(options.output, manifest(model, options.version), lambda files: fill_speech(files, model))


if __name__ == "__main__":
    main()
