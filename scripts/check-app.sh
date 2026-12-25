#!/bin/bash
# Build the app and run all app tests. CI runs the "build" and "test" phases as separate steps.
set -euo pipefail
cd "$(dirname "$0")/.."
phase="${1:-all}"
run() {
    xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination "$1" \
        -derivedDataPath .build/DerivedData "${@:2}"
}
case "$phase" in all | build | test) ;; *) echo "Use build, test or no argument" >&2; exit 64 ;; esac
if [[ "$phase" != test ]]; then
    # CI restores the core from a cache if its sources did not change.
    [[ -n "${CORE_IS_CACHED:-}" ]] || ./scripts/build-core.sh
    xcodegen generate
    # A generic destination needs no simulator. The core has no x86_64 slice.
    run 'generic/platform=iOS Simulator' ARCHS=arm64 build-for-testing
fi
if [[ "$phase" != build ]]; then
    run "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" -parallel-testing-enabled NO \
        -only-testing:LuchinaTests -only-testing:LuchinaUITests test-without-building
fi
