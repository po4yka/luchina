"""Keep every visual design tied to the source that the reviewer saw."""

from pathlib import Path
import runpy
import unittest

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-guide-scenes.py"))


class GuideSceneTests(unittest.TestCase):
    def setUp(self):
        self.groups, self.active = verifier["read"]()

    def check(self):
        return verifier["check"](self.groups, self.active)

    def test_all_bundled_steps(self):
        counts, families = self.check()
        files = (verifier["RESOURCES"] / "Guides").glob("*.json")
        steps = sum(len(verifier["load"](file)["steps"]) for file in files)
        self.assertEqual(sum(families.values()), steps)
        self.assertEqual(sum(counts[group, "active"] for group in self.groups),
                         sum(len(guide["steps"]) for guide in self.active.values()))

    def test_missing_guide(self):
        del self.groups["plan"]["meeting-point"]
        with self.assertRaisesRegex(ValueError, "Missing designs"):
            self.check()

    def test_extra_step(self):
        steps = self.groups["plan"]["share-status"]["steps"]
        steps.append(steps[-1])
        with self.assertRaisesRegex(ValueError, "incomplete design"):
            self.check()

    def test_missing_viewer_test(self):
        self.groups["plan"]["meeting-point"]["steps"][1].pop()
        with self.assertRaisesRegex(ValueError, "meeting-point/2: missing design or viewer test"):
            self.check()

    def test_stale_content_in_either_record(self):
        for label in ("active", "design"):
            with self.subTest(label=label):
                groups, active = verifier["read"]()
                record = active if label == "active" else groups["plan"]
                record["share-status"]["content"] = record["meeting-point"]["content"]
                with self.assertRaisesRegex(ValueError, f"stale {label}"):
                    verifier["check"](groups, active)

    def test_a_plan_cannot_enable_a_hidden_guide(self):
        self.active["go-bag"] = self.groups["plan"]["go-bag"]
        with self.assertRaisesRegex(ValueError, "Only bundled app guides"):
            self.check()

    def test_a_text_decision_never_enables_a_model(self):
        self.groups["plan"]["share-status"]["steps"][2][2] = "Text first. Delivery is unknown."
        with self.assertRaisesRegex(ValueError, "share-status/3: a text decision"):
            self.check()
