#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
tool="$root/scripts/render-scenes"
out="${OUT:-$root/.build/render-scenes}"
mkdir -p "$out/src" "$out/obj"
cp "$root"/Luchina/Resources/Bodies/*.{usdz,json} "$out/"
python3 -I - "$root/Luchina/Features/Visualizations" "$tool" "$out" <<'P'
import json
import re
import sys
from pathlib import Path

scenes, tool, out = map(Path, sys.argv[1:])
skipped = {"VisualizationPlayer.swift", "VisualizationsView.swift"}


def replace(text, old, new):
    if old not in text:
        sys.exit(f"SceneRenderer.swift changed. Update the replacement of: {old.strip().splitlines()[0]}")
    return text.replace(old, new)


files = {}
for path in sorted(scenes.glob("*.swift")):
    if path.name in skipped:
        continue
    text = path.read_text().replace("import UIKit", "import AppKit").replace("UIColor", "NSColor")
    if path.name == "SceneRenderer.swift":
        text, count = re.subn(r"        guard [^\n]* else \{ return \}\n        life = content.*?\n        \}\n", "", text, flags=re.S)
        if count != 1:
            sys.exit("SceneRenderer.swift changed. Update the replacement of: life = content.subscribe")
        text = replace(text, "UIAccessibility.isReduceMotionEnabled", "false")
        text = replace(text, "    func install(in content: inout RealityViewCameraContent) {\n        content.camera = .virtual\n",
                       "    var stage: (entities: [Entity], camera: Entity) { (install(), camera) }\n    private func install() -> [Entity] {\n        var content: [Entity] = []\n")
        text = replace(text, "        content.add(model)\n    }", "        content.add(model)\n        return content\n    }")
        text = replace(text, "content.add(", "content.append(")
    files[path.name] = text
for path in sorted(tool.glob("*.swift")):
    files[path.name] = path.read_text()
for old in (out / "src").glob("*.swift"):
    if old.name not in files:
        old.unlink()
entries = {"": {"swift-dependencies": str(out / "obj/module.swiftdeps")}}
for name, text in files.items():
    path, base = out / "src" / name, out / "obj" / name[:-6]
    if not path.exists() or path.read_text() != text:
        path.write_text(text)
    entries[str(path)] = {"object": f"{base}.o", "swift-dependencies": f"{base}.swiftdeps", "dependencies": f"{base}.d"}
(out / "map.json").write_text(json.dumps(entries))
P
swiftc "${OPT:--Onone}" -suppress-warnings -enable-upcoming-feature ForwardTrailingClosures -D DEBUG -incremental -enable-batch-mode -j 4 \
  -module-name scenes -output-file-map "$out/map.json" -emit-executable "$out"/src/*.swift -o "$out/scenes"
echo "$out/scenes"
