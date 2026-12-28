#!/usr/bin/env python3
"""Makes the files and the manifests of the speech packages from the published models of TinyASR. See docs/SPEECH.md."""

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
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="a new folder")
    parser.add_argument("--version", type=int, default=1, help="the version of the packages")
    options = parser.parse_args()
    options.output.mkdir(parents=True)
    voice_detector = download(*VOICE_DETECTOR)
    for model, (_, sha256) in PACKAGES.items():
        text = manifest(model, options.version)
        files = options.output / text["id"] / "files"
        files.mkdir(parents=True)
        data = download(f"{model}.tzf.gz", sha256)
        check_languages(data, model)
        (files / "model.tzf").write_bytes(data)
        (files / "vad.onnx").write_bytes(voice_detector)
        (files.parent / "manifest.json").write_text(json.dumps(text, ensure_ascii=False, indent=2) + "\n")
        print(text["id"], sum(file.stat().st_size for file in files.iterdir()), "bytes")


if __name__ == "__main__":
    main()
