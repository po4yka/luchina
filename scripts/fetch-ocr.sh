#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=0.2.0
hash=cc42f3424047adc7064e6bb67d5039385629ee42199fcbb0553f57f1110d8c90
out="$PWD/.build/libtesseract.xcframework"
mkdir -p .build
work="$(mktemp -d "$PWD/.build/tesseract.XXXXXX")"
trap 'rm -rf "$work"' EXIT
revision=88169441a5a6de8aa40939d709b3db1ab4270774
digest=557abb6f1c68bc1b286f1bdd00bb6b82f85a427a91899807dab6c2f6c7986731
model="$PWD/.build/kat.traineddata"
if ! echo "$digest  $model" | shasum -a 256 --check --status; then
    curl -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 15 --retry 3 --max-time 120 -o "$work/kat.traineddata" \
        "https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/$revision/kat.traineddata"
    echo "$digest  $work/kat.traineddata" | shasum -a 256 --check --quiet
    mv "$work/kat.traineddata" "$model"
fi
[[ "$(cat "$out/version" 2>/dev/null)" != "$version $hash" ]] || exit 0
curl -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 15 --retry 3 --max-time 600 -o "$work/archive.zip" \
    "https://github.com/SwiftyTesseract/libtesseract/releases/download/$version/libtesseract-$version.xcframework.zip"
echo "$hash  $work/archive.zip" | shasum -a 256 --check --quiet
unzip -q "$work/archive.zip" -d "$work"
echo "$version $hash" > "$work/libtesseract.xcframework/version"
if [[ -d "$out" ]]; then mv "$out" "$work/old"; fi
mv "$work/libtesseract.xcframework" "$out"
