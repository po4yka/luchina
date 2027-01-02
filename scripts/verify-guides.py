#!/usr/bin/env python3
"""Check the bundled guides, their value tables and review records. See docs/GUIDES.md."""

import hashlib
import json
import re
import runpy
import sys
from datetime import date
from pathlib import Path
from urllib.parse import urlsplit

FORMAT = runpy.run_path(str(Path(__file__).with_name("text_format.py")))
RESOURCES = Path(__file__).resolve().parents[1] / "Luchina" / "Resources"
LANGUAGES = {"en", "ru"}
INTERFACE_LANGUAGES = ("de", "en", "es", "fr", "it", "ka", "pl", "ru", "uk")
VENDORS = {"Anthropic", "Google", "Meta", "Mistral AI", "NVIDIA", "OpenAI", "xAI"}
APP_GUIDES = {"meeting-point", "share-status"}
UNITS = {"version", "second", "minute", "hour", "year", "per-minute", "cm", "metre", "kilogram", "litre", "millilitre", "drop", "percent", "count",
         "day", "week", "month", "degree", "celsius", "fahrenheit", "foot", "yard", "teaspoon", "mmol-per-litre", "mg-per-decilitre"}
TRANSLATIONS = RESOURCES / "GuideTranslations"
AROUND_REVIEWS = RESOURCES.parents[1] / "docs" / "guide-translations" / "reviews"
GAPS = Path(__file__).with_name("guide-review-gaps.json")
FIELDS = {"format", "id", "version", "urgency", "medical", "symbol", "license", "updated", "sources",
          "values", "title", "scope", "terms", "steps"}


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


def interface(resources=RESOURCES, table="Guides", keys=None):
    """Return the text around the steps in the same order as GuideReview.interface in the app."""
    strings = load(resources / f"{table}.xcstrings")["strings"]
    lines = []
    for language in INTERFACE_LANGUAGES:
        lines.append(language)
        for key in sorted(strings if keys is None else keys):
            lines += [key, strings[key]["localizations"][language]["stringUnit"]["value"]]
    return "\n".join(lines).encode()


def around(language, resources=RESOURCES):
    """Return the English and the translated text around the steps in a language that the content codes do not cover."""
    rows = []
    for table, keys in (("DigitalSafety", None), ("DiscreetGuides", None), ("Guides", None), ("GuideBrowser", ["Elapsed time"])):
        strings = load(resources / f"{table}.xcstrings")["strings"]
        for key in sorted(strings if keys is None else keys):
            texts = strings[key]["localizations"]
            require(language in texts, f"{table}/{key} is missing in {language}")
            rows.append([table, key] + [texts[code]["stringUnit"]["value"] for code in ("en", language)])
    for path in sorted((resources / "Guides").glob("*.json")):
        guide = load(path)
        if "callWarning" in guide:
            text = load(resources / "GuideTranslations" / language / path.name)["text"].get("/callWarning", "")
            require(text.strip(), f"{path.stem} needs a call warning in {language}")
            rows.append([path.stem, "callWarning", guide["callWarning"]["en"], text])
    return rows


def around_code(language, rows):
    return hashlib.sha256(json.dumps([language, rows], ensure_ascii=False).encode()).hexdigest()[:16]


def check_around(language, record, code):
    """Models from two vendors must check the current text around the steps in each added language."""
    require(set(record) == {"content", "checks"} and record["content"] == code,
            f"{language} has new text around the steps. Repeat the checks and set content to {code}")
    vendors = set()
    for check in record["checks"]:
        require(set(check) == {"vendor", "model", "date", "content", "findings"} and check["vendor"] in VENDORS and check["model"].strip(),
                f"{language} has an incomplete check")
        date.fromisoformat(check["date"])
        for finding in check["findings"]:
            require(set(finding) == {"text", "resolution"} and all((value or "").strip() for value in finding.values()),
                    f"{language} has an open finding")
        if check["content"] == code:
            vendors.add(check["vendor"])
    require(len(vendors) > 1, f"{language} needs checks of the text around the steps by models from two vendors. It has {sorted(vendors)}")


def digest(data, around):
    """Identify the guide file and the interface text around it."""
    return hashlib.sha256(data + around).hexdigest()[:16]


def interface_of(guide, resources=RESOURCES):
    """Include only the interface text that the guide uses."""
    around = interface(resources)
    if guide.get("discreet"):
        around += interface(resources, "DiscreetGuides")
    if guide.get("digitalSection"):
        around += interface(resources, "DigitalSafety")
    if any("timerAction" in step for step in guide.get("steps", [])):
        around += interface(resources, "GuideBrowser", ["Elapsed time"])
    return around


def content(data, resources=RESOURCES):
    """Identify the exact file. The app compares this code."""
    return digest(data, interface_of(json.loads(data), resources))


def step_texts(guide):
    """Yield each step number and text that can contain markup."""
    for number, step in enumerate(guide.get("steps", []), 1):
        yield number, step["text"]
        for variant in step.get("regional", {}).values():
            yield number, variant["text"]


def has_markup(guide):
    return any(FORMAT["is_marked"](value) for _, text in step_texts(guide) for value in text.values())


def without_markup(guide, resources=RESOURCES, targets=True):
    """Return all data of the guide as bytes, but not its markup and not the file codes of other guides.

    The text of the other guide replaces its file code. A change of the destination then needs the same checks as before."""
    guide = json.loads(json.dumps(guide))
    for _, text in step_texts(guide):
        text.update({language: FORMAT["wording"](value) for language, value in text.items()})
    for step in guide.get("steps", []):
        if "illustration" in step:
            step["illustrations"] = [step.pop("illustration")]
        for link in step.get("entries", []) + step.get("continuations", []):
            file = resources / "Guides" / f"{link['guide']}.json"
            del link["content"]
            if targets and file.is_file():
                link["destination"] = hashlib.sha256(without_markup(load(file), resources, targets=False)).hexdigest()
    return json.dumps(guide, sort_keys=True, ensure_ascii=False).encode()


def wording(data, resources=RESOURCES):
    """Identify the content that the checks of the wording cover."""
    guide = json.loads(data)
    return digest(without_markup(guide, resources), interface_of(guide, resources))


def gap_code(data, resources=RESOURCES):
    """Identify the guide without the interface text, because a change of that text does not end a gap."""
    return hashlib.sha256(without_markup(json.loads(data), resources)).hexdigest()


def check_text(guide, text, used, marked=False):
    """Only the text of a step can contain markup."""
    name = guide["id"]
    require(isinstance(text, dict) and set(text) == LANGUAGES, f"{name} has a missing or unknown language")
    names = {}
    for language, value in text.items():
        require(isinstance(value, str) and value.strip(), f"{name}/{language} has an empty text")
        require(marked or not FORMAT["is_marked"](value), f"{name}/{language} has markup in a field without markup: {value}")
        value = plain(f"{name}/{language}", value)
        names[language] = set(re.findall(r"\{([a-z-]+)\}", value))
        require(names[language] <= set(guide["values"]), f"{name}/{language} uses an unknown value")
        rest = re.sub(r"\{[a-z-]+\}", "", value)
        require(not re.search(r"[\d{}]", rest), f"{name}/{language} has a number outside the value table: {value}")
    require(names["en"] == names["ru"], f"{name} uses different values in the languages: {text['en']}")
    used |= names["en"]


def plain(place, value):
    try:
        return FORMAT["read"](value).plain
    except ValueError as error:
        raise ValueError(f"{place} has wrong markup. {error}: {value}") from error


def check_markup(guide, step, text, regional=False):
    """Compare the languages. The first block is the first action. A marked text places each picture, and a regional text can leave it out."""
    name = guide["id"]
    read = {language: FORMAT["read"](value) for language, value in text.items()}
    require(read["en"].structure == read["ru"].structure, f"{name} has different markup in the languages: {text['en']}")
    first = read["en"].structure[0][0]
    require(first[0] not in {"picture", "table"} and first[:2] not in {("callout", "TIP"), ("callout", "NOTE")},
            f"{name} needs the first action before other blocks: {text['en']}")
    require("speech" in step and not regional or all(block[0] != "table" for block in read["en"].structure[0]), f"{name} has a table without speech")
    names = [image["name"] for image in pictures(step)]
    placed = read["en"].pictures
    require(not FORMAT["is_marked"](text["en"]) or sorted(placed) == sorted(names) or regional and len(set(placed)) == len(placed) and set(placed) <= set(names),
            f"{name} must show each picture of the step one time: {text['en']}")


def pictures(step):
    return step.get("illustrations", [step["illustration"]] if "illustration" in step else [])


def check_value(guide, key, value):
    name = f"{guide['id']}/{key}"
    require(set(value) - {"within"} == {"amount", "unit", "source", "quote"}, f"{name} has missing or unknown fields")
    require(value["unit"] in UNITS and type(value["amount"]) in (int, float) and value["amount"] > 0,
            f"{name} has an unknown unit or amount")
    require(value["source"] in guide["sources"], f"{name} has an unknown source")
    require(len(value["quote"].split()) < 15, f"{name} needs a shorter quote")
    quoted = {float(number.replace(",", "")) for number in re.findall(r"\d+(?:,\d{3})*(?:\.\d+)?", value["quote"])}
    words = value["quote"].lower().split()
    quoted |= {float(number) for number, word in enumerate(("one", "two", "three", "four", "five", "six"), 1) if word in words}
    quoted |= {0.5} if "half" in words else set()
    if "within" in value:
        low, high = value["within"]
        require({low, high} <= quoted and low <= value["amount"] <= high, f"{name} is outside the quoted range")
    else:
        require(value["amount"] in quoted, f"{name} is not in the quote from the source")


def check_vendors(name, vendors, gaps, code):
    """Two vendors must check the current wording. A gap is an old text that did not have these checks when the rule started."""
    if len(vendors) >= 2:
        require(name not in gaps, f"{name} now has checks by two vendors. Remove it from {GAPS.name}")
        return
    found = " and ".join(sorted(vendors)) or "no vendor"
    require(name in gaps, f"{name} needs checks of the current wording by models from two vendors. It has {found}")
    require(gaps[name] == code, f"{name} changed, so its gap is not valid. It needs checks by models from two vendors and has {found}")


def check_formatting(review, guide, code):
    """Models from two vendors must check the exact file if it has markup."""
    name, vendors = guide["id"], set()
    for check in review.get("formatting", []):
        require(set(check) == {"vendor", "model", "date", "content", "findings"} and check["vendor"] in VENDORS and check["model"].strip(),
                f"{name} has an incomplete check of the markup")
        date.fromisoformat(check["date"])
        for finding in check["findings"]:
            require(set(finding) == {"text", "resolution"} and all((value or "").strip() for value in finding.values()),
                    f"{name} has an open finding about the markup")
        if check["content"] == code:
            vendors.add(check["vendor"])
    require(len(vendors) > 1 or not has_markup(guide),
            f"{name} needs checks of the current markup by models from two vendors. It has {' and '.join(sorted(vendors)) or 'no vendor'}")


def check_review(review, guide, code, words):
    """The checks count for the wording code. The content code identifies the exact file."""
    name = guide["id"]
    require(set(review) - {"formatting"} == {"content", "wording", "checks", "decision"},
            f"{name} needs a content code, a wording code, review checks and a decision or null")
    require(review["wording"] == words, f"{name} has a new wording. Repeat the review, then set wording to {words} and content to {code}")
    require(review["content"] == code,
            f"{name} has the same wording but a new content code {code}. Run python3 scripts/guide-format.py refresh")
    for check in review["checks"]:
        require(set(check) - {"wording"} == {"vendor", "model", "version", "date", "content", "findings"}, f"{name} has an incomplete check")
        require(check["content"] != code or check.get("wording") == words, f"{name} has a check of the current file with a wrong wording code")
        require(check["vendor"] in VENDORS, f"{name} has an unknown vendor {check['vendor']}")
        date.fromisoformat(check["date"])
        if guide.get("digitalSection") and check.get("wording") == words:
            require(check["version"] == guide["version"] and check["model"].strip(),
                    f"{name} needs a model and the current guide version")
            for finding in check["findings"]:
                resolution = (finding.get("resolution") or "").strip()
                require(resolution not in {"Corrected in the text from the cited passage.",
                                           "Recorded, not changed. The text is frozen at the request of the owner.",
                                           "Not added. The card already gives a safe action, or the point is a detail or a separate topic. The owner decides."},
                        f"{name} needs a specific resolution or null")
        for finding in check["findings"]:
            require(set(finding) == {"text", "resolution"} and finding["text"].strip(), f"{name} has an incomplete finding")
    require(all((finding["resolution"] or "").strip() for check in review["checks"] for finding in check["findings"]),
            f"{name} has an open finding. The app shows every guide, so resolve it before the merge")
    files = {(check["content"], check.get("wording")) for check in review["checks"]}
    require(len(files) == len({file for file, _ in files}), f"{name} has two wording codes for one file. A copy of an old check does not count for a new text")
    check_formatting(review, guide, code)
    decision = review["decision"]
    if decision is not None:
        require(set(decision) == {"result", "by", "date", "version", "content"} and decision["by"] == "owner"
                and decision["result"] == "approved", f"{name} has an invalid decision. Withdraw a rejected version")
        date.fromisoformat(decision["date"])

def named_cards(text, language):
    """Read each title in a list such as 'cards “A” or “B”'."""
    prefix, title, join = (r"cards?", r"“([^”]+)”", r"(?:and|or)") if language == "en" else (
        r"карточ\w+", r"«([^»]+)»", r"(?:и|или)")
    for first in re.finditer(rf"\b{prefix}\s+{title}", text, re.I):
        yield first[1]
        pos = first.end()
        following = re.compile(rf"(?:\s*[,/]\s*(?:{join}\s+)?|\s+{join}\s+){title}", re.I)
        while item := following.match(text, pos):
            yield item[1]
            pos = item.end()


def check_references(guides, withdrawn=frozenset(), *, codes=None):
    """A card can send the reader to another card. That card must exist, and its version must not be withdrawn."""
    visible = set(guides) - withdrawn
    for name, guide in guides.items():
        for index, step in enumerate(guide["steps"]):
            destinations = set()
            for link in step.get("links", []):
                if isinstance(link, dict):
                    target = guides.get(link["guide"])
                    key = (link["guide"], link["step"])
                    require(key not in destinations and not guide.get("discreet") and not (target or {}).get("discreet"),
                            f"{name}/{index + 1} has a duplicate or discreet destination")
                    destinations.add(key)
                    require(target and target["version"] == link["version"] and link["step"] <= len(target["steps"])
                            and (link["guide"], link["step"]) != (name, index + 1),
                            f"{name}/{index + 1} has a missing, stale or circular destination {link}")
            links = [link for link in step.get("links", []) if isinstance(link, str)] + [c["guide"] for c in step.get("choices", []) if "guide" in c]
            require(len(set(links)) == len(links), f"{name} has duplicate guide links")
            for jump in step.get("continuations", []):
                target = jump["guide"]
                require(target in guides and target != name and not guides[target].get("discreet")
                        and jump["step"] <= len(guides[target]["steps"]) and codes and codes.get(target) == jump["content"],
                        f"{name} has an invalid continuation to {target}")
                require(name not in visible or target in visible, f"{name} needs the approved card {target}")
            targets = set()
            for link in links:
                target, _, anchor = link.partition("#")
                require(target in guides and target != name, f"{name} links to an unknown card or itself: {link}")
                require(guide.get("format", 1) == 1 or not guide.get("discreet") and not guides[target].get("discreet"),
                        f"{name} has an invalid guide link to {target}")
                require(not anchor or any(s.get("anchor") == anchor for s in guides[target]["steps"]),
                        f"{name}: missing step {link}")
                targets.add(target)
            for entry in step.get("entries", []):
                target = entry["guide"]
                require(target in guides and target != name, f"{name} links to an unknown card or itself: {target}")
                require(not guides[target].get("discreet"), f"{name}: entry into discreet guide {target}")
                require(entry["step"] <= len(guides[target]["steps"]), f"{name}: missing step in {target}")
                require(entry["content"] == content((RESOURCES / "Guides" / f"{target}.json").read_bytes()),
                        f"{name}: stale entry into {target}")
                targets.add(target)
            texts = [step[key] for key in ("text", "speech", "choice", "timerEnd") if key in step]
            texts.extend(item["text"] for item in step.get("regional", {}).values())
            texts.extend(item["label"] for field in ("choices", "shortcuts", "entries") for item in step.get(field, []))
            if index == 0:
                texts.extend([guide["scope"] or {}, guide.get("callWarning", {})])
            required = targets.copy() if guide.get("format", 1) == 1 else set()
            for language in LANGUAGES:
                titles = {other["title"][language]: key for key, other in guides.items()}
                for text in texts:
                    for title in named_cards(FORMAT["read"](text.get(language, "")).plain, language):
                        require(title in titles, f"{name}/{language} names an unknown card {title}")
                        if "entries" in step or any(isinstance(link, str) for link in step.get("links", [])):
                            require(titles[title] in targets, f"{name}/{language} needs a link to {titles[title]}")
                        required.add(titles[title])
            for target in required:
                require(target != name, f"{name} links to an unknown card or itself: {target}")
                require(name not in visible or target in visible,
                        f"{name} sends the reader to the withdrawn card {target}")


def check_guide(guide, stem, resources=RESOURCES):
    name = guide.get("id")
    fields = set(guide) - {"discreet", "callWarning", "digitalSection"}
    if "digitalSection" in guide:
        require(guide.get("discreet") is True and guide["digitalSection"] in {"tracking", "accounts", "threats", "fraud", "protection"},
                f"{stem} needs a discreet digital guide with a known section")
    require(fields == FIELDS, f"{stem} has missing or unknown fields: {fields ^ FIELDS}")
    require(isinstance(guide.get("discreet", False), bool), f"{stem} needs true or false in discreet")
    require(type(guide["format"]) is int and guide["format"] in (1, 2) and name == stem and re.fullmatch(r"[a-z]+(-[a-z]+)*", name), f"{stem} has a wrong format or ID")
    require(isinstance(guide["version"], int) and guide["version"] > 0, f"{name} needs a version")
    require(guide["urgency"] in {"immediate", "soon", "plan"}, f"{name} has an unknown urgency")
    require(guide["medical"] is (name not in APP_GUIDES), f"{name} must use the reviewed format")
    if "callWarning" in guide and guide["format"] == 1:
        warning = guide["callWarning"]
        require(guide.get("discreet") and guide["medical"] and isinstance(warning, dict)
                and set(warning) == set(INTERFACE_LANGUAGES)
                and all(isinstance(value, str) and value.strip() and not re.search(r"[\d{}]", value) for value in warning.values()),
                f"{name} needs a discreet call warning in every interface language")
    require(guide["symbol"] and guide["license"], f"{name} needs a symbol and a license")
    date.fromisoformat(guide["updated"])
    for key, source in guide["sources"].items():
        require(set(source) == {"title", "publisher", "url", "region", "published", "checked", "license"}
                and all(source.values()), f"{name}/{key} is an incomplete source")
        url = urlsplit(source["url"])
        require(url.scheme == "https" and url.hostname, f"{name}/{key} needs an HTTPS source")
        require(re.fullmatch(r"[A-Z]{2}|001", source["region"]), f"{name}/{key} needs a region code")
        require(date.fromisoformat(source["published"]) <= date.fromisoformat(source["checked"]), f"{name}/{key} has wrong dates")
    for key, value in guide["values"].items():
        check_value(guide, key, value)
    used, cited = set(), {value["source"] for value in guide["values"].values()}
    texts = [guide["title"], guide["terms"]] + ([guide["scope"]] if guide["medical"] or guide["scope"] else [])
    if "callWarning" in guide and guide["format"] == 2:
        require(not guide.get("discreet") and guide["medical"], f"{name} needs a non-discreet safety warning")
        texts.append(guide["callWarning"])
    for text in texts:
        check_text(guide, text, used)
    require(guide["steps"], f"{name} has no steps")
    anchors = [s["anchor"] for s in guide["steps"] if "anchor" in s]
    require(len(set(anchors)) == len(anchors) and all(re.fullmatch(r"[a-z]+(-[a-z]+)*", x) for x in anchors),
            f"{name}: invalid anchor")
    branches = [i for i, s in enumerate(guide["steps"]) if "choice" in s]
    require(not branches or (guide["format"] == 1 and branches[0] == 1 and len(branches) > 1), f"{name}: invalid choices")
    fields = {"text", "speech", "support", "illustration", "illustrations", "timer", "rhythm", "links", "timerEnd", "timerAction", "anchor", "choice", "regional", "category"}
    if guide["format"] == 1:
        fields |= {"shortcuts", "entries", "next"}
    else:
        fields |= {"choices", "continuations", "end"}
    reachable = {1}
    for number, step in enumerate(guide["steps"], 1):
        require(number in reachable, f"{name} has an unreachable step {number}")
        require({"text"} <= set(step) <= fields, f"{name} has an unknown step field")
        if "timerEnd" in step:
            require("timer" in step, f"{name}: timer message without a timer")
            check_text(guide, step["timerEnd"], used)
        if "choice" in step:
            check_text(guide, step["choice"], used)
        if "category" in step:
            check_text(guide, step["category"], used)
        if "links" in step and not (isinstance(step["links"], list) and step["links"] and isinstance(step["links"][0], dict)):
            links = step["links"]
            require(isinstance(links, list) and links and all(isinstance(link, str) for link in links)
                    and len(set(links)) == len(links) and all(link.partition("#")[0] != name for link in links)
                    and all(re.fullmatch(r"[a-z]+(-[a-z]+)*(#[a-z]+(-[a-z]+)*)?", x) for x in links),
                    f"{name}: invalid links")
        if "entries" in step:
            entries = step["entries"]
            require(isinstance(entries, list) and entries, f"{name}: invalid entries")
            seen = {link.partition("#")[0] if isinstance(link, str) else link["guide"] for link in step.get("links", [])}
            for entry in entries:
                require(isinstance(entry, dict) and set(entry) == {"guide", "step", "content", "label"}
                        and isinstance(entry["guide"], str) and re.fullmatch(r"[a-z]+(-[a-z]+)*", entry["guide"])
                        and entry["guide"] != name and type(entry["step"]) is int and entry["step"] > 1
                        and isinstance(entry["content"], str) and re.fullmatch(r"[a-f0-9]{16}", entry["content"]),
                        f"{name}: invalid entry")
                require(entry["guide"] not in seen, f"{name}: duplicate entry for {entry['guide']}")
                seen.add(entry["guide"])
                check_text(guide, entry["label"], used)
                require(all("{" not in value for value in entry["label"].values()), f"{name}: values in an entry label")
        last = next((i for i in branches if i >= number), len(guide["steps"]))
        if "next" in step:
            require(type(step["next"]) is int and number < step["next"] <= last, f"{name}: invalid next step")
        check_text(guide, step["text"], used, marked=True)
        check_markup(guide, step, step["text"])
        choices = step.get("choices", [])
        require(isinstance(choices, list) and ("end" not in step or step["end"] is True and not choices),
                f"{name} has an invalid end or choice list")
        if "choices" in step:
            require(len(choices) >= 2 and any(isinstance(c, dict) and "step" in c for c in choices),
                    f"{name} needs a choice inside the guide")
            for choice in choices:
                require(isinstance(choice, dict) and set(choice) in ({"label", "step"}, {"label", "guide"}),
                        f"{name} needs one destination per choice")
                check_text(guide, choice["label"], used)
                if "step" in choice:
                    target = choice["step"]
                    require(type(target) is int and number < target <= len(guide["steps"]),
                            f"{name} has an invalid step destination")
                    reachable.add(target)
                else:
                    require(isinstance(choice["guide"], str) and re.fullmatch(r"[a-z]+(-[a-z]+)*", choice["guide"]),
                            f"{name} has an invalid guide link")
            for language in LANGUAGES:
                require(len({c["label"][language].strip() for c in choices}) == len(choices),
                        f"{name} has duplicate choice labels")
        elif not step.get("end"):
            reachable.add(number + 1)
        jumps = step.get("continuations", [])
        require(isinstance(jumps, list), f"{name} needs a list of continuations")
        seen = set()
        for link in jumps:
            require(isinstance(link, dict) and set(link) == {"guide", "step", "label", "content"}
                    and isinstance(link["guide"], str) and link["guide"] and type(link["step"]) is int and link["step"] > 0
                    and isinstance(link["content"], str) and re.fullmatch("[0-9a-f]{16}", link["content"])
                    and (link["guide"], link["step"]) not in seen, f"{name} has an invalid continuation")
            seen.add((link["guide"], link["step"]))
            check_text(guide, link["label"], used)
        if "speech" in step:
            check_text(guide, step["speech"], used)
            for language in LANGUAGES:
                visible = re.findall(r"\{[a-z-]+\}", plain(name, step["text"][language]))
                spoken = re.findall(r"\{[a-z-]+\}", step["speech"][language])
                require(visible == spoken, f"{name}/{language} has different values in speech and text")
        if "timerAction" in step:
            require("timer" in step, f"{name} has an action without a timer")
            check_text(guide, step["timerAction"], used)
        for link in step.get("links", []):
            if isinstance(step["links"][0], str):
                break
            require(isinstance(link, dict) and set(link) == {"guide", "step", "version", "label"}
                    and isinstance(link["guide"], str) and link["guide"]
                    and all(type(link[key]) is int and link[key] > 0 for key in ("step", "version")),
                    f"{name} has an invalid link")
            check_text(guide, link["label"], used)
        support = step.get("support", [])
        require(support or not guide["medical"], f"{name} has a step without a source passage")
        if "shortcuts" in step:
            shortcuts = step["shortcuts"]
            require(isinstance(shortcuts, list) and shortcuts, f"{name} needs shortcuts")
            seen = {number}
            for choice in shortcuts:
                require(isinstance(choice, dict) and set(choice) == {"step", "label"} and type(choice["step"]) is int
                        and number < choice["step"] <= last and choice["step"] not in seen,
                        f"{name} has a wrong choice target")
                check_text(guide, choice["label"], used)
                seen.add(choice["step"])
        if "regional" in step:
            regional = step["regional"]
            require(isinstance(regional, dict) and regional, f"{name} needs regional instructions")
            for code, variant in regional.items():
                require(re.fullmatch(r"[A-Z]{2}", code) and isinstance(variant, dict) and set(variant) == {"text", "support"}
                        and isinstance(variant["support"], list) and variant["support"], f"{name} has a wrong regional step")
                check_text(guide, variant["text"], used, marked=True)
                check_markup(guide, step, variant["text"], regional=True)
                support = support + variant["support"]
        for item in support:
            require(set(item) == {"source", "passage"} and item["passage"].strip() and item["source"] in guide["sources"],
                    f"{name} has a wrong source passage")
            cited.add(item["source"])
        for field, units in {"timer": {"second", "minute", "hour"}, "rhythm": {"per-minute"}}.items():
            if field in step:
                require(guide["values"].get(step[field], {}).get("unit") in units, f"{name} has a wrong {field}")
        require("illustrations" not in step or step["illustrations"] and "illustration" not in step, f"{name} needs one nonempty list of pictures")
        require(len({image["name"] for image in pictures(step)}) == len(pictures(step)), f"{name} has a duplicate picture")
        for image in pictures(step):
            require(set(image) == {"name", "label", "sha256"}, f"{name} has a wrong picture")
            check_text(guide, image["label"], used)
            files = sorted((resources.parent / "Assets.xcassets" / f"{image['name']}.imageset").glob("[!.]*"))
            require(files, f"{name} has no image {image['name']}")
            code = hashlib.sha256(b"".join(file.read_bytes() for file in files)).hexdigest()
            require(image.get("sha256") == code, f"{name} has a new image {image['name']}. Set sha256 to {code} and repeat the review")
    require(used == set(guide["values"]), f"{name} has unused values: {set(guide['values']) - used}")
    require(cited == set(guide["sources"]), f"{name} has an unused source")


def check_withdrawals(data):
    require(set(data) == {"format", "withdrawn"} and data["format"] == 1, "Unknown withdrawal list")
    for entry in data["withdrawn"]:
        require(set(entry) == {"id", "versions", "date", "reason"} and entry["versions"] and entry["reason"].strip()
                and all(isinstance(version, int) for version in entry["versions"]), "Incomplete withdrawal")
        date.fromisoformat(entry["date"])


def main():
    withdrawals = load(RESOURCES / "GuideWithdrawals.json")
    check_withdrawals(withdrawals)
    folder = RESOURCES / "Guides"
    guides, codes = {}, {}
    require({path.name for path in folder.iterdir() if path.suffix != ".json"} == {"Reviews"}, "Unexpected file in Guides")
    for path in sorted(folder.glob("*.json")):
        guide = load(path)
        check_guide(guide, path.stem)
        guides[path.stem] = guide
    require(APP_GUIDES <= set(guides), "A guide about the app is missing")
    gaps = load(GAPS)
    require(set(gaps) <= set(guides) | {"shelter"}, f"{GAPS.name} names a missing guide")
    reviews = {path.stem for path in (folder / "Reviews").iterdir()}
    require(reviews == set(guides) - APP_GUIDES, f"Guides and review records differ: {reviews ^ (set(guides) - APP_GUIDES)}")
    for name, guide in guides.items():
        code = codes[name] = content((folder / f"{name}.json").read_bytes())
        if name in reviews:
            review = load(folder / "Reviews" / f"{name}.json")
            data = (folder / f"{name}.json").read_bytes()
            words = wording(data)
            check_review(review, guide, code, words)
            check_vendors(name, {check["vendor"] for check in review["checks"] if check.get("wording") == words}, gaps, gap_code(data))
            print(f"{name} version {guide['version']}, content {code}, wording {words}")
        else:
            require(not has_markup(guide), f"{name} has no review record, so its markup has no checks. Remove the markup")
            print(f"{name} version {guide['version']}, content {code}")
    added = {path.name for path in TRANSLATIONS.iterdir() if path.is_dir()} - set(INTERFACE_LANGUAGES)
    records = {path.stem for path in AROUND_REVIEWS.glob("*.json")}
    require(records == added, f"Languages and records of the text around the steps differ: {sorted(records ^ added)}")
    for language in sorted(added):
        check_around(language, load(AROUND_REVIEWS / f"{language}.json"), around_code(language, around(language)))
    shelter = load(RESOURCES / "ShelterReview.json")
    vendors = {check["vendor"] for check in shelter["reviews"] if check["content"] == shelter["content"]}
    check_vendors("shelter", vendors, gaps, shelter["content"])
    print(f"{len(gaps)} texts still need checks by models from two vendors")
    withdrawn = {entry["id"] for entry in withdrawals["withdrawn"] if guides.get(entry["id"], {}).get("version") in entry["versions"]}
    check_references(guides, withdrawn, codes=codes)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError) as error:
        sys.exit(f"Guide check failed: {error}")
