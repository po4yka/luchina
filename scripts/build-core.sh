#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
out="$root/.build"
mkdir -p "$out"
work="$(mktemp -d "$out/bindings.XXXXXX")"
trap 'rm -rf "$work"' EXIT
cd Core
export CARGO_TARGET_DIR="$PWD/target"
for target in aarch64-apple-ios aarch64-apple-ios-sim; do
    IPHONEOS_DEPLOYMENT_TARGET=27.3 cargo build --locked --lib --release --target "$target"
done
device="$CARGO_TARGET_DIR/aarch64-apple-ios/release/libluchina_core.a"
sim="$CARGO_TARGET_DIR/aarch64-apple-ios-sim/release/libluchina_core.a"
cargo run --locked --features bindings --bin bindings -- generate \
    --language swift --no-format --out-dir "$work" "$device"
mkdir "$work/Headers"
mv "$work/luchina_coreFFI.h" "$work/Headers/"
mv "$work/luchina_coreFFI.modulemap" "$work/Headers/module.modulemap"
xcodebuild -create-xcframework \
    -library "$device" -headers "$work/Headers" \
    -library "$sim" -headers "$work/Headers" \
    -output "$work/LuchinaCore.xcframework"
rm -rf "$out/LuchinaCore.xcframework"
mv "$work/LuchinaCore.xcframework" "$work/luchina_core.swift" "$out/"
