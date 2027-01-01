"""Check the builder of the book packages without a download and without zim-tools."""

import contextlib
import hashlib
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path
from unittest import mock

spec = importlib.util.spec_from_file_location("build_books", Path(__file__).resolve().parents[1] / "build-books.py")
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)

CHECKS = ["checksum", "integrity", "empty", "metadata", "favicon", "main_page", "redundant", "url_internal", "url_external", "url_empty", "redirect"]


def report(*faults, checks=CHECKS):
    return {"checks": checks, "status": not faults, "logs": [{"check": name, "level": "ERROR"} for name in faults]}


class BookToolTests(unittest.TestCase):
    def test_manifests_have_the_facts_that_the_app_shows(self):
        for name, book in tool.BOOKS.items():
            text = tool.manifest(name, 3)
            topic, language = name.split(".")[1:3]
            self.assertEqual((text["id"], text["type"], text["version"], text["languages"]), (name, "book", 3, [language]))
            self.assertIn("en", text["name"])
            self.assertIn(text["published"][:7], book["path"])
            self.assertIn(text["license"], tool.LICENSES)
            self.assertTrue(text["source"].startswith("https://"))
            self.assertNotIn("{", text["attribution"] + tool.filled(book["notice"], name, 3))
            self.assertRegex(topic, r"^(manual-[a-z]+|wikivoyage)$")

    def test_a_book_under_the_gpl_has_its_source_on_the_server_and_is_not_shared(self):
        books = [name for name, book in tool.BOOKS.items() if book["license"].startswith("GPL")]
        self.assertEqual(books, ["book.manual-git.en"])
        text = tool.manifest(books[0], 2)
        self.assertNotIn("redistribution", text)
        self.assertIn("/sources/book.manual-git.en/2", text["attribution"])
        self.assertIn("git-2.98.0.tar.xz", tool.BOOKS[books[0]]["sources"])

    def test_only_the_recorded_links_can_be_wrong(self):
        tool.check_report("book.manual-git.en", report())
        tool.check_report("book.wikivoyage.uk", report("url_internal"))
        for name, wrong in (("book.manual-git.en", report("url_internal")), ("book.wikivoyage.uk", report("url_internal", "url_internal")),
                            ("book.wikivoyage.uk", report("checksum")), ("book.wikivoyage.uk", report()),
                            ("book.manual-git.en", report(checks=CHECKS[1:])), ("book.manual-git.en", report() | {"status": False})):
            with self.assertRaises(ValueError):
                tool.check_report(name, wrong)

    def test_refuses_a_changed_download(self):
        def curl(command, **_):
            Path(command[command.index("-o") + 1]).write_bytes(b"changed")
            return mock.Mock(returncode=0)

        with tempfile.TemporaryDirectory() as folder, mock.patch.object(tool.subprocess, "run", curl):
            target = Path(folder) / "book.zim"
            with self.assertRaises(ValueError):
                tool.get("https://example.com/book.zim", hashlib.sha256(b"book").hexdigest(), target)
            self.assertEqual(list(Path(folder).iterdir()), [])
            tool.get("https://example.com/book.zim", hashlib.sha256(b"changed").hexdigest(), target)
            self.assertEqual(target.read_bytes(), b"changed")

    def test_starts_again_if_the_server_cannot_continue_a_file(self):
        calls = []

        def curl(command, **_):
            part = Path(command[command.index("-o") + 1])
            calls.append(part.exists())
            if part.exists():
                return mock.Mock(returncode=33)
            part.write_bytes(b"complete")
            return mock.Mock(returncode=0)

        with tempfile.TemporaryDirectory() as folder, mock.patch.object(tool.subprocess, "run", curl):
            target = Path(folder) / "archive.tar.gz"
            target.with_name("archive.tar.gz.part").write_bytes(b"comp")
            tool.get("https://example.com/archive", hashlib.sha256(b"complete").hexdigest(), target)
            self.assertEqual((target.read_bytes(), calls), (b"complete", [True, False]))

    def test_a_package_has_the_texts_of_its_license_and_appears_only_when_complete(self):
        def get(address, sha256, target):
            target.write_bytes(address.encode())

        with tempfile.TemporaryDirectory() as folder, mock.patch.object(tool, "get", get), contextlib.redirect_stdout(io.StringIO()):
            output = Path(folder)
            arguments = (output, output, output, "book.manual-git.en", 1)
            with mock.patch.object(tool, "check", side_effect=ValueError), self.assertRaises(ValueError):
                tool.build(*arguments)
            self.assertFalse((output / "book.manual-git.en").exists() or (output / "sources").exists())
            with mock.patch.object(tool, "check"):
                # The rest of an interrupted run.
                (output / "sources/book.manual-git.en/1").mkdir(parents=True)
                (output / "sources/book.manual-git.en/1/rest").touch()
                tool.build(*arguments)
                # A second start keeps the complete package. Another version needs another folder.
                tool.build(*arguments)
                with self.assertRaises(FileExistsError):
                    tool.build(*arguments[:-1], 2)
            files = output / "book.manual-git.en/files"
            self.assertEqual({file.name for file in files.iterdir()}, {"book.zim", "LICENSE.txt", "NOTICE.txt"})
            self.assertIn("Git 2.98.0", (files / "NOTICE.txt").read_text())
            sources = {file.name for file in (output / "sources/book.manual-git.en/1").iterdir()}
            self.assertEqual(sources, {"COPYING", "NOTICE.txt", *tool.BOOKS["book.manual-git.en"]["sources"]})


if __name__ == "__main__":
    unittest.main()
