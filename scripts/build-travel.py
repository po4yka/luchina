#!/usr/bin/env python3
"""Prepare unsigned language data for the Georgia pilot."""

import argparse
import json
import runpy
import shutil
import subprocess
from pathlib import Path

models = runpy.run_path(str(Path(__file__).with_name("build-models.py")))
OCR = {
    "ka": ("kat", "557abb6f1c68bc1b286f1bdd00bb6b82f85a427a91899807dab6c2f6c7986731"),
    "hy": ("hye", "b701d0d95799a716143dedb0197504e56f27a1bb133d6607ff5778c6988cb67c"),
    "el": ("ell", "4fba8a0b461038d51f1c20d043d4f2ac38c4e778f1b90830847f7bd8fa3ba726"),
    "he": ("heb", "11f9e43ab227f786352a50f75c94c2e9906f1baba86d93276da19da7ce0904db"),
}
TESSDATA = "88169441a5a6de8aa40939d709b3db1ab4270774"
OPUS = {
    "ka-ru": ("d8978e02034d87533ed81f57bd96fa3f4fbb1280", {
        "source.spm": "d989fc33afcab8368e765b3c9f7dde6b5925b1a8df61cdf6afa4ce24626445d2",
        "vocab.json": "70492d6c3b3205a15ebef5af70739dc79ac37bd68841b35b91bc61637c24f6ad",
        "pytorch_model.bin": "7f431953875d5466400fe764d316a5ed65a0422a2d66613bb48c98cf8c3ff861",
    }),
    "ka-en": ("0bd609a06966ed96bc87d7615716cb41e86ca62f", {
        "source.spm": "17e7facc88c856631af7e013811052168f2eec42f3c575c3db909971fc9a1c66",
        "vocab.json": "674fb32e1e5aee8d0d62206f89edeeb79efeececaa791c668834a490529b8671",
        "pytorch_model.bin": "272688cfa1b8f4ca14066a56fd77a6e21a20c99b6c9dea59cd4e520a37b63446",
    }),
}


def export(folder, files):
    import sentencepiece
    import torch

    sp = sentencepiece.SentencePieceProcessor(model_file=str(folder / "source.spm"))
    vocab = json.loads((folder / "vocab.json").read_text())
    if sorted(vocab.values()) != list(range(len(vocab))) or vocab["</s>"] != 0 or vocab["<pad>"] != len(vocab) - 1:
        raise ValueError("Unexpected OPUS vocabulary")
    scores = {sp.id_to_piece(i): sp.get_score(i) for i in range(sp.get_piece_size()) if not sp.is_control(i) and not sp.is_unknown(i)}
    data = {"pieces": sorted(vocab, key=vocab.get), "scores": scores, "unknown": vocab["<unk>"]}
    (files / "vocabulary.json").write_text(json.dumps(data, ensure_ascii=False))
    tensors = torch.load(folder / "pytorch_model.bin", map_location="cpu", weights_only=True)
    names = ["model.shared.weight", "final_logits_bias", "model.encoder.embed_positions.weight", "model.decoder.embed_positions.weight"]
    for stack in ("encoder", "decoder"):
        for layer in range(6):
            blocks = []
            for attention in (["self_attn"] if stack == "encoder" else ["self_attn", "encoder_attn"]):
                blocks.extend(f"{attention}.{projection}_proj" for projection in ("q", "k", "v", "out"))
                blocks.append(attention + "_layer_norm")
            blocks.extend(["fc1", "fc2", "final_layer_norm"])
            names.extend(f"model.{stack}.layers.{layer}.{block}.{suffix}" for block in blocks for suffix in ("weight", "bias"))
    with (files / "weights.bin").open("wb") as out:
        for name in names:
            tensors[name].detach().numpy().astype("<f4", copy=False).tofile(out)


def prepare(cache, files, package):
    if package.startswith("ocr."):
        code, digest = OCR[package[4:]]
        name = code + ".traineddata"
        path = cache / name
        if not path.exists():
            url = f"https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/{TESSDATA}/{name}"
            subprocess.run(["curl", "-fsSL", "--retry", "3", url, "-o", path], check=True)
        if not models["has_hash"](path, digest):
            raise ValueError(f"Incorrect hash for {name}")
        shutil.copyfile(path, files / name)
    else:
        pair = package[5:]
        revision, hashes = OPUS[pair]
        folder = cache / pair
        folder.mkdir(exist_ok=True)
        model = {"address": f"https://huggingface.co/Helsinki-NLP/opus-mt-{pair}", "revision": revision}
        for name, digest in hashes.items():
            models["download_large"](model, name, digest, folder / name)
        export(folder, files)


def manifest(package, version):
    base = {"id": package, "format": 1, "version": version, "published": "2027-01-01",
            "minimumApp": "0.10.0", "license": "Apache-2.0"}
    if package.startswith("ocr."):
        language = package[4:]
        return dict(base, type="ocr", languages=[language], name={"en": "Tesseract · " + language.upper()},
                    attribution="Tesseract OCR, tessdata_fast. Apache-2.0.",
                    source=f"https://github.com/tesseract-ocr/tessdata_fast/tree/{TESSDATA}")
    pair = package[5:]
    return dict(base, type="translation", languages=pair.split("-"), name={"en": "OPUS-MT · " + pair.upper().replace("-", " → ")},
                attribution="OPUS-MT, Language Technology Research Group, University of Helsinki. Converted to float32 and JSON.",
                source=f"https://huggingface.co/Helsinki-NLP/opus-mt-{pair}/tree/{OPUS[pair][0]}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--version", type=int, default=1)
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    for package in ["ocr." + key for key in OCR] + ["opus." + key for key in OPUS]:
        models["write"](args.output, manifest(package, args.version), lambda files: prepare(args.cache, files, package))


if __name__ == "__main__":
    main()
