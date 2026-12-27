#!/usr/bin/env python3
"""Check the offline catalog and the manually maintained string catalogs."""

import json
import re
from datetime import date
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1] / "Luchina"
RESOURCES = ROOT / "Resources"
GUIDES = {"en", "ru"}
LANGUAGES = GUIDES | {"de", "fr", "es", "it", "pl", "uk", "ka"}
EU = "AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE".split()
OTHER = "AM AZ BY GE KZ KG MD RU TJ TM UA UZ".split()
# Each number and audience needs a source review. `docs/COUNTRY_SUPPORT.md` records it.
HELPLINES = {
    "eu": {"116 000": ["missingChild"]},
    "GE": {"116 006": ["domesticViolence", "women"]},
    "RU": {"8 800 2000 122": ["children"]},
    "AZ": {"152": ["trafficking"]},
    "KZ": {"111": ["family"]},
    "KG": {"5200": ["domesticViolence"]},
    "UZ": {"1146": ["domesticViolence", "trafficking"]},
    "UA": {"1547": ["domesticViolence", "trafficking"]},
    "MD": {"0 8008 8008": ["domesticViolence", "women"], "116 111": ["children"], "0 800 77777": ["trafficking"]},
}
HELPLINE_GUIDES = {"missing-child", "danger-at-home", "violence-at-home-now", "abuse-warning-signs", "help-someone-abused",
                   "after-sexual-assault", "intimate-image-threats", "forced-marriage", "forced-labour", "being-tracked"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate key {key}")
        result[key] = value
    return result


def load(name):
    return json.loads((RESOURCES / name).read_text(encoding="utf-8"), object_pairs_hook=unique)


def check_regions(catalog):
    register = (ROOT.parent / "docs" / "CONNECTIVITY.md").read_text(encoding="utf-8")
    require(catalog["version"] == 1, "Unknown regional data version")
    date.fromisoformat(catalog["checked"])
    expected = {"001": "world", **dict.fromkeys(EU, "eu"), **{c: c for c in OTHER}}
    require(catalog["countries"] == expected, "Update the reviewed country mapping")
    profiles = catalog["profiles"]
    require(set(profiles) == set(expected.values()), "Missing or unused regional profile")
    require(profiles["world"] == {"contacts": []}, "Worldwide must have no call target")
    for code, profile in profiles.items():
        if code == "world":
            continue
        # Each check sends one request to each site, so keep the number small.
        probes = profile["probes"]
        require(1 <= len(set(probes)) == len(probes) <= 2, f"{code} needs one or two different sites")
        for host in probes:
            require(re.fullmatch(r"[a-z0-9-]+(\.[a-z0-9-]+)+", host), f"{code} has an invalid site {host}")
            require(f"`{host}`" in register, f"Record the review of {host} in docs/CONNECTIVITY.md")
        source = urlsplit(profile["emergencySource"])
        require(source.scheme == "https" and source.hostname, f"{code} needs an HTTPS source")
        require(set(profile["instructions"]) == GUIDES, f"{code} has missing guide translations")
        contacts = profile["contacts"]
        # Keep the service association independent of the translated text.
        expected_contacts = {
            "AZ": {"rescue": "112"},
            "BY": {"fire": "101", "police": "102", "ambulance": "103"},
            "TM": {"fire": "001", "police": "002", "ambulance": "003"},
            "KZ": {"emergency": "112", "fire": "101", "police": "102", "ambulance": "103"},
        }.get(code, {"emergency": "112"})
        require({item["service"]: item["number"] for item in contacts} == expected_contacts,
                f"{code} has a service or number that needs review")
        numbers = {contact["number"] for contact in contacts}
        require(contacts and len(numbers) == len(contacts), f"{code} needs distinct contacts")
        for contact in contacts:
            require(re.fullmatch(r"[0-9]{2,6}", contact["number"]), f"{code} has unsafe digits")
        helplines = profile.get("helplines", [])
        require({line["number"]: line["audience"] for line in helplines} == HELPLINES.get(code, {}),
                f"{code} has a helpline that needs review")
        for line in helplines:
            require(line["number"].replace(" ", "") not in numbers, f"{code} lists a helpline as an emergency number")
            require(line["guides"] and set(line["guides"]) <= HELPLINE_GUIDES, f"{code} has a helpline for an unknown guide")
            require(urlsplit(line["source"]).scheme == "https", f"{code} needs an HTTPS helpline source")
            date.fromisoformat(line["checked"])
        for language, steps in profile["instructions"].items():
            require(steps and all(step.strip() for step in steps), f"{code}/{language} has an empty step")
            listed = set(re.findall(r"\b[0-9]+\b", " ".join(steps)))
            require(numbers <= listed, f"{code}/{language} omits a call target")
            if code == "TM":
                listed -= {"01", "02", "03"}  # Landlines appear only in the instructions.
            require(numbers == listed, f"{code}/{language} lists an unexpected number")


PLACEHOLDER = re.compile(r"%(?:(\d+)\$)?((?:\.\d+)?(?:ll|l)?[@dufF])")


def placeholders(value):
    # A translation can use positions such as %2$@ to change the word order.
    return {int(position or index): kind for index, (position, kind) in
            enumerate(PLACEHOLDER.findall(value.replace("%%", "")), 1)}


def check_strings(root=ROOT):
    # AppLocale.text uses manual catalog entries. Check literal calls with Swift interpolations.
    def normalize(value):
        value = re.sub(r"\\\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)", "%", value)
        return PLACEHOLDER.sub("%", value)

    tables = {}
    for catalog in sorted((root / "Resources").glob("*.xcstrings")):
        entries = load(catalog)["strings"]
        tables[catalog.stem] = {normalize(key) for key in entries}
        for key, entry in entries.items():
            values = entry.get("localizations", {})
            require(set(values) == LANGUAGES, f"{key} is missing a language")
            for language, value in values.items():
                unit = value["stringUnit"]
                require(unit["state"] == "translated" and unit["value"].strip(),
                        f"{key} is incomplete in {language}")
                require(placeholders(key) == placeholders(unit["value"]),
                        f"Wrong placeholders for {key} in {language}")
        print(f"{catalog.name}: {len(entries)} translated keys")
    require({"Localizable", "InfoPlist"} <= set(tables), "Missing base string catalog")
    for path in root.rglob("*.swift"):
        code = path.read_text(encoding="utf-8")
        require(not re.search(r'\btext\(\s*[^\s"(),][^"(),]*"', code),
                f"{path.name} needs one literal key in each text call")
        for key, argument in re.findall(r'\btext\(\s*"([^"]*)"(?:\s*,\s*table:\s*([^,)]+))?', code):
            literal = re.fullmatch(r'"(\w+)"', argument.strip() or '"Localizable"')
            require(literal, f"{path.name} needs a literal table name for {key}")
            table = literal[1]
            require(table in tables, f"{path.name} uses the unknown catalog {table}")
            require(normalize(key) in tables[table], f"{path.name} needs a translation for {key} in {table}")


if __name__ == "__main__":
    check_regions(load("Regions.json"))
    check_strings()
    print("Checked 39 countries and Worldwide.")
