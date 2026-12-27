#!/bin/bash
# Create a signing key, sign a package or check signed packages. See docs/PACKAGES.md.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tool="$root/.build/package-tool"
rules="$root/Luchina/Data/Packages"
sources=("$root/scripts/package/main.swift" "$rules/PackageManifest.swift" "$rules/PackageFolder.swift" "$rules/PackageTrust.swift"
    "$root/Luchina/Data/Bulletin.swift" "$root/Luchina/Data/Tiles.swift")
mkdir -p "$root/.build"
for source in "${sources[@]}"; do
    if [[ ! -x "$tool" || "$source" -nt "$tool" ]]; then
        xcrun swiftc -swift-version 6 -o "$tool.$$" "${sources[@]}"
        mv "$tool.$$" "$tool"
        break
    fi
done
exec "$tool" "$@"
