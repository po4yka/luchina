"""Check that publication fails if the bundled emergency data drift."""

import runpy
import unittest
from pathlib import Path

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-regions.py"))


class RegionalDataTests(unittest.TestCase):
    def setUp(self):
        self.catalog = verifier["load"]("Regions.json")

    def reject(self, message):
        with self.assertRaisesRegex(ValueError, message):
            verifier["check_regions"](self.catalog)

    def test_no_implicit_worldwide_number(self):
        self.catalog["profiles"]["world"]["contacts"] = [{"number": "112"}]
        self.reject("Worldwide")

    def test_group_changes_need_review(self):
        self.catalog["countries"]["DE"] = "world"
        self.reject("country mapping")

    def test_contact_service_mismatch(self):
        contacts = self.catalog["profiles"]["TM"]["contacts"]
        contacts[0]["service"], contacts[1]["service"] = contacts[1]["service"], contacts[0]["service"]
        self.reject("service or number")

    def test_translation_must_match_the_number(self):
        self.catalog["profiles"]["eu"]["instructions"]["ru"][0] = "999"
        self.reject("omits a call target")

    def test_duplicate_identifier(self):
        with self.assertRaisesRegex(ValueError, "Duplicate key"):
            verifier["unique"]([("DE", "eu"), ("DE", "world")])
