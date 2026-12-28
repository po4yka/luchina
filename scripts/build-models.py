#!/usr/bin/env python3
"""Makes the files and the manifests of the packages for speech recognition and for the language model. See docs/MODELS.md."""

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
# The languages of each package have their own names, so every user can find their language.
PACKAGES = {
    "en-ru-uk": ("English, Русский, Українська", "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53"),
    "ka-hy": ("ქართული, Հայերեն", "28977ea8f4dae34968e1bc8f717dc8c34773fdbad97e5991c4fa369e22e5d73b"),
    "fr-de": ("Français, Deutsch", "bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226"),
    "en-es-it-pt": ("English, Español, Italiano, Português", "7f2dcfcf16abd076769291aff538afa48ae08697c1ec69b90c7b9896f28b2e20"),
    "pl-cs-sk": ("Polski, Čeština, Slovenčina", "66ecf9a7b787e9dc77e8b1eb56357e38f309101ea8c531825b34961f8da891fd"),
}
GEMMA = {
    "address": "https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm",
    "revision": "c6a1202a829ddd234650c1adaebfa7215c935c8b",
    "file": "gemma-4-E2B-it.litertlm",
    "sha256": "3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415",
}
LANGUAGE_MODEL = "model.gemma-4-e2b"


def unpack(data, sha256):
    if hashlib.sha256(data).hexdigest() != sha256:
        raise ValueError("A downloaded file does not have the expected hash")
    return gzip.decompress(data)


def check_languages(data, model):
    """A model names its own languages. The app selects a package by the codes of the manifest."""
    for index, code in enumerate(model.split("-")):
        if f"lang.{index}".encode() + bytes([len(code), 0]) + code.encode() not in data:
            raise ValueError(f"The model {model} does not have the language {code}")


def download(name, sha256):
    address = f"{MODELS}/resolve/{REVISION}/models/{name}"
    return unpack(subprocess.run(["curl", "-fsSL", "--retry", "3", address], check=True, capture_output=True).stdout, sha256)


def download_gemma(target):
    """The file has 2.5 GB, so it does not go through the memory. A second start continues an interrupted download."""
    address = f"{GEMMA['address']}/resolve/{GEMMA['revision']}/{GEMMA['file']}"
    subprocess.run(["curl", "-fL", "--retry", "3", "-C", "-", "-o", target, address], check=True)
    with target.open("rb") as file:
        if hashlib.file_digest(file, "sha256").hexdigest() != GEMMA["sha256"]:
            raise ValueError("The language model does not have the expected hash")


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


def write(output, text, fill):
    """The folder of a package appears only when it is complete."""
    target = output / text["id"]
    if target.exists():
        raise FileExistsError(f"{target} exists")
    # The name stays the same, so an interrupted download can continue.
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
        # The first version of the app with the type `speech`.
        "minimumApp": "0.10.0",
        "name": {language: f"{text['stringUnit']['value']}: {PACKAGES[model][0]}" for language, text in texts.items()},
        "published": "2026-12-23",
        "languages": model.split("-"),
        "license": "GPL-3.0-or-later",
        "attribution": "TinyASR, GPL-3.0-or-later. Silero VAD, © Silero Team, MIT. Training data: YODAS v3, ESPnet, CC BY 3.0.",
        "source": f"{MODELS}/tree/{REVISION}",
    }


def main():
    names = [f"speech.{model}" for model in PACKAGES] + [LANGUAGE_MODEL]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="the folder for the packages")
    parser.add_argument("packages", nargs="*", metavar="package", help=f"all packages, or some of: {', '.join(names)}")
    parser.add_argument("--version", type=int, default=1, help="the version of the packages")
    options = parser.parse_args()
    if unknown := set(options.packages) - set(names):
        parser.error(f"unknown package: {', '.join(sorted(unknown))}")
    for name in options.packages or names:
        if name == LANGUAGE_MODEL:
            write(options.output, gemma_manifest(options.version), lambda files: download_gemma(files / "model.litertlm"))
        else:
            model = name.removeprefix("speech.")
            write(options.output, manifest(model, options.version), lambda files: fill_speech(files, model))


if __name__ == "__main__":
    main()
