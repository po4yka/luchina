"""Check the markup, the codes that survive it, and the commands for authors."""

import io
import json
import runpy
import shutil
import subprocess
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
tool = runpy.run_path(str(ROOT / "scripts" / "guide-format.py"))
verifier, translations, FORMAT = tool["verifier"], tool["translations"], tool["FORMAT"]
read, load = FORMAT["read"], tool["load"]
GUIDES, REVIEWS, TRANSLATED, DATA, SCENES = (tool[name] for name in ("GUIDES", "REVIEWS", "TRANSLATED", "DATA", "SCENES"))


class SyntaxTests(unittest.TestCase):
    examples = load(Path(__file__).with_name("text-format.json"))

    def test_the_shared_examples(self):
        for example in self.examples["valid"]:
            with self.subTest(example["name"]):
                text = read(example["text"])
                self.assertEqual((text.plain, text.wording, text.blocks), (example["plain"], example["wording"], example["blocks"]))
        for example in self.examples["invalid"]:
            with self.subTest(example["name"]), self.assertRaises(ValueError):
                read(example["text"])

    def test_the_structure_keeps_the_place_of_a_nested_list_and_the_marks(self):
        different = ("- a\n  - b\n- c", "- a\n- b\n  - c", "- a\n- b\n- c", "- **a**\n- b\n  - c", "- *a*\n- b\n  - c", "- a\n- b\n  - ![](symbol:drop) c")
        self.assertEqual(len({read(text).structure for text in different}), len(different))

    def test_a_text_without_markup_keeps_its_bytes_in_a_code(self):
        self.assertEqual(FORMAT["stable"]("Leave.\nCall."), "Leave.\nCall.")
        self.assertEqual(FORMAT["stable"]("**Leave.**\n\nCall."), "Leave. Call.")


class GuideTests(unittest.TestCase):
    def setUp(self):
        self.guide = load(verifier["RESOURCES"] / "Guides" / "burns.json")
        self.step = self.guide["steps"][1]

    def words(self):
        return verifier["wording"](json.dumps(self.guide).encode())

    def check(self):
        verifier["check_guide"](self.guide, "burns")

    def mark(self, step, change=lambda text: f"**Now:** {text}"):
        for language, text in step["text"].items():
            step["text"][language] = change(" ".join(text.split()))

    def test_markup_keeps_the_wording_code_and_each_other_change_ends_it(self):
        before = self.words()
        self.mark(self.step, lambda text: f"**{text.partition(' ')[0]}** {text.partition(' ')[2]}")
        self.assertEqual(self.words(), before)
        value = next(iter(self.guide["values"]))
        source = next(iter(self.guide["sources"]))
        for label, change in (
            ("word", lambda guide: guide["steps"][1]["text"].update(en=guide["steps"][1]["text"]["en"] + " Now.")),
            ("russian", lambda guide: guide["steps"][1]["text"].update(ru=guide["steps"][1]["text"]["ru"] + " Сейчас.")),
            ("value", lambda guide: guide["values"][value].update(amount=99)),
            ("source", lambda guide: guide["sources"][source].update(url="https://example.com")),
            ("passage", lambda guide: guide["steps"][1]["support"][0].update(passage="Other")),
            ("title", lambda guide: guide["title"].update(en="Other")),
            ("flag", lambda guide: guide.update(discreet=True)),
            ("urgency", lambda guide: guide.update(urgency="plan")),
            ("order", lambda guide: guide["steps"].reverse()),
            ("picture", lambda guide: guide["steps"][0]["illustration" if "illustration" in guide["steps"][0] else "illustrations"].clear()),
            ("unknown", lambda guide: guide.update(unknown=1)),
        ):
            with self.subTest(label):
                saved = json.dumps(self.guide)
                change(self.guide)
                self.assertNotEqual(self.words(), before)
                self.guide = json.loads(saved)

    def test_the_interface_text_belongs_to_the_wording(self):
        data = json.dumps(self.guide).encode()
        with mock.patch.dict(verifier["wording"].__globals__, interface=lambda *_: b"other"):
            other = verifier["wording"](data)
        self.assertNotEqual(other, verifier["wording"](data))

    def test_a_list_of_pictures_has_the_wording_code_of_one_picture(self):
        picture = {"name": "FirstAidCooling", "label": {"en": "Water", "ru": "Вода"}, "sha256": "x"}
        codes = set()
        for field, value in (("illustration", picture), ("illustrations", [picture]), ("illustrations", [picture, picture])):
            self.guide["steps"][0].pop("illustration", None)
            self.guide["steps"][0].pop("illustrations", None)
            self.guide["steps"][0][field] = value
            codes.add(self.words())
        self.assertEqual(len(codes), 2)

    def test_only_a_change_of_the_destination_text_ends_the_wording_of_a_link(self):
        with tempfile.TemporaryDirectory() as folder:
            resources = Path(folder)
            (resources / "Guides").mkdir()
            target = {"id": "b", "steps": [{"text": {"en": "Leave now.", "ru": "Уходите."}}]}
            file = resources / "Guides" / "b.json"
            link = {"id": "a", "steps": [{"text": {"en": "Go.", "ru": "Идите."}, "continuations": [{"guide": "b", "step": 1, "content": "old"}]}]}
            codes = []
            for text in ("Leave now.", "**Leave** now.", "Stay now."):
                target["steps"][0]["text"]["en"] = text
                file.write_text(json.dumps(target))
                link["steps"][0]["continuations"][0]["content"] = text
                codes.append(verifier["without_markup"](link, resources))
            self.assertEqual(codes[0], codes[1])
            self.assertNotEqual(codes[1], codes[2])

    def test_markup_rules_of_a_guide(self):
        self.mark(self.step)
        self.check()
        for message, change in (
            ("wrong markup", lambda guide: guide["steps"][1]["text"].update(en="**" + guide["steps"][1]["text"]["en"])),
            ("different markup in the languages", lambda guide: guide["steps"][1]["text"].update(ru=guide["steps"][1]["text"]["ru"].replace("**", ""))),
            ("field without markup", lambda guide: guide["title"].update(en="**Burns**")),
            ("field without markup", lambda guide: guide["scope"].update(en="**Burns**")),
            ("first action", lambda guide: guide["steps"][1]["text"].update({key: "> [!TIP]\n> " + value for key, value in guide["steps"][1]["text"].items()})),
            ("table without speech", lambda guide: (guide["steps"][1].pop("speech", None), guide["steps"][1]["text"].update(
                {key: value + "\n\n| a | b |\n| --- | --- |\n| c | d |" for key, value in guide["steps"][1]["text"].items()}))),
            ("each picture", lambda guide: guide["steps"][1]["text"].update(
                {key: value + "\n\n![](FirstAidCooling)" for key, value in guide["steps"][1]["text"].items()})),
            ("one nonempty list", lambda guide: guide["steps"][1].update(illustrations=[])),
        ):
            with self.subTest(message):
                saved = json.dumps(self.guide)
                change(self.guide)
                with self.assertRaisesRegex(ValueError, message):
                    self.check()
                self.guide = json.loads(saved)

    def test_a_regional_text_has_no_table_and_can_leave_out_a_picture(self):
        step = {"speech": {}, "illustrations": [{"name": "Water"}]}

        def check(text):
            verifier["check_markup"](self.guide, step, {"en": text, "ru": text}, regional=True)

        check("**Leave** now.")
        check("Leave now.\n\n![](Water)")
        for message, text in (("table without speech", "Leave.\n\n| a | b |\n| --- | --- |\n| c | d |"), ("each picture", "Leave.\n\n![](Other)"),
                              ("each picture", "Leave.\n\n![](Water)\n\n![](Water)")):
            with self.subTest(text), self.assertRaisesRegex(ValueError, message):
                check(text)

    def test_a_guide_with_markup_needs_current_checks_by_two_vendors(self):
        def check(formatting, guide=self.guide):
            verifier["check_formatting"]({"formatting": formatting}, guide, "code")

        entry = {"vendor": "Anthropic", "model": "test", "date": "2027-01-02", "content": "code", "findings": []}
        both = [entry, entry | {"vendor": "OpenAI"}]
        check([])
        self.mark(self.step)
        check(both)
        finding = {"text": "Step", "resolution": None}
        for message, formatting in (("It has no vendor", []), ("It has Anthropic", both[:1]), ("It has Anthropic", [entry, entry]),
                                    ("It has Anthropic", [entry, both[1] | {"content": "old"}]), ("incomplete", [entry | {"vendor": "other"}]),
                                    ("open finding", both + [entry | {"findings": [finding]}])):
            with self.subTest(message), self.assertRaisesRegex(ValueError, message):
                check(formatting)

    def test_a_translation_has_the_blocks_and_marks_of_the_english_text(self):
        english = "**Leave** now.\n\n- Water\n- Food"
        item = {"text": [("/title", "Leave", ""), ("/steps/0/text", english, "")], "phrases": [], "source": "code"}
        good = {"/title": "Raus", "/steps/0/text": "**Raus** jetzt.\n\n- Wasser\n- Essen"}

        def check(text):
            translations["check"]("de", "a", item, {"source": "code", "text": good | text, "phrases": []}, {})

        check({})
        for message, text in (("different markup", {"/steps/0/text": "Raus jetzt.\n\n- Wasser\n- Essen"}),
                              ("different markup", {"/steps/0/text": "**Raus** jetzt.\n\n- Wasser"}),
                              ("wrong markup", {"/steps/0/text": "**Raus jetzt.\n\n- Wasser\n- Essen"}),
                              ("field without markup", {"/title": "**Raus**"})):
            with self.subTest(message), self.assertRaisesRegex(ValueError, message):
                check(text)


class CommandTests(unittest.TestCase):
    """Use a small repository. `marine-injury` links to `cpr-adult`, and the guides have links, scenes and translations."""
    NAMES = ("marine-injury", "cpr-adult", "cpr-child", "burns", "after-flood")

    @classmethod
    def setUpClass(cls):
        cls.folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.folder.cleanup)
        cls.source = Path(cls.folder.name, "source")
        paths = [*tool["TABLES"], DATA / "GuidePhrases.json", *tool["REGISTERS"]]
        for name in cls.NAMES:
            paths += [GUIDES / f"{name}.json", REVIEWS / f"{name}.json"]
            paths += [TRANSLATED / language / f"{name}.json" for language in translations["LANGUAGES"]]
        for path in paths:
            (cls.source / path).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / path, cls.source / path)
        for command in (["init", "-q"], ["config", "maintenance.auto", "false"], ["add", "."], ["-c", "user.name=t", "-c", "user.email=t", "-c", "commit.gpgsign=false", "commit", "-qm", "base"]):
            subprocess.run(["git", *command], cwd=cls.source, check=True)

    def setUp(self):
        self.root = Path(self.folder.name, self.id())
        shutil.copytree(self.source, self.root)
        patch = mock.patch.dict(tool["main"].__globals__, ROOT=self.root)
        patch.start()
        self.addCleanup(patch.stop)

    def run_tool(self, *arguments):
        output = io.StringIO()
        with redirect_stdout(output):
            errors = tool["main"](arguments)
        return output.getvalue(), "\n".join(errors)

    def edit(self, path, change):
        data = load(self.root / path)
        change(data)
        tool["save"](self.root / path, data)

    def load(self, path):
        return load(self.root / path)

    def mark(self, name="cpr-adult", languages=translations["LANGUAGES"], step=0):
        def bold(text):
            first, _, rest = " ".join(text.split()).partition(" ")
            return f"**{first.strip('.,:!?«»“”„')}**{first[len(first.rstrip('.,:!?')):]} {rest}"

        self.edit(GUIDES / f"{name}.json", lambda guide: guide["steps"][step]["text"].update(
            {key: bold(text) for key, text in guide["steps"][step]["text"].items()}))
        for language in languages:
            self.edit(TRANSLATED / language / f"{name}.json", lambda file: file["text"].update(
                {f"/steps/{step}/text": bold(file["text"][f"/steps/{step}/text"])}))

    def codes(self, name):
        data = (self.root / GUIDES / f"{name}.json").read_bytes()
        return verifier["content"](data, self.root / DATA), verifier["wording"](data, self.root / DATA)

    def test_refresh_updates_every_code_after_a_markup_change(self):
        before = {name: self.codes(name) for name in self.NAMES}
        reviews = {name: self.load(REVIEWS / f"{name}.json") for name in self.NAMES}
        self.mark()
        report, errors = self.run_tool("compare", "--base", "HEAD", "--markup")
        self.assertEqual(errors, "")
        self.assertIn("cpr-adult: en markup only, ru markup only", report)
        self.assertEqual(self.run_tool("refresh", "--base", "HEAD")[1], "")
        for name in ("cpr-adult", "marine-injury"):
            code, words = self.codes(name)
            self.assertNotEqual(code, before[name][0])
            self.assertEqual(words, before[name][1])
            review = self.load(REVIEWS / f"{name}.json")
            self.assertEqual(review, reviews[name] | {"content": code})
            for path in tool["REGISTERS"]:
                self.assertNotIn(before[name][0], (self.root / path).read_text())
        links = [link for step in self.load(GUIDES / "marine-injury.json")["steps"] for link in step.get("continuations", [])]
        self.assertEqual({link["content"] for link in links if link["guide"] == "cpr-adult"}, {self.codes("cpr-adult")[0]})
        self.assertIn(self.codes("cpr-adult")[0], (self.root / SCENES / "people" / "pair.json").read_text() + (self.root / DATA / "StudySources.json").read_text())
        self.assertEqual(self.codes("burns"), before["burns"])
        source = tool["english_source"](self.root, "cpr-adult")[0]
        self.assertEqual({self.load(TRANSLATED / language / "cpr-adult.json")["source"] for language in translations["LANGUAGES"]}, {source})
        self.assertIn("All codes are current", self.run_tool("refresh", "--base", "HEAD")[0])

    def test_a_second_refresh_follows_a_second_markup_change(self):
        self.mark()
        self.run_tool("refresh", "--base", "HEAD")
        self.mark(step=1)
        self.assertEqual(self.run_tool("refresh", "--base", "HEAD")[1], "")
        self.assertEqual(self.load(REVIEWS / "cpr-adult.json")["content"], self.codes("cpr-adult")[0])
        self.assertIn(self.codes("cpr-adult")[0], (self.root / GUIDES / "marine-injury.json").read_text())

    def test_refresh_refuses_a_changed_word_and_a_changed_value(self):
        def word(guide):
            guide["steps"][0]["text"]["en"] += " Now."

        def value(guide):
            next(iter(guide["values"].values()))["amount"] += 1

        for change in (word, value):
            with self.subTest(change.__name__):
                self.edit(GUIDES / "cpr-adult.json", change)
                watched = [REVIEWS / "cpr-adult.json", REVIEWS / "marine-injury.json", GUIDES / "marine-injury.json", *tool["REGISTERS"]]
                before = [(self.root / path).read_bytes() for path in watched]
                _, errors = self.run_tool("refresh", "--base", "HEAD")
                self.assertRegex(errors, "cpr-adult has a new wording")
                self.assertRegex(errors, "marine-injury has a new wording")
                self.assertEqual([(self.root / path).read_bytes() for path in watched], before)
                self.assertRegex(self.run_tool("compare", "--base", "HEAD", "--markup")[1], "cpr-adult changes more than the markup")

    def test_refresh_refuses_a_record_of_another_wording(self):
        self.mark()
        self.edit(REVIEWS / "cpr-adult.json", lambda review: review.update(wording="0123456789abcdef"))
        before = self.load(REVIEWS / "cpr-adult.json")
        self.assertRegex(self.run_tool("refresh", "--base", "HEAD")[1], "cpr-adult has a review record")
        self.assertEqual(self.load(REVIEWS / "cpr-adult.json"), before)

    def test_refresh_keeps_an_old_scene_code_old(self):
        path = DATA / "StudySources.json"
        data = self.load(path)
        scene = next(key for key, item in data.items() if item["guide"] == "cpr-adult")
        self.edit(path, lambda data: data[scene].update(content="0123456789abcdef"))
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t", "-c", "commit.gpgsign=false", "commit", "-qam", "old"], cwd=self.root, check=True)
        self.mark()
        self.run_tool("refresh", "--base", "HEAD")
        self.assertEqual(self.load(path)[scene]["content"], "0123456789abcdef")

    def test_a_changed_word_in_a_translation_is_not_a_markup_change(self):
        self.mark()
        self.edit(TRANSLATED / "de" / "cpr-adult.json", lambda file: file["text"].update({"/steps/0/text": file["text"]["/steps/0/text"] + " Jetzt."}))
        report, errors = self.run_tool("compare", "--base", "HEAD")
        self.assertIn("de WORDING CHANGED", report)
        self.assertRegex(errors, "cpr-adult/de/steps/0/text changes markup and words")

    def test_refresh_refuses_new_words_in_a_translation(self):
        name = "after-flood" if "\n" in self.load(GUIDES / "after-flood.json")["steps"][0]["text"]["en"] else "cpr-adult"
        self.edit(GUIDES / f"{name}.json", lambda guide: guide["steps"][0]["text"].update(en=guide["steps"][0]["text"]["en"].replace(" ", "\n", 1)))
        self.edit(TRANSLATED / "de" / f"{name}.json", lambda file: file["text"].update({"/title": "Neu"}))
        _, errors = self.run_tool("refresh", "--base", "HEAD")
        self.assertRegex(errors, f"de/{name} has new words")
        source = tool["english_source"](self.root, name)[0]
        self.assertEqual(self.load(TRANSLATED / "fr" / f"{name}.json")["source"], source)
        self.assertNotEqual(self.load(TRANSLATED / "de" / f"{name}.json")["source"], source)

    def test_an_earlier_check_cannot_get_a_new_code(self):
        words = self.codes("burns")[1]

        def old(review):
            return next(check for check in review["checks"] if "wording" not in check)

        for change in (lambda review: old(review).update(wording=words), lambda review: old(review).update(content=review["content"], wording=words),
                       lambda review: review["checks"].pop(0), lambda review: review["checks"][0].update(version=99),
                       lambda review: next(check for check in review["checks"] if check["findings"])["findings"].pop()):
            shutil.copy(self.source / REVIEWS / "burns.json", self.root / REVIEWS / "burns.json")
            self.edit(REVIEWS / "burns.json", change)
            self.assertRegex(self.run_tool("compare", "--base", "HEAD")[1], "burns changes or removes an earlier check")
        shutil.copy(self.source / REVIEWS / "burns.json", self.root / REVIEWS / "burns.json")
        self.edit(REVIEWS / "burns.json", lambda review: review["checks"].append(review["checks"][-1]))
        self.assertEqual(self.run_tool("compare", "--base", "HEAD")[1], "")

    def test_a_return_to_an_earlier_text_makes_its_checks_current(self):
        path = GUIDES / "burns.json"
        earlier = self.codes("burns")
        self.edit(path, lambda guide: guide["title"].update(en="Other"))
        other = self.codes("burns")
        self.edit(REVIEWS / "burns.json", lambda review: (review.update(content=other[0], wording=other[1]),
                                                           [check.pop("wording", None) for check in review["checks"]]))
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t", "-c", "commit.gpgsign=false", "commit", "-qam", "other"], cwd=self.root, check=True)
        for suffix in (path, REVIEWS / "burns.json"):
            shutil.copy(self.source / suffix, self.root / suffix)
        self.assertEqual(self.codes("burns"), earlier)
        self.assertEqual(self.run_tool("compare", "--base", "HEAD")[1], "")

    def test_an_earlier_check_of_the_markup_keeps_its_findings(self):
        entry = {"vendor": "OpenAI", "model": "test", "date": "2027-01-02", "content": "old", "findings": [{"text": "Step", "resolution": "Fixed"}]}
        review = self.load(REVIEWS / "burns.json")
        codes = {self.codes("burns")[0]: self.codes("burns")[1]}

        def errors(formatting):
            return tool["check_history"]("burns", review | {"formatting": [entry]}, review | {"formatting": formatting}, codes)

        self.assertEqual(errors([entry | {"findings": [{"text": "Step", "resolution": "Other"}]}, entry]), [])
        for formatting in ([], [entry | {"findings": []}], [entry | {"content": "new"}]):
            self.assertRegex("".join(errors(formatting)), "removes an earlier check")

    def test_a_gap_survives_markup_and_ends_with_a_changed_word(self):
        gaps = load(verifier["GAPS"])
        name = next(name for name in self.NAMES if name in gaps)
        code = lambda: verifier["gap_code"]((self.root / GUIDES / f"{name}.json").read_bytes(), self.root / DATA)
        self.assertEqual(code(), gaps[name])
        self.mark(name)
        self.assertEqual(code(), gaps[name])
        self.edit(GUIDES / f"{name}.json", lambda guide: guide["title"].update(en="Other"))
        self.assertNotEqual(code(), gaps[name])

    def test_the_answer_of_a_model_counts_only_for_the_current_text(self):
        with self.assertRaisesRegex(ValueError, "no markup"):
            self.run_tool("prompt", "cpr-adult")
        self.mark()
        code = self.codes("cpr-adult")[0]
        text = self.run_tool("prompt", "cpr-adult")[0]
        guide = self.load(GUIDES / "cpr-adult.json")
        for language in ("en", "ru"):
            self.assertIn(guide["steps"][0]["text"][language], text)
            self.assertIn(read(guide["steps"][0]["text"][language]).plain, text)
        self.assertIn(code, text)
        answer = {"content": code, "findings": [{"text": "Step 1"}]}
        with mock.patch("sys.stdin", io.StringIO(json.dumps(answer))):
            self.run_tool("record", "cpr-adult", "OpenAI", "model")
        added = self.load(REVIEWS / "cpr-adult.json")["formatting"][-1]
        self.assertEqual((added["vendor"], added["content"], added["findings"]), ("OpenAI", code, [{"text": "Step 1", "resolution": None}]))
        for message, vendor, wrong in (("current code", "OpenAI", answer | {"content": "old"}), ("Unknown vendor", "openai", answer),
                                       ("list of findings", "OpenAI", {"content": code})):
            with self.subTest(message), self.assertRaisesRegex(ValueError, message), mock.patch("sys.stdin", io.StringIO(json.dumps(wrong))):
                self.run_tool("record", "cpr-adult", vendor, "model")


if __name__ == "__main__":
    unittest.main()
