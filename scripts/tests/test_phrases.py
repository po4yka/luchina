"""Check the phrasebook. Also check that the verifier rejects wrong data."""

import copy
import io
import runpy
import unittest
from unittest.mock import patch
from contextlib import redirect_stdout
from pathlib import Path

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-phrases.py"))
IDS = ["help", "yes"]


class PhraseTests(unittest.TestCase):
    def setUp(self):
        self.data = {"format": 1, "language": "ka", "version": 1, "updated": "2026-12-26", "license": "GPL-3.0-or-later",
                     "phrases": {"help": "a", "yes": "b"}}
        checks = [{"vendor": vendor, "model": "M", "date": "2026-12-26", "content": "code", "findings": []} for vendor in ("Anthropic", "OpenAI")]
        self.record = {"content": "code", "checks": checks, "decision": None}
        self.decision = {"result": "approved", "by": "owner", "date": "2026-12-26", "content": "code"}

    def test_bundled_phrases(self):
        with redirect_stdout(io.StringIO()):
            verifier["main"]()

    def test_pending_travel_review_stops_approval(self):
        main = verifier["main"]
        with patch.dict(main.__globals__, {"check_travel": lambda ids: []}), redirect_stdout(io.StringIO()):
            with self.assertRaisesRegex(ValueError, "owner approval"):
                main(require_approval=True)

    def test_rejects_wrong_languages(self):
        verifier["check_language"]("ka", self.data, IDS)
        for change in (lambda d: d["phrases"].pop("yes"), lambda d: d["phrases"].update(yes=" "),
                       lambda d: d["phrases"].update(yes="a"), lambda d: d.update(language="ru")):
            data = copy.deepcopy(self.data)
            change(data)
            with self.assertRaises(ValueError):
                verifier["check_language"]("ka", data, IDS)

    def test_only_the_owner_approves_after_two_checks_of_the_current_content(self):
        check = verifier["check_review"]
        self.assertFalse(check("ka", self.record, "code", IDS))
        approved = {**self.record, "decision": self.decision}
        self.assertTrue(check("ka", approved, "code", IDS))
        for field, value in (("by", "model"), ("content", "old"), ("result", "yes")):
            with self.assertRaises(ValueError):
                check("ka", {**approved, "decision": {**self.decision, field: value}}, "code", IDS)
        first, second = self.record["checks"]
        finding = {"phrase": "help", "text": "t", "resolution": None}
        for checks in ([first], [first, first], [first, {**second, "content": "old"}], [first, {**second, "findings": [finding]}]):
            with self.assertRaises(ValueError):
                check("ka", {**approved, "checks": checks}, "code", IDS)
        with self.assertRaises(ValueError):
            check("ka", self.record, "new", IDS)
