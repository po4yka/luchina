"""Check every bundled guide. Also check that the verifier rejects wrong data."""

import copy
import io
import runpy
import unittest
from contextlib import redirect_stdout
from pathlib import Path

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-guides.py"))
GUIDES = verifier["RESOURCES"] / "Guides"


class GuideTests(unittest.TestCase):
    def setUp(self):
        self.guide = verifier["load"](GUIDES / "burns.json")
        self.guide["review"] = {"checks": [self.check(vendor) for vendor in ("A", "B")], "decision": None}

    def check(self, vendor):
        return {"vendor": vendor, "model": "test", "version": self.guide["version"], "date": "2026-12-26",
                "content": verifier["digest"](self.guide), "findings": [{"text": "Test", "resolution": "Fixed"}]}

    def approve(self):
        self.guide["review"]["decision"] = {"result": "approved", "by": "owner", "date": "2026-12-26",
                                            "version": self.guide["version"], "content": verifier["digest"](self.guide)}

    def reject(self, message, change):
        guide = copy.deepcopy(self.guide)
        change(guide)
        with self.assertRaisesRegex(ValueError, message):
            verifier["check_guide"](guide, "burns")

    def test_bundled_guides(self):
        with redirect_stdout(io.StringIO()):
            verifier["main"]()

    def test_approval_is_a_data_change(self):
        self.assertFalse(verifier["check_guide"](self.guide, "burns"))
        self.approve()
        self.assertTrue(verifier["check_guide"](self.guide, "burns"))

    def test_approval_needs_the_same_content_and_a_complete_review(self):
        self.approve()
        self.reject("changed after the decision", lambda guide: guide.update(symbol="flame"))
        self.reject("changed after the decision", lambda guide: guide.update(version=2) or [
            check.update(version=2) for check in guide["review"]["checks"]])
        self.reject("two vendors", lambda guide: guide["review"]["checks"].pop())
        self.reject("open finding", lambda guide: guide["review"]["checks"][0]["findings"][0].update(resolution=None))
        self.reject("invalid decision", lambda guide: guide["review"]["decision"].update(by="model"))

    def test_numbers_come_from_the_quoted_source(self):
        self.reject("outside the value table", lambda guide: guide["steps"][0]["text"].update(en="Cool for 20 minutes."))
        self.reject("not in the quote", lambda guide: guide["values"]["cooling"].update(amount=10))
        self.reject("different values", lambda guide: guide["steps"][0]["text"].update(ru="Охлаждайте."))
        self.reject("unused values", lambda guide: guide["steps"].pop())

    def test_required_fields(self):
        self.reject("source passage", lambda guide: guide["steps"][0].pop("support"))
        self.reject("HTTPS", lambda guide: guide["sources"]["nhs"].update(url="http://www.nhs.uk/"))
        self.reject("missing or unknown language", lambda guide: guide["title"].pop("ru"))
        self.reject("reviewed format", lambda guide: guide.update(medical=False))
        self.reject("wrong timer", lambda guide: guide["steps"][0].update(timer="child"))
        self.reject("missing or unknown fields", lambda guide: guide.pop("license"))

    def test_withdrawals_need_a_reason(self):
        with self.assertRaisesRegex(ValueError, "Incomplete withdrawal"):
            verifier["check_withdrawals"]({"format": 1, "withdrawn": [
                {"id": "burns", "versions": [1], "date": "2026-12-26", "reason": ""}]})
