#!/usr/bin/env python3
"""Prepare unsigned Georgia translation packages from verified local model files."""

import argparse
import hashlib
import json
import runpy
import shutil
import struct
import subprocess
import sys
from pathlib import Path

write = runpy.run_path(str(Path(__file__).with_name("build-models.py")))["write"]
GEMMA = "bdbf939b402e2f88fbe3e918beb777813009335756b4c17be7fe008dfe4815d4"
MODELS = {
    "translategemma": ("TranslateGemma 4B", 6, "round2/tg.gguf", GEMMA,
                       "https://registry.ollama.ai/v2/library/translategemma/blobs/sha256:" + GEMMA),
    "madlad": ("MADLAD-400 3B", 4, "round2/madlad.gguf",
               "ea6e5531a3e95213c7f0635988d119e078a655c09306e47851e15d4c0c3f9c37",
               "https://huggingface.co/google/madlad400-3b-mt/tree/fa184c675da0b5c9e1c8694fccd4e12e2d422094"),
    "tbilisi": ("Tbilisi AI Lab · KA → EN", 4, "georgian-english-translation/model.safetensors",
                "5edda0c89efd106f16728e644c78614aaca6966537c18db55ac530d8662a1c1a",
                "https://huggingface.co/tbilisi-ai-lab/georgian-english-translation/tree/cf482de60bc927b209c8117a5b5e9e647c37642f"),
}


def verified(path, expected):
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != expected:
            raise ValueError(f"Wrong digest for {path}")
    return path


def gguf(stream):
    def read(kind):
        if kind == 8:
            return stream.read(read(10)).decode()
        if kind == 9:
            item = read(4)
            return [read(item) for _ in range(read(10))]
        fmt = "<" + "BbHhIif?__Qqd"[kind]
        return struct.unpack(fmt, stream.read(struct.calcsize(fmt)))[0]

    magic, version, count, fields = struct.unpack("<4sIQQ", stream.read(24))
    if magic != b"GGUF" or version not in (2, 3):
        raise ValueError("Unknown GGUF version")
    metadata = {}
    for _ in range(fields):
        key = read(8)
        metadata[key] = read(read(4))
    tensors = {}
    for _ in range(count):
        name = read(8)
        dims = [read(10) for _ in range(read(4))]
        kind, offset = read(4), read(10)
        if name.startswith(("v.", "mm.")):
            continue
        if len(dims) not in (1, 2) or kind not in (0, 12, 14):
            raise ValueError(name)
        tensors[name] = [offset, dims[1] if len(dims) == 2 else 1, dims[0], kind]
    start = (stream.tell() + 31) // 32 * 32
    for tensor in tensors.values():
        tensor[0] += start
    return tensors, metadata


def index(key, stream, cache):
    if key == "tbilisi":
        directory = cache / "georgian-english-translation/tokenizer"
        source = verified(directory / "encoder/tokenizer.json", "67cdfa6e1a6ef1279362173cccdf8fc3cc1b5f92d6d244fc991a89b5184d7896")
        target = verified(directory / "decoder/tokenizer.json", "3a56def25aa40facc030ea8b0b87f3688e4b3c39eb8b45d5702b3a1300fe2a20")
        encoder = json.loads(source.read_text())["model"]
        decoder = json.loads(target.read_text())["model"]
        header = json.loads(stream.read(int.from_bytes(stream.read(8), "little")))
        tensors = {}
        for name, item in header.items():
            if name == "__metadata__":
                continue
            if item["dtype"] != "F32":
                raise ValueError(name)
            dims = item["shape"]
            tensors[name] = [stream.tell() + item["data_offsets"][0], dims[0] if len(dims) == 2 else 1, dims[-1], 0]
        return dict(tensors=tensors, pieces=sorted(encoder["vocab"], key=encoder["vocab"].get),
                    merges=encoder["merges"], output=[pair[0] for pair in decoder["vocab"]])
    tensors, metadata = gguf(stream)
    if key == "madlad":
        tokenizer = verified(cache / "round2/tokenizer.json", "a2799ccc696b752ba00c34f58726bfe253a04921ceb6cfc620400f560474790b")
        pieces, scores = zip(*json.loads(tokenizer.read_text())["model"]["vocab"])
        return dict(tensors=tensors, pieces=pieces, scores=scores)
    return dict(tensors=tensors, pieces=metadata["tokenizer.ggml.tokens"], merges=metadata["tokenizer.ggml.merges"])


def prepare(files, key, args):
    _, _, path, expected, _ = MODELS[key]
    weights = files / "weights.bin"
    if sys.platform == "darwin":
        subprocess.run(["cp", "-c", args.cache / path, weights], check=True)
    else:
        shutil.copyfile(args.cache / path, weights)
    with verified(weights, expected).open("rb") as stream:
        data = index(key, stream, args.cache)
    payload = json.dumps(data, sort_keys=True, separators=(",", ":"), ensure_ascii=False, allow_nan=False).encode()
    (files / "index.json").write_bytes(payload)
    print(key, len(payload), hashlib.sha256(payload).hexdigest())
    if key == "translategemma":
        license_file = verified(args.cache / "round2/tg.license", "3e2c24001f9ef57bf7ec959a3658fbb49cdad113cdf394c264da9d16f9bdd132")
        (files / "Notice").write_text("Gemma is provided under and subject to the Gemma Terms of Use found at ai.google.dev/gemma/terms\n")
    else:
        license_file = verified(args.apache, "648b81e6c6f9975c3b6cf6d630229b6c8d6f1ddaef55f5770f576adda19f3495")
        if key == "tbilisi":
            notice = verified(args.cache / "georgian-english-translation/THIRD_PARTY_NOTICES.txt",
                              "46e8f8691dd88417944104968ba6b682d16c4b6169f0500e6d90e421b99f16d4")
            shutil.copyfile(notice, files / "Notice")
    shutil.copyfile(license_file, files / "LICENSE")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("apache", type=Path)
    parser.add_argument("--version", type=int, default=1)
    args = parser.parse_args()
    for key, (name, memory, _, _, source) in MODELS.items():
        manifest = dict(format=1, type="translation", id="translation." + key, name={"en": name},
                        languages=["ka", "en"] if key == "tbilisi" else ["ka", "en", "ru"],
                        source=source, memory=memory, version=args.version, minimumApp="0.10.0",
                        published="2027-01-02", attribution=name + (", Tbilisi AI Lab." if key == "tbilisi" else ", Google."),
                        license="Gemma Terms of Use" if key == "translategemma" else "Apache-2.0")
        if key == "translategemma":
            manifest["redistribution"] = False
        write(args.output, manifest, lambda files: prepare(files, key, args))


if __name__ == "__main__":
    main()
