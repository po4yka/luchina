import re
import unittest
from pathlib import Path

root = Path(__file__).resolve().parents[2]


class CheckAppTests(unittest.TestCase):
    def test_selected_interface_tests_exist(self):
        """xcodebuild ignores an unknown test name, so a renamed test would leave the fast part without a message."""
        known = set()
        for path in (root / "LuchinaUITests").glob("*.swift"):
            for name, body in re.findall(r"class (\w+): \w+ \{(.*?)(?=^(?:final )?class |\Z)", path.read_text(), re.S | re.M):
                known |= {name} | {f"{name}/{test}" for test in re.findall(r"func (test\w+)\(", body)}
        script = (root / "scripts/check-app.sh").read_text()
        lists = dict(re.findall(r"^    (smoke|access|maps|plan)=\((.*?)\)", script, re.S | re.M))
        self.assertEqual(lists.keys(), {"smoke", "access", "maps", "plan"})
        for part, names in lists.items():
            self.assertEqual(set(names.split()) - known, set(), part)


if __name__ == "__main__":
    unittest.main()
