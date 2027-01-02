import importlib.util
import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

root = Path(__file__).resolve().parents[2]


spec = importlib.util.spec_from_file_location("lost_tests", root / "scripts/lost-tests.py")
lost_tests = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lost_tests)


class CheckAppTests(unittest.TestCase):
    def setUp(self):
        suites = {
            "GuideSearchTests": "SearchTests.swift",
            "GuideWithdrawalTests": "SearchTests.swift",
            "GuideTranslationTests": "GuideTranslationTests.swift",
            "AnswerFinderTests": "AnswerTests.swift",
            "RegionalCoverageTests": "RegionalTests.swift",
            "GuideTopicsTests": "GuideTopicsTests.swift",
            "FireGuideTests": "GuideTests.swift",
            "WeatherGuideTests": "GuideTests.swift",
        }
        for name, file in suites.items():
            source = (root / "LuchinaTests" / file).read_text()
            self.assertRegex(source, rf"@Suite struct {name}\b")
        self.units = {"LuchinaTests", *(f"LuchinaTests/{name}" for name in suites)}
        self.tests = self.units | set(lost_tests.interface_tests())

    def selected(self, part):
        """Xcode ignores unknown names. Check the filters that the script sends to Xcode."""
        args = subprocess.check_output(
            [root / "scripts/check-app.sh", "list"], env={**os.environ, "TEST_PART": part}, text=True
        )
        include, exclude = set(), set()
        for line in args.splitlines():
            option, name = line.split(":", 1)
            matches = {test for test in self.tests if test == name or test.startswith(name + "/")}
            self.assertTrue(matches, (part, name))
            self.assertIn(option, {"-only-testing", "-skip-testing"})
            (include if option == "-only-testing" else exclude).update(matches)
        self.assertTrue(include - exclude, part)
        return include - exclude

    def test_selected_interface_tests_exist(self):
        self.assertEqual(self.selected("all"), self.tests)
        self.assertEqual(self.selected("unit"), {"LuchinaTests"})
        self.assertEqual(self.selected("guide-search"), {"LuchinaTests/GuideSearchTests"})
        self.assertEqual(self.selected("guide-withdrawals"), {
            "LuchinaTests/GuideWithdrawalTests", "LuchinaTests/RegionalCoverageTests",
        })
        self.assertEqual(self.selected("guide-content"), {
            "LuchinaTests/GuideTranslationTests", "LuchinaTests/AnswerFinderTests", "LuchinaTests/GuideTopicsTests",
            "LuchinaTests/FireGuideTests", "LuchinaTests/WeatherGuideTests",
        })
        self.assertEqual(self.selected("fast"), self.selected("unit") | {
            "LuchinaUITests/AccessTests/testUrgentBeforeSetup",
            "LuchinaUITests/AccessTests/testLockedSuppliesAndUrgentAccess",
            "LuchinaUITests/InventoryFlowTests/testInventoryPurchaseAndReopen",
            "LuchinaUITests/InventoryFlowTests/testLightLocksTheOpenPlan",
            "LuchinaUITests/ConnectivityFlowTests/testNetworkCheckStartsWithATapAndKeepsTheReport",
            "LuchinaUITests/CameraTranslationFlowTests/testGeorgianSign",
            "LuchinaUITests/CameraTranslationFlowTests/testLargeTextAndMissingCamera",
        })

    def test_both_matrices_run_each_required_test_once(self):
        workflow = (root / ".github/workflows/check.yml").read_text()
        fast, full = re.findall(r"parts='(\[.*?\])'", workflow)
        self.assertCountEqual(json.loads(fast), ["fast", "guide-search", "guide-withdrawals", "guide-content"])
        self.assertCountEqual(
            [test for part in json.loads(fast) for test in self.selected(part)],
            self.units | self.selected("fast"),
        )
        self.assertCountEqual(
            [test for part in json.loads(full) for test in self.selected(part)], self.tests
        )


XCODEBUILD = """#!/usr/bin/env python3
import json, os, sys, time
from pathlib import Path
home = Path(os.environ["HOME"])
calls = home / "calls.jsonl"
number = len(calls.read_text().splitlines()) if calls.exists() else 0
with calls.open("a") as file: file.write(json.dumps(sys.argv[1:]) + "\\n")
code, bad = json.loads(os.environ["RUNS"])[number]
later = time.time() + 5
if os.environ.get("NO_BUNDLE"): sys.exit(code)
bundle = Path(sys.argv[sys.argv.index("-resultBundlePath") + 1]) if "-resultBundlePath" in sys.argv else Path(f".build/DerivedData/Logs/Test/{number}.xcresult")
bundle.mkdir(parents=True)
tests = json.loads(os.environ["TESTS"]) if number == 0 else [a.split(":", 1)[1] for a in sys.argv if a.startswith("-only-testing:")]
cases = [{"nodeType": "Test Case", "result": "Passed", "nodeIdentifierURL": "test://com.apple.xcode/Luchina/" + test}
         for test in tests if test not in bad]
cases += [{"nodeType": "Test Case", "result": "Failed", "nodeIdentifierURL": "test://com.apple.xcode/Luchina/" + test} for test in bad[1:]]
(bundle / "tests.json").write_text(json.dumps({"testNodes": [{"nodeType": "UI test bundle", "children": cases}]}))
os.utime(bundle, (later, later))
if os.environ.get("CRASH"):
    report = home / "Library/Logs/DiagnosticReports/SimMetalHost-1.ips"
    report.parent.mkdir(parents=True, exist_ok=True)
    report.write_text(os.environ["CRASH"])
    os.utime(report, (later, later))
sys.exit(code)
"""
XCRUN = """#!/bin/bash
if [[ "$1" == xcresulttool ]]; then cat "${@: -1}/tests.json"; else echo "$*" >> "$HOME/simulator.log"; fi
"""


class LostGPUTests(unittest.TestCase):

    first = "LuchinaUITests/VisualizationFlowTests/testEachStepOpensItsOwnPausedModel"
    second = "LuchinaUITests/VisualizationFlowTests/testFirstAidModelBeforeSetup"

    def run_scenes(self, runs, part="scenes", **env):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        home = Path(folder.name)
        (home / "scripts").mkdir()
        for name in ("check-app.sh", "lost-tests.py"):
            shutil.copy(root / "scripts" / name, home / "scripts" / name)
        shutil.copytree(root / "LuchinaUITests", home / "LuchinaUITests")
        for name, text in (("xcodebuild", XCODEBUILD), ("xcrun", XCRUN)):
            tool = home / "bin" / name
            tool.parent.mkdir(exist_ok=True)
            tool.write_text(text)
            tool.chmod(0o755)
        filters = subprocess.check_output([root / "scripts/check-app.sh", "list"], env={**os.environ, "TEST_PART": part}, text=True)
        system = {key: value for key, value in os.environ.items() if key not in ("CI", "CRASH")}
        result = subprocess.run([home / "scripts/check-app.sh", "test"], capture_output=True, text=True, env={
            **system, "PATH": f"{home / 'bin'}:{os.environ['PATH']}", "HOME": str(home), "TEST_PART": part, "RUNS": json.dumps(runs),
            "TESTS": json.dumps(lost_tests.lost_tests(filters.splitlines(), [])), "DESTINATION": "platform=iOS Simulator,id=TEST-ID", **env,
        })
        calls = [[a for a in json.loads(line) if a.startswith(("-only", "-skip"))] for line in (home / "calls.jsonl").read_text().splitlines()]
        log = home / "simulator.log"
        return result, calls, log.read_text().splitlines() if log.exists() else []

    def test_a_crash_cannot_hide_a_failure_or_a_missing_result(self):
        for code in [65, 0]:
            for missing in [[self.first], [self.first, self.second]]:
                with self.subTest(code=code, missing=missing):
                    result, calls, simulator = self.run_scenes([[code, missing], [0, []]], CI="true", CRASH="1")
                    self.assertNotEqual(result.returncode, 0)
                    self.assertEqual((len(calls), simulator), (1, []))
                    if code:
                        self.assertEqual(result.returncode, code)
                    else:
                        for test in missing:
                            self.assertIn(test, result.stderr)

    def test_missing_bundle_cannot_pass(self):
        result, calls, simulator = self.run_scenes([[0, []]], CI="true", NO_BUNDLE="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((len(calls), simulator), (1, []))

    def test_only_a_report_for_this_device_is_diagnostic(self):
        for device in ["TEST-ID", "OTHER-ID"]:
            result, calls, _ = self.run_scenes([[65, [self.first]]], CI="true", CRASH=device)
            self.assertEqual((result.returncode, len(calls)), (65, 1))
            self.assertEqual("SimMetalHost stopped" in result.stdout, device == "TEST-ID")

    def test_other_failures_do_not_run_again(self):
        for name, part, env in (
            ("no crash report", "scenes", {"CI": "true"}),
            ("not in CI", "scenes", {"CRASH": "1"}),
            ("unit tests", "fast", {"CI": "true", "CRASH": "1"}),
        ):
            with self.subTest(name):
                result, calls, simulator = self.run_scenes([[65, [self.first]]], part, **env)
                self.assertEqual((result.returncode, len(calls), simulator), (65, 1, []))

    def test_a_pass_needs_no_second_run(self):
        result, calls, _ = self.run_scenes([[0, []]], CI="true", CRASH="1")
        self.assertEqual((result.returncode, len(calls)), (0, 1), result.stderr)


if __name__ == "__main__":
    unittest.main()
