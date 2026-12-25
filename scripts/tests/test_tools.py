"""Check that public tools cannot read the private plan."""

import re
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[2] / "Luchina" / "Features" / "Tools"
PRIVATE = re.compile(r"\b(household|Household|Vault|EncryptedPlan)\b")


class ToolBoundaryTests(unittest.TestCase):
    def test_tools_do_not_read_the_plan(self):
        files = list(TOOLS.rglob("*.swift"))
        self.assertTrue(files)
        for path in files:
            self.assertNotRegex(path.read_text(encoding="utf-8"), PRIVATE, path.name)
