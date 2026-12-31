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
        # No filter can split or omit a unit suite. Treat the complete unit target as one item.
        self.tests = {"LuchinaTests", *interface_tests()}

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
        self.assertEqual(self.selected("fast"), {
            "LuchinaTests",
            "LuchinaUITests/AccessTests/testUrgentBeforeSetup",
            "LuchinaUITests/AccessTests/testLockedSuppliesAndUrgentAccess",
            "LuchinaUITests/InventoryFlowTests/testInventoryPurchaseAndReopen",
            "LuchinaUITests/InventoryFlowTests/testLightLocksTheOpenPlan",
            "LuchinaUITests/ConnectivityFlowTests/testNetworkCheckStartsWithATapAndKeepsTheReport",
        })

    def test_full_matrix_runs_each_test_once(self):
        workflow = (root / ".github/workflows/check.yml").read_text()
        fast, full = re.findall(r"parts='(\[.*?\])'", workflow)
        self.assertEqual(json.loads(fast), ["fast"])
        self.assertCountEqual(
            [test for part in json.loads(full) for test in self.selected(part)], self.tests
        )


if __name__ == "__main__":
    unittest.main()
