import json
import os
import re
import subprocess
import unittest
from pathlib import Path

root = Path(__file__).resolve().parents[2]


def interface_tests():
    for path in (root / "LuchinaUITests").glob("*.swift"):
        swift = path.read_text()
        types = r"(?:class|extension) (\w+)(?:: XCTestCase)? \{(.*?)^\}"
        found = []
        for name, body in re.findall(types, swift, re.S | re.M):
            for test in re.findall(r"func (test\w+)\(", body):
                found.append(test)
                yield f"LuchinaUITests/{name}/{test}"
        if found != re.findall(r"func (test\w+)\(", swift):
            raise ValueError(f"Cannot assign all test methods in {path}")


class CheckAppTests(unittest.TestCase):
    def setUp(self):
        # Only these whole suites can move out of the unit target. The target itself
        # represents all other tests, including new suites and top-level functions.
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
        self.tests = self.units | set(interface_tests())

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


if __name__ == "__main__":
    unittest.main()
