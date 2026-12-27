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
    # CI runs three parts at the same time. A new test class is in the "flows" part without a change here.
    plan=(InventoryFlowTests FamilyFlowTests ExchangeFlowTests RecoveryFlowTests)
    case "${TEST_PART:-all}" in
        all) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests) ;;
        access) tests=(-only-testing:LuchinaUITests/AccessTests) ;;
probe) device="${DESTINATION##*id=}"
            for attempt in 1 2; do run "$DESTINATION" -parallel-testing-enabled NO -only-testing:LuchinaUITests/PrivacyFlowTests/testProbe{Slow,SlowRead,FastRead,DefaultRead} test-without-building || true; done
            run "$DESTINATION" -parallel-testing-enabled NO -only-testing:LuchinaTests -only-testing:LuchinaUITests/BookFlowTests test-without-building || true
            tests=(-test-iterations 2 -only-testing:LuchinaUITests/BookFlowTests) ;;
        plan) tests=("${plan[@]/#/-only-testing:LuchinaUITests/}") ;;
        flows) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests -skip-testing:LuchinaUITests/AccessTests
            "${plan[@]/#/-skip-testing:LuchinaUITests/}") ;;
        *) echo "TEST_PART must be access, plan or flows" >&2; exit 64 ;;
    esac
    run "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" -parallel-testing-enabled NO \
        "${tests[@]}" test-without-building
fi
