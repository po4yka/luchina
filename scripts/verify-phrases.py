#!/usr/bin/env python3
"""Check the phrasebook and write one review table for each language. See docs/PHRASEBOOK.md."""

import hashlib
import json
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "Luchina" / "Resources" / "Phrasebook"
TABLES = ROOT / "docs" / "phrasebook"
# The same list and order is in Phrasebook.swift.
LANGUAGES = {
    "en": "English", "ru": "Russian", "de": "German", "fr": "French", "es": "Spanish", "it": "Italian",
    "pl": "Polish", "uk": "Ukrainian", "ka": "Georgian", "pt": "Portuguese (Portugal)", "nl": "Dutch",
    "ro": "Romanian", "cs": "Czech", "el": "Greek", "bg": "Bulgarian", "hu": "Hungarian", "kk": "Kazakh",
    "hy": "Armenian", "az": "Azerbaijani", "be": "Belarusian", "uz": "Uzbek (Latin script)", "ky": "Kyrgyz",
}
TOPICS = {"medical", "danger", "allergies", "water", "shelter", "way", "family", "communication"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate key {key}")
        result[key] = value
    return result


def load(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique)


def filled(value):
    return isinstance(value, str) and bool(value.strip())


def check_index(index):
    require(set(index) == {"format", "phrases"} and index["format"] == 1, "Unknown index format")
    ids = [phrase["id"] for phrase in index["phrases"]]
    require(ids and len(set(ids)) == len(ids), "Missing or duplicate phrase ID")
    for phrase in index["phrases"]:
        require({"id", "topic", "urgent"} <= set(phrase) <= {"id", "topic", "urgent", "context"}, f"{phrase['id']} has wrong fields")
        require(phrase["topic"] in TOPICS and isinstance(phrase["urgent"], bool), f"{phrase['id']} has a wrong topic or urgency")
    return ids


def check_language(code, data, ids):
    require(set(data) == {"format", "language", "version", "updated", "license", "phrases"}, f"{code} has wrong fields")
    require(data["format"] == 1 and data["language"] == code and data["version"] >= 1, f"{code} has a wrong format, code or version")
    date.fromisoformat(data["updated"])
    require(list(data["phrases"]) == ids, f"{code} has missing, unknown or reordered phrases")
    texts = list(data["phrases"].values())
    require(all(filled(text) and text == text.strip() for text in texts), f"{code} has an empty text")
    require(len(set(texts)) == len(texts), f"{code} has two equal phrases")


def check_review(code, record, content, ids):
    """Return whether a person approved the current content."""
    require(set(record) == {"content", "backTranslation", "review"}, f"{code} review has wrong fields")
    require(record["content"] == content, f"{code} review describes other content. The current code is {content}")
    check = record["backTranslation"]
    if check is not None:
        require(filled(check["vendor"]) and filled(check["model"]), f"{code} check has no author")
        date.fromisoformat(check["date"])
        for finding in check["findings"]:
            require(finding["phrase"] in ids and filled(finding["text"]) and filled(finding["resolution"]), f"{code} has an open finding")
    else:
        require(code == "en", f"{code} has no back translation")
    review = record["review"]
    if review is None:
        return False
    require(set(review) == {"result", "by", "reviewer", "date", "content"}, f"{code} decision has wrong fields")
    require(review["by"] == "human" and filled(review["reviewer"]), f"{code} needs a review by a person")
    require(review["result"] in {"approved", "rejected"}, f"{code} has an unknown result")
    require(review["content"] == content, f"{code} decision describes other content")
    date.fromisoformat(review["date"])
    return review["result"] == "approved"


def table(code, index, data, english, content):
    """Return a page that a reviewer can use without the app."""
    def cell(text):
        return text.replace("|", "\\|")

    lines = [
        f"# {LANGUAGES[code]} phrases ({code})", "",
        f"Version {data['version']}, content code `{content}`. `scripts/verify-phrases.py --write` made this file. Do not edit it.", "",
        "Is this language your first language, or do you use it at the level of a professional? Then please check each phrase. "
        "A stranger reads or hears it in an emergency abroad. Check that the meaning is the same, the spelling is correct, "
        "the form is polite, and nobody can understand it in another way. Write OK or a better text in the last column. "
        "Check the urgent phrases first. You do not need the app.", "",
        "Return the table with the content code, the date, and one line about you, for example \"native speaker, nurse\". A name is not necessary.", "",
    ]
    for urgent, title in ((True, "Urgent phrases"), (False, "Other phrases")):
        lines += [f"## {title}", "", "| ID | Meaning | When | Phrase | OK or a better text |", "| --- | --- | --- | --- | --- |"]
        lines += [f"| {p['id']} | {cell(english[p['id']])} | {cell(p.get('context', ''))} | {cell(data['phrases'][p['id']])} | |"
                  for p in index["phrases"] if p["urgent"] == urgent]
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def main(write=False):
    raw = (FOLDER / "index.json").read_bytes()
    index = load(FOLDER / "index.json")
    ids = check_index(index)
    require({path.stem for path in FOLDER.glob("*.json")} == {*LANGUAGES, "index"}, "The files and languages do not agree")
    require({path.stem for path in (FOLDER / "Reviews").glob("*.json")} == set(LANGUAGES), "A review record is missing or unknown")
    require(write or {path.stem for path in TABLES.glob("*.md")} == set(LANGUAGES), "A review table is missing or unknown. Run with --write")
    english = load(FOLDER / "en.json")["phrases"]
    approved = []
    for code in LANGUAGES:
        path = FOLDER / f"{code}.json"
        data = load(path)
        check_language(code, data, ids)
        content = hashlib.sha256(raw + path.read_bytes()).hexdigest()[:16]
        if check_review(code, load(FOLDER / "Reviews" / path.name), content, ids):
            approved.append(code)
        page = table(code, index, data, english, content)
        target = TABLES / f"{code}.md"
        if write:
            TABLES.mkdir(exist_ok=True)
            target.write_text(page, encoding="utf-8")
        require(target.read_text(encoding="utf-8") == page, f"{target.name} is not current. Run with --write")
    print(f"Checked {len(ids)} phrases in {len(LANGUAGES)} languages. Approved by a person: {', '.join(approved) or 'none'}.")


if __name__ == "__main__":
    main("--write" in sys.argv[1:])
