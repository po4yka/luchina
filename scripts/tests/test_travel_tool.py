"""Check unsigned package preparation without a network connection."""

import runpy
import tempfile
import unittest
from pathlib import Path

tool = runpy.run_path(str(Path(__file__).resolve().parents[1] / "build-travel.py"))


class TravelToolTests(unittest.TestCase):
    def test_bundled_georgian_camera_model_matches_pinned_data(self):
        script, checksum = tool["OCR"]["ka"]
        fetch = (Path(__file__).resolve().parents[1] / "fetch-ocr.sh").read_text()
        self.assertIn("revision=" + tool["TESSDATA"], fetch)
        self.assertIn("digest=" + checksum, fetch)
        self.assertIn("/" + script + ".traineddata", fetch)

    def test_each_model_has_one_direction(self):
        for pair in ("ka-ru", "ka-en"):
            manifest = tool["manifest"]("opus." + pair, 3)
            self.assertEqual(manifest["version"], 3)
            self.assertEqual(manifest["languages"], pair.split("-"))
            self.assertEqual(manifest["type"], "translation")
            self.assertTrue(manifest["source"].endswith(tool["OPUS"][pair][0]))

    def test_wrong_script_data_cannot_be_packaged(self):
        with tempfile.TemporaryDirectory() as temp:
            folder = Path(temp)
            output = folder / "files"
            output.mkdir()
            for language, (script, _) in tool["OCR"].items():
                (folder / (script + ".traineddata")).write_bytes(b"wrong")
                package = "ocr." + language
                self.assertEqual(tool["manifest"](package, 1)["languages"], [language])
                with self.assertRaises(ValueError):
                    tool["prepare"](folder, output, package)
            self.assertFalse(list(output.iterdir()))
