#!/bin/bash
# Get the pinned CoreKiwix build and keep only the parts that the app uses. XcodeGen runs this script before it writes the project.
set -euo pipefail
cd "$(dirname "$0")/.."
version=15.0.0
hash=2880d3981b2f892ea371ab1e1b2940ed024b38fcc7655b6b8465c57b41c77ee7
out="$PWD/.build/CoreKiwix.xcframework"
[[ "$(cat "$out/version" 2>/dev/null)" != "$version $hash" ]] || exit 0
mkdir -p .build
work="$(mktemp -d "$PWD/.build/corekiwix.XXXXXX")"
trap 'rm -rf "$work"' EXIT
# Without --retry-all-errors, curl does not try again after a refused connection.
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --connect-timeout 15 --retry 5 --retry-delay 20 --retry-all-errors --max-time 900 -o "$work/archive.tar.gz" \
    "https://download.kiwix.org/release/libkiwix/libkiwix_xcframework-$version.tar.gz"
echo "$hash  $work/archive.tar.gz" | shasum -a 256 --check --quiet
tar -xzf "$work/archive.tar.gz" -C "$work"
source="$work/libkiwix_xcframework-$version/lib/CoreKiwix.xcframework"
# The reader needs only libzim. The other headers would hide system headers such as zlib.h.
mkdir "$work/Headers" "$work/simulator"
cp -R "$source/ios-arm64/Headers/zim" "$work/Headers/"
lipo "$source/ios-arm64_x86_64-simulator/merged.a" -thin arm64 -output "$work/simulator/merged.a"
xcodebuild -create-xcframework \
    -library "$source/ios-arm64/merged.a" -headers "$work/Headers" \
    -library "$work/simulator/merged.a" -headers "$work/Headers" \
    -output "$work/CoreKiwix.xcframework"
echo "$version $hash" > "$work/CoreKiwix.xcframework/version"
rm -rf "$out"
mv "$work/CoreKiwix.xcframework" "$out"
