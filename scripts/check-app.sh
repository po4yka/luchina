#!/bin/bash
# Build the app and run all app tests. CI runs the "build" and "test" phases as separate steps.
set -euo pipefail
cd "$(dirname "$0")/.."
phase="${1:-all}"
run() {
    xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination "$1" \
        -derivedDataPath .build/DerivedData "${@:2}"
}
case "$phase" in all | build | test | list) ;; *) echo "Use build, test, list or no argument" >&2; exit 64 ;; esac
if [[ "$phase" == build || "$phase" == all ]]; then
    # CI restores the core from a cache if its sources did not change.
    [[ -n "${CORE_IS_CACHED:-}" ]] || ./scripts/build-core.sh
    xcodegen generate
    # A generic destination needs no simulator. The core has no x86_64 slice.
    run 'generic/platform=iOS Simulator' ARCHS=arm64 build-for-testing
fi
if [[ "$phase" != build ]]; then
    # Both matrices run the same unit tests. Move the longest suites to separate
    # jobs. Select the rest by target so new suites and standalone tests still run.
    guideSearch=(GuideSearchTests)
    guideContent=(AnswerFinderTests GuideTranslationTests)
    separate=("${guideSearch[@]}" "${guideContent[@]}")
    remaining=(-only-testing:LuchinaTests "${separate[@]/#/-skip-testing:LuchinaTests/}")
    # The full run separates long language loops from their suites. The rest of each suite
    # stays in one part. New interface test classes run in "flows" by default.
    smoke=(AccessTests/testUrgentBeforeSetup AccessTests/testLockedSuppliesAndUrgentAccess
        InventoryFlowTests/testInventoryPurchaseAndReopen InventoryFlowTests/testLightLocksTheOpenPlan
        ConnectivityFlowTests/testNetworkCheckStartsWithATapAndKeepsTheReport)
    urgent=(AccessTests/testWeatherFromLockedScreen AccessTests/testDisasterShortcutsWhileLocked
        AccessTests/testUrgentBeforeSetup AccessTests/testUrgentGuides AccessTests/testInstructionsFitInLandscape)
    topics=(SearchFlowTests/testTopicLabelsInAllInterfaceLanguages SearchFlowTests/testOutdoorTopicsFromUrgentAccess
        SearchFlowTests/testWaterTopicInAllInterfaceLanguages)
    safety=(SearchFlowTests/testDigitalBrowserWithLargeText SearchFlowTests/testFirstAidInAllLanguages
        SearchFlowTests/testPersonalSafetyRoutes)
    maps=(MapFlowTests ConnectivityFlowTests DiscreetFlowTests)
    plan=(InventoryFlowTests ExchangeFlowTests RecoveryFlowTests)
    home=(FamilyFlowTests HomePlanFlowTests ChecklistFlowTests BelongingsFlowTests)
    tools=(WaterFlowTests WaterCollectionFlowTests ContainerFlowTests SupplyFlowTests
        NoticeFlowTests QuakeFlowTests DepartureFlowTests CalculatorFlowTests)
    scenes=(VisualizationFlowTests ExperienceFlowTests)
    case "${TEST_PART:-all}" in
        all) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests) ;;
        fast) tests=("${remaining[@]}" "${smoke[@]/#/-only-testing:LuchinaUITests/}") ;;
        unit) tests=("${remaining[@]}") ;;
        guide-search) tests=("${guideSearch[@]/#/-only-testing:LuchinaTests/}") ;;
        guide-content) tests=("${guideContent[@]/#/-only-testing:LuchinaTests/}") ;;
        urgent) tests=("${urgent[@]/#/-only-testing:LuchinaUITests/}") ;;
        access) tests=(-only-testing:LuchinaUITests/AccessTests "${urgent[@]/#/-skip-testing:LuchinaUITests/}") ;;
        topics) tests=("${topics[@]/#/-only-testing:LuchinaUITests/}") ;;
        safety) tests=("${safety[@]/#/-only-testing:LuchinaUITests/}") ;;
        search) tests=(-only-testing:LuchinaUITests/SearchFlowTests
            "${topics[@]/#/-skip-testing:LuchinaUITests/}" "${safety[@]/#/-skip-testing:LuchinaUITests/}") ;;
        maps) tests=("${maps[@]/#/-only-testing:LuchinaUITests/}") ;;
        plan) tests=("${plan[@]/#/-only-testing:LuchinaUITests/}") ;;
        home) tests=("${home[@]/#/-only-testing:LuchinaUITests/}") ;;
        tools) tests=("${tools[@]/#/-only-testing:LuchinaUITests/}") ;;
        scenes) tests=("${scenes[@]/#/-only-testing:LuchinaUITests/}") ;;
        flows) tests=(-only-testing:LuchinaUITests
            -skip-testing:LuchinaUITests/AccessTests -skip-testing:LuchinaUITests/SearchFlowTests
            "${maps[@]/#/-skip-testing:LuchinaUITests/}"
            "${home[@]/#/-skip-testing:LuchinaUITests/}" "${tools[@]/#/-skip-testing:LuchinaUITests/}"
            "${plan[@]/#/-skip-testing:LuchinaUITests/}" "${scenes[@]/#/-skip-testing:LuchinaUITests/}") ;;
        *) echo "Unknown TEST_PART: $TEST_PART" >&2; exit 64 ;;
    esac
    if [[ "$phase" == list ]]; then
        printf '%s\n' "${tests[@]}"
        exit 0
    fi
    run "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" -parallel-testing-enabled NO \
        "${tests[@]}" test-without-building
fi
