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
LANGUAGES = GUIDES | {"de", "fr", "es", "it", "pl", "uk", "ka", "ro", "pt", "el", "hu", "cs", "uz", "kk", "lt", "lv", "et", "sv", "da", "fi", "sl", "hy", "az", "ky", "tg", "tk"}
EU = "AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE".split()
# The lists of Apple for each satellite function. `docs/COUNTRY_SUPPORT.md` records the review.
SATELLITE = {
    "sos": "AD AT AU BE BL CA CH DE ES FR GB GP IE IM IS IT JP LU MF MQ MX NL NO NZ PM PR PT US VI".split(),
    "messages": "CA JP MX US".split(),
    "roadside": "AU GB PR US".split(),
}
OTHER = "AM AZ BY GE KZ KG MD RU TJ TM UA UZ".split()
# Each number and audience needs a source review. `docs/COUNTRY_SUPPORT.md` records it.
HELPLINES = {
    "eu": {"116 000": ["missingChild"]},
    "AT": {"0800 222 555": ["women"]},
    "BE": {"0800 30 030": ["domesticViolence"], "1712": ["violence"]},
    "BG": {"0800 18 676": ["violence"], "+359 2 981 76 86": ["violence", "trafficking"]},
    "HR": {"0800 655 222": ["women"]},
    "CY": {"1440": ["domesticViolence"]},
    "CZ": {"116 016": ["women"]},
    "DK": {"1888": ["domesticViolence"]},
    "EE": {"116 006": ["violence"]},
    "FI": {"116 016": ["domesticViolence", "women"]},
    "FR": {"3919": ["women"], "3018": ["onlineAbuseYouth"]},
    "DE": {"116 016": ["women"]},
    "GR": {"15900": ["women"]},
    "HU": {"06 80 20 55 20": ["domesticViolence"]},
    "IE": {"1800 341 900": ["domesticViolence"]},
    "IT": {"1522": ["women"]},
    "LV": {"116 006": ["violence"]},
    "LT": {"0 800 66366": ["women"]},
    "LU": {"2060 1060": ["violence"]},
    "MT": {"179": ["domesticViolence"]},
    "NL": {"0800 2000": ["domesticViolence"]},
    "PL": {"800 120 002": ["domesticViolence"]},
    "PT": {"800 202 148": ["domesticViolence"]},
    "RO": {"0800 500 333": ["domesticViolence", "trafficking"]},
    "SK": {"0800 212 212": ["women"]},
    "SI": {"080 11 55": ["women"]},
    "ES": {"016": ["women"], "017": ["cybersecurity"]},
    "SE": {"116 016": ["women"]},
    "GE": {"116 006": ["domesticViolence", "women", "trafficking"]},
    "RU": {"8 800 7000 600": ["women"], "8 800 2000 122": ["children"]},
    "AM": {"099 887808": ["shelter"]},
    "AZ": {"152": ["trafficking"], "116 111": ["women"]},
    "KZ": {"111": ["family"]},
    "KG": {"5200": ["domesticViolence"]},
    "UZ": {"1146": ["domesticViolence", "trafficking"]},
    "UA": {"1547": ["domesticViolence", "trafficking"]},
    "MD": {"0 8008 8008": ["domesticViolence", "women"], "116 111": ["children"], "0 800 77777": ["trafficking"]},
}
HELPLINE_GUIDES = {
    "abuse-warning-signs", "account-access", "after-leaving-abuse", "after-sexual-assault", "after-strangulation",
    "after-violence-support", "assault-medical-follow-up", "bank-fraud", "cannot-call-safely", "car-tracking",
    "caregiver-abuse", "child-abducted", "child-blackmail", "child-discloses-abuse", "danger-at-home",
    "digital-evidence", "doxxing", "email-access", "family-abduction", "financial-abuse",
    "forced-crime", "forced-labour", "forced-marriage", "forced-unlock", "help-someone-abused",
    "hidden-camera", "hidden-tracker", "impersonation", "intimate-image-threats", "intimate-images-shared",
    "known-passcode", "leaving-safely-online", "location-sharing", "messenger-access", "missing-child",
    "partner-stalking", "phone-preparation", "phone-surveillance", "reproductive-coercion", "sexual-coercion",
    "sexual-exploitation", "sim-takeover", "smart-home-access", "spiked-drink", "staying-safe-at-home",
    "suspicious-link", "unsafe-at-home-child", "violence-at-home-now",
}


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
    channels = catalog["nonVoice"]
    reviewed_channels = {
        "GE": ("emergency", "112.gov.ge", {"112"}), "FR": ("emergency", "info.urgence114.fr", {"114"}),
        "ES": ("support", "violenciagenero.igualdad.gob.es", {"016"}), "IT": ("support", "www.1522.eu", {"1522"}),
        "DE": ("support", "www.hilfetelefon.de", set()),
    }
    require(set(channels) == set(reviewed_channels), "Review the text services for each country")
    for code, (kind, host, digits) in reviewed_channels.items():
        service = channels[code]
        url = urlsplit(service["source"])
        require(url.scheme == "https" and url.hostname == host and service["kind"] == kind, f"{code} text service changed")
        instructions = "https://info.urgence114.fr/mode-emploi/" if code == "FR" else None
        require(service.get("instructions") == instructions, f"{code} text instructions changed")
        date.fromisoformat(service["checked"])
        require(set(service["text"]) == GUIDES and all(t.strip() and set(re.findall(r"\d+", t)) == digits
                for t in service["text"].values()), f"{code} text service needs the reviewed numbers in each language")
    profiles = catalog["profiles"]
    require(set(profiles) == set(expected.values()), "Missing or unused regional profile")
    require(profiles["world"] == {"contacts": []}, "Worldwide must have no call target")
    require({code: profile["gasService"] for code, profile in profiles.items() if "gasService" in profile} == {
        "GE": {"operatorName": "SOCAR Georgia Gas / Sakorggazi", "number": "114",
               "source": "https://www.socargas.ge/en/in-case-of-emergency", "checked": "2026-12-29"}
    }, "Check the operator and coverage of the gas service")
    for code, profile in profiles.items():
        if code == "world":
            continue
        if code == "GE":
            help_text = profile["silentHelp"]
            require(set(help_text["text"]) == GUIDES and all(t.strip() for t in help_text["text"].values()),
                    "GE needs both translations of the emergency app instructions")
            require(urlsplit(help_text["source"]).hostname == "112.gov.ge", "Check the emergency app source")
            date.fromisoformat(help_text["checked"])
        else:
            require("silentHelp" not in profile, "Check local emergency app instructions before adding a region")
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
        # A line of the common EU profile can belong to one country.
        reviewed = {}
        for line in helplines:
            for owner in line.get("countries", [code]):
                require(owner == code or expected.get(owner) == code, f"{code} has a helpline of {owner}")
                require(line["number"] not in reviewed.setdefault(owner, {}), f"{owner} lists a helpline two times")
                reviewed[owner][line["number"]] = line["audience"]
        owners = {code} | {country for country in expected if expected[country] == code}
        require(reviewed == {owner: HELPLINES[owner] for owner in owners if owner in HELPLINES},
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


def check_satellite(catalog):
    require(catalog["version"] == 1, "Unexpected satellite catalog version")
    for entry in [catalog] + catalog["services"]:
        source = urlsplit(entry["source"])
        require((source.scheme, source.hostname) == ("https", "support.apple.com"), "A satellite list needs a source of Apple")
        checked = date.fromisoformat(catalog["checked"])
        require(date.fromisoformat(entry.get("published", catalog["checked"])) <= checked, "A satellite source is newer than its check")
    require({entry["id"]: entry["countries"] for entry in catalog["services"]} == SATELLITE,
            "The satellite countries changed and need a source review")


if __name__ == "__main__":
    check_regions(load("Regions.json"))
    check_satellite(load("Satellite.json"))
    check_strings()
    print("Checked 39 countries and Worldwide.")
