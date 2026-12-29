#!/usr/bin/env python3
"""Check the design register against the guide files and the active 3D sequences."""

import argparse
from collections import Counter
from pathlib import Path
import re
import runpy
import subprocess
import tempfile

GUIDES = runpy.run_path(str(Path(__file__).with_name("verify-guides.py")))
load = GUIDES["load"]
require = GUIDES["require"]
RESOURCES = GUIDES["RESOURCES"]
DESIGNS = RESOURCES.parents[1] / "docs" / "guide-scenes"
FAMILIES = {"body", "hand", "pair", "equipment", "home", "terrain", "supplies", "communication", "decision"}
GROUPS = ("immediate", "soon", "plan")
PEOPLE = ("body", "hand", "pair")
# The six models allowed by VisualScene.sequences. Tools and internal previews have no guide steps.
PUBLIC = {"meeting", "checkInTime", "planCopies", "localStatus", "messageDraft", "awaitReply"}


def read():
    return ({group: load(DESIGNS / f"{group}.json") for group in GROUPS}, load(RESOURCES / "GuideScenes.json"))


def read_people():
    boards = {family: load(DESIGNS / "people" / f"{family}.json") for family in PEOPLE}
    boards["objects"] = load(DESIGNS / "studies.json")
    return boards, load(RESOURCES / "StudySources.json")


def coverage(resources, studies=None):
    """Use the same source checks as GuideLibrary and VisualScene for a bundled installation."""
    if studies is None:
        studies = load(resources / "StudySources.json")
    sequences = load(resources / "GuideScenes.json")
    withdrawals = load(resources / "GuideWithdrawals.json")
    GUIDES["check_withdrawals"](withdrawals)
    withdrawn = {(e["id"], version) for e in withdrawals["withdrawn"] for version in e["versions"]}
    guides = {}
    for path in (resources / "Guides").glob("*.json"):
        guide = load(path)
        require(guide["id"] == path.stem, f"{path.stem}: wrong guide ID")
        guides[path.stem] = (guide["version"], GUIDES["content"](path.read_bytes(), resources),
                             len(guide["steps"]), guide["medical"])
    records = {}

    def add(kind, scene, name, number, source, allowed):
        require(re.fullmatch(r"[\w-]+", scene) and re.fullmatch(r"[\w-]+", name),
                "Invalid scene or guide ID")
        key = kind, name, scene
        require(key not in records, f"{name}: duplicate scene {scene}")
        require(type(number) is int, f"{scene}: wrong step")
        require(type(source["version"]) is int and isinstance(source["content"], str), f"{scene}: invalid source")
        status = "missing guide"
        if name in guides:
            version, code, count, medical = guides[name]
            if (name, version) in withdrawn:
                status = "withdrawn"
            elif not allowed or medical != (kind == "Debug"):
                status = "invalid sequence"
            elif not 1 <= number <= count:
                status = "missing step"
            elif (source["version"], source["content"]) != (version, code):
                status = "source changed"
            else:
                status = "available"
        records[key] = number, status

    for name, source in sequences.items():
        steps = source["steps"]
        allowed = (name in GUIDES["APP_GUIDES"] and set(steps) <= PUBLIC and name in guides
                   and len(steps) == guides[name][2])
        for number, scene in enumerate(steps, 1):
            add("Public", scene, name, number, source, allowed)
    for scene, source in studies.items():
        add("Debug", scene, source["guide"], source["step"], source, source["guide"] not in GUIDES["APP_GUIDES"])
    return records


# The wildfire guide was split. Each record identifies the same model at both exact steps.
# Moving a different model or losing the original without a current replacement is still a loss.
WILDFIRE_MOVES = {
    "wildfireLights": (2, "wildfire-trapped", 2),
    "smokeRoom": (6, "wildfire-smoke", 2),
    "clearLot": (8, "wildfire-preparation", 2),
    "wildfireDrill": (9, "wildfire-preparation", 1),
    "buriedHeat": (10, "after-fire", 1),
    "wetRubble": (11, "after-fire", 3),
}


def compare(before, after):
    """A new study cannot compensate for the loss of a different one."""
    print("## 3D guide scenes\n")
    print("| Gallery | Available before | Available now | Hidden now |")
    print("| --- | ---: | ---: | ---: |")
    current = {key for key, (_, state) in after.items() if state == "available"}
    previous = {key for key, (_, state) in before.items() if state == "available"}
    hidden = after.keys() - current
    for kind in ("Public", "Debug"):
        counts = [sum(k[0] == kind for k in keys) for keys in (previous, current, hidden)]
        print(f"| {kind} | {counts[0]} | {counts[1]} | {counts[2]} |")

    def details(label, keys):
        if not keys:
            return
        print(f"\n<details><summary>{label} ({len(keys)})</summary>\n")
        for key in sorted(keys):
            kind, name, scene = key
            number, state = after[key] if key in after else (before[key][0], "removed")
            step = f"{before[key][0]} → {number}" if key in before and before[key][0] != number else number
            print(f"- {kind} `{name}/{step}` · `{scene}` ({state})")
        print("\n</details>")

    transfers = {}
    for scene, (old_step, guide, step) in WILDFIRE_MOVES.items():
        old = ("Debug", "wildfire-near-home", scene)
        new = ("Debug", guide, scene)
        if (old not in after and new not in before and before.get(old) == (old_step, "available")
                and after.get(new) == (step, "available")):
            transfers[old] = new
    if transfers:
        print("\n### Wildfire guide split\n")
        for old, new in transfers.items():
            print(f"- Debug `{old[1]}/{before[old][0]}` → `{new[1]}/{after[new][0]}` · `{old[2]}` (available)")
        print()

    withdrawn = {k for k in hidden if after[k][1] == "withdrawn"}
    lost = previous - current - withdrawn - transfers.keys()
    details("Lost", lost)
    details("Withdrawn", previous & withdrawn)
    details("New", after.keys() - before.keys() - set(transfers.values()))
    details("Restored", (current - previous) & before.keys())
    details("Moved", {k for k in current & previous if before[k][0] != after[k][0]})
    details("Hidden", hidden)
    details("Available public guide scenes", {k for k in current if k[0] == "Public"})
    details("Available Debug studies", {k for k in current if k[0] == "Debug"})
    if lost:
        noun = "scene" if len(lost) == 1 else "scenes"
        raise SystemExit(f"Lost {len(lost)} guide {noun}. Compare each model with its current guide.")


def compare_with_commit(ref):
    root = RESOURCES.parents[1]
    sha = subprocess.check_output(["git", "rev-parse", "--verify", "--end-of-options", ref + "^{commit}"],
                                  cwd=root, text=True).strip()
    files = ["Guides", "Guides.xcstrings", "DiscreetGuides.xcstrings", "GuideWithdrawals.json",
             "StudySources.json", "GuideScenes.json"]
    archive = subprocess.check_output(["git", "archive", sha, "--", *files], cwd=RESOURCES)
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["tar", "-x", "-C", tmp], input=archive, check=True)
        compare(coverage(Path(tmp)), coverage(RESOURCES))


def check_people(groups, boards, studies):
    """The first step is 1 in both the design register and the study file. The last result names the studies that the app hides until a new comparison."""
    steps = {f"{name}/{step}": (family, record, name, step)
             for group in groups.values() for name, record in group.items()
             for step, (family, _, _) in enumerate(record["steps"], 1)}
    expected = {key: entry for key, entry in steps.items() if entry[0] in PEOPLE}
    used = set()
    designs = {}
    hidden = sorted(scene for (kind, _, scene), (_, state) in coverage(RESOURCES, studies).items()
                    if kind == "Debug" and state != "available")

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
            require(isinstance(row, dict) and set(row) - {"details"} == set(fields) | {"scene", "content"},
                    f"{key}: invalid storyboard fields")
            require(row["content"] == guide["content"], f"{key}: stale storyboard")
            require(all(isinstance(row[k], str) and row[k].strip() for k in fields)
                    and len({row[k] for k in fields}) == len(fields), f"{key}: incomplete storyboard")
            design = tuple(row[k].strip() for k in fields)
            require(design not in designs, f"{key}: duplicate storyboard of {designs.get(design)}")
            designs[design] = key
            if row["scene"] is not None:
                bind(key, row["scene"])
            if "details" in row:
                require(row["scene"] is not None and isinstance(row["details"], list) and row["details"],
                        f"{key}: details need a primary study and a nonempty list")
                for detail in row["details"]:
                    bind(key, detail)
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
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("guide", nargs="?", help="Print each proposed action and viewer test for one guide")
    mode.add_argument("--compare", metavar="REF", help="Compare bundled scene coverage with a Git commit")
    args = parser.parse_args()
    if args.compare is not None:
        compare_with_commit(args.compare)
        return
    groups, active = read()
    counts, families, waiting = check(groups, active)
    boards, studies = read_people()
    total, previews, hidden = check_people(groups, boards, studies)
    models = {(s["guide"], s["step"]): name for name, s in studies.items() if name not in hidden}
    for family in PEOPLE:
        for key, row in boards[family].items():
            if "details" in row:
                name, number = key.split("/")
                models[name, int(number)] = ", ".join(
                    scene for scene in [row["scene"], *row["details"]] if scene not in hidden
                )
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
    print(f"Checked {total} movement storyboards ({previews} linked) and {len(studies)} Debug studies.")
    print(f"Available in Debug review: {len(studies) - len(hidden)}. Hidden: {len(hidden)}.")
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
