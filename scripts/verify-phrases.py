#!/usr/bin/env python3
"""Check the phrasebook. See docs/PHRASEBOOK.md."""

import hashlib
import json
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "Luchina" / "Resources" / "Phrasebook"
# The same list and order is in Phrasebook.swift.
LANGUAGES = {
    "en": "English", "ru": "Russian", "de": "German", "fr": "French", "es": "Spanish", "it": "Italian",
    "pl": "Polish", "uk": "Ukrainian", "ka": "Georgian", "pt": "Portuguese (Portugal)", "nl": "Dutch",
    "ro": "Romanian", "cs": "Czech", "el": "Greek", "bg": "Bulgarian", "hu": "Hungarian", "kk": "Kazakh",
    "hy": "Armenian", "az": "Azerbaijani", "be": "Belarusian", "uz": "Uzbek (Latin script)", "ky": "Kyrgyz",
    "lt": "Lithuanian", "lv": "Latvian", "et": "Estonian", "sv": "Swedish", "da": "Danish", "fi": "Finnish", "sl": "Slovenian",
    "tg": "Tajik (Cyrillic script)", "tk": "Turkmen (Latin script)",
}
VENDORS = {"Anthropic", "Google", "Meta", "Mistral AI", "OpenAI", "xAI"}  # The same list is in GuideLibrary.swift.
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
    """Return whether two vendors checked the current content and the owner approved it."""
    require(set(record) == {"content", "checks", "decision"}, f"{code} review has wrong fields")
    require(record["content"] == content, f"{code} review describes other content. The current code is {content}")
    for check in record["checks"]:
        require(set(check) == {"vendor", "model", "date", "content", "findings"}, f"{code} has an incomplete check")
        require(check["vendor"] in VENDORS and filled(check["model"]), f"{code} check has an unknown author")
        date.fromisoformat(check["date"])
        for finding in check["findings"]:
            require(finding["phrase"] in ids and filled(finding["text"]) and filled(finding["resolution"]), f"{code} has an open finding")
    decision = record["decision"]
    if decision is None:
        return False
    require(set(decision) == {"result", "by", "date", "content"} and decision["by"] == "owner"
            and decision["result"] == "approved", f"{code} has an invalid decision")
    date.fromisoformat(decision["date"])
    require(decision["content"] == content, f"{code} decision describes other content")
    require(len({check["vendor"] for check in record["checks"] if check["content"] == content}) >= 2,
            f"{code} needs checks of this content by models from two vendors")
    return True


def main():
    raw = (FOLDER / "index.json").read_bytes()
    ids = check_index(load(FOLDER / "index.json"))
    require({path.stem for path in FOLDER.glob("*.json")} == {*LANGUAGES, "index"}, "The files and languages do not agree")
    require({path.stem for path in (FOLDER / "Reviews").glob("*.json")} == set(LANGUAGES), "A review record is missing or unknown")
    approved = []
    for code in LANGUAGES:
        path = FOLDER / f"{code}.json"
        check_language(code, load(path), ids)
        content = hashlib.sha256(raw + path.read_bytes()).hexdigest()[:16]
        if check_review(code, load(FOLDER / "Reviews" / path.name), content, ids):
            approved.append(code)
    print(f"Checked {len(ids)} phrases in {len(LANGUAGES)} languages. Approved by the owner: {', '.join(approved) or 'none'}.")


if __name__ == "__main__":
    main()
