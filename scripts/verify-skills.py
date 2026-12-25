#!/usr/bin/env python3
"""Verify the local skill catalog without downloading or running any skill."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / "skills-lock.json"
SKILLS = ROOT / ".agents/skills"
LINKS = ROOT / ".claude/skills"
RUST = "https://github.com/po4yka/rust-skills"
LICENSES = ("LICENSE", ".agents/rust-skills.LICENSE")
NAME = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
VERSION = re.compile(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}")


def unique_keys(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate key {key}")
        result[key] = value
    return result


def digest(data):
    return hashlib.sha256(data).hexdigest()


def hashes(folder):
    files = {}
    for path in sorted(folder.rglob("*")):
        if path.is_symlink() or not (path.is_file() or path.is_dir()):
            raise ValueError(
                f"unexpected link or special file {path.relative_to(ROOT)}"
            )
        if path.is_file():
            files[path.relative_to(folder).as_posix()] = digest(path.read_bytes())
    records = "".join(f"{key}\0{files[key]}\n" for key in sorted(files))
    return {"files_sha256": files, "tree_sha256": digest(records.encode())}


def check_source(name, entry):
    source = entry["source"]
    version = entry["version"]
    if not isinstance(version, str) or not VERSION.fullmatch(version):
        raise ValueError("expected a major.minor.patch version")
    if source == {"type": "local", "author": "po4yka"}:
        license_id = "GPL-3.0-or-later"
    else:
        repo = source["repository"]
        if (
            source["type"] != "github"
            or not re.fullmatch(r"https://github\.com/[\w.-]+/[\w.-]+", repo)
            or not re.fullmatch("[0-9a-f]{40}", source["revision"])
            or not re.fullmatch(r"(?:[\w-]+/)*" + re.escape(name), source["path"])
        ):
            raise ValueError("invalid repository, revision or source path")
        if repo == RUST:
            license_id = "BSD-3-Clause"
            if source["path"] != f"skills/{name}":
                raise ValueError("wrong Rust source path")
        else:
            license_id = "GPL-3.0" if name == "axe" else "MIT"
            if not (SKILLS / name / "LICENSE").is_file():
                raise ValueError("missing upstream LICENSE")
    if entry["license"] != license_id:
        raise ValueError(f"expected {license_id} license")


def check_skill(folder, entry, files):
    # The project uses single-line name and description fields in YAML frontmatter.
    text = (folder / "SKILL.md").read_text(encoding="utf-8")
    header, separator, body = text[4:].partition("\n---\n")
    if not text.startswith("---\n") or not separator or not body.strip():
        raise ValueError("missing frontmatter or body")
    fields = unique_keys(re.findall(r"^([a-z-]+):[ \t]*(.*)$", header, re.M))
    if (
        fields["name"] != folder.name
        or fields.get("license", entry["license"]) != entry["license"]
    ):
        raise ValueError("frontmatter does not match the name or license")
    description = fields["description"].strip()
    if not 1 <= len(description) <= 1024 or len(body.splitlines()) > 500:
        raise ValueError("description or body outside size limits")
    if entry["source"]["type"] == "local" and not description.startswith("Use when "):
        raise ValueError("local description needs a 'Use when' trigger")
    neighbors = {
        "swiftui-pro": "swiftui-expert-skill",
        "swiftui-expert-skill": "swiftui-pro",
        "ios-ui-stress-test": "ios-accessibility",
        "ios-accessibility": "ios-ui-stress-test",
    }
    if (
        folder.name in neighbors
        and f"use {neighbors[folder.name]}" not in description.lower()
    ):
        raise ValueError("missing route to the related skill")
    resources = set(
        re.findall(
            r"(?:\]\(|`|\$\{SKILL_DIR\}/)((?:references|assets|templates|scripts)/[\w./-]+\.[\w]+)",
            body,
        )
    )
    if "agents/openai.yaml" in files:
        ui = (folder / "agents/openai.yaml").read_text(encoding="utf-8")
        resources.update(re.findall(r'icon_(?:small|large):\s*"?\./([^"\s]+)', ui))
    for path in sorted(resources - files.keys()):
        raise ValueError(f"missing resource {path}")
    for path in files:
        if path.endswith("/SKILL.md"):
            raise ValueError(f"nested skill {path}")
        if (
            path.startswith("references/")
            and path.endswith(".md")
            and Path(path).name not in body
        ):
            raise ValueError(f"unlisted reference {path}")


def inventory(label, expected, actual, errors):
    for name in sorted(set(expected) | set(actual)):
        if name not in expected or name not in actual or expected[name] != actual[name]:
            errors.append(f"{label}: missing, changed or unexpected {name}")


def check_versions(base, entries, errors):
    data = subprocess.check_output(
        ["git", "show", "--end-of-options", f"{base}:skills-lock.json"], cwd=ROOT
    )
    old = json.loads(data, object_pairs_hook=unique_keys)["skills"]
    for name in sorted(old.keys() & entries.keys()):
        if old[name] != entries[name]:
            previous = tuple(map(int, old[name]["version"].split(".")))
            current = tuple(map(int, entries[name]["version"].split(".")))
            if current <= previous:
                errors.append(f"{name}: increase version from {old[name]['version']}")


def verify(lock, refresh, base):
    errors = []
    if (
        lock["schema_version"] != 1
        or not isinstance(lock["skills"], dict)
        or not lock["skills"]
    ):
        raise ValueError("invalid lock schema or empty catalog")
    entries = lock["skills"]
    names = set(entries)
    if refresh - names:
        raise ValueError(f"unknown skill(s): {sorted(refresh - names)}")
    for directory in (SKILLS.parent, LINKS.parent, SKILLS, LINKS):
        if directory.is_symlink() or not directory.is_dir():
            raise ValueError(f"expected a directory at {directory.relative_to(ROOT)}")
    for directory in (SKILLS, LINKS):
        for extra in sorted({p.name for p in directory.iterdir()} - names):
            errors.append(f"{directory.relative_to(ROOT)}: unexpected {extra}")
    for path in LICENSES:
        if (ROOT / path).is_symlink():
            raise ValueError(f"unexpected link at {path}")
    inventory(
        "license",
        lock["metadata_sha256"],
        {p: digest((ROOT / p).read_bytes()) for p in LICENSES},
        errors,
    )

    docs = (ROOT / "docs/skills.md").read_text(encoding="utf-8")
    rows = unique_keys(re.findall(r"^\| `([\w-]+)` \| (.+)$", docs, re.M))
    for extra in sorted(rows.keys() - names):
        errors.append(f"docs/skills.md: unexpected {extra}")
    guide = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
    if "@AGENTS.md" not in (ROOT / "CLAUDE.md").read_text().splitlines():
        errors.append("CLAUDE.md: missing @AGENTS.md")
    rust_pins = set()
    for name, entry in sorted(entries.items()):
        if not NAME.fullmatch(name) or len(name) > 64:
            errors.append(f"invalid name {name!r}")
            continue
        if f"`{name}`" not in guide:
            errors.append(f"AGENTS.md: missing route for {name}")
        link = LINKS / name
        if not link.is_symlink() or os.readlink(link) != f"../../.agents/skills/{name}":
            errors.append(f"{name}: incorrect Claude link")
        folder = SKILLS / name
        try:
            if folder.is_symlink() or not folder.is_dir():
                raise ValueError("missing directory or unexpected symlink")
            actual = hashes(folder)
            check_source(name, entry)
            check_skill(folder, entry, actual["files_sha256"])
            source = entry["source"]
            origin = "Luchina"
            if source["type"] == "github":
                repo = source["repository"]
                url = f"{repo}/tree/{source['revision']}/{source['path']}"
                origin = f"[{repo.rsplit('/', 1)[1]}]({url})"
            row = rows.get(name, "")
            if not (
                row.startswith(f"{entry['version']} | {origin} | [")
                and row.endswith(f"](../.agents/skills/{name}/SKILL.md) |")
            ):
                errors.append(
                    f"docs/skills.md: check version, source and task link for {name}"
                )
            if source.get("repository") == RUST:
                rust_pins.add((source["revision"], entry["version"]))
            if name in refresh:
                entry.update(actual)
            else:
                inventory(name, entry["files_sha256"], actual["files_sha256"], errors)
                if actual["tree_sha256"] != entry["tree_sha256"]:
                    errors.append(f"{name}: tree hash mismatch")
        except (KeyError, ValueError, TypeError, OSError) as error:
            errors.append(f"{name}: {error}")
    if len(rust_pins) > 1:
        errors.append("Rust skills must use the same revision and version")
    if base and not errors:
        check_versions(base, entries, errors)
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--refresh",
        nargs="+",
        default=[],
        metavar="NAME",
        help="update only the file and tree hashes of the listed skills",
    )
    parser.add_argument(
        "--base", help="require version increases since this Git revision"
    )
    args = parser.parse_args()
    try:
        if LOCK.is_symlink():
            raise ValueError("skills-lock.json must be a regular file")
        lock = json.loads(LOCK.read_bytes(), object_pairs_hook=unique_keys)
        base = args.base or ("HEAD" if args.refresh else None)
        errors = verify(lock, set(args.refresh), base)
        if errors:
            print("\n".join(errors), file=sys.stderr)
            return 1
        if args.refresh:
            LOCK.write_text(
                json.dumps(lock, indent=2, sort_keys=True) + "\n", encoding="utf-8"
            )
        print(f"Verified {len(lock['skills'])} skills and Claude links.")
        return 0
    except (
        OSError,
        ValueError,
        KeyError,
        AttributeError,
        TypeError,
        subprocess.CalledProcessError,
    ) as error:
        print(f"Skill verification failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
