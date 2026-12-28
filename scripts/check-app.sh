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
    # A pull request runs the "fast" part: all unit tests and a few interface tests of the most important flows.
    # A push to main runs the other five parts at the same time. A new test class is in the "flows" part without a change here.
    smoke=(AccessTests/testUrgentBeforeSetup AccessTests/testLockedSuppliesAndUrgentAccess
        InventoryFlowTests/testInventoryPurchaseAndReopen InventoryFlowTests/testLightLocksTheOpenPlan
        ConnectivityFlowTests/testNetworkCheckStartsWithATapAndKeepsTheReport)
    access=(AccessTests)
    maps=(MapFlowTests ConnectivityFlowTests PackageFlowTests DiscreetFlowTests)
    plan=(InventoryFlowTests FamilyFlowTests ExchangeFlowTests RecoveryFlowTests)
    scenes=(VisualizationFlowTests ExperienceFlowTests)
    case "${TEST_PART:-all}" in
        all) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests) ;;
        fast) tests=(-only-testing:LuchinaTests "${smoke[@]/#/-only-testing:LuchinaUITests/}") ;;
        access) tests=("${access[@]/#/-only-testing:LuchinaUITests/}") ;;
        maps) tests=("${maps[@]/#/-only-testing:LuchinaUITests/}") ;;
        plan) tests=("${plan[@]/#/-only-testing:LuchinaUITests/}") ;;
        scenes) tests=("${scenes[@]/#/-only-testing:LuchinaUITests/}") ;;
        flows) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests
            "${access[@]/#/-skip-testing:LuchinaUITests/}" "${maps[@]/#/-skip-testing:LuchinaUITests/}"
            "${plan[@]/#/-skip-testing:LuchinaUITests/}" "${scenes[@]/#/-skip-testing:LuchinaUITests/}") ;;
        *) echo "TEST_PART must be fast, access, maps, plan, scenes or flows" >&2; exit 64 ;;
    esac
    run "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" -parallel-testing-enabled NO \
        "${tests[@]}" test-without-building
fi
