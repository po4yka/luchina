#!/usr/bin/env python3
"""Check the bundled checklists, their guide steps and their review record. See docs/CHECKLISTS.md."""

import hashlib
import json
import re
import runpy
from datetime import date
from pathlib import Path

FORMAT = runpy.run_path(str(Path(__file__).with_name("text_format.py")))
RESOURCES = Path(__file__).resolve().parents[1] / "Luchina" / "Resources"
LANGUAGES = {"en", "ru"}
KINDS = {"now", "prepare", "pack", "regular"}
BUY = {"fuel", "hygiene", "baby", "pets", "equipment", "other"}
FACTS = {"contact", "point"}
VENDORS = {"Anthropic", "Google", "Meta", "Mistral AI", "NVIDIA", "OpenAI", "xAI"}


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


def step_code(step):
    """Identify the wording of one guide step. A change of its markup keeps the code."""
    text = {language: FORMAT["wording"](value) for language, value in step["text"].items()}
    return hashlib.sha256(json.dumps(text, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]


def check_text(name, text):
    require(isinstance(text, dict) and set(text) == LANGUAGES, f"{name} has a missing or unknown language")
    for language, value in text.items():
        require(isinstance(value, str) and value.strip(), f"{name}/{language} has an empty text")
        require(not re.search(r"\d", value), f"{name}/{language} has a number. Keep numbers in the guide")


def check_basis(name, basis, guides, withdrawn):
    require(basis, f"{name} has no guide step")
    for item in basis:
        require(set(item) == {"guide", "step", "code"}, f"{name} has an incomplete guide step")
        guide = guides.get(item["guide"])
        require(guide and 1 <= item["step"] <= len(guide["steps"]), f"{name} names an unknown step of {item['guide']}")
        require(not guide.get("discreet"), f"{name} uses the discreet guide {item['guide']}")
        require((item["guide"], guide["version"]) not in withdrawn, f"{name} uses the withdrawn guide {item['guide']}")
        code = step_code(guide["steps"][item["step"] - 1])
        require(item["code"] == code, f"{name}: {item['guide']} step {item['step']} changed. Compare the texts, then set the code to {code}")


def check_lists(document, guides, withdrawn=frozenset()):
    require(set(document) == {"format", "lists"} and document["format"] == 1, "Unknown checklist format")
    lists = document["lists"]
    require(lists and len({item["id"] for item in lists}) == len(lists), "The checklists need different IDs")
    for item in lists:
        name = item["id"]
        require(set(item) == {"id", "kind", "symbol", "title", "note", "groups"}, f"{name} has missing or unknown fields")
        require(re.fullmatch(r"[a-z]+(-[a-z]+)*", name) and item["kind"] in KINDS and item["symbol"], f"{name} has an invalid field")
        check_text(name, item["title"])
        check_text(f"{name}/note", item["note"]["text"])
        check_basis(f"{name}/note", item["note"]["basis"], guides, withdrawn)
        entries = [entry for group in item["groups"] for entry in group["items"]]
        require(len({entry["id"] for entry in entries}) == len(entries), f"{name} has a repeated item ID")
        for group in item["groups"]:
            check_text(f"{name}/group", group["title"])
            require(group["items"], f"{name} has an empty group")
        for entry in entries:
            label = f"{name}/{entry['id']}"
            require(set(entry) - {"fact", "buy"} == {"id", "text", "basis"}, f"{label} has missing or unknown fields")
            require(re.fullmatch(r"[a-z]+(-[a-z]+)*", entry["id"]), f"{label} has an invalid ID")
            require(entry.get("fact", "contact") in FACTS, f"{label} has an unknown fact")
            check_text(label, entry["text"])
            for thing in entry.get("buy", []):
                require(set(thing) == {"group", "text"} and thing["group"] in BUY, f"{label} has an unknown thing to buy")
                check_text(f"{label}/buy", thing["text"])
            check_basis(label, entry["basis"], guides, withdrawn)


def check_review(review, data):
    code = hashlib.sha256(data).hexdigest()[:16]
    require(set(review) == {"content", "checks"}, "The checklist review needs a content code and checks")
    require(review["content"] == code, f"The checklists changed. Repeat the review and set content to {code}")
    for check in review["checks"]:
        require(set(check) == {"vendor", "model", "date", "content", "findings"} and check["vendor"] in VENDORS, "Incomplete checklist check")
        date.fromisoformat(check["date"])
        for finding in check["findings"]:
            require(set(finding) == {"text", "resolution"} and finding["text"].strip() and finding["resolution"].strip(),
                    "A checklist finding has no resolution")
    require(len({check["vendor"] for check in review["checks"]}) >= 2, "The checklists need checks from two vendors")


def main():
    guides = {path.stem: load(path) for path in (RESOURCES / "Guides").glob("*.json")}
    withdrawn = {(item["id"], version) for item in load(RESOURCES / "GuideWithdrawals.json")["withdrawn"] for version in item["versions"]}
    path = RESOURCES / "Checklists.json"
    document = load(path)
    check_lists(document, guides, withdrawn)
    check_review(load(RESOURCES / "ChecklistReview.json"), path.read_bytes())
    print(f"{len(document['lists'])} checklists, {sum(len(g['items']) for i in document['lists'] for g in i['groups'])} items")


if __name__ == "__main__":
    main()
