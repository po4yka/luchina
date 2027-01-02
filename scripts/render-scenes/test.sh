#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
export OUT="${OUT:-$root/.build/render-scenes}"
"$root/scripts/render-scenes/build.sh" > /dev/null
work="$OUT/tests"
mkdir -p "$work"
rm -f "$work"/*.swift "$work/tests"
cp "$OUT"/src/*.swift "$OUT"/*.{usdz,json} "$work/"
for suite in "${@:-PeopleKitTests}"; do
  grep -v "^@testable import Luchina" "$root/LuchinaTests/$suite.swift" > "$work/$suite.swift"
done
printf 'import Testing\nawait Testing.__swiftPMEntryPoint() as Never\n' > "$work/main.swift"
developer="$(xcode-select -p)"
platform="$developer/Platforms/MacOSX.platform/Developer"
cd "$work"
swiftc -Onone -suppress-warnings -enable-upcoming-feature ForwardTrailingClosures -D DEBUG -j 4 -module-name scenes \
  -F "$platform/Library/Frameworks" -plugin-path "$developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins/testing" \
  -Xlinker -rpath -Xlinker "$platform/Library/Frameworks" -Xlinker -rpath -Xlinker "$platform/usr/lib" ./*.swift -o tests
./tests
