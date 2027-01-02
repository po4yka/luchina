"""Check the Georgian corpus and its mechanical translation checks without model downloads."""

import json
from pathlib import Path
import runpy
import unittest


tool = runpy.run_path(str(Path(__file__).resolve().parents[1] / "evaluate-translators.py"))
cases = json.loads(tool["CASES"].read_text())
by_id = {case["id"]: case for case in cases}


class TranslatorEvaluationTests(unittest.TestCase):
    def test_reference_and_denominators(self):
        self.assertEqual(len(by_id), len(cases))
        for language in ["en", "ru"]:
            rows = [{"checks": tool["checks"](case, language, case[language])} for case in cases]
            self.assertEqual(tool["scores"](rows), {
                "numbers": [9, 9], "no_extra": [9, 9], "times": [3, 3], "polarity": [6, 6], "place": [6, 6],
            })

    def test_time_and_place_are_separate(self):
        checks = tool["checks"](by_id["arrival"], "en", "The train arrives in Batumi at 2145.")
        self.assertEqual(checks, {"numbers": False, "times": False, "place": True})
        checks = tool["checks"](by_id["arrival"], "en", "The train arrives in Batuming at 21:45.")
        self.assertEqual(checks, {"numbers": True, "times": True, "place": False})

    def test_invented_and_reordered_numbers(self):
        self.assertFalse(tool["checks"](by_id["lift"], "ru", "Используйте лифт 3.")["no_extra"])
        self.assertFalse(tool["checks"](by_id["gate-change"], "ru", "Рейс 207, выход 6, а не 8.")["numbers"])

    def test_negative_and_positive_controls(self):
        self.assertFalse(tool["checks"](by_id["no-entry"], "en", "Enter the building.")["polarity"])
        self.assertFalse(tool["checks"](by_id["entry"], "ru", "Не входите в здание.")["polarity"])
        self.assertTrue(tool["checks"](by_id["no-lift"], "en", "Don’t use the lift.")["polarity"])
