"""Keep the informal form of address (du) in the German interface text."""

import json
from pathlib import Path
import re
import unittest


RESOURCES = Path(__file__).resolve().parents[2] / "Luchina/Resources"
PRONOUN = re.compile(r"\b(?:Sie|Ihnen|Ihr(?:e[mnrs]?)?)\b")
INITIAL = re.compile(r"(?:^|[.!?…:\n])\s*[„»«\"(]*$")
REVIEWED = {tuple(row) for row in json.loads(Path(__file__).with_name("german-third-person.json").read_text(encoding="utf-8"))}


def values(node):
    if "stringUnit" in node:
        yield node["stringUnit"]["value"]
    for child in node.values():
        if isinstance(child, dict):
            yield from values(child)


def needs_review(table, key, text):
    for match in PRONOUN.finditer(text):
        if not INITIAL.search(text[:match.start()]) or (table, key, text) not in REVIEWED:
            return True
    return False


class GermanAddressTests(unittest.TestCase):
    def test_unreviewed_address_at_any_position(self):
        for text in ["Öffnen Sie die Karte.", "Wenn Sie tippen", "Das ist Ihre Karte.", "Ist jemand bei Ihnen?",
                     "Tippen Sie auf %@. Prüfen Sie es.", "Sie können beginnen.", "Fertig! Ihre Karte ist bereit.",
                     "Warten? Ihnen bleibt Zeit.", "Ihr Plan", "Öffnen…\nIhren Code scannen", "2. Sie sind dran."]:
            self.assertTrue(needs_review("New", "Key", text), text)
        for text in ["Öffne sie.", "Lies ihre Antwort.", "Hilf ihnen."]:
            self.assertFalse(needs_review("New", "Key", text), text)

    def test_approval_is_specific_to_the_source_and_translation(self):
        for table, key, text in REVIEWED:
            self.assertFalse(needs_review(table, key, text), key)
            self.assertTrue(needs_review(table, "Another key", text), key)
            self.assertTrue(needs_review("Another table", key, text), key)
            self.assertTrue(needs_review(table, key, text + " Sie sind dran."), key)

    def test_catalogs_use_the_informal_address(self):
        contexts = {(path.stem, key, value) for path in RESOURCES.glob("*.xcstrings")
                    for key, entry in json.loads(path.read_text(encoding="utf-8"))["strings"].items()
                    for value in values(entry.get("localizations", {}).get("de", {})) if PRONOUN.search(value)}
        self.assertEqual({row for row in contexts if needs_review(*row)}, set(), "Use du in German text")
        self.assertEqual(contexts, REVIEWED)


if __name__ == "__main__":
    unittest.main()
