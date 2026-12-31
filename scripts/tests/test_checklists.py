"""Check the bundled checklists. Also check that the verifier rejects wrong data."""

import copy
import io
import json
import runpy
import unittest
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
verifier = runpy.run_path(str(ROOT / "scripts" / "verify-checklists.py"))


class ChecklistTests(unittest.TestCase):
    def setUp(self):
        self.guides = {"bag": {"version": 1, "steps": [{"text": {"en": "Pack water.", "ru": "Возьмите воду."}}]}}
        basis = [{"guide": "bag", "step": 1, "code": verifier["step_code"](self.guides["bag"]["steps"][0])}]
        text = {"en": "Water", "ru": "Вода"}
        self.document = {"format": 1, "lists": [{"id": "go", "kind": "pack", "symbol": "bag", "title": text, "note": {"text": text, "basis": basis},
                                                 "groups": [{"title": text, "items": [{"id": "water", "text": text, "basis": basis}]}]}]}

    def rejects(self, change, withdrawn=frozenset()):
        document = copy.deepcopy(self.document)
        change(document["lists"][0])
        with self.assertRaises(ValueError):
            verifier["check_lists"](document, self.guides, withdrawn)

    def test_bundled_checklists(self):
        with redirect_stdout(io.StringIO()):
            verifier["main"]()

    def test_rejects_wrong_lists(self):
        verifier["check_lists"](self.document, self.guides)
        item = lambda d: d["groups"][0]["items"][0]
        self.rejects(lambda d: item(d)["text"].pop("ru"))
        self.rejects(lambda d: item(d)["text"].update(en="3 bottles"))
        self.rejects(lambda d: item(d)["basis"].clear())
        self.rejects(lambda d: item(d)["basis"][0].update(step=2))
        self.rejects(lambda d: d["groups"][0]["items"].append(item(d)))
        self.rejects(lambda d: item(d).update(buy=[{"group": "water", "text": item(d)["text"]}]))
        self.rejects(lambda d: d.update(kind="later"))
        self.rejects(lambda d: None, {("bag", 1)})

    def test_a_changed_guide_step_needs_a_new_check(self):
        self.guides["bag"]["steps"][0]["text"]["en"] = "Pack juice."
        self.rejects(lambda d: None)

    def test_the_review_needs_two_vendors_and_the_current_text(self):
        data = b"text"
        checks = [{"vendor": vendor, "model": "M", "date": "2026-12-31", "content": "old", "findings": [{"text": "a", "resolution": "b"}]}
                  for vendor in ("Anthropic", "OpenAI")]
        review = {"content": verifier["hashlib"].sha256(data).hexdigest()[:16], "checks": checks}
        verifier["check_review"](review, data)
        for change in (lambda r: r.update(content="old"), lambda r: r["checks"].pop(), lambda r: r["checks"][0]["findings"][0].update(resolution=" ")):
            wrong = json.loads(json.dumps(review))
            change(wrong)
            with self.assertRaises(ValueError):
                verifier["check_review"](wrong, data)


if __name__ == "__main__":
    unittest.main()
