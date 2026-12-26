"""Check that public tools cannot read the private plan."""

import re
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[2] / "Luchina" / "Features" / "Tools"
APP = TOOLS.parents[1]
PRIVATE = re.compile(r"\b(household|Household|Vault|EncryptedPlan)\b")
TEXT = re.compile(r'"[^"]*"')


def code(source: str) -> str:
    """Remove plain text. Keep lines whose strings can contain code or continue on another line."""
    return "\n".join(
        line if "\\" in line or '"""' in line else TEXT.sub('""', line)
        for line in source.splitlines()
    )


class ToolBoundaryTests(unittest.TestCase):
    def test_tools_do_not_read_the_plan(self):
        files = list(TOOLS.rglob("*.swift"))
        self.assertTrue(files)
        for path in files:
            self.assertNotRegex(code(path.read_text(encoding="utf-8")), PRIVATE, path.name)

    def test_one_type_changes_auto_lock(self):
        # Another write could turn on Auto-Lock while the CPR rhythm runs.
        writers = [path.name for path in APP.rglob("*.swift")
                   if "isIdleTimerDisabled" in path.read_text(encoding="utf-8")]
        self.assertEqual(writers, ["Components.swift"])

    def test_only_plain_text_can_name_the_household(self):
        self.assertNotRegex(code('english: "Use household wipes.",'), PRIVATE)
        for line in (
            'Text("Plan", session.household.name)',
            'Text("\\(session.household.name)")',
            'Text(#"\\#(session.household.name)"#)',
            'let text = "a" + household.name + "b"',
            'let text = """ + household.name + """',
            'let plan: Household? = nil // "plan"',
        ):
            self.assertRegex(code(line), PRIVATE, line)
