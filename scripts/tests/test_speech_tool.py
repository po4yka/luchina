"""Check the builder of the speech packages without a download."""

import gzip
import hashlib
import importlib.util
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("build_speech", Path(__file__).resolve().parents[1] / "build-speech.py")
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


class SpeechToolTests(unittest.TestCase):
    def test_packages_have_all_languages_of_the_interface(self):
        manifests = [tool.manifest(model, 1) for model in tool.PACKAGES]
        languages = {language for item in manifests for language in item["languages"]}
        self.assertLessEqual(set(manifests[0]["name"]), languages)
        self.assertEqual(len(manifests[0]["name"]), 9)

    def test_refuses_a_changed_file(self):
        data = gzip.compress(b"model")
        self.assertEqual(tool.unpack(data, hashlib.sha256(data).hexdigest()), b"model")
        with self.assertRaises(ValueError):
            tool.unpack(data + b"0", hashlib.sha256(data).hexdigest())

    def test_refuses_a_model_with_other_languages(self):
        data = b"lang.0\x02\x00ka\x06\x00lang.1\x02\x00hy"
        tool.check_languages(data, "ka-hy")
        with self.assertRaises(ValueError):
            tool.check_languages(data, "hy-ka")


if __name__ == "__main__":
    unittest.main()
