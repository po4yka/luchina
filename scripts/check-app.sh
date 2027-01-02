#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
phase="${1:-all}"
run() {
    xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination "$1" \
        -derivedDataPath .build/DerivedData "${@:2}"
}
case "$phase" in all | build | test | list) ;; *) echo "Use build, test, list or no argument" >&2; exit 64 ;; esac
if [[ "$phase" == build || "$phase" == all ]]; then
    [[ -n "${CORE_IS_CACHED:-}" ]] || ./scripts/build-core.sh
    xcodegen generate
    run 'generic/platform=iOS Simulator' ARCHS=arm64 build-for-testing
fi
if [[ "$phase" != build ]]; then
    guideSearch=(GuideSearchTests)
    guideWithdrawals=(GuideWithdrawalTests RegionalCoverageTests)
    guideContent=(AnswerFinderTests GuideTranslationTests GuideTopicsTests FireGuideTests WeatherGuideTests)
    separate=("${guideSearch[@]}" "${guideWithdrawals[@]}" "${guideContent[@]}")
    remaining=(-only-testing:LuchinaTests "${separate[@]/#/-skip-testing:LuchinaTests/}")
    smoke=(AccessTests/testUrgentBeforeSetup AccessTests/testLockedSuppliesAndUrgentAccess
        InventoryFlowTests/testInventoryPurchaseAndReopen InventoryFlowTests/testLightLocksTheOpenPlan
        ConnectivityFlowTests/testNetworkCheckStartsWithATapAndKeepsTheReport
        CameraTranslationFlowTests/testGeorgianSign)
    urgent=(AccessTests/testWeatherFromLockedScreen AccessTests/testDisasterShortcutsWhileLocked
        AccessTests/testUrgentBeforeSetup AccessTests/testUrgentGuides AccessTests/testInstructionsFitInLandscape)
    topics=(SearchFlowTests/testTopicLabelsInAllInterfaceLanguages SearchFlowTests/testOutdoorTopicsFromUrgentAccess
        SearchFlowTests/testWaterTopicInAllInterfaceLanguages)
    safety=(SearchFlowTests/testDigitalBrowserWithLargeText SearchFlowTests/testFirstAidInAllLanguages
        SearchFlowTests/testPersonalSafetyRoutes)
    communication=(SearchFlowTests/testCommunicationLogFromUrgentAccess)
    emergency=(SearchFlowTests/testOfflineCommunicationFromUrgentAccess
        SearchFlowTests/testEvacuationLinksWithLockedPlan SearchFlowTests/testGasLeakShowsOneWarningAndTheExitWithLargeText
        SearchFlowTests/testFoodSearchAndRelatedEmergencyGuide SearchFlowTests/testInjuryStepsAndRelatedGuides
        SearchFlowTests/testFirstAidBranches SearchFlowTests/testQuickCloseSurvivesAFirstAidLink)
    library=(BookFlowTests PackageFlowTests)
    maps=(MapFlowTests ConnectivityFlowTests DiscreetFlowTests)
    plan=(InventoryFlowTests ExchangeFlowTests RecoveryFlowTests)
    home=(HomePlanFlowTests ChecklistFlowTests BelongingsFlowTests)
    family=(FamilyFlowTests)
    tools=(SupplyFlowTests NoticeFlowTests CameraTranslationFlowTests QuakeFlowTests DepartureFlowTests
        CalculatorFlowTests AlertFlowTests)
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
        emergency) tests=("${emergency[@]/#/-only-testing:LuchinaUITests/}") ;;
        library) tests=("${library[@]/#/-only-testing:LuchinaUITests/}") ;;
        search) tests=(-only-testing:LuchinaUITests/SearchFlowTests
            "${topics[@]/#/-skip-testing:LuchinaUITests/}" "${safety[@]/#/-skip-testing:LuchinaUITests/}"
            "${communication[@]/#/-skip-testing:LuchinaUITests/}" "${emergency[@]/#/-skip-testing:LuchinaUITests/}") ;;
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
            "${library[@]/#/-skip-testing:LuchinaUITests/}" "${maps[@]/#/-skip-testing:LuchinaUITests/}"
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
    if [[ -z "${CI:-}" || "${tests[*]}" != *-only-testing:LuchinaUITests* ]]; then
        run "$destination" -parallel-testing-enabled NO "${tests[@]}" test-without-building
        exit 0
    fi
    logs=.build/DerivedData/Logs/Test
    mkdir -p "$logs"
    start=$(mktemp "$logs/run.XXXXXXXX")
    bundle="$start.xcresult"
    code=0
    run "$destination" -resultBundlePath "$bundle" -parallel-testing-enabled NO "${tests[@]}" test-without-building || code=$?
    if (( code != 0 )); then
        device="${destination##*id=}"
        if [[ "$device" != "$destination" && -d "$HOME/Library/Logs/DiagnosticReports" ]]; then
            find "$HOME/Library/Logs/DiagnosticReports" -name 'SimMetalHost-*.ips' -newer "$start" \
                -exec grep -Fl -- "$device" {} + | while read -r report; do
                    echo "::warning::SimMetalHost stopped on $device during ${TEST_PART:-all}. See ${report##*/}"
                done || true
        fi
        exit "$code"
    fi
    missing=$(xcrun xcresulttool get test-results tests --path "$bundle" |
        jq -r '.. | objects | select(.nodeType == "Test Case" and .result == "Passed") | .nodeIdentifierURL' |
        ./scripts/lost-tests.py "${tests[@]}")
    [[ -z "$missing" ]] || { echo "These tests have no passing result: $missing" >&2; exit 1; }
fi
