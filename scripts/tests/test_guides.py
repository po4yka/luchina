"""Check every bundled guide. Also check that the verifier rejects wrong data."""

import copy
import hashlib
import io
import re
import runpy
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-guides.py"))
GUIDES = verifier["RESOURCES"] / "Guides"


class GuideTests(unittest.TestCase):
    def setUp(self):
        self.guide = verifier["load"](GUIDES / "burns.json")
        self.review = {"content": "code", "wording": "words", "checks": [self.check(vendor) for vendor in ("Anthropic", "OpenAI")], "decision": None}

    def check(self, vendor):
        return {"vendor": vendor, "model": "test", "version": self.guide["version"], "date": "2026-12-26", "content": "code", "wording": "words",
                "findings": [{"text": "Test", "resolution": "Fixed"}]}

    def reject(self, message, change):
        guide = copy.deepcopy(self.guide)
        change(guide)
        with self.assertRaisesRegex(ValueError, message):
            verifier["check_guide"](guide, self.guide["id"])

    def reject_review(self, message, change, code="code", words="words", guide=None):
        review = copy.deepcopy(self.review)
        change(review)
        with self.assertRaisesRegex(ValueError, message):
            verifier["check_review"](review, guide or self.guide, code, words)

    def test_each_search_resource_has_unique_keys(self):
        for name in ("GuidePhrases.json", "SearchTerms.json"):
            with self.subTest(resource=name):
                verifier["load"](GUIDES.parent / name)

    def test_search_phrases_cover_every_guide_and_call(self):
        terms = verifier["load"](GUIDES.parent / "SearchTerms.json")
        expected = {path.stem for path in GUIDES.glob("*.json")} | {key for key in terms if key.startswith("call.")}
        phrases = verifier["load"](GUIDES.parent / "GuidePhrases.json")
        self.assertEqual(set(phrases), {"en", "ru"})
        for language, subjects in phrases.items():
            with self.subTest(language=language):
                self.assertEqual(set(subjects), expected)
                for name, examples in subjects.items():
                    self.assertGreaterEqual(len(examples), 5, name)
                    self.assertTrue(all(example["text"].strip() for example in examples), name)

    def test_bundled_guides(self):
        with redirect_stdout(io.StringIO()):
            verifier["main"]()

    def test_a_guide_without_a_review_record_cannot_have_markup(self):
        marked = lambda guide: guide["id"] in verifier["APP_GUIDES"]
        with (mock.patch.dict(verifier["main"].__globals__, has_markup=marked), redirect_stdout(io.StringIO()),
              self.assertRaisesRegex(ValueError, "no review record")):
            verifier["main"]()

    def test_a_review_needs_the_same_content_and_no_open_finding(self):
        verifier["check_review"](self.review, self.guide, "code", "words")
        self.reject_review("same wording but a new content code new", lambda review: None, code="new")
        self.reject_review("new wording", lambda review: None, code="new", words="new words")
        self.reject_review("wrong wording code", lambda review: review["checks"][0].pop("wording"))
        self.reject_review("wrong wording code", lambda review: review["checks"][0].update(wording="old words"))
        old = {**self.check("Google"), "content": "old"}
        self.reject_review("two wording codes", lambda review: review["checks"].extend(
            [{key: value for key, value in old.items() if key != "wording"}, old]))
        self.reject_review("unknown vendor", lambda review: review["checks"][0].update(vendor="openai"))
        self.reject_review("open finding", lambda review: review["checks"][0]["findings"][0].update(resolution=None))
        self.reject_review("open finding", lambda review: review["checks"].append(
            {**self.check("Google"), "content": "old", "wording": "old words", "findings": [{"text": "Test", "resolution": " "}]}))
        decision = {"result": "approved", "by": "owner", "date": "2026-12-26", "version": 1, "content": "code"}
        verifier["check_review"]({**self.review, "decision": decision}, self.guide, "code", "words")
        for change in ({"by": "model"}, {"result": "rejected"}):
            self.reject_review("invalid decision", lambda review: review.update(decision=decision | change))

    def test_a_text_needs_current_checks_by_two_vendors(self):
        def check(checks, gaps, code="file"):
            verifier["check_vendors"]("burns", {check["vendor"] for check in checks if check.get("wording") == "words"}, gaps, code)

        both = self.review["checks"]
        old = [both[0], {**both[1], "content": "old", "wording": "old words"}]
        check(both, {})
        check(old, {"burns": "file"})
        for message, checks, gaps in (("It has no vendor", [], {}), ("It has Anthropic", old, {}), ("It has OpenAI", [both[1], both[1]], {}),
                                      ("its gap is not valid", old, {"burns": "earlier file"}), ("Remove it", both, {"burns": "file"})):
            with self.subTest(message), self.assertRaisesRegex(ValueError, message):
                check(checks, gaps)

    def test_content_code_covers_the_guide_and_the_interface(self):
        around = verifier["interface"]()
        for warning in ("Not reviewed by a medical professional.", "Не проверено медицинским специалистом."):
            self.assertIn(warning.encode(), around)
        codes = {verifier["digest"](guide, text) for guide in (b"a", b"b") for text in (around, around + b"x")}
        self.assertEqual(len(codes), 4)

    def test_an_added_language_needs_checks_of_its_text_by_two_vendors(self):
        rows = [["Guides", "Start", "Start", "Start"]]
        code = verifier["around_code"]("ro", rows)
        self.assertNotEqual(code, verifier["around_code"]("ro", [["Guides", "Start", "Start", "Stop"]]))
        checks = [{"vendor": vendor, "model": "model", "date": "2026-12-31", "content": code, "findings": []} for vendor in ("Anthropic", "OpenAI")]
        check = lambda checks, content=code: verifier["check_around"]("ro", {"content": content, "checks": checks}, code)
        check(checks)
        finding = {"text": "Wrong word", "resolution": None}
        for message, wrong, content in (("two vendors", checks[:1], code), ("two vendors", [checks[0], checks[1] | {"content": "earlier"}], code),
                                        ("new text", checks, "earlier"), ("open finding", [checks[0] | {"findings": [finding]}, checks[1]], code)):
            with self.subTest(message), self.assertRaisesRegex(ValueError, message):
                check(wrong, content)

    def test_only_a_discreet_guide_includes_the_discreet_text_in_its_code(self):
        around, discreet = verifier["interface"](), verifier["interface"](table="DiscreetGuides")
        self.assertIn("Не проверено специалистом по помощи пострадавшим от насилия.".encode(), discreet)
        for data in (b"{}", b'{"discreet": false}'):
            self.assertEqual(verifier["content"](data), verifier["digest"](data, around))
        data = b'{"discreet": true}'
        self.assertEqual(verifier["content"](data), verifier["digest"](data, around + discreet))

    def test_digital_guides_use_both_warning_catalogs(self):
        data = b'{"discreet":true,"digitalSection":"tracking"}'
        around = b"".join(verifier["interface"](table=table) for table in ("Guides", "DiscreetGuides", "DigitalSafety"))
        self.assertEqual(verifier["content"](data), verifier["digest"](data, around))
        self.reject("discreet digital guide", lambda guide: guide.update(discreet=False, digitalSection="tracking"))
        self.reject("known section", lambda guide: guide.update(discreet=True, digitalSection="unknown"))

    def test_digital_review_needs_a_specific_resolution(self):
        guide = self.guide | {"digitalSection": "accounts", "discreet": True}
        finding = self.review["checks"][0]["findings"][0]
        finding["resolution"] = "Corrected in the text from the cited passage."
        with self.assertRaisesRegex(ValueError, "specific resolution"):
            verifier["check_review"](self.review, guide, "code", "words")
        finding["resolution"] = None
        with self.assertRaisesRegex(ValueError, "open finding"):
            verifier["check_review"](self.review, guide, "code", "words")

    def test_hypoglycaemia_speech_keeps_the_swallowing_conditions(self):
        guide = verifier["load"](GUIDES / "low-blood-sugar.json")
        units = {
            "en": ("mmol/L ({lowmg} mg/dL)", "millimoles per litre, or {lowmg} milligrams per decilitre"),
            "ru": ("ммоль/л ({lowmg} мг/дл)", "миллимолей на литр, или {lowmg} миллиграммов на децилитр"),
        }
        for index in (5, 6):
            step = guide["steps"][index]
            for language, (written, spoken) in units.items():
                with self.subTest(step=index + 1, language=language):
                    self.assertEqual(step["speech"][language], step["text"][language].replace(written, spoken))

    def test_elapsed_time_label_only_affects_cards_that_use_it(self):
        clock = verifier["interface"](table="GuideBrowser", keys=["Elapsed time"])
        around = verifier["interface"]()
        timed = (GUIDES / "burns.json").read_bytes()
        self.assertEqual(verifier["content"](timed), verifier["digest"](timed, around + clock))
        plain = (GUIDES / "cpr-adult.json").read_bytes()
        self.assertEqual(verifier["content"](plain), verifier["digest"](plain, around))

    def test_discreet_is_an_optional_boolean(self):
        for value in (True, False):
            verifier["check_guide"](self.guide | {"discreet": value}, "burns")
        for value in ("true", 1, None):
            self.reject("true or false in discreet", lambda guide: guide.update(discreet=value))

    def test_a_card_can_only_name_a_visible_card(self):
        guides = {path.stem: verifier["load"](path) for path in GUIDES.glob("*.json")}
        codes = {name: verifier["content"]((GUIDES / f"{name}.json").read_bytes()) for name in guides}
        verifier["check_references"](guides, codes=codes)
        with self.assertRaisesRegex(ValueError, "(withdrawn|approved) card cpr-child"):
            verifier["check_references"](guides, {"cpr-child"}, codes=codes)
        guides["cpr-child"]["title"]["ru"] = "Другое"
        with self.assertRaisesRegex(ValueError, "unknown card"):
            verifier["check_references"](guides, codes=codes)

    def test_paths_are_forward_reachable_and_localized(self):
        original = verifier["load"](GUIDES / "power-line-down.json")
        for target in (0, 1, True, len(original["steps"]) + 1, 6):
            guide = copy.deepcopy(original)
            guide["steps"][0]["choices"][2]["step"] = target
            with self.assertRaisesRegex(ValueError, "invalid step destination|unreachable step"):
                verifier["check_guide"](guide, guide["id"])
        choices = original["steps"][0]["choices"]
        choices[1]["label"]["ru"] = choices[0]["label"]["ru"]
        with self.assertRaisesRegex(ValueError, "duplicate choice labels"):
            verifier["check_guide"](original, original["id"])

    def test_a_shortcut_cannot_bypass_a_required_choice(self):
        guide = verifier["load"](GUIDES / "power-line-down.json")
        guide["steps"][0]["shortcuts"] = [{"step": 2, "label": guide["title"]}]
        with self.assertRaisesRegex(ValueError, "unknown step field"):
            verifier["check_guide"](guide, guide["id"])

    def test_format_two_links_are_optional_and_never_point_to_discreet_guides(self):
        guide = verifier["load"](GUIDES / "suspicious-item.json")
        target = verifier["load"](GUIDES / "unexploded-device.json")
        guides = {item["id"]: item for item in (guide, target)}
        verifier["check_references"](guides, {target["id"]})
        target["discreet"] = True
        with self.assertRaisesRegex(ValueError, "invalid guide link"):
            verifier["check_references"](guides)

    def test_discreet_safety_link_requires_a_visible_destination(self):
        guides = {name: verifier["load"](GUIDES / f"{name}.json") for name in ("intruder-at-home", "silent-help")}
        source = guides["intruder-at-home"]
        self.assertIn("silent-help", source["steps"][0]["links"])
        self.assertTrue(source["discreet"] and guides["silent-help"]["discreet"])
        for guide in guides.values():
            guide["steps"] = guide["steps"][:1]
        verifier["check_references"](guides)
        with self.assertRaisesRegex(ValueError, "intruder-at-home.*withdrawn card silent-help"):
            verifier["check_references"](guides, {"silent-help"})

    def test_both_titles_in_a_spoken_reference_must_be_visible(self):
        guides = {name: verifier["load"](GUIDES / f"{name}.json")
                  for name in ("suspicious-item", "unexploded-device", "burns")}
        item = guides["suspicious-item"]
        item["steps"][0]["links"] = ["burns", "unexploded-device"]
        one, two = [guides[key]["title"]["ru"] for key in item["steps"][0]["links"]]
        item["steps"][0]["speech"] = {"ru": f"Карточки «{one}» или «{two}»"}
        with self.assertRaisesRegex(ValueError, "withdrawn card"):
            verifier["check_references"](guides, {"unexploded-device"})

    def test_second_card_in_a_choice_also_needs_approval(self):
        for language, value in (("en", "See the card “Adult” or “Child”."), ("ru", "См. карточку «Adult» или «Child».")):
            guides = {i: dict(id=i, title=dict(ru=i, en=i), scope=None, steps=[]) for i in ("Start", "Adult", "Child")}
            guides["Start"]["steps"] = [{"text": {language: value}}]
            with self.assertRaisesRegex(ValueError, "withdrawn card Child"):
                verifier["check_references"](guides, set(guides) - {"Start", "Adult"} - verifier["APP_GUIDES"])

    def test_a_second_title_in_speech_cannot_bypass_review(self):
        for language, line in [("ru", "Откройте карточку «A» или «B»."), ("en", "Open cards “A” or “B”.")]:
            guides = {key: dict(id=key, title=dict(ru=key, en=key), scope={}, steps=[]) for key in "ABC"}
            guides["C"]["steps"] = [{"text": {}, "speech": {language: line}}]
            with self.assertRaisesRegex(ValueError, "withdrawn card B"):
                verifier["check_references"](guides, set(guides) - {"A", "C"} - verifier["APP_GUIDES"])
            del guides["B"]
            with self.assertRaisesRegex(ValueError, "unknown card B"):
                verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"])

    def test_steps_have_valid_choices_and_no_unreachable_instructions(self):
        self.guide = verifier["load"](GUIDES / "ice-self-rescue.json")
        labels = [dict(en="A", ru="А"), dict(en="B", ru="Б")]
        choices = [dict(label=label, step=n) for n, label in enumerate(labels, 2)]
        self.guide["steps"][0]["choices"] = choices
        verifier["check_guide"](self.guide, "ice-self-rescue")
        self.reject("invalid step destination", lambda g: g["steps"][0]["choices"][0].update(step=1))
        self.reject("one destination", lambda g: g["steps"][0]["choices"][0].update(guide="other"))
        self.reject("duplicate choice", lambda g: g["steps"][0]["choices"][1].update(label=labels[0]))
        self.reject("unreachable", lambda g: g["steps"][0]["choices"][0].update(step=3))
        self.reject("invalid end", lambda g: g["steps"][0].update(end=True))
        self.reject("unknown step field", lambda g: g.update(format=1))

    def test_continuation_requires_the_exact_visible_destination(self):
        guides = {key: dict(id=key, title=dict(ru=key, en=key), scope={}, steps=[{"text": {}}]) for key in "AB"}
        link = dict(guide="B", step=1, content="a" * 16, label=dict(ru="Б", en="B"))
        guides["A"]["steps"][0]["continuations"] = [link]
        codes = {"B": link["content"]}
        verifier["check_references"](guides, codes=codes)
        with self.assertRaisesRegex(ValueError, "approved card"):
            verifier["check_references"](guides, set(guides) - {"A"} - verifier["APP_GUIDES"], codes=codes)
        with self.assertRaisesRegex(ValueError, "invalid continuation"):
            verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"], codes={"B": "b" * 16})
        link["step"] = 2
        with self.assertRaisesRegex(ValueError, "invalid continuation"):
            verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"], codes=codes)

    def test_bundled_app_references_respect_withdrawals(self):
        guides = {path.stem: verifier["load"](path) for path in GUIDES.glob("*.json")}
        codes = {path.stem: verifier["content"](path.read_bytes()) for path in GUIDES.glob("*.json")}
        for source, target in [("contact-plan", "meeting-point"), ("overloaded-networks", "share-status")]:
            with self.subTest(source=source):
                with self.assertRaisesRegex(ValueError, f"withdrawn card {target}"):
                    verifier["check_references"](guides, {target}, codes=codes)

    def test_links_are_versioned_and_bounded(self):
        guides = {path.stem: verifier["load"](path) for path in GUIDES.glob("*.json")}
        codes = {path.stem: verifier["content"](path.read_bytes()) for path in GUIDES.glob("*.json")}
        step = guides["recovery-position"]["steps"][2]
        for field, value in [("version", 3), ("step", 99), ("step", 3), ("guide", "missing")]:
            with self.subTest(field=field, value=value):
                link = step["links"][0]
                previous, link[field] = link[field], value
                with self.assertRaisesRegex(ValueError, "destination"):
                    verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"], codes=codes)
                link[field] = previous
        step["links"].append(copy.deepcopy(step["links"][0]))
        with self.assertRaisesRegex(ValueError, "duplicate or discreet destination"):
            verifier["check_references"](guides, codes=codes)
        step["links"].pop()
        source = guides["recovery-position"]
        source["discreet"] = True
        with self.assertRaisesRegex(ValueError, "duplicate or discreet destination"):
            verifier["check_references"]({"recovery-position": source, **guides}, codes=codes)
        self.reject("missing or unknown language", lambda guide: guide["steps"][0].update(timerAction={"en": "Stop"}))
        source["discreet"] = False
        step["links"][0]["step"] = 0
        with self.assertRaisesRegex(ValueError, "invalid link"):
            verifier["check_guide"](source, source["id"])

    def test_navigation_and_regional_text(self):
        choice = {"label": {"en": "Outside", "ru": "Снаружи"}, "step": 2}
        for targets in ([choice, choice], [choice | {"step": True}], [choice | {"step": 1}], [choice | {"step": 999}]):
            self.reject("choice target", lambda g: g["steps"][0].update(shortcuts=targets))
        self.reject("unknown language", lambda guide: guide["steps"][0]["shortcuts"][0]["label"].pop("ru"))
        self.reject("invalid links", lambda g: g["steps"][0].update(links=["burns"]))
        variant = {"text": self.guide["steps"][0]["text"], "support": []}
        self.reject("wrong regional step", lambda g: g["steps"][0].update(regional={"GE": variant}))
        variant["support"] = [{"source": "missing", "passage": "Section"}]
        self.reject("wrong source passage", lambda g: g["steps"][0].update(regional={"GE": variant}))

    def test_a_shortcut_cannot_enter_another_notice(self):
        guide = verifier["load"](GUIDES / "tap-water-notice.json")
        guide["steps"][1]["shortcuts"] = [{"step": 3, "label": guide["title"]}]
        with self.assertRaisesRegex(ValueError, "choice target"):
            verifier["check_guide"](guide, "tap-water-notice")

    def test_links_and_the_second_title_must_be_visible(self):
        guides = {key: {"format": 1, "title": {"en": key, "ru": key}, "scope": None, "steps": [{"text": {}}]}
                  for key in ("start", "one", "two")}
        step = guides["start"]["steps"][0]
        for field in ({"links": ["two"]}, {"text": {"en": "Use cards “one” or “two”."}},
                      {"text": {"ru": "См. карточки «one» и «two»."}}):
            step.update(field)
            with self.assertRaisesRegex(ValueError, "withdrawn card two"):
                verifier["check_references"](guides, {"two"})
            step.clear()
            step["text"] = {}
        step["links"] = ["missing"]
        with self.assertRaisesRegex(ValueError, "unknown card"):
            verifier["check_references"](guides)

    def test_a_step_link_needs_a_visible_target_and_a_real_anchor(self):
        source = {"format": 1, "id": "start", "title": {"en": "Start", "ru": "Начало"}, "scope": None,
                  "steps": [{"text": {"en": "Read", "ru": "Читайте"}, "links": ["target#wash"]}]}
        target = {"format": 1, "id": "target", "title": {"en": "Target", "ru": "Цель"}, "scope": None,
                  "steps": [{"text": {"en": "Wash", "ru": "Вымойте"}, "anchor": "wash"}]}
        cards = {"start": source, "target": target}
        verifier["check_references"](cards)
        with self.assertRaisesRegex(ValueError, "withdrawn card target"):
            verifier["check_references"](cards, {"target"})
        target["steps"][0].pop("anchor")
        with self.assertRaisesRegex(ValueError, "missing step"):
            verifier["check_references"](cards)
        source["steps"][0]["links"] = ["start"]
        with self.assertRaisesRegex(ValueError, "unknown card or itself"):
            verifier["check_references"](cards)

    def test_malformed_steps_cannot_skip_instructions(self):
        self.reject("invalid links", lambda guide: guide["steps"][0].update(links=["target#"]))
        self.reject("invalid links", lambda guide: guide["steps"][0].update(links=["one", "one"]))
        self.reject("invalid choices", lambda guide: guide["steps"][0].update(choice=guide["title"]))
        self.reject("timer message without a timer", lambda guide: guide["steps"][-1].update(timerEnd=guide["title"]))

    def test_check_every_title_in_a_list_in_both_languages(self):
        names = ("food-supply", "infant-feeding", "pets")
        guides = {name: verifier["load"](GUIDES / f"{name}.json") | {"scope": None, "steps": []} for name in names}
        for language, sentence in [("en", "See the cards “Feed an infant without safe water” and “Pets in an emergency”."),
                                   ("ru", "См. карточки «Как кормить младенца без безопасной воды» и «Домашние животные в чрезвычайной ситуации».")]:
            with self.subTest(language=language):
                source = guides["food-supply"] | {"scope": None, "steps": [{"text": {language: sentence}}]}
                with self.assertRaisesRegex(ValueError, "withdrawn card pets"):
                    verifier["check_references"](guides | {"food-supply": source}, set(guides | {"food-supply": source}) - {"food-supply", "infant-feeding"} - verifier["APP_GUIDES"])

    def test_check_lists_in_speech_and_scope(self):
        names = ("burns", "pets", "infant-feeding", "food-supply")
        guides = {name: verifier["load"](GUIDES / f"{name}.json") | {"scope": None, "steps": []} for name in names}
        labels = [guides[name]["title"]["en"] for name in names[1:]]
        text = {"en": "See the cards “{}”, “{}”, and “{}”.".format(*labels)}
        for card in [{"scope": text, "steps": [{"text": {}}]}, {"steps": [{"text": {}, "speech": text}]}]:
            with self.assertRaisesRegex(ValueError, "withdrawn card food-supply"):
                verifier["check_references"](guides | {"burns": guides["burns"] | card}, set(guides | {"burns": guides["burns"] | card}) - set(names[:-1]) - verifier["APP_GUIDES"])

    def test_speech_cannot_drop_a_limit(self):
        self.reject("different values in speech and text", lambda guide: next(step for step in guide["steps"] if "{cooling}" in step["text"]["en"])
                    .update(speech={"en": "Cool", "ru": "Охладите"}))

    def test_reject_invalid_step_links(self):
        for links in [[], ["burns"], ["pets", "pets"], "pets", ["???"]]:
            self.reject("invalid links", lambda guide: guide["steps"][0].update(links=links))
        for target in ["pets", "unknown-target"]:
            source = self.guide | {"scope": None, "steps": [{"text": {}, "links": [target]}]}
            with self.assertRaisesRegex(ValueError, "(withdrawn|unknown) card"):
                verifier["check_references"]({"burns": source, "pets": verifier["load"](GUIDES / "pets.json")}, set({"burns": source, "pets": verifier["load"](GUIDES / "pets.json")}) - {"burns"} - verifier["APP_GUIDES"])

    def test_numbers_come_from_the_quoted_source(self):
        self.reject("outside the value table", lambda guide: guide["steps"][0]["text"].update(en="Cool for 20 minutes."))
        self.reject("not in the quote", lambda guide: guide["values"]["cooling"].update(amount=10))
        self.reject("unknown unit or amount", lambda guide: guide["values"]["rinse"].update(amount=True))
        self.reject("different values", lambda guide: guide["steps"][0]["text"].update(ru="Охлаждайте."))
        self.reject("unused values", lambda guide: guide["steps"].pop())
        salt = {"amount": 0.5, "unit": "teaspoon", "source": "who", "quote": "half a teaspoon of salt"}
        guide = {"id": "salt", "sources": {"who": {}}}
        verifier["check_value"](guide, "salt", salt)
        with self.assertRaisesRegex(ValueError, "not in the quote"):
            verifier["check_value"](guide, "salt", salt | {"quote": "a teaspoon of salt"})
        verifier["check_value"](guide, "signals", {"amount": 6, "unit": "count", "source": "who", "quote": "six blasts in a minute"})

    def test_speech_keeps_the_displayed_quantities_in_order(self):
        guide = verifier["load"](GUIDES / "safer-water.json")
        step = next(s for s in guide["steps"] if "{strength-low}" in s["text"]["en"])
        for language in ("en", "ru"):
            step["speech"][language] = step["speech"][language].replace("{strength-low}", "{strength-high}")
        with self.assertRaisesRegex(ValueError, "different values in speech and text"):
            verifier["check_guide"](guide, "safer-water")

    def test_water_and_hygiene_units_and_sources(self):
        cdc = "https://www.cdc.gov/"
        height = cdc + "cryptosporidium/prevention/"
        safe = cdc + "water-emergency/about/index.html"
        epa = "https://www.epa.gov/ground-water-and-drinking-water/emergency-disinfection-drinking-water"
        storage = cdc + "global-water-sanitation-hygiene/about/about-safe-water-storage.html"
        formula = cdc + "infant-toddler-nutrition/formula-feeding/preparation-and-storage.html"
        special = cdc + "infant-feeding-emergencies-toolkit/php/special-considerations.html"
        power = "https://www.foodsafety.gov/food-safety-charts/food-safety-during-power-outage"
        supply = "https://beready.campaign.gov.uk/be-informed-about-hazards/water-supply-interruptions-or-outages/"
        store = cdc + "water-emergency/about/how-to-create-and-store-an-emergency-water-supply.html"
        period = cdc + "natural-disasters/response/managing-your-period-during-a-natural-disaster.html"
        oregon = "https://www.oregon.gov/oem/Documents/B2WR-Activities-14-18-EN.pdf"
        advisory = cdc + "water-emergency/about/drinking-water-advisories-an-overview.html"
        personal = cdc + "water-emergency/safety/guidelines-for-personal-hygiene-during-an-emergency.html"
        wells = cdc + "water-emergency/about/how-to-disinfect-wells-after-an-emergency.html"
        air = ("minute", cdc + "floods/safety/reentering-your-flooded-home-safety.html")
        dry = ("hour", cdc + "natural-disasters/safety/index.html")
        alcohol = ("percent", cdc + "clean-hands/about/hand-sanitizer.html")
        wash = ("second", cdc + "clean-hands/about/index.html")
        altitude = {"altitude": ("metre", height), "altitude-feet": ("foot", height)}
        expected = {
            "emergency-laundry": {"wash": ("second", cdc + "hygiene/about/when-and-how-to-clean-and-disinfect-your-home.html")},
            "diaper-change": {"alcohol": alcohol, "wash": ("second", cdc + "hygiene/about/when-and-how-to-clean-and-disinfect-your-home.html")},
            "dishwashing": {**altitude, "rinse": ("celsius", advisory), "boil": ("minute", advisory), "boil-high": ("minute", advisory)},
            "field-toilet": {"wash": wash, "distance": ("foot", "https://www.nps.gov/olym/planyourvisit/wilderness-sanitation.htm")},
            "flood-mould": {
                "air": air, "dry-low": dry, "dry-high": dry, "mask": ("count", cdc + "mold-health/about/clean-up.html"),
                "side": ("foot", "https://www.epa.gov/mold/mold-cleanup-your-home"),
            },
            "flooded-well": {
                "sample-low": ("day", wells), "sample-high": ("day", wells), "follow-low": ("week", wells),
                "follow-high": ("week", wells), "repeat-low": ("month", wells), "repeat-high": ("month", wells),
            },
            "handwashing-station": {"wash": wash},
            "heater-water": {
                **altitude, "boil": ("minute", safe), "boil-high": ("minute", safe),
                "risk-age": ("year", "https://www.nj.gov/health/cd/documents/topics/legion/legionella_water_heater_guidance.pdf"),
            },
            "household-diarrhoea": {"wash": wash, "wait": ("hour", cdc + "norovirus/prevention/index.html")},
            "hygiene-without-water": {"wash": wash, "alcohol": alcohol},
            "infant-feeding": {
                "hands": ("second", cdc + "hygiene/about/clean-sanitize-store-infant-feeding-items.html"),
                "sanitize": ("minute", cdc + "hygiene/about/clean-sanitize-store-infant-feeding-items.html"),
                **altitude, "boil": ("minute", special), "boil-high": ("minute", special), "off": ("hour", special),
                "wait": ("minute", formula), "premature": ("month", formula), "weeks": ("week", formula),
                "begin": ("hour", formula), "use": ("hour", formula), "chilled": ("hour", formula), "hot": ("celsius", formula),
                "cold": ("celsius", power), "cold-f": ("fahrenheit", power), "warm": ("hour", power),
                "alcohol": ("percent", cdc + "breastfeeding/php/guidelines-recommendations/feeding-your-child-safely-during-a-disaster.html"),
            },
            "menstrual-hygiene": {"change-low": ("hour", period), "change-high": ("hour", period), "alcohol": alcohol},
            "safer-water": {
                **altitude, "boil": ("minute", safe), "boil-high": ("minute", safe), "storage": ("year", epa),
                "strength-low": ("percent", safe), "strength-high": ("percent", safe), "volume": ("litre", safe),
                "drops": ("drop", safe), "stand": ("minute", epa), "stand-again": ("minute", epa),
                "epa-low": ("percent", epa), "epa-high": ("percent", epa),
            },
            "sewage-spill": {
                "wash": wash,
                "wall": ("hour", "https://seattle.gov/utilities/your-services/sewer-and-drainage/side-sewers/backups"),
                "air": air, "dry-low": dry, "dry-high": dry,
                "dry": ("hour", "https://www.epa.gov/septic/resolving-septic-system-malfunctions"),
            },
            "shelter-hygiene": {"wash": wash, "alcohol": alcohol},
            "toilet-without-water": {"wash": ("second", personal), "alcohol": ("percent", personal)},
            "waste-storage": {"wash": wash},
            "water-containers": {
                "low": ("percent", storage), "high": ("percent", storage), "bleach": ("teaspoon", storage),
                "water": ("litre", storage), "wait": ("second", storage),
            },
            "water-temperature": {
                "cool-low": ("fahrenheit", store), "cool-high": ("fahrenheit", store),
                "cool-c-low": ("celsius", oregon), "cool-c-high": ("celsius", oregon),
            },
            "water-supply": {"litres": ("litre", supply), "days": ("day", supply), "months": ("month", store), "weeks": ("week", store)},
        }
        for name, values in expected.items():
            with self.subTest(name=name):
                guide = verifier["load"](GUIDES / f"{name}.json")
                actual = {key: (value["unit"], guide["sources"][value["source"]]["url"])
                          for key, value in guide["values"].items()}
                self.assertEqual(actual, values)

    def test_a_number_has_its_unit(self):
        """The app replaces a value with the number only, so "under {infant}" becomes "under 1"."""
        units = {
            "second": "second|секунд", "minute": "minute|минут", "hour": "hour|час(?!т)", "day": "day|ден|дн|сут", "week": "week|недел",
            "month": "month|месяц", "year": "year|лет|год", "degree": "degree|градус", "celsius": "°C|degrees? Celsius|градус(?:ов|а)? Цельсия", "fahrenheit": "°F|degrees? Fahrenheit|градус(?:ов|а)? Фаренгейта", "metre": r"m\b|met|м\b|метр", "foot": "f[eo][eo]t|фут", "yard": "yard|ярд",
            "cm": "cm|см", "millilitre": "mL|мл|millilitre|миллилитр", "litre": "litre|л\\b|литр", "kilogram": "kg|kilo|кг|кило", "percent": "%|percent|процент", "teaspoon": "teaspoon|чайн|of a",
            "drop": "drop|кап", "per-minute": "per minute|в минуту", "mmol-per-litre": "mmol|millimol|ммоль|миллимол", "mg-per-decilitre": "mg/|milligr|мг/|миллигр",
        }
        for path in sorted(GUIDES.glob("*.json")):
            guide = verifier["load"](path)
            texts = [guide["title"], guide.get("scope")] + [step.get(kind) for step in guide["steps"] for kind in ("text", "choice", "timerEnd")]
            texts += [item["text"] for step in guide["steps"] for item in step.get("regional", {}).values()]
            texts += [item["label"] for step in guide["steps"] for field in ("shortcuts", "choices") for item in step.get(field, [])]
            speech = [step["speech"] for step in guide["steps"] if "speech" in step]
            for text, spoken in [(t, False) for t in texts] + [(t, True) for t in speech]:
                for language, words in (text or {}).items():
                    for match in re.finditer(r"\{([a-z0-9-]+)\}", words):
                        unit = guide["values"][match[1]]["unit"]
                        if unit == "version":
                            self.assertTrue(words[:match.start()].endswith("iOS "), f"{path.stem}: version without iOS")
                        elif unit != "count":
                            expected = units[unit]
                            if spoken and unit == "celsius":
                                expected = "degrees? Celsius" if language == "en" else "градус(?:ов|а|ах)? Цельсия"
                            self.assertRegex(re.split(r"[.,;:] ", words[match.end():])[0][:45], rf"(?<!\w)(?:{expected})", f"{path.stem}: {words[max(0, match.start() - 30):match.end() + 20]}")

    def test_a_russian_number_has_the_correct_form_of_its_word(self):
        """The app replaces a value with the number only, so the text must have the form for this number."""
        many = "секунд|минут|часов|дней|недель|месяцев|лет|метров|литров|капель|вдохов|ударов|толчков"
        few = "секунды|минуты|часа|дня|недели|месяца|года|метра|литра|капли|вдоха|удара|толчка"
        genitive = {"до", "от", "из", "с", "после", "около", "течение", "больше", "меньше", "более", "менее", "дольше", "старше", "младше",
                    "ближе", "дальше", "дальше,", "и"}
        for path in sorted(GUIDES.glob("*.json")):
            guide = verifier["load"](path)
            for step in guide["steps"]:
                words = re.sub(r"\{([a-z0-9-]+)\}", lambda match: f"{guide['values'][match[1]]['amount']:g}", step["text"]["ru"])
                for before, number, word in re.findall(rf"([Вв] пределах|\S+) \(?(?:\d+–)?(\d+) ({many}|{few})\b", words):
                    number, before = int(number), before.lower().strip("(")
                    one = number % 10 == 1 and number % 100 != 11
                    some = number % 10 in (2, 3, 4) and number % 100 not in (12, 13, 14)
                    place = f"{path.stem}: {before} {number} {word}"
                    if before == "в пределах":
                        self.assertIn(word, (few if one else many).split("|"), place)
                    elif word in few.split("|"):
                        self.assertTrue(one or some, place)
                    else:
                        self.assertTrue(not one and (not some or before in genitive), place)

    def test_required_fields(self):
        self.reject("source passage", lambda guide: guide["steps"][0].pop("support"))
        self.reject("HTTPS", lambda guide: guide["sources"]["nhs"].update(url="http://www.nhs.uk/"))
        self.reject("missing or unknown language", lambda guide: guide["title"].pop("ru"))
        self.reject("reviewed format", lambda guide: guide.update(medical=False))
        self.reject("wrong timer", lambda guide: guide["steps"][0].update(timer="child"))
        self.reject("missing or unknown fields", lambda guide: guide.pop("license"))

    def test_discreet_warning_needs_all_interface_languages(self):
        self.guide = verifier["load"](GUIDES / "safe-location-sharing.json")
        self.reject("discreet call warning", lambda guide: guide.update(discreet=False))
        self.reject("discreet call warning", lambda guide: guide["callWarning"].pop("ka"))
        self.reject("discreet call warning", lambda guide: guide["callWarning"].update(ru=" "))

    def test_a_new_image_needs_a_new_code(self):
        with tempfile.TemporaryDirectory() as folder:
            images = Path(folder) / "Assets.xcassets" / "cooling.imageset"
            images.mkdir(parents=True)
            (images / "cooling.png").write_bytes(b"first")
            image = {"name": "cooling", "label": {"en": "Water", "ru": "Вода"}, "sha256": hashlib.sha256(b"first").hexdigest()}
            self.guide["steps"][0]["illustrations"] = [image]
            verifier["check_guide"](self.guide, "burns", Path(folder) / "Resources")
            (images / "cooling.png").write_bytes(b"second")
            with self.assertRaisesRegex(ValueError, "new image cooling"):
                verifier["check_guide"](self.guide, "burns", Path(folder) / "Resources")

    def test_withdrawals_need_a_reason(self):
        with self.assertRaisesRegex(ValueError, "Incomplete withdrawal"):
            verifier["check_withdrawals"]({"format": 1, "withdrawn": [
                {"id": "burns", "versions": [1], "date": "2026-12-26", "reason": ""}]})

    def test_routes_cannot_skip_the_review_or_fall_through(self):
        self.guide = verifier["load"](GUIDES / "vehicle-fire.json")
        self.guide["steps"][0]["choices"] = [
            {"label": {"en": "First", "ru": "Первый"}, "step": 2},
            {"label": {"en": "Other", "ru": "Другой"}, "step": 3}
        ]
        verifier["check_guide"](self.guide, "vehicle-fire")
        self.reject("unknown step field", lambda g: g.update(format=1))
        self.reject("invalid end", lambda g: g["steps"][0].update(end=True))
        for bad in (1, 0, 900, True, 1.5):
            self.reject("invalid step destination", lambda g: g["steps"][0]["choices"][0].update(step=bad))
        self.reject("one destination", lambda g: g["steps"][0]["choices"][0].update(guide="home-fire"))
        self.reject("unreachable", lambda g: g["steps"][0]["choices"][0].update(step=3))
        self.reject("duplicate choice", lambda g: g["steps"][0]["choices"][0]["label"].update(ru="Другой"))
        self.reject("choice inside", lambda g: g["steps"][0].update(choices=[]))

    def test_step_fields_cannot_mix_navigation_formats(self):
        self.reject("unknown step field", lambda g: g["steps"][-1].update(end=True))
        self.guide = verifier["load"](GUIDES / "vehicle-fire.json")
        self.reject("invalid choices", lambda g: g["steps"][0].update(choice=self.guide["title"]))
        self.reject("unknown step field", lambda g: g["steps"][0].update(shortcuts=[]))
        self.reject("invalid guide link", lambda g: g["steps"][0].update(choices=[
            {"label": {"en": "First", "ru": "Первый"}, "step": 2},
            {"label": {"en": "Other", "ru": "Другой"}, "guide": "hygiene-without-water#wash"}
        ]))

    def test_regional_text_keeps_the_same_choices_in_format_two(self):
        self.guide = verifier["load"](GUIDES / "vehicle-fire.json")
        step = self.guide["steps"][0]
        step["choices"] = [{"label": {"en": "First", "ru": "Первый"}, "step": 2},
                           {"label": {"en": "Other", "ru": "Другой"}, "step": 3}]
        step["regional"] = {"GE": {"text": step["text"], "support": step["support"]}}
        verifier["check_guide"](self.guide, "vehicle-fire")
        self.reject("unknown step field", lambda g: g["steps"][0].update(shortcuts=[step["choices"][0]]))
        self.reject("wrong regional step", lambda g: g["steps"][0]["regional"]["GE"].update(choices=step["choices"]))
        self.reject("wrong regional step", lambda g: g["steps"][0]["regional"]["GE"].update(support=[]))

    def test_regional_text_cannot_depend_on_an_optional_hidden_button(self):
        source = {"format": 2, "title": {"en": "Start", "ru": "Начало"}, "scope": None,
                  "steps": [{"text": {}, "links": ["target"], "regional": {"GE": {"text": {}}}}]}
        target = {"format": 1, "title": {"en": "Target", "ru": "Цель"}, "scope": None, "steps": [{"text": {}}]}
        cards = {"start": source, "target": target}
        verifier["check_references"](cards, set(cards) - {"start"} - verifier["APP_GUIDES"])
        source["steps"][0]["regional"]["GE"]["text"]["ru"] = "См. карточку «Цель»."
        with self.assertRaisesRegex(ValueError, "withdrawn card target"):
            verifier["check_references"](cards, set(cards) - {"start"} - verifier["APP_GUIDES"])

    def test_optional_buttons_require_known_public_destinations(self):
        guides = {name: verifier["load"](GUIDES / f"{name}.json") for name in ("home-fire-plan", "home-fire")}
        guide = guides["home-fire-plan"]
        guides["home-fire"]["steps"] = [{"text": {"en": "Test", "ru": "Проверка"}}]
        verifier["check_references"](guides, set(guides) - {"home-fire-plan"} - verifier["APP_GUIDES"])
        for target in ("missing", "home-fire-plan", "home-fire"):
            guides["home-fire"]["discreet"] = True
            guide["steps"][0]["links"] = [target]
            with self.assertRaisesRegex(ValueError, "invalid guide link|unknown card or itself"):
                verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"])


class GuideRouteTests(unittest.TestCase):
    def setUp(self):
        self.guide = verifier["load"](GUIDES / "burns.json")
        path = GUIDES / "rockfall.json"
        self.target = verifier["load"](path)
        self.entry = {"guide": "rockfall", "step": 2, "content": verifier["content"](path.read_bytes()),
                      "label": {"en": "Take cover", "ru": "Укрыться"}}

    def test_next_stays_in_the_same_choice(self):
        step = self.guide["steps"][0]
        step["next"] = len(self.guide["steps"])
        verifier["check_guide"](self.guide, "burns")
        for number in (1, True, 2.0, "2", len(self.guide["steps"]) + 1):
            with self.subTest(number=number), self.assertRaisesRegex(ValueError, "invalid next step"):
                step["next"] = number
                verifier["check_guide"](self.guide, "burns")
        notice = verifier["load"](GUIDES / "tap-water-notice.json")
        notice["steps"][2]["next"] = 6
        verifier["check_guide"](notice, "tap-water-notice")
        notice["steps"][2]["next"] = 7
        with self.assertRaisesRegex(ValueError, "invalid next step"):
            verifier["check_guide"](notice, "tap-water-notice")

    def test_entries_need_a_distinct_target_step_code_and_label(self):
        step = self.guide["steps"][0]
        step["entries"] = [self.entry]
        verifier["check_guide"](self.guide, "burns")
        for key in self.entry:
            with self.subTest(missing=key), self.assertRaisesRegex(ValueError, "invalid entry"):
                step["entries"] = [{k: v for k, v in self.entry.items() if k != key}]
                verifier["check_guide"](self.guide, "burns")
        for changes in ({"guide": "burns"}, {"guide": "other#anchor"}, {"step": True}, {"step": 1},
                        {"step": 2.0}, {"content": "bad"}, {"other": "unexpected"}):
            with self.subTest(changes=changes), self.assertRaisesRegex(ValueError, "invalid entry"):
                step["entries"] = [self.entry | changes]
                verifier["check_guide"](self.guide, "burns")
        for label in ({"en": "Only English"}, {"en": "Open", "ru": ""}, {"en": "Open", "ru": False},
                      {"en": "{cooling}", "ru": "{cooling}"}):
            with self.subTest(label=label), self.assertRaisesRegex(ValueError, "language|empty text|entry label"):
                step["entries"] = [self.entry | {"label": label}]
                verifier["check_guide"](self.guide, "burns")
        for entries in ([], self.entry):
            with self.subTest(entries=entries), self.assertRaisesRegex(ValueError, "invalid entries"):
                step["entries"] = entries
                verifier["check_guide"](self.guide, "burns")

    def test_duplicate_entry_even_if_the_step_differs(self):
        step = self.guide["steps"][0]
        step["entries"] = [self.entry, self.entry | {"step": 3}]
        with self.assertRaisesRegex(ValueError, "duplicate entry"):
            verifier["check_guide"](self.guide, "burns")
        step["entries"] = [self.entry]
        for link in ("rockfall", "rockfall#cover"):
            with self.subTest(link=link), self.assertRaisesRegex(ValueError, "duplicate entry"):
                step["links"] = [link]
                verifier["check_guide"](self.guide, "burns")

    def test_entry_requires_current_visible_non_discreet_target(self):
        step = {"text": {"en": f'Use the card “{self.target["title"]["en"]}”.'}, "entries": [self.entry]}
        guides = {"start": {"title": {"en": "Start", "ru": "Начало"}, "scope": None, "steps": [step]},
                  "rockfall": self.target}
        verifier["check_references"](guides)
        with self.assertRaisesRegex(ValueError, "withdrawn card rockfall"):
            verifier["check_references"](guides, set(guides) - {"start"} - verifier["APP_GUIDES"])
        with self.assertRaisesRegex(ValueError, "withdrawn card rockfall"):
            verifier["check_references"](guides, {"rockfall"})
        self.target["discreet"] = True
        with self.assertRaisesRegex(ValueError, "discreet guide"):
            verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"])
        self.target["discreet"] = False
        for changes, message in [({"content": "0" * 16}, "stale entry"), ({"guide": "missing"}, "unknown card"),
                                 ({"step": len(self.target["steps"]) + 1}, "missing step")]:
            with self.subTest(changes=changes), self.assertRaisesRegex(ValueError, message):
                step["entries"] = [self.entry | changes]
                verifier["check_references"](guides, set(guides) - verifier["APP_GUIDES"])

    def test_every_alternative_must_be_visible_and_linked(self):
        for lang, text in [("ru", "Откройте карточку «a», «b» или «c»."),
                           ("en", "Use the cards “a”, “b”, or “c”.")]:
            guides = {name: {"title": {"en": name, "ru": name}, "steps": [], "scope": None} for name in "abcd"}
            step = {"text": {lang: text}}
            guides["d"]["steps"].append(step)
            with self.subTest(lang=lang), self.assertRaisesRegex(ValueError, "withdrawn card c"):
                verifier["check_references"](guides, set(guides) - {"a", "b", "d"} - verifier["APP_GUIDES"])
            step["links"] = ["a", "c"]
            with self.assertRaisesRegex(ValueError, "needs a link to b"):
                verifier["check_references"](guides)
            step["links"].append("b")
            verifier["check_references"](guides)
