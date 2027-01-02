#!/usr/bin/env python3
"""Print the source of a guide translation or check the translations. See docs/GUIDE_TRANSLATIONS.md.

guide-translations.py list                 List the IDs.
guide-translations.py source [LANGUAGE] ID...  Print the English and Russian text and the source code of each ID.
guide-translations.py check LANGUAGE [ID...]   Check the files of a language. Without an ID, check that all exist.
"""

import hashlib
import json
import re
import runpy
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "Luchina" / "Resources"
FOLDER = RESOURCES / "GuideTranslations"
LANGUAGES = ("de", "fr", "es", "it", "pl", "uk", "ka", "ro", "pt", "el", "hu", "cs", "uz", "kk", "lt", "lv", "et",
             "sv", "da", "fi", "sl", "hy", "az", "ky", "tg", "tk")
QUOTES = {"de": "„“", "fr": "«»", "es": "«»", "it": "«»", "pl": "„”", "uk": "«»", "ka": "„“",
          "ro": "„”", "pt": "«»", "el": "«»", "hu": "„”", "cs": "„“", "uz": "“”", "kk": "«»", "lt": "„“", "lv": "“”", "et": "„“",
          "sv": "””", "da": "””", "fi": "””", "sl": "„“", "hy": "«»", "az": "«»", "ky": "«»", "tg": "«»", "tk": "“”"}
CYRILLIC, GREEK, ARMENIAN, GEORGIAN = r"\u0400-\u04ff", r"\u0370-\u03ff\u1f00-\u1fff", r"\u0531-\u0587", "ა-ჰ"
ALPHABETS = {"uk": "а-яіїєґ", "ka": GEORGIAN, "kk": CYRILLIC, "ky": CYRILLIC, "tg": CYRILLIC, "el": GREEK, "hy": ARMENIAN}
REGIONS, SHELTER = "app.regions", "app.shelter"

verifier = runpy.run_path(str(ROOT / "scripts" / "verify-guides.py"))
load, require, FORMAT = verifier["load"], verifier["require"], verifier["FORMAT"]
MARKED_PATH = re.compile(r"/steps/\d+/(?:regional/[A-Z]{2}/)?text")


def pairs(value, language, path=""):
    """Find each English and Russian text that the file does not have in the language."""
    if isinstance(value, dict):
        if {"en", "ru"} <= set(value):
            if language not in value:
                if isinstance(value["en"], list):
                    require(len(value["en"]) == len(value["ru"]), f"{path} has different lists")
                    for index, (english, russian) in enumerate(zip(value["en"], value["ru"])):
                        yield f"{path}/{index}", english, russian
                else:
                    yield path, value["en"], value["ru"]
            return
        for key, item in value.items():
            yield from pairs(item, language, f"{path}/{key}")
    elif isinstance(value, list):
        for index, item in enumerate(value):
            yield from pairs(item, language, f"{path}/{index}")


def shelter():
    code = (ROOT / "Luchina" / "Features" / "Tools" / "ShelterGuide.swift").read_text(encoding="utf-8")
    found = re.findall(r'english: ("(?:[^"\\]|\\.)*"),\s*russian: ("(?:[^"\\]|\\.)*")', code)
    require(found and len(found) == len(re.findall(r"\benglish: \"", code)), "Cannot read ShelterGuide.swift")
    return [(f"/{index}", json.loads(english), json.loads(russian)) for index, (english, russian) in enumerate(found)]


def source_code(texts, phrases):
    """Identify the English text. A change of markup keeps the code, but a text without markup keeps its line breaks in the code."""
    data = json.dumps([[(path, FORMAT["stable"](english)) for path, english, _ in texts], phrases], ensure_ascii=False)
    return hashlib.sha256(data.encode()).hexdigest()[:16]


def sources(language="de"):
    phrases = load(RESOURCES / "GuidePhrases.json")
    result = {}
    guides = {path.stem: load(path) for path in sorted((RESOURCES / "Guides").glob("*.json"))}
    for name in sorted(set(guides) | set(phrases["en"])):
        result[name] = {"text": list(pairs(guides.get(name, {}), language)),
                        "phrases": [item["text"] for item in phrases["en"].get(name, [])]}
    result[REGIONS] = {"text": list(pairs(load(RESOURCES / "Regions.json"), language)), "phrases": []}
    result[SHELTER] = {"text": shelter(), "phrases": []}
    for item in result.values():
        item["source"] = source_code(item["text"], item["phrases"])
    return result


def check(language, name, item, translation, titles):
    """The titles map each English card title to its translation."""
    where = f"{language}/{name}"
    require(set(translation) == {"source", "text", "phrases"}, f"{where} has missing or unknown fields")
    require(translation["source"] == item["source"], f"{where} is not for the current English text")
    text = translation["text"]
    paths = {path for path, _, _ in item["text"]}
    require(set(text) == paths, f"{where} has missing or unknown texts: {sorted(set(text) ^ paths)}")
    opening, closing = QUOTES[language]
    for path, english, _ in item["text"]:
        value, place = text[path], f"{where}{path}"
        require(isinstance(value, str) and value == value.strip() and value, f"{place} is empty or has outer spaces")
        if MARKED_PATH.fullmatch(path):
            english, value = read(f"{name}{path}", english), read(place, value)
            require(value.structure == english.structure, f"{place} has different markup from the English text")
            english, value = english.plain, value.plain
        else:
            require(not FORMAT["is_marked"](value), f"{place} has markup in a field without markup")
        names = re.findall(r"\{[a-z-]+\}", value)
        require(set(names) == set(re.findall(r"\{[a-z-]+\}", english)), f"{place} uses different values")
        rest = re.sub(r"\{[a-z-]+\}", "", value)
        numbers = sorted(re.findall(r"\d+", english)) if name in (REGIONS, SHELTER) else []
        require(sorted(re.findall(r"\d+", rest)) == numbers and not re.search(r"[{}]", rest), f"{place} has different numbers")
        for title in re.findall(r"“([^”]+)”", english):
            if title in titles:
                require(f"{opening}{titles[title]}{closing}" in value,
                        f"{place} must name the card {opening}{titles[title]}{closing}")
        script(language, value, place, english)
        if path.endswith("/speech"):
            visible = read(place, text[path.removesuffix("speech") + "text"]).plain
            require(names == re.findall(r"\{[a-z-]+\}", visible), f"{place} has other values than the text")
    labels = {}
    for path, value in text.items():
        if match := re.fullmatch(r"(.*/choices)/\d+/label", path):
            require(value not in labels.setdefault(match[1], set()), f"{where}{path} repeats a choice label")
            labels[match[1]].add(value)
    phrases = translation["phrases"]
    require(len(phrases) == len(item["phrases"]) and len(set(phrases)) == len(phrases)
            and all(isinstance(value, str) and value.strip() for value in phrases),
            f"{where} needs {len(item['phrases'])} different search phrases")


def read(place, value):
    try:
        return FORMAT["read"](value)
    except ValueError as error:
        raise ValueError(f"{place} has wrong markup. {error}: {value}") from error


def script(language, value, place, english):
    if language == "uk":
        require(not re.search(r"[ыэёъЫЭЁЪ]", value), f"{place} has a Russian letter")
    alphabet = ALPHABETS.get(language)
    if alphabet:
        require(re.search(f"[{alphabet}]", value, re.I) or not re.search(r"[a-z]{4}", english), f"{place} is not translated")
    else:
        require(not re.search(f"[{CYRILLIC}{GEORGIAN}{GREEK}{ARMENIAN}]", re.sub("[Ωμ]", "", value), re.I), f"{place} has a letter of another script")
        require(value != english or len(english.split()) < 4, f"{place} is not translated")


def check_language(language, only=()):
    items, folder = sources(language), FOLDER / language
    require(set(only) <= set(items), f"Unknown ID {sorted(set(only) - set(items))}")
    found = {path.stem: path for path in folder.glob("*.json")}
    require(set(found) <= set(items), f"{language} has unknown files {sorted(set(found) - set(items))}")
    translations = {name: load(path) for name, path in found.items()}
    titles = {}
    for name, translation in translations.items():
        english = next((text for path, text, _ in items[name]["text"] if path == "/title"), None)
        if english and "/title" in translation.get("text", {}):
            titles[english] = translation["text"]["/title"]
    require(len(set(titles.values())) == len(titles), f"{language} has two cards with one title")
    errors = [] if only else [f"{language}/{name} is missing" for name in items if name not in found]
    for name in only or sorted(found):
        try:
            require(name in translations, f"{language}/{name} is missing")
            check(language, name, items[name], translations[name], titles)
        except ValueError as error:
            errors.append(str(error))
    return errors


def main(arguments):
    match arguments:
        case ["list"]:
            print("\n".join(sources()))
        case ["source", *names] if names:
            items = sources(names.pop(0)) if names[0] in LANGUAGES else sources()
            print(json.dumps({name: {"source": items[name]["source"], "phrases": items[name]["phrases"],
                                     "text": {path: {"en": english, "ru": russian} for path, english, russian in items[name]["text"]}}
                              for name in names}, ensure_ascii=False, indent=1))
        case ["check", language, *names] if language in LANGUAGES:
            errors = check_language(language, names)
            print("\n".join(errors) or f"{language}: correct")
            return bool(errors)
        case _:
            print(__doc__)
            return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except (ValueError, KeyError) as error:
        sys.exit(f"Translation check failed: {error}")
