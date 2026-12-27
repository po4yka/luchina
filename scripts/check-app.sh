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
        probe)
            # Finds the group of tests after which the question closes.
            question=LuchinaUITests/PrivacyFlowTests/testSwitcherHidesADialogAndKeepsIt
            for group in "" LuchinaUITests/PhrasebookFlowTests LuchinaUITests/PackageFlowTests LuchinaUITests/ConnectivityFlowTests LuchinaUITests/MapFlowTests LuchinaTests; do
                echo "PROBE GROUP ${group:-alone}"
                if [[ -n "$group" ]]; then run "$DESTINATION" -parallel-testing-enabled NO -only-testing:"$group" test-without-building > "$RUNNER_TEMP/group.log" 2>&1 || true; fi
                run "$DESTINATION" -parallel-testing-enabled NO -only-testing:"$question" test-without-building 2>&1 | tee "$RUNNER_TEMP/question.log" || true
                echo "PROBE RESULT ${group:-alone} $(grep -oE "KeepsIt\]' (passed|failed)" "$RUNNER_TEMP/question.log" | head -1)"
            done
            exit 1 ;;
        plan) tests=("${plan[@]/#/-only-testing:LuchinaUITests/}") ;;
        flows) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests -skip-testing:LuchinaUITests/AccessTests
            "${plan[@]/#/-skip-testing:LuchinaUITests/}") ;;
        *) echo "TEST_PART must be access, plan or flows" >&2; exit 64 ;;
    esac
    run "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" -parallel-testing-enabled NO \
        "${tests[@]}" test-without-building
fi
