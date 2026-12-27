#!/usr/bin/env python3
"""Check the design register against the guide files and the active 3D sequences."""

import argparse
from collections import Counter
from pathlib import Path
import runpy

GUIDES = runpy.run_path(str(Path(__file__).with_name("verify-guides.py")))
load = GUIDES["load"]
require = GUIDES["require"]
RESOURCES = GUIDES["RESOURCES"]
DESIGNS = RESOURCES.parents[1] / "docs" / "guide-scenes"
FAMILIES = {"body", "hand", "pair", "equipment", "home", "terrain", "supplies", "communication", "decision"}
GROUPS = ("immediate", "soon", "plan")


def read():
    return ({group: load(DESIGNS / f"{group}.json") for group in GROUPS}, load(RESOURCES / "GuideScenes.json"))


def check(groups, active):
    around = GUIDES["interface"]()
    sources = {p.stem: p for p in (RESOURCES / "Guides").glob("*.json")}
    seen = set()
    counts = Counter()
    families = Counter()
    require(set(active) == GUIDES["APP_GUIDES"], "Only bundled app guides can have active sequences")
    for group, records in groups.items():
        for name, design in records.items():
            require(name not in seen and name in sources, f"{name}: duplicate or unknown guide")
            seen.add(name)
            file = sources[name]
            guide = load(file)
            require(guide["id"] == name and guide["urgency"] == group, f"{name}: wrong guide or group")
            code = GUIDES["digest"](file.read_bytes(), around)
            for label, record in [("design", design)] + ([("active", active[name])] if name in active else []):
                require(set(record) == {"version", "content", "steps"}, f"{name}: invalid {label} fields")
                require(type(record["version"]) is int and record["version"] == guide["version"]
                        and record["content"] == code, f"{name}: stale {label} for version {guide['version']} content {code}")
                require(isinstance(record["steps"], list) and len(record["steps"]) == len(guide["steps"]),
                        f"{name}: incomplete {label} sequence")
            if name in active:
                require(not guide["medical"] and all(isinstance(s, str) and s.strip() for s in active[name]["steps"]),
                        f"{name}: invalid active scene")
            counts[group, "guides"] += 1
            for number, entry in enumerate(design["steps"], 1):
                key = f"{name}/{number}"
                require(isinstance(entry, list) and len(entry) == 3
                        and all(isinstance(s, str) and s.strip() for s in entry), f"{key}: missing design or viewer test")
                family, action, test = entry
                require(family in FAMILIES and action != test, f"{key}: invalid family or viewer test")
                text_only = test.startswith("Text first.")
                require(not text_only or name not in active, f"{key}: a text decision cannot activate a scene")
                stage = "text" if text_only else "active" if name in active else "planned"
                counts[group, stage] += 1
                families[family] += 1
    require(seen == set(sources), f"Missing designs for {sorted(set(sources) - seen)}")
    return counts, families


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("guide", nargs="?", help="Print each proposed action and viewer test for one guide")
    args = parser.parse_args()
    groups, active = read()
    counts, families = check(groups, active)
    if args.guide:
        group = next((records for records in groups.values() if args.guide in records), None)
        if group is None:
            parser.error(f"Unknown guide {args.guide}")
        source = load(RESOURCES / "Guides" / f"{args.guide}.json")
        for number, (family, action, test) in enumerate(group[args.guide]["steps"], 1):
            state = active[args.guide]["steps"][number - 1] if args.guide in active else "design only"
            print(f"{number}. {family} · {state}\n   {source['steps'][number - 1]['text']['en']}\n   {action}\n   {test}")
    for group in GROUPS:
        print(group, *(f"{counts[group, field]} {field}" for field in ("guides", "active", "planned", "text")))
    print(f"Checked {sum(counts[g, 'guides'] for g in GROUPS)} guides and {sum(families.values())} steps.")
    print(", ".join(f"{name} {n}" for name, n in sorted(families.items())))


if __name__ == "__main__":
    main()
