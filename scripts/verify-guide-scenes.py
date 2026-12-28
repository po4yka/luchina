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
    boards = {family: load(DESIGNS / "people" / f"{family}.json") for family in PEOPLE}
    boards["objects"] = load(DESIGNS / "studies.json")
    return boards, load(RESOURCES / "StudySources.json")


def check_people(groups, boards, studies):
    """The first step is 1 in both the design register and the study file. The last result names the studies that the app hides until a new comparison."""
    steps = {f"{name}/{step}": (family, record, name, step)
             for group in groups.values() for name, record in group.items()
             for step, (family, _, _) in enumerate(record["steps"], 1)}
    expected = {key: entry for key, entry in steps.items() if entry[0] in PEOPLE}
    used = set()
    designs = {}
    current = {}
    for name in {source["guide"] for source in studies.values()}:
        data = (RESOURCES / "Guides" / f"{name}.json").read_bytes()
        current[name] = load(RESOURCES / "Guides" / f"{name}.json")["version"], GUIDES["content"](data)
    hidden = sorted(scene for scene, s in studies.items() if (s["version"], s["content"]) != current[s["guide"]])

    def bind(key, scene):
        _, guide, name, step = steps[key]
        require(name not in GUIDES["APP_GUIDES"] and not guide["steps"][step - 1][2].startswith("Text first."),
                f"{key}: active and text steps cannot have a Debug study")
        require(isinstance(scene, str) and scene in studies and scene not in used, f"{key}: invalid study")
        source = studies[scene]
        require(type(source["step"]) is int and type(source["version"]) is int
                and set(source) == {"guide", "step", "version", "content"}
                and (source["guide"], source["step"]) == (name, step), f"{key}: wrong step for study {scene}")
        used.add(scene)

    fields = ("view", "start", "motion", "check")
    for family in PEOPLE:
        board = boards[family]
        keys = {key for key, (kind, *_) in expected.items() if kind == family}
        require(set(board) == keys, f"{family}: check storyboards for {sorted(keys ^ set(board))}")
        for key, row in board.items():
            guide = expected[key][1]
            require(isinstance(row, dict) and set(row) == set(fields) | {"scene", "content"},
                    f"{key}: invalid storyboard fields")
            require(row["content"] == guide["content"], f"{key}: stale storyboard")
            require(all(isinstance(row[k], str) and row[k].strip() for k in fields)
                    and len({row[k] for k in fields}) == len(fields), f"{key}: incomplete storyboard")
            design = tuple(row[k].strip() for k in fields)
            require(design not in designs, f"{key}: duplicate storyboard of {designs.get(design)}")
            designs[design] = key
            if row["scene"] is not None:
                bind(key, row["scene"])
    movements = len(used)
    for key, scene in boards["objects"].items():
        require(key in steps and key not in expected, f"{key}: expected a nonhuman design")
        bind(key, scene)
    require(set(studies) - used <= set(hidden), f"Studies without a storyboard: {sorted(set(studies) - used - set(hidden))}")
    return len(expected), movements, hidden


def check(groups, active):
    """Active sequences must match their guides. The last result names the other designs that need a new review, with the reason."""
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
            code = GUIDES["content"](file.read_bytes())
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
    total, previews, hidden = check_people(groups, boards, studies)
    models = {(s["guide"], s["step"]): name for name, s in studies.items()}
    if args.guide:
        group = next((records for records in groups.values() if args.guide in records), None)
        if group is None:
            parser.error(f"{args.guide}: {waiting.get(args.guide, 'unknown guide')}")
        steps = [step["text"]["en"] for step in load(RESOURCES / "Guides" / f"{args.guide}.json")["steps"]]
        for number, (family, action, test) in enumerate(group[args.guide]["steps"], 1):
            if args.guide in active:
                state = active[args.guide]["steps"][number - 1]
            elif scene := models.get((args.guide, number)):
                state = f"Debug study: {scene}"
            else:
                state = "text first" if test.startswith("Text first.") else "design only"
            print(f"{number}. {family} · {state}\n   {steps[number - 1] if number <= len(steps) else 'The guide has no such step.'}\n   {action}\n   {test}")
            if family in PEOPLE:
                row = boards[family][f"{args.guide}/{number}"]
                for field in ("view", "start", "motion", "check"):
                    print(f"   {field.title()}: {row[field]}")
    print(f"Checked {total} movement storyboards and {len(studies)} Debug studies ({previews} movements).")
    for group in GROUPS:
        print(group, *(f"{counts[group, field]} {field}" for field in ("guides", "active", "planned", "text")))
    print(f"Checked {sum(counts[g, 'guides'] for g in GROUPS)} guides and {sum(families.values())} steps.")
    print(", ".join(f"{name} {n}" for name, n in sorted(families.items())))
    for name, problem in sorted(waiting.items()):
        print(f"Warning: {name}: {problem}")
    if hidden:
        print(f"Warning: {len(hidden)} studies need a comparison with the new text: {', '.join(hidden)}")


if __name__ == "__main__":
    main()
