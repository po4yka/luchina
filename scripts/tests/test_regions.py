"""Check that publication fails if the bundled emergency data drift."""

import copy
import json
import runpy
import tempfile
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

    def test_helpline_changes_need_review(self):
        self.catalog["profiles"]["GE"]["helplines"][0]["number"] = "116 007"
        self.reject("helpline that needs review")

    def test_helpline_of_another_country(self):
        spain = next(line for line in self.catalog["profiles"]["eu"]["helplines"] if line["number"] == "016")
        spain["countries"] = ["PL"]
        self.reject("helpline that needs review")

    def test_helpline_guides_are_known(self):
        self.catalog["profiles"]["GE"]["helplines"][0]["guides"] = ["danger-at-hom"]
        self.reject("unknown guide")

    def test_a_text_channel_is_country_specific(self):
        self.catalog["nonVoice"]["001"] = self.catalog["nonVoice"]["FR"]
        self.reject("text services")

    def test_support_chat_cannot_become_emergency_dispatch(self):
        self.catalog["nonVoice"]["ES"]["kind"] = "emergency"
        self.reject("text service changed")

    def test_a_text_instruction_cannot_change_its_number(self):
        self.catalog["nonVoice"]["FR"]["text"]["ru"] = "112"
        self.reject("reviewed numbers")

    def test_duplicate_identifier(self):
        with self.assertRaisesRegex(ValueError, "Duplicate key"):
            verifier["unique"]([("DE", "eu"), ("DE", "world")])


class StringCatalogTests(unittest.TestCase):
    def check(self, *, catalog=None, code="", key="Use %lld"):
        entry = {"localizations": {
            language: {"stringUnit": {"state": "translated", "value": f"{language} {key}"}}
            for language in verifier["LANGUAGES"]
        }}
        feature = {"strings": {key: entry}}
        if catalog:
            feature = copy.deepcopy(feature)
            catalog(feature["strings"][key]["localizations"])
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "Resources").mkdir()
            for name, value in {"Localizable": {"strings": {}}, "InfoPlist": {"strings": {}}, "Feature": feature}.items():
                (root / "Resources" / f"{name}.xcstrings").write_text(json.dumps(value), encoding="utf-8")
            (root / "View.swift").write_text(code, encoding="utf-8")
            verifier["check_strings"](root)

    def reject(self, message, **values):
        with self.assertRaisesRegex(ValueError, message):
            self.check(**values)

    def test_feature_catalog(self):
        self.check(code='app.text("Use \\(Int(3))", table: "Feature")\napp.text(\n    "Use \\(count)",\n    table: "Feature"\n)')

    def test_feature_catalog_needs_every_language(self):
        self.reject("missing a language", catalog=lambda values: values.pop("ka"))

    def test_feature_catalog_needs_matching_placeholders(self):
        self.reject("Wrong placeholders", catalog=lambda values: values["ru"]["stringUnit"].update(value="ru"))

    def test_every_placeholder_type_is_checked(self):
        for key in ("%lf m", "%.1f m", "%llu m", "%@ m"):
            self.reject("Wrong placeholders", key=key, catalog=lambda values: values["ru"]["stringUnit"].update(value="ru"))
        self.reject("Wrong placeholders", catalog=lambda values: values["ru"]["stringUnit"].update(value="%lld %2$@"))

    def test_translation_can_reorder_placeholders(self):
        self.check(key="%@ of %lld", catalog=lambda values: values["ru"]["stringUnit"].update(value="%2$lld: %1$@"))
        self.reject("Wrong placeholders", key="%@ of %lld",
                    catalog=lambda values: values["ru"]["stringUnit"].update(value="%lld: %@"))

    def test_key_must_be_in_the_named_catalog(self):
        self.reject("in Localizable", code='app.text("Use \\(3)")')
        self.reject("in Feature", code='app.text("Other", table: "Feature")')

    def test_conditional_key_is_rejected(self):
        self.reject("one literal key", code='app.text(on ? "Stop" : "Start", table: "Feature")')
        self.check(code='text(value, table: "Localizable")')

    def test_catalog_must_be_known(self):
        self.reject("unknown catalog", code='app.text("Use \\(3)", table: "Missing")')
        self.reject("literal table", code='app.text("Use \\(3)", table: name)')


class SatelliteDataTests(unittest.TestCase):
    def setUp(self):
        self.catalog = verifier["load"]("Satellite.json")

    def reject(self, message):
        with self.assertRaisesRegex(ValueError, message):
            verifier["check_satellite"](self.catalog)

    def test_bundled_lists(self):
        verifier["check_satellite"](self.catalog)

    def test_a_new_country_needs_review(self):
        self.catalog["services"][0]["countries"].append("GE")
        self.reject("source review")

    def test_source_must_be_apple(self):
        self.catalog["services"][1]["source"] = "https://example.org/satellite"
        self.reject("source of Apple")

    def test_source_is_not_newer_than_the_check(self):
        self.catalog["services"][2]["published"] = "2027-01-01"
        self.reject("newer")
