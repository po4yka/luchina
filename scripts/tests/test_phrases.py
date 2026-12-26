"""Check the phrasebook. Also check that the verifier rejects wrong data."""

import copy
import io
import runpy
import unittest
from contextlib import redirect_stdout
from pathlib import Path

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-phrases.py"))
IDS = ["help", "yes"]


class PhraseTests(unittest.TestCase):
    def setUp(self):
        self.data = {"format": 1, "language": "ka", "version": 1, "updated": "2026-12-26", "license": "GPL-3.0-or-later",
                     "phrases": {"help": "a", "yes": "b"}}
        self.record = {"content": "code", "review": None,
                       "backTranslation": {"vendor": "V", "model": "M", "date": "2026-12-26", "findings": []}}
        self.decision = {"result": "approved", "by": "human", "reviewer": "native speaker", "date": "2026-12-26", "content": "code"}

    def test_bundled_phrases(self):
        with redirect_stdout(io.StringIO()):
            verifier["main"]()

    def test_rejects_wrong_languages(self):
        verifier["check_language"]("ka", self.data, IDS)
        for change in (lambda d: d["phrases"].pop("yes"), lambda d: d["phrases"].update(yes=" "),
                       lambda d: d["phrases"].update(yes="a"), lambda d: d.update(language="ru")):
            data = copy.deepcopy(self.data)
            change(data)
            with self.assertRaises(ValueError):
                verifier["check_language"]("ka", data, IDS)

    def test_only_a_person_approves_the_current_content(self):
        check = verifier["check_review"]
        self.assertFalse(check("ka", self.record, "code", IDS))
        self.assertTrue(check("ka", {**self.record, "review": self.decision}, "code", IDS))
        self.assertFalse(check("ka", {**self.record, "review": {**self.decision, "result": "rejected"}}, "code", IDS))
        for field, value in (("by", "model"), ("reviewer", " "), ("content", "old"), ("result", "yes")):
            with self.assertRaises(ValueError):
                check("ka", {**self.record, "review": {**self.decision, field: value}}, "code", IDS)
        with self.assertRaises(ValueError):
            check("ka", self.record, "new", IDS)
        with self.assertRaises(ValueError):
            check("ka", {**self.record, "backTranslation": None}, "code", IDS)
