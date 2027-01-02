#!/usr/bin/env python3
"""Make the offline Georgian phrase audio with espeakng-loader and afconvert."""

import ctypes as c
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import wave

import espeakng_loader

BOOK = Path(__file__).resolve().parents[1] / "Luchina/Resources/Phrasebook"
PACK = BOOK / "Travel"
OUTPUT = PACK / "Audio"
CALLBACK = c.CFUNCTYPE(c.c_int, c.c_void_p, c.c_int, c.c_void_p)


def phrases():
    base = json.loads((BOOK / "ka.json").read_bytes())["phrases"]
    index = json.loads((PACK / "index.json").read_bytes())
    travel = json.loads((PACK / "ka.json").read_bytes())["phrases"]
    keys = index["placeQuestions"] + index["serviceQuestions"] + ["head", "chest", "stomach", "back", "arm", "leg", "pain"]
    for topic in index["topics"]:
        keys.extend(topic["places"] + topic["services"])
    return list(dict.fromkeys([*base.values(), *(travel[key] for key in keys)]))


def main():
    engine = espeakng_loader.load_library()
    rate = engine.espeak_Initialize(2, 0, espeakng_loader.get_data_path().encode(), 0)
    if rate < 1 or engine.espeak_SetVoiceByName(b"ka") or engine.espeak_SetParameter(1, 145, 0):
        raise RuntimeError("Georgian speech is not available")
    samples = bytearray()

    @CALLBACK
    def receive(data, count, events):
        if data:
            samples.extend(c.string_at(data, count * 2))
        return 0

    engine.espeak_SetSynthCallback(receive)
    clips = {}
    OUTPUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "ka.wav"
        with wave.open(str(path), "wb") as audio:
            audio.setparams((1, 2, rate, 0, "NONE", ""))
            for text in phrases():
                samples.clear()
                data = text.replace("SIM", "სიმ").replace("Wi-Fi", "ვაიფაი").encode()
                if engine.espeak_Synth(data, c.c_size_t(len(data) + 1), 0, 1, 0, 1, None, None) or not any(samples):
                    raise RuntimeError(text)
                samples.extend(bytes(rate // 5 * 2))
                clips[text] = [audio.tell(), len(samples) // 2]
                audio.writeframes(samples)
        track = Path(folder) / "ka.m4a"
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", path, track], check=True)
        output = track.read_bytes()
        (OUTPUT / track.name).write_bytes(output)
        record = dict(rate=rate, sha256=hashlib.sha256(output).hexdigest(), clips=clips)
        (OUTPUT / "ka.json").write_text(json.dumps(record, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
