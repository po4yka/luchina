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
PEOPLE = ("body", "hand", "pair")


def read():
    return ({group: load(DESIGNS / f"{group}.json") for group in GROUPS}, load(RESOURCES / "GuideScenes.json"))


def read_people():
    return ({family: load(DESIGNS / "people" / f"{family}.json") for family in PEOPLE},
            load(RESOURCES / "StudySources.json"))


def check_people(groups, boards, studies):
    """The first step is 1 in both the design register and the study file."""
    expected = {f"{name}/{step}": (family, record, name, step)
                for group in groups.values() for name, record in group.items()
                for step, (family, _, _) in enumerate(record["steps"], 1) if family in PEOPLE}
    used = set()
    designs = {}
    fields = ("view", "start", "motion", "check")
    for family in PEOPLE:
        board = boards[family]
        keys = {key for key, (kind, *_) in expected.items() if kind == family}
        require(set(board) == keys, f"{family}: check storyboards for {sorted(keys ^ set(board))}")
        for key, row in board.items():
            _, guide, name, step = expected[key]
            require(isinstance(row, dict) and set(row) == set(fields) | {"scene", "content"},
                    f"{key}: invalid storyboard fields")
            require(row["content"] == guide["content"], f"{key}: stale storyboard")
            require(all(isinstance(row[k], str) and row[k].strip() for k in fields)
                    and len({row[k] for k in fields}) == len(fields), f"{key}: incomplete storyboard")
            design = tuple(row[k].strip() for k in fields)
            require(design not in designs, f"{key}: duplicate storyboard of {designs.get(design)}")
            designs[design] = key
            scene = row["scene"]
            if scene is None:
                continue
            require(isinstance(scene, str) and scene in studies and scene not in used, f"{key}: invalid study")
            source = studies[scene]
            require(isinstance(source, dict) and type(source.get("step")) is int
                    and type(source.get("version")) is int and source == {
                        "guide": name, "step": step, "version": guide["version"], "content": guide["content"]
                    }, f"{key}: stale study {scene}")
            used.add(scene)
    require(used == set(studies), f"Studies without a storyboard: {sorted(set(studies) - used)}")
    return len(expected), len(used)


def check(groups, active):
    """Active sequences must match their guides. The last result names the other designs that need a new review, with the reason."""
    around = GUIDES["interface"]()
    sources = {p.stem: p for p in (RESOURCES / "Guides").glob("*.json")}
    seen = set()
    waiting = {}
    counts = Counter()
    families = Counter()
    require(set(active) == GUIDES["APP_GUIDES"], "Only bundled app guides can have active sequences")
    for group, records in groups.items():
        for name, design in records.items():
            require(name not in seen and name in sources, f"{name}: duplicate or unknown guide")
            seen.add(name)
            file = sources[name]
            guide = load(file)
            code = GUIDES["digest"](file.read_bytes(), around)
            for label, record in [("design", design)] + ([("active", active[name])] if name in active else []):
                require(set(record) == {"version", "content", "steps"}, f"{name}: invalid {label} fields")
                if type(record["version"]) is not int or (record["version"], record["content"]) != (guide["version"], code):
                    problem = f"stale {label} for version {guide['version']} content {code}"
                    require(name not in active, f"{name}: {problem}")
                    waiting[name] = problem
                require(isinstance(record["steps"], list) and record["steps"]
                        and (name in waiting or len(record["steps"]) == len(guide["steps"])),
                        f"{name}: incomplete {label} sequence")
            require(guide["id"] == name and (name in waiting or guide["urgency"] == group), f"{name}: wrong guide or group")
            if name in active:
                require(not guide["medical"] and all(isinstance(s, str) and s.strip() for s in active[name]["steps"]),
                        f"{name}: invalid active scene")
            counts[group, "guides"] += name not in waiting
            for number, entry in enumerate(design["steps"], 1):
                key = f"{name}/{number}"
                require(isinstance(entry, list) and len(entry) == 3
                        and all(isinstance(s, str) and s.strip() for s in entry), f"{key}: missing design or viewer test")
                family, action, test = entry
                require(family in FAMILIES and action != test, f"{key}: invalid family or viewer test")
                text_only = test.startswith("Text first.")
                require(not text_only or name not in active, f"{key}: a text decision cannot activate a scene")
                if name in waiting:
                    continue
                stage = "text" if text_only else "active" if name in active else "planned"
                counts[group, stage] += 1
                families[family] += 1
    missing = set(sources) - seen
    require(not missing & set(active), f"Missing designs for {sorted(missing & set(active))}")
    return counts, families, waiting | dict.fromkeys(missing, "missing design")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("guide", nargs="?", help="Print each proposed action and viewer test for one guide")
    args = parser.parse_args()
    groups, active = read()
    counts, families, waiting = check(groups, active)
    boards, studies = read_people()
    total, previews = check_people(groups, boards, studies)
    if args.guide:
        group = next((records for records in groups.values() if args.guide in records), None)
        if group is None:
            parser.error(f"{args.guide}: {waiting.get(args.guide, 'unknown guide')}")
        steps = [step["text"]["en"] for step in load(RESOURCES / "Guides" / f"{args.guide}.json")["steps"]]
        for number, (family, action, test) in enumerate(group[args.guide]["steps"], 1):
            state = active[args.guide]["steps"][number - 1] if args.guide in active else "design only"
            print(f"{number}. {family} · {state}\n   {steps[number - 1] if number <= len(steps) else 'The guide has no such step.'}\n   {action}\n   {test}")
            if family in PEOPLE:
                row = boards[family][f"{args.guide}/{number}"]
                for field in ("view", "start", "motion", "check"):
                    print(f"   {field.title()}: {row[field]}")
                if row["scene"]:
                    print(f"   Debug study: {row['scene']}")
    print(f"Checked {total} movement storyboards and {previews} Debug studies.")
    for group in GROUPS:
        print(group, *(f"{counts[group, field]} {field}" for field in ("guides", "active", "planned", "text")))
    print(f"Checked {sum(counts[g, 'guides'] for g in GROUPS)} guides and {sum(families.values())} steps.")
    print(", ".join(f"{name} {n}" for name, n in sorted(families.items())))
    for name, problem in sorted(waiting.items()):
        print(f"Warning: {name}: {problem}")


if __name__ == "__main__":
    main()
