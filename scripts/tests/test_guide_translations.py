"""Check that the translation check accepts a complete translation and rejects wrong data."""

import copy
import re
import runpy
import unittest
from pathlib import Path

tool = runpy.run_path(str(Path(__file__).resolve().parents[1] / "guide-translations.py"))


class GuideTranslationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.items = tool["sources"]()

    def translate(self, name):
        item = self.items[name]
        text = {path: re.sub("“([^”]+)”", "„\\1“", english) + " ä" for path, english, _ in item["text"]}
        return {"source": item["source"], "text": text, "phrases": list(item["phrases"])}

    def check(self, name, translation):
        titles = {text: text for item in self.items.values() for path, text, _ in item["text"] if path == "/title"}
        tool["check"]("de", name, self.items[name], translation, titles)

    def test_a_complete_translation_is_correct(self):
        for name in self.items:
            with self.subTest(name=name):
                self.check(name, self.translate(name))

    def test_every_language_is_complete(self):
        for language in tool["LANGUAGES"]:
            with self.subTest(language=language):
                self.assertEqual(tool["check_language"](language), [])

    def test_wrong_data_is_rejected(self):
        named = next((name, path) for name, item in self.items.items() for path, english, _ in item["text"]
                     if any(f"“{other}”" in english for source in self.items.values()
                            for key, other, _ in source["text"] if key == "/title"))
        valued = next((name, path) for name, item in self.items.items() for path, english, _ in item["text"] if "{" in english)
        for message, (name, path), value in (
            ("different numbers", ("burns", "/title"), "5 ä"), ("another script", ("burns", "/title"), "Ожоги"),
            ("empty", ("burns", "/title"), " "), ("must name the card", named, None), ("different values", valued, "ä"),
        ):
            translation = copy.deepcopy(self.translate(name))
            translation["text"][path] = translation["text"][path].replace("„", "").replace("“", "") if value is None else value
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                self.check(name, translation)
        for message, change in (("current English", {"source": "old"}), ("missing or unknown texts", {"text": {}}),
                                ("search phrases", {"phrases": []})):
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                self.check("burns", self.translate("burns") | change)


if __name__ == "__main__":
    unittest.main()
