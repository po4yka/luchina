"""Protect each available guide scene across two revisions, including a change of source."""

from contextlib import redirect_stdout
import io
import json
from pathlib import Path
import runpy
import shutil
import tempfile
import unittest
from unittest import mock


verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-guide-scenes.py"))
resources = verifier["RESOURCES"]
coverage = verifier["coverage"]


class SceneCoverageTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / "Guides").mkdir()
        for name in ["GuideScenes.json", "Guides.xcstrings", "DiscreetGuides.xcstrings",
                     "Guides/meeting-point.json", "Guides/share-status.json", "Guides/after-assault.json"]:
            shutil.copyfile(resources / name, self.root / name)
        self.write("GuideWithdrawals.json", {"format": 1, "withdrawn": []})
        self.study = verifier["load"](resources / "StudySources.json")["paperBag"]
        self.before = coverage(self.root, {"paperBag": self.study})
        self.output = io.StringIO()

    def write(self, name, data):
        (self.root / name).write_text(json.dumps(data), encoding="utf-8")

    def report(self, after, before=None):
        with redirect_stdout(self.output):
            verifier["compare"](self.before if before is None else before, after)
        return self.output.getvalue()

    def test_another_model_cannot_replace_a_lost_one(self):
        after = coverage(self.root, {"secondModel": self.study})
        with self.assertRaisesRegex(SystemExit, "Lost 1"):
            self.report(after)
        report = self.output.getvalue()
        self.assertIn("| Study | 1 | 1 | 0 |", report)
        self.assertIn("`paperBag` (removed)", report)
        self.assertIn("`secondModel` (available)", report)

    def test_a_split_preserves_the_same_debug_study_only_at_the_reviewed_destination(self):
        old = ("Study", "fell-through-ice", "iceLip")
        new = ("Study", "ice-self-rescue", "iceLip")
        before = {old: (7, "available")}
        after = {new: (2, "available")}
        report = self.report(after, before)
        self.assertIn("Transferred (1)", report)
        self.assertIn("`fell-through-ice/7` → `ice-self-rescue/2` · `iceLip`", report)
        self.assertNotIn("New (", report)
        for invalid in [{}, {new: (1, "available")}, {new: (2, "source changed")},
                        {("Study", "other", "iceLip"): (2, "available")},
                        {("Study", "ice-self-rescue", "iceRoll"): (2, "available")},
                        {("Public", "ice-self-rescue", "iceLip"): (2, "available")}]:
            with self.subTest(invalid=invalid), self.assertRaisesRegex(SystemExit, "Lost 1"):
                self.report(invalid, before)
        for invalid in [{old: (8, "available")}, before | after]:
            with self.subTest(invalid=invalid), self.assertRaisesRegex(SystemExit, "Lost 1"):
                self.report(after, invalid)

    def test_a_detailed_scene_replaces_a_schematic_one_only_with_a_record_at_the_same_step(self):
        old = ("Study", "cpr-child", "breathingSeal")
        child, infant = ("Study", "cpr-child", "childBreaths"), ("Study", "cpr-child", "infantBreaths")
        before = {old: (5, "available")}
        after = {child: (5, "available"), infant: (5, "available")}
        report = self.report(after, before)
        self.assertIn("Replaced (1)", report)
        self.assertIn("`cpr-child/5` · `breathingSeal` → `childBreaths`, `infantBreaths`", report)
        for invalid in [{}, {child: (5, "available")}, after | {infant: (6, "available")}, after | {infant: (5, "source changed")},
                        {child: (5, "available"), ("Study", "cpr-child", "infantDepth"): (5, "available")}]:
            with self.subTest(invalid=invalid), self.assertRaisesRegex(SystemExit, "Lost 1"):
                self.report(invalid, before)
        for invalid in [{old: (6, "available")}, before | {child: (5, "available")}]:
            with self.subTest(invalid=invalid), self.assertRaisesRegex(SystemExit, "Lost 1"):
                self.report(after, invalid)

    def test_incorrect_step_version_and_content_are_hidden(self):
        for change in [{"step": 0}, {"step": 999}, {"version": -1}, {"content": "old"}]:
            with self.subTest(change=change):
                after = coverage(self.root, {"paperBag": self.study | change})
                with self.assertRaisesRegex(SystemExit, "Lost 1"):
                    self.report(after)

    def test_a_discreet_catalog_change_hides_only_the_affected_study(self):
        catalog = verifier["load"](self.root / "DiscreetGuides.xcstrings")
        first = next(iter(catalog["strings"].values()))
        first["localizations"]["ru"]["stringUnit"]["value"] += "!"
        self.write("DiscreetGuides.xcstrings", catalog)
        after = coverage(self.root, {"paperBag": self.study})
        with self.assertRaisesRegex(SystemExit, "Lost 1"):
            self.report(after)
        self.assertIn("| Public | 6 | 6 | 0 |", self.output.getvalue())
        self.assertIn("`paperBag` (source changed)", self.output.getvalue())

    def test_already_hidden_and_restored_are_not_losses(self):
        old = coverage(self.root, {"paperBag": self.study | {"content": "old"}})
        self.assertIn("Hidden (1)", self.report(old, old))
        self.assertIn("Restored (1)", self.report(self.before, old))

    def test_an_old_step_cannot_advertise_a_hidden_scene(self):
        boards, studies = verifier["read_people"]()
        studies["paperBag"]["content"] = "old"
        with (mock.patch.dict(verifier["main"].__globals__, read_people=lambda: (boards, studies)),
              mock.patch("sys.argv", ["verify-guide-scenes.py", "after-assault"]), redirect_stdout(self.output)):
            verifier["main"]()
        self.assertNotIn("gallery study: paperBag", self.output.getvalue())
        self.assertIn("paperBag", self.output.getvalue())

    def test_only_a_withdrawal_of_the_bundled_version_exempts_a_loss(self):
        record = {"id": "after-assault", "versions": [self.study["version"]],
                  "reason": "Check the text", "date": "2026-12-29"}
        self.write("GuideWithdrawals.json", {"format": 1, "withdrawn": [record]})
        self.assertIn("Withdrawn (1)", self.report(coverage(self.root, {"paperBag": self.study})))
        record["versions"] = [self.study["version"] + 1]
        self.write("GuideWithdrawals.json", {"format": 1, "withdrawn": [record]})
        with self.assertRaisesRegex(SystemExit, "Lost 1"):
            self.report(coverage(self.root, {"paperBag": self.study | {"content": "old"}}))

    def test_an_invalid_public_sequence_hides_all_its_steps(self):
        sequences = verifier["load"](self.root / "GuideScenes.json")
        sequences["share-status"]["steps"][0] = "paperBag"
        self.write("GuideScenes.json", sequences)
        with self.assertRaisesRegex(SystemExit, "Lost 3"):
            self.report(coverage(self.root, {"paperBag": self.study}))
        self.assertIn("| Public | 6 | 3 | 3 |", self.output.getvalue())
        self.assertIn("| Study | 1 | 1 | 0 |", self.output.getvalue())
