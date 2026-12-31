#!/usr/bin/env python3
"""Writes the license of Luchina, of the Rust libraries and of `scripts/licenses/` to Luchina/Resources/Licenses.txt."""

import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = "aarch64-apple-ios"
SOURCE = "https://github.com/po4yka/luchina"  # The same link is in SettingsView.swift.

data = json.loads(subprocess.run(
    ["cargo", "metadata", "--locked", "--format-version", "1", "--filter-platform", TARGET, "--manifest-path", ROOT / "Core/Cargo.toml"],
    check=True, capture_output=True, text=True).stdout)
packages = {item["id"]: item for item in data["packages"]}
nodes = {item["id"]: item for item in data["resolve"]["nodes"]}
root = data["resolve"]["root"]
found, waiting = set(), [root]
while waiting:
    name = waiting.pop()
    # A macro library runs only during the build.
    if name in found or any("proc-macro" in target["kind"] for target in packages[name]["targets"]):
        continue
    found.add(name)
    # Build and test dependencies are not in the app.
    waiting += [dep["pkg"] for dep in nodes[name]["deps"] if any(kind["kind"] is None for kind in dep["dep_kinds"])]

def license_files(item):
    folder = Path(item["manifest_path"]).parent
    return sorted(path for path in folder.iterdir()
                  if path.is_file() and path.name.upper().startswith(("LICENSE", "LICENCE", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE")))


# Some packages leave out the text. The Apache license is the same for all libraries. CC0 and MPL need only the source link.
apache = next(path.read_text(encoding="utf-8") for name in sorted(found - {root}) for path in license_files(packages[name])
              if "APACHE" in path.name.upper())
texts: dict[str, list[str]] = {}
for item in sorted((packages[name] for name in found - {root}), key=lambda item: item["name"]):
    title = f'{item["name"]} {item["version"]} — {item["license"]}'
    files = license_files(item)
    # The app uses the MIT license where a library offers a choice.
    if "MIT" in item["license"] and "AND" not in item["license"] and any("MIT" in path.name.upper() for path in files):
        files = [path for path in files if "APACHE" not in path.name.upper()]
    text = "\n\n".join(path.read_text(encoding="utf-8").strip() for path in files) or (f'Source: {item["repository"]}' if item["license"] in ("CC0-1.0", "MPL-2.0") else "")
    if not text:
        if "Apache-2.0" not in item["license"]:
            raise SystemExit(f"No license text for {title}")
        text = f'Source: {item["repository"]}\n\n{apache.strip()}'
    texts.setdefault(text, []).append(title)

blocks = ["\n".join(titles) + "\n\n" + text for text, titles in texts.items()]
# Libraries that Cargo does not know. Update a file here together with the version of its library.
blocks += [path.read_text(encoding="utf-8").strip() for path in sorted((ROOT / "scripts/licenses").glob("*.txt"))]
# The license of the app comes first. The additional permission is in the README.
terms = (ROOT / "README.md").read_text(encoding="utf-8").split("\n## License\n")[1].split("\n## ")[0].strip()
terms = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", terms).replace("**", "")
if "Additional permission under section 7" not in terms:
    raise SystemExit("README.md has no additional permission")
blocks.insert(0, f"Luchina — GPL-3.0-or-later\nSource code: {SOURCE}\n\n{terms}\n\n" + (ROOT / "LICENSE").read_text(encoding="utf-8").strip())
output = ("\n\n" + "=" * 40 + "\n\n").join(blocks)
(ROOT / "Luchina/Resources/Licenses.txt").write_text(output + "\n", encoding="utf-8")
print(len(found) - 1, "libraries")
