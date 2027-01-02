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
    guideWithdrawals=(GuideWithdrawalTests RegionalCoverageTests)
    guideContent=(AnswerFinderTests GuideTranslationTests GuideTopicsTests FireGuideTests WeatherGuideTests)
    separate=("${guideSearch[@]}" "${guideWithdrawals[@]}" "${guideContent[@]}")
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
    communication=(SearchFlowTests/testCommunicationLogFromUrgentAccess)
    maps=(MapFlowTests ConnectivityFlowTests DiscreetFlowTests)
    plan=(InventoryFlowTests ExchangeFlowTests RecoveryFlowTests)
    home=(HomePlanFlowTests ChecklistFlowTests BelongingsFlowTests)
    family=(FamilyFlowTests)
    tools=(SupplyFlowTests NoticeFlowTests QuakeFlowTests DepartureFlowTests
        CalculatorFlowTests)
    water=(WaterFlowTests WaterCollectionFlowTests ContainerFlowTests)
    experience=(ExperienceFlowTests LeavingFlowTests)
    gallery=(VisualizationFlowTests/testGalleryControlsAndAllTenModels
        VisualizationFlowTests/testJointViewsKeepTheSelectedPose
        VisualizationFlowTests/testFoodCanExamples
        VisualizationFlowTests/testHandGripKeepsTheSelectedPose
        VisualizationFlowTests/testInteractionComparisonKeepsTheCurrentPose
        VisualizationFlowTests/testFirstAidReviewKeepsTheWarningAndAllowsSeeking
        VisualizationFlowTests/testBodyGalleryLetsTheViewerSeekAndChangeTheView
        VisualizationFlowTests/testProtectionGalleryKeepsTheSelectedPoseAndShowsTheSource
        VisualizationFlowTests/testOutdoorGalleryKeepsTheSelectedPoseAndShowsTheSource
        VisualizationFlowTests/testWaterGalleryShowsTheDrowningSignsAndSource
        VisualizationFlowTests/testHomeGalleryKeepsTheSelectedPoseAndShowsTheSource
        VisualizationFlowTests/testSafetyGalleryKeepsTheSelectedWaterLevel)
    scenes=(VisualizationFlowTests)
    case "${TEST_PART:-all}" in
        all) tests=(-only-testing:LuchinaTests -only-testing:LuchinaUITests) ;;
        fast) tests=("${remaining[@]}" "${smoke[@]/#/-only-testing:LuchinaUITests/}") ;;
        unit) tests=("${remaining[@]}") ;;
        guide-search) tests=("${guideSearch[@]/#/-only-testing:LuchinaTests/}") ;;
        guide-withdrawals) tests=("${guideWithdrawals[@]/#/-only-testing:LuchinaTests/}") ;;
        guide-content) tests=("${guideContent[@]/#/-only-testing:LuchinaTests/}") ;;
        urgent) tests=("${urgent[@]/#/-only-testing:LuchinaUITests/}") ;;
        access) tests=(-only-testing:LuchinaUITests/AccessTests "${urgent[@]/#/-skip-testing:LuchinaUITests/}") ;;
        topics) tests=("${topics[@]/#/-only-testing:LuchinaUITests/}") ;;
        safety) tests=("${safety[@]/#/-only-testing:LuchinaUITests/}") ;;
        search) tests=(-only-testing:LuchinaUITests/SearchFlowTests
            "${topics[@]/#/-skip-testing:LuchinaUITests/}" "${safety[@]/#/-skip-testing:LuchinaUITests/}"
            "${communication[@]/#/-skip-testing:LuchinaUITests/}") ;;
        communication) tests=("${communication[@]/#/-only-testing:LuchinaUITests/}") ;;
        maps) tests=("${maps[@]/#/-only-testing:LuchinaUITests/}") ;;
        plan) tests=("${plan[@]/#/-only-testing:LuchinaUITests/}") ;;
        home) tests=("${home[@]/#/-only-testing:LuchinaUITests/}") ;;
        tools) tests=("${tools[@]/#/-only-testing:LuchinaUITests/}") ;;
        family) tests=("${family[@]/#/-only-testing:LuchinaUITests/}") ;;
        water) tests=("${water[@]/#/-only-testing:LuchinaUITests/}") ;;
        experience) tests=("${experience[@]/#/-only-testing:LuchinaUITests/}") ;;
        gallery) tests=("${gallery[@]/#/-only-testing:LuchinaUITests/}") ;;
        scenes) tests=("${scenes[@]/#/-only-testing:LuchinaUITests/}" "${gallery[@]/#/-skip-testing:LuchinaUITests/}") ;;
        flows) tests=(-only-testing:LuchinaUITests
            -skip-testing:LuchinaUITests/AccessTests -skip-testing:LuchinaUITests/SearchFlowTests
            "${maps[@]/#/-skip-testing:LuchinaUITests/}"
            "${home[@]/#/-skip-testing:LuchinaUITests/}" "${tools[@]/#/-skip-testing:LuchinaUITests/}"
            "${family[@]/#/-skip-testing:LuchinaUITests/}" "${water[@]/#/-skip-testing:LuchinaUITests/}"
            "${experience[@]/#/-skip-testing:LuchinaUITests/}"
            "${plan[@]/#/-skip-testing:LuchinaUITests/}" "${scenes[@]/#/-skip-testing:LuchinaUITests/}") ;;
        *) echo "Unknown TEST_PART: $TEST_PART" >&2; exit 64 ;;
    esac
    if [[ "$phase" == list ]]; then
        printf '%s\n' "${tests[@]}"
        exit 0
    fi
    destination="${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}"
    start=$(mktemp)
    code=0
    run "$destination" -parallel-testing-enabled NO "${tests[@]}" test-without-building || code=$?
    # shortcut: the virtual GPU of a CI machine can stall for seconds. macOS then stops SimMetalHost, the process that
    # draws for the simulator, and the app stops too. The app cannot prevent this. Only after such a crash, run the
    # interface tests that did not pass one more time. Remove this when the CI machines no longer stall.
    crashes=$(find "$HOME/Library/Logs/DiagnosticReports" -name 'SimMetalHost-*.ips' -newer "$start" 2>/dev/null || true)
    [[ $code != 0 && -n "${CI:-}" && -n "$crashes" && "${tests[*]}" != *:LuchinaTests* ]] || exit "$code"
    lost() {
        find .build/DerivedData/Logs/Test -maxdepth 1 -name '*.xcresult' -newer "$start" -print0 |
            xargs -0 -n 1 xcrun xcresulttool get test-results tests --path |
            jq -r '.. | objects | select(.nodeType == "Test Case" and (.result | IN("Passed", "Skipped", "Expected Failure")))
                | .nodeIdentifierURL' | ./scripts/lost-tests.py "${tests[@]}"
    }
    missing=$(lost)
    [[ -n "$missing" ]] || exit "$code"
    echo "::warning::The simulator lost its GPU process. These tests run again: ${missing//$'\n'/, }"
    # The processes of the simulator keep their lost connection to the GPU and crash later.
    xcrun simctl shutdown "${destination##*id=}" || true
    xcrun simctl bootstatus "${destination##*id=}" -b
    again=()
    while IFS= read -r test; do again+=("-only-testing:$test"); done <<< "$missing"
    run "$destination" -parallel-testing-enabled NO "${again[@]}" test-without-building
    missing=$(lost)
    [[ -z "$missing" ]] || { echo "These tests have no result: $missing" >&2; exit 1; }
fi
