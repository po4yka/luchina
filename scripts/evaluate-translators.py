#!/usr/bin/env python3
"""Compare local translators on the Georgian notice corpus. Write one JSON report per run."""

import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import resource
import runpy
import statistics
import subprocess
import sys
import time
from contextlib import contextmanager

CASES = Path(__file__).with_name("translator-cases.json")
NUMBER = re.compile(r"\d+(?::\d+)?")
NEGATIVE = {
    "en": re.compile(r"\b(?:no|not|never|prohibited|forbidden|banned)\b|n['’]t\b", re.I),
    "ru": re.compile(r"\b(?:не|нельзя|запрещ\w*)\b", re.I),
}
CONFIG = {
    "ru": "4e85355216ac33b522016d4ae99e2844bacb9777d41e4619a4342b6dcae2224e",
    "en": "54caa3c641fe98a49ff2ee419564204c374f5cf4414fd0f1485a18bf8cc55b0a",
}


def checks(case, language, text):
    numbers = NUMBER.findall(case["ka"])
    result = {"numbers" if numbers else "no_extra": bool(text.strip()) and numbers == NUMBER.findall(text)}
    if any(":" in item for item in numbers):
        result["times"] = [item for item in numbers if ":" in item] == [
            item for item in NUMBER.findall(text) if ":" in item
        ]
    if "negative" in case:
        result["polarity"] = bool(NEGATIVE[language].search(text)) == case["negative"]
    if "place" in case:
        result["place"] = bool(re.search(r"\b" + re.escape(case["place"][language]) + r"\b", text, re.I))
    return result


def scores(rows):
    result = {}
    for check in ("numbers", "no_extra", "times", "polarity", "place"):
        values = [row["checks"][check] for row in rows if check in row["checks"]]
        result[check] = [sum(values), len(values)]
    return result


def verify(path, digest):
    with path.open("rb") as source:
        if hashlib.file_digest(source, "sha256").hexdigest() != digest:
            raise ValueError(f"Unexpected file: {path}")


def marian(folder, target, beams):
    import sentencepiece
    import torch
    from transformers import MarianMTModel

    pair = "ka-" + target
    _, hashes = runpy.run_path(str(Path(__file__).with_name("build-travel.py")))["OPUS"][pair]
    for filename, digest in {**hashes, "config.json": CONFIG[target]}.items():
        verify(folder / filename, digest)
    model = MarianMTModel.from_pretrained(folder, local_files_only=True, weights_only=True).eval()
    vocab = json.loads((folder / "vocab.json").read_text())
    pieces = sorted(vocab, key=vocab.get)
    tokenizer = sentencepiece.SentencePieceProcessor(model_file=str(folder / "source.spm"))

    def translate(text):
        ids = [vocab.get(piece, vocab["<unk>"]) for piece in tokenizer.encode(text, out_type=str)] + [0]
        tokens = model.generate(input_ids=torch.tensor([ids]), num_beams=beams, max_new_tokens=3 * len(ids) + 24)
        return "".join(pieces[i] for i in tokens[0, 1:-1]).replace("▁", " ").strip()

    return translate


def tbilisi(folder):
    verify(folder / "model.safetensors", "5edda0c89efd106f16728e644c78614aaca6966537c18db55ac530d8662a1c1a")
    script = folder / "translate.py"
    verify(script, "8f86e9d5b523a590b6751bd648472ed67b7e996f48d96f845151a58761416814")
    model = runpy.run_path(str(script))["Translator"](str(folder), device="cpu")
    return lambda text: model.translate([text])[0]


def qwen(folder, target):
    from mlx_lm import generate, load
    from mlx_lm.sample_utils import make_sampler

    verify(folder / "model.safetensors", "f5a0d9dd3efa73510542a8023d610ff26be2b4b020d181cfc4bedaa1fcc5dd9e")
    model, tokenizer = load(str(folder))
    language = {"en": "English", "ru": "Russian"}[target]

    def translate(text):
        request = f"Translate this Georgian notice into {language}. Return only the translation. Keep all numbers and times.\n{text}"
        prompt = tokenizer.apply_chat_template(
            [{"role": "user", "content": request}], add_generation_prompt=True, enable_thinking=False, tokenize=False
        )
        return generate(model, tokenizer, prompt=prompt, sampler=make_sampler(temp=0), max_tokens=96, verbose=False).strip()

    return translate


@contextmanager
def engine(args):
    if args.engine == "swift":
        manifest = json.loads((args.folder.parent / "manifest.json").read_text())
        if manifest.get("id") != "opus.ka-" + args.target:
            raise ValueError("Select the OPUS package for the requested direction")
        with subprocess.Popen([args.probe, args.folder], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) as child:
            def send(text):
                print(text, file=child.stdin, flush=True)
                return json.loads(child.stdout.readline())

            yield send
            child.stdin.close()
            if child.wait() != 0:
                raise RuntimeError("The Swift probe failed")
    elif args.engine == "qwen":
        yield qwen(args.folder, args.target)
    else:
        import torch

        torch.set_num_threads(1)
        if args.engine == "tbilisi":
            yield tbilisi(args.folder)
        else:
            yield marian(args.folder, args.target, 6 if args.engine == "beam" else 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", choices=("swift", "greedy", "beam", "tbilisi", "qwen"))
    parser.add_argument("target", choices=("ru", "en"))
    parser.add_argument("folder", type=Path)
    parser.add_argument("--probe", type=Path, default=Path(".build/translator-eval/probe"))
    args = parser.parse_args()
    if args.engine == "tbilisi" and args.target != "en":
        parser.error("The Tbilisi model supports Georgian to English only")
    if not args.folder.is_dir():
        parser.error("Select a local model directory")
    os.environ["HF_HUB_OFFLINE"] = "1"
    cases = json.loads(CASES.read_text())
    rows = []
    with engine(args) as translate:
        translate("გამარჯობა!")
        for case in cases:
            start = time.perf_counter()
            text = translate(case["ka"])
            elapsed = round((time.perf_counter() - start) * 1000, 2)
            rows.append({"id": case["id"], "text": text, "ms": elapsed, "checks": checks(case, args.target, text)})
    times = sorted(row["ms"] for row in rows)
    usage = resource.RUSAGE_CHILDREN if args.engine == "swift" else resource.RUSAGE_SELF
    peak = resource.getrusage(usage).ru_maxrss / (1024 ** 2 if sys.platform == "darwin" else 1024)
    report = {
        "engine": args.engine, "target": args.target, "corpus_sha256": hashlib.sha256(CASES.read_bytes()).hexdigest(),
        "median_ms": round(statistics.median(times), 2), "p95_ms": times[math.ceil(len(times) * .95) - 1],
        "peak_rss_mib": round(peak, 1), "score": scores(rows), "rows": rows,
    }
    if args.engine == "qwen":
        import mlx.core as mx

        report["peak_mlx_mib"] = round(mx.get_peak_memory() / 1024 ** 2, 1)
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
