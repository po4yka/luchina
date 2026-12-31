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
# The six models allowed by VisualScene.sequences. Tools and examples have no guide steps.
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
            elif not allowed or medical != (kind == "Study"):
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
        add("Study", scene, source["guide"], source["step"], source, source["guide"] not in GUIDES["APP_GUIDES"])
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


# A split can move a reviewed study to a new card. Match both step numbers
# and the same model. A hidden, replaced or previously present target cannot
# compensate for a lost study, and public guide sequences cannot move.
STUDY_TRANSFERS = {
    **{("wildfire-near-home", number, scene): (target, step)
       for scene, (number, target, step) in WILDFIRE_MOVES.items()},
    ("fell-through-ice", 6, "iceCollar"): ("ice-self-rescue", 1),
    ("fell-through-ice", 7, "iceLip"): ("ice-self-rescue", 2),
    ("fell-through-ice", 8, "iceRoll"): ("ice-self-rescue", 3),
    ("fell-through-ice", 9, "iceScull"): ("ice-self-rescue", 4),
    ("person-in-water", 7, "bankLayers"): ("after-drowning", 2),
}

# A detailed scene can take the place of a schematic one at the same step of the same guide.
# Add a record only after a review compared both with the guide. All new scenes of a record must be available.
STUDY_REPLACEMENTS = {
    ("cpr-child", 5, "breathingSeal"): ("childBreaths", "infantBreaths"),
    ("cpr-child", 6, "visibleAtLip"): ("childObject",),
    ("cpr-child", 8, "ribReturn"): ("childDepth", "infantDepth"),
}


def compare(before, after):
    """A new study cannot compensate for the loss of a different one."""
    print("## 3D guide scenes\n")
    print("| Gallery | Available before | Available now | Hidden now |")
    print("| --- | ---: | ---: | ---: |")
    current = {key for key, (_, state) in after.items() if state == "available"}
    previous = {key for key, (_, state) in before.items() if state == "available"}
    hidden = after.keys() - current
    for kind in ("Public", "Study"):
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

    withdrawn = {k for k in hidden if after[k][1] == "withdrawn"}
    transfers = {}
    for (old, step, scene), (new, destination) in STUDY_TRANSFERS.items():
        source = "Study", old, scene
        target = "Study", new, scene
        if (source not in after and target not in before and before.get(source) == (step, "available")
                and after.get(target) == (destination, "available")):
            transfers[source] = target
    replacements = {}
    for (guide, step, scene), names in STUDY_REPLACEMENTS.items():
        source = "Study", guide, scene
        targets = [("Study", guide, name) for name in names]
        if (source not in after and before.get(source) == (step, "available")
                and all(target not in before and after.get(target) == (step, "available") for target in targets)):
            replacements[source] = names
    lost = previous - current - withdrawn - transfers.keys() - replacements.keys()
    if transfers:
        print(f"\n<details><summary>Transferred ({len(transfers)})</summary>\n")
        for source, target in sorted(transfers.items()):
            print(f"- Study `{source[1]}/{before[source][0]}` → `{target[1]}/{after[target][0]}` · `{source[2]}`")
        print("\n</details>")
    if replacements:
        print(f"\n<details><summary>Replaced ({len(replacements)})</summary>\n")
        for source, names in sorted(replacements.items()):
            print(f"- Study `{source[1]}/{before[source][0]}` · `{source[2]}` → {', '.join(f'`{name}`' for name in names)}")
        print("\n</details>")
    details("Lost", lost)
    details("Withdrawn", previous & withdrawn)
    details("New", after.keys() - before.keys() - set(transfers.values()))
    details("Restored", (current - previous) & before.keys())
    details("Moved", {k for k in current & previous if before[k][0] != after[k][0]})
    details("Hidden", hidden)
    details("Available public guide scenes", {k for k in current if k[0] == "Public"})
    details("Available gallery studies", {k for k in current if k[0] == "Study"})
    if lost:
        noun = "scene" if len(lost) == 1 else "scenes"
        raise SystemExit(f"Lost {len(lost)} guide {noun}. Compare each model with its current guide.")


def compare_with_commit(ref):
    root = RESOURCES.parents[1]
    sha = subprocess.check_output(["git", "rev-parse", "--verify", "--end-of-options", ref + "^{commit}"],
                                  cwd=root, text=True).strip()
    files = ["Guides", "Guides.xcstrings", "DiscreetGuides.xcstrings", "GuideWithdrawals.json",
             "StudySources.json", "GuideScenes.json", "GuideBrowser.xcstrings"]
    # Older revisions do not have the digital warning catalog.
    if subprocess.check_output(["git", "ls-tree", sha, "--", "DigitalSafety.xcstrings"], cwd=RESOURCES):
        files.append("DigitalSafety.xcstrings")
    archive = subprocess.check_output(["git", "archive", sha, "--", *files], cwd=RESOURCES)
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["tar", "-x", "-C", tmp], input=archive, check=True)
        compare(coverage(Path(tmp)), coverage(RESOURCES))


def check_people(groups, boards, studies, revisions=None):
    """The first step is 1 in both the design register and the study file. The last result names the studies that the app hides until a new comparison."""
    steps = {f"{name}/{step}": (family, record, name, step)
             for group in groups.values() for name, record in group.items()
             for step, (family, _, _) in enumerate(record["steps"], 1)}
    expected = {key: entry for key, entry in steps.items() if entry[0] in PEOPLE}
    used = set()
    designs = {}
    hidden = sorted(scene for (kind, _, scene), (_, state) in coverage(RESOURCES, studies).items()
                    if kind == "Study" and state != "available")

    if revisions is None:
        revisions = load(DESIGNS / "revisions.json")
    require(isinstance(revisions, dict), "Expected study comparisons by scene")
    checks = set()
    for scene, row in revisions.items():
        require(scene in studies and isinstance(row, dict)
                and set(row) <= {"guide", "step", "check", "designStep", "companion"}
                and not ("designStep" in row and "companion" in row)
                and type(row.get("step")) is int and row["step"] > 0
                and (row.get("guide"), row["step"]) == (studies[scene]["guide"], studies[scene]["step"]),
                f"{scene}: wrong step for comparison")
        require(isinstance(row.get("check"), str) and row["check"].strip() and row["check"].strip() not in checks,
                f"{scene}: missing or duplicate viewer check")
        checks.add(row["check"].strip())

    def bind(key, scene):
        _, guide, name, step = steps[key]
        require(name not in GUIDES["APP_GUIDES"] and not guide["steps"][step - 1][2].startswith("Text first."),
                f"{key}: active and text steps cannot have a gallery study")
        require(isinstance(scene, str) and scene in studies and scene not in used, f"{key}: invalid study")
        source = studies[scene]
        revision = revisions.get(scene, {})
        if "designStep" in revision:
            original = revision["designStep"]
            require(type(original) is int and original == step and original != source["step"]
                    and guide["content"] != source["content"], f"{scene}: wrong original design step")
            step = revision["step"]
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
    # Two actions can move to one step. A second study needs its own check and a
    # direct link to the primary storyboard for that step.
    for scene, row in revisions.items():
        if "companion" in row:
            primary = row["companion"]
            key = f"{row['guide']}/{row['step']}"
            require(isinstance(primary, str) and primary in used and "companion" not in revisions.get(primary, {})
                    and key in steps and (studies[primary]["guide"], studies[primary]["step"]) == (row["guide"], row["step"]),
                    f"{scene}: missing companion on the same step")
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
    models = {}
    for scene, source in studies.items():
        if scene not in hidden:
            models.setdefault((source["guide"], source["step"]), []).append(scene)
    if args.guide:
        group = next((records for records in groups.values() if args.guide in records), None)
        if group is None:
            parser.error(f"{args.guide}: {waiting.get(args.guide, 'unknown guide')}")
        steps = [step["text"]["en"] for step in load(RESOURCES / "Guides" / f"{args.guide}.json")["steps"]]
        revisions = load(DESIGNS / "revisions.json")
        current_design = args.guide not in waiting
        for number, text in enumerate(steps, 1):
            scenes = models.get((args.guide, number), [])
            if not current_design:
                print(f"{number}. Design needs review\n   {text}")
            else:
                family, action, test = group[args.guide]["steps"][number - 1]
                if args.guide in active:
                    state = active[args.guide]["steps"][number - 1]
                elif scenes:
                    state = "Study"
                else:
                    state = "text first" if test.startswith("Text first.") else "design only"
                print(f"{number}. {family} · {state}\n   {text}\n   {action}\n   {test}")
            for scene in scenes:
                print(f"   gallery study: {scene}")
                if scene in revisions:
                    print(f"   Check: {revisions[scene]['check']}")
            if not current_design:
                continue
            if family in PEOPLE:
                row = boards[family][f"{args.guide}/{number}"]
                for field in ("view", "start", "motion", "check"):
                    print(f"   {field.title()}: {row[field]}")
    print(f"Checked {total} movement storyboards ({previews} linked) and {len(studies)} gallery studies.")
    print(f"Available in the gallery: {len(studies) - len(hidden)}. Hidden: {len(hidden)}.")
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
