"""Keep the informal form of address (du) in the German interface text."""

import json
from pathlib import Path
import re
import unittest


RESOURCES = Path(__file__).resolve().parents[2] / "Luchina/Resources"
# Inside a sentence, a capital Sie, Ihnen or Ihr is always the formal address.
# shortcut: at the start of a sentence they can also mean "she", "they" or "their", so a person must read those.
FORMAL = re.compile(r"(?<=[\w,)“%@] )(?:Sie|Ihnen|Ihr(?:e[mnrs]?)?)\b")
# A change of the Guides table changes the content code of every guide and withdraws its approval.
# Change these two strings together with the next review of all guides.
WAITING = {("Guides", "Try another word."), ("Guides", "No sound. Follow the visible beat.")}


def values(node):
    if "stringUnit" in node:
        yield node["stringUnit"]["value"]
    for child in node.values():
        if isinstance(child, dict):
            yield from values(child)


class GermanAddressTests(unittest.TestCase):
    def test_pattern_separates_the_address_from_other_pronouns(self):
        for text in ["Öffnen Sie die Karte.", "Wenn Sie tippen", "Das ist Ihre Karte.", "Ist jemand bei Ihnen?",
                     "Tippen Sie auf %@. Prüfen Sie es."]:
            self.assertRegex(text, FORMAL)
        for text in ["Sie enthält einen Fehler.", "Die Karte ist alt. Sie kann falsch sein.", "Öffne sie.",
                     "2. Sie prüft die Namen.", "Ihre Angaben können alt sein."]:
            self.assertNotRegex(text, FORMAL)

    def test_catalogs_use_the_informal_address(self):
        formal = {(path.stem, key) for path in RESOURCES.glob("*.xcstrings")
                  for key, entry in json.loads(path.read_text(encoding="utf-8"))["strings"].items()
                  for value in values(entry.get("localizations", {}).get("de", {})) if FORMAL.search(value)}
        self.assertEqual(formal, WAITING, "Use du in German text")


if __name__ == "__main__":
    unittest.main()
