#!/usr/bin/env python3
"""Compare, refresh and review the markup of the guides. See docs/GUIDES.md#format-a-guide.

guide-format.py compare [--base REF] [--markup] [ID...]  Show for each changed guide and language if the wording changed.
                                                       With --markup, fail if the change is not only markup.
guide-format.py refresh [--base REF]                     Update the codes that follow from a change of the markup.
guide-format.py prompt ID                                Print the input for a model check of the markup.
guide-format.py record ID VENDOR MODEL < ANSWER          Add the answer of the model to the review record.
"""

import argparse
import contextlib
import json
import re
import runpy
import subprocess
import sys
import tempfile
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
translations = runpy.run_path(str(ROOT / "scripts" / "guide-translations.py"))
verifier = translations["verifier"]
load, require, FORMAT = verifier["load"], verifier["require"], verifier["FORMAT"]
DATA = Path("Luchina/Resources")
GUIDES, REVIEWS, TRANSLATED = DATA / "Guides", DATA / "Guides" / "Reviews", DATA / "GuideTranslations"
SCENES = Path("docs/guide-scenes")
REGISTERS = (DATA / "StudySources.json", DATA / "GuideScenes.json", *(SCENES / f"{group}.json" for group in ("immediate", "soon", "plan")),
             *(SCENES / "people" / f"{family}.json" for family in ("body", "hand", "pair")))
TABLES = [DATA / f"{name}.xcstrings" for name in ("Guides", "DiscreetGuides", "DigitalSafety", "GuideBrowser")]
QUESTIONS = """You check the markup of an emergency instruction. Each step has the text with markup and the same text without markup, in English and Russian. The markup is a small part of Markdown: ** is bold, * is italic, "1." is a numbered step, "-" is an item without an order, "> [!WARNING]", "> [!DONT]", "> [!TIP]" and "> [!NOTE]" start a callout. The words are already checked. Check only if the markup changes or hides the meaning. For each step and language, answer these questions:
1. Is the first action of the text still the first and most visible action?
2. Is the order the same? Does a numbered list show an order that the text does not have, or does a list without numbers hide a necessary order?
3. Does each condition stay with its action? Does a split, an item, a table cell or a callout separate them?
4. Are all limits and values still next to the action that they limit?
5. Does each negation keep its full scope? Can a reader who reads only the bold parts do the opposite of the instruction?
6. Does a callout kind agree with its content?
7. Do English and Russian emphasize the same content?
Write one finding for each problem. Give the step, the language and the severity. Write no finding if there is no problem. Answer only with JSON:
{"content": "CODE", "findings": [{"text": "Step 1, en, major: ..."}]}"""


def git(*arguments, **options):
    return subprocess.run(["git", *arguments], cwd=ROOT, check=True, stdout=subprocess.PIPE, **options).stdout


@contextlib.contextmanager
def base_files(reference):
    """Give the files of the last common commit, so that later work on the base does not count as a change here."""
    sha = git("merge-base", reference, "HEAD", text=True).strip()
    paths = [GUIDES, *REGISTERS, *TABLES, DATA / "GuidePhrases.json"]
    changed = git("diff", "--name-only", "--no-renames", "--diff-filter=MT", sha, "--", str(TRANSLATED), text=True).split()
    with tempfile.TemporaryDirectory() as folder:
        archive = git("archive", sha, "--", *map(str, paths))
        subprocess.run(["tar", "-x", "-C", folder], input=archive, check=True)
        old = git("cat-file", "--batch", input="".join(f"{sha}:{path}\n" for path in changed).encode())
        for path in changed:
            header, _, old = old.partition(b"\n")
            size = int(header.split()[2])
            target = Path(folder, path)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(old[:size])
            old = old[size + 1:]
        yield Path(folder)


def guide_codes(root):
    """Map each ID to its content code and its wording code."""
    resources = root / DATA
    return {path.stem: (verifier["content"](data, resources), verifier["wording"](data, resources))
            for path in sorted((root / GUIDES).glob("*.json")) for data in [path.read_bytes()]}


def texts(guide, language):
    """Map each path that can contain markup to its text."""
    found = {}
    for number, step in enumerate(guide["steps"]):
        found[f"/steps/{number}/text"] = step["text"][language]
        found |= {f"/steps/{number}/regional/{code}/text": item["text"][language] for code, item in step.get("regional", {}).items()}
    return found


def translation_words(translation):
    """Return all data of a translation except its markup, its source code and the earlier name of the list of pictures."""
    return ({path.replace("/illustration/", "/illustrations/0/"): FORMAT["wording"](text) if translations["MARKED_PATH"].fullmatch(path) else text
             for path, text in translation["text"].items()}, translation["phrases"])


def english_source(root, name):
    """Return the source code of the translations and the English words."""
    phrases = [item["text"] for item in load(root / DATA / "GuidePhrases.json")["en"].get(name, [])]
    pairs = list(translations["pairs"](load(root / GUIDES / f"{name}.json"), "de"))
    words = translation_words({"text": {path: english for path, english, _ in pairs}, "phrases": phrases})
    return translations["source_code"](pairs, phrases), words


def mixed(name, language, old, new, old_english, new_english):
    """A text with new markup must keep its words if the English words are the same."""
    errors = []
    for path in old.keys() & new.keys() & old_english.keys() & new_english.keys():
        words = [FORMAT["wording"](text) for text in (old[path], new[path])]
        if (words[0] != words[1] and FORMAT["read"](old[path]).structure != FORMAT["read"](new[path]).structure
                and FORMAT["wording"](old_english[path]) == FORMAT["wording"](new_english[path])):
            errors.append(f"{name}/{language}{path} changes markup and words, but the English words are the same. Change the words in a different pull request")
    return errors


def check_history(name, old, new, codes):
    """A check is a record of the past. It must keep its model, codes and findings. Only a check of a known file can get the wording code of that file."""
    def count(checks, known={}):
        return Counter(json.dumps([check["vendor"], check["model"], check.get("version"), check["date"], check["content"],
                                   check.get("wording") or known.get(check["content"]), [finding["text"] for finding in check["findings"]]],
                                  ensure_ascii=False) for check in checks)

    lost = count(old["checks"], codes) - count(new["checks"]) + (count(old.get("formatting", [])) - count(new.get("formatting", [])))
    return [f"{name} changes or removes an earlier check {item[:200]}. Add a new check instead" for item in lost]


def compare(root, before, after):
    """Return the lines of the report, the guides with other changes than markup, and the errors."""
    rows, wider, errors = {}, set(), []

    def add(name, language, same):
        rows.setdefault(name, []).append(f"{language} {'markup only' if same else 'WORDING CHANGED'}")
        if not same:
            wider.add(name)

    for name in sorted(before.keys() & after.keys()):
        old_review, new_review = (place / REVIEWS / f"{name}.json" for place in (root, ROOT))
        if old_review.is_file() and new_review.is_file() and old_review.read_bytes() != new_review.read_bytes():
            errors += check_history(name, load(old_review), load(new_review), dict((before[name], after[name])))
        if before[name][0] == after[name][0]:
            continue
        old, new = (load(place / GUIDES / f"{name}.json") for place in (root, ROOT))
        old_texts, new_texts = ({language: texts(guide, language) for language in ("en", "ru")} for guide in (old, new))
        for language in ("en", "ru"):
            if old_texts[language] != new_texts[language]:
                words = [{path: FORMAT["wording"](text) for path, text in found[language].items()} for found in (old_texts, new_texts)]
                add(name, language, words[0] == words[1])
        errors += mixed(name, "ru", old_texts["ru"], new_texts["ru"], old_texts["en"], new_texts["en"])
        if before[name][1] != after[name][1]:
            wider.add(name)
            if not any("CHANGED" in row for row in rows.get(name, [])):
                rows.setdefault(name, []).append("OTHER DATA OR INTERFACE TEXT CHANGED")
        elif name not in rows:
            rows[name] = ["file codes only"]
    for path in sorted((root / TRANSLATED).glob("*/*.json")):
        language, name = path.parent.name, path.stem
        old, new = load(path), load(ROOT / TRANSLATED / language / path.name)
        if old["text"] != new["text"] or old["phrases"] != new["phrases"]:
            add(name, language, translation_words(old) == translation_words(new))
            if name in before and name in after:
                errors += mixed(name, language, old["text"], new["text"],
                                *(texts(load(place / GUIDES / f"{name}.json"), "en") for place in (root, ROOT)))
    for name in sorted(after.keys() - before.keys()):
        rows[name] = ["NEW GUIDE"]
        wider.add(name)
    return rows, wider, errors


def find_codes(value, key=()):
    """Yield a key, a guide ID and its file code for each reference in a guide or a register."""
    if isinstance(value, dict):
        if isinstance(value.get("content"), str):
            yield key, value.get("guide", str(key[0]).partition("/")[0]), value["content"]
        for field, item in value.items():
            yield from find_codes(item, key + (field,))
    elif isinstance(value, list):
        for index, item in enumerate(value):
            yield from find_codes(item, key + (index,))


def update_file(path, root, before, codes):
    """Replace a file code if it was correct in the base. An old code stays old."""
    old = {key: (name, code) for key, name, code in find_codes(load(root / path))} if (root / path).is_file() else {}
    text = (ROOT / path).read_text(encoding="utf-8")
    result = text
    for key, name, code in find_codes(load(ROOT / path)):
        if name in codes and (code == before[name][0] or old.get(key) == (name, before[name][0])):
            result = result.replace(f'"{code}"', f'"{codes[name]}"')
    if result != text:
        (ROOT / path).write_text(result, encoding="utf-8")
    return result != text


def refresh(root, before):
    """Update the codes of each guide with the same wording as the base. Return the refused guides and the changed files."""
    words = {name: codes[1] for name, codes in guide_codes(ROOT).items()}
    same = {name for name in before.keys() & words.keys() if before[name][1] == words[name]}
    refused = [f"{name} has a new wording. It needs the full review" for name in sorted(before.keys() & words.keys() - same)]
    changed = set()
    for _ in range(len(words) + 1):
        codes = {name: code[0] for name, code in guide_codes(ROOT).items() if name in same}
        updated = [path for name in sorted(words) if update_file(path := GUIDES / f"{name}.json", root, before, codes)]
        changed.update(updated)
        if not updated:
            break
    else:
        raise ValueError("The links between the guides have a cycle, so their codes have no stable state")
    changed.update(path for path in REGISTERS if update_file(path, root, before, codes))
    for name, code in codes.items():
        path = REVIEWS / f"{name}.json"
        if not (ROOT / path).is_file() or not (root / path).is_file():
            continue
        review = load(ROOT / path)
        if review["content"] == code:
            continue
        if review["wording"] != words[name] or load(root / path)["content"] != before[name][0]:
            refused.append(f"{name} has a review record with an old wording code or an old base")
        else:
            save(ROOT / path, review | {"content": code})
            changed.add(path)
    for name in sorted(same):
        if (root / GUIDES / f"{name}.json").read_bytes() == (ROOT / GUIDES / f"{name}.json").read_bytes():
            continue
        (old, old_words), (new, new_words) = (english_source(place, name) for place in (root, ROOT))
        if old == new:
            continue
        if old_words != new_words:
            refused.append(f"{name} has new English words or phrases. Translate them")
            continue
        for language in translations["LANGUAGES"]:
            path = TRANSLATED / language / f"{name}.json"
            text = (ROOT / path).read_text(encoding="utf-8")
            file, earlier = load(ROOT / path), load(root / path) if (root / path).is_file() else load(ROOT / path)
            if file["source"] == new:
                continue
            if translation_words(file) != translation_words(earlier) or earlier["source"] != old:
                refused.append(f"{language}/{name} has new words or was not for the English text of the base")
                continue
            (ROOT / path).write_text(text.replace(f'"{file["source"]}"', f'"{new}"', 1), encoding="utf-8")
            changed.add(path)
    return refused, sorted(changed)


def save(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def prompt(name):
    data = (ROOT / GUIDES / f"{name}.json").read_bytes()
    guide = json.loads(data)
    require(verifier["has_markup"](guide), f"{name} has no markup")
    lines = [QUESTIONS.replace("CODE", verifier["content"](data, ROOT / DATA)), f"\n# {guide['title']['en']} / {guide['title']['ru']}"]
    lines += [f"{{{key}}} = {value['amount']} {value['unit']}" for key, value in guide["values"].items()]
    for number, text in verifier["step_texts"](guide):
        if any(map(FORMAT["is_marked"], text.values())):
            for language, value in text.items():
                lines += [f"\n## Step {number}, {language}, with markup\n", value,
                          f"\n## Step {number}, {language}, without markup\n", FORMAT["read"](value).plain]
    return "\n".join(lines)


def record(name, vendor, model, answer):
    """The answer names the code of the text that the model read, so an answer about an earlier text does not count."""
    data = (ROOT / GUIDES / f"{name}.json").read_bytes()
    code, path = verifier["content"](data, ROOT / DATA), ROOT / REVIEWS / f"{name}.json"
    require(verifier["has_markup"](json.loads(data)), f"{name} has no markup")
    require(vendor in verifier["VENDORS"] and model.strip(), f"Unknown vendor {vendor} or empty model")
    require(isinstance(answer, dict) and set(answer) == {"content", "findings"} and isinstance(answer["findings"], list)
            and all(isinstance(item, dict) and isinstance(item.get("text"), str) and item["text"].strip() for item in answer["findings"]),
            "The answer needs a content code and a list of findings")
    require(answer["content"] == code, f"The model checked {answer['content']}, but the current code of {name} is {code}")
    check = {"vendor": vendor, "model": model, "date": date.today().isoformat(), "content": code,
             "findings": [{"text": item["text"], "resolution": None} for item in answer["findings"]]}
    review = load(path)
    decision = review.pop("decision")
    save(path, review | {"formatting": review.get("formatting", []) + [check], "decision": decision})
    return len(check["findings"])


def main(arguments=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    for command in ("compare", "refresh"):
        commands.add_parser(command).add_argument("--base", default="origin/main", metavar="REF")
    commands.choices["compare"].add_argument("--markup", action="store_true")
    commands.choices["compare"].add_argument("guides", nargs="*", metavar="ID")
    for command in ("prompt", "record"):
        commands.add_parser(command).add_argument("guide", metavar="ID")
    commands.choices["record"].add_argument("vendor")
    commands.choices["record"].add_argument("model")
    options = parser.parse_args(arguments)
    if options.command == "prompt":
        print(prompt(options.guide))
        return []
    if options.command == "record":
        count = record(options.guide, options.vendor, options.model, json.load(sys.stdin))
        print(f"{options.guide}: recorded {count} findings. Write a resolution for each finding")
        return []
    with base_files(options.base) as root:
        before = guide_codes(root)
        if options.command == "refresh":
            errors, changed = refresh(root, before)
            print("\n".join(map(str, changed)) or "All codes are current")
            return errors
        rows, wider, errors = compare(root, before, guide_codes(ROOT))
    unknown = set(options.guides) - rows.keys()
    require(not unknown, f"No change in {sorted(unknown)}")
    for name, languages in rows.items():
        if not options.guides or name in options.guides:
            print(f"{name}: {', '.join(languages)}")
    if options.markup:
        errors += [f"{name} changes more than the markup" for name in sorted(wider) if not options.guides or name in options.guides]
    return errors


if __name__ == "__main__":
    try:
        if problems := main():
            sys.exit("Guide format check failed:\n" + "\n".join(problems))
    except (ValueError, KeyError) as error:
        sys.exit(f"Guide format check failed: {error}")
