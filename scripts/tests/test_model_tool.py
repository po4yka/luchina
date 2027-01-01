"""Check the builder of the model packages without a download."""

import gzip
import hashlib
import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("build_models", Path(__file__).resolve().parents[1] / "build-models.py")
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


class ModelToolTests(unittest.TestCase):
    def test_packages_have_a_name_in_all_languages_of_the_interface(self):
        manifests = [tool.manifest(model, 1) for model in tool.PACKAGES]
        languages = {language for item in manifests for language in item["languages"]}
        names = set(manifests[0]["name"])
        self.assertEqual(len(names), 28)
        # TinyASR has no model for these languages. The app tells the user that there is no speech recognition.
        without = {"az", "da", "el", "et", "fi", "hu", "kk", "ky", "lt", "lv", "ro", "sl", "sv", "tg", "tk", "uz"}
        self.assertEqual(names - languages, without)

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

    def test_an_incomplete_package_does_not_appear(self):
        def fail(files):
            (files / "model.litertlm").write_bytes(b"part")
            raise ValueError

        with tempfile.TemporaryDirectory() as folder:
            output = Path(folder)
            with self.assertRaises(ValueError):
                tool.write(output, tool.gemma_manifest(1), fail)
            self.assertFalse((output / tool.LANGUAGE_MODEL).exists())
            tool.write(output, tool.gemma_manifest(1), lambda files: self.assertTrue((files / "model.litertlm").exists()))
            self.assertTrue((output / tool.LANGUAGE_MODEL / "manifest.json").exists())

    def test_mlx_packages_have_the_files_that_the_app_needs(self):
        for name, model in tool.MLX_MODELS.items():
            self.assertEqual(tool.mlx_manifest(name, 1)["id"], name)
            self.assertLessEqual({"config.json", "model.safetensors", "tokenizer.json", "chat_template.jinja"}, set(model["files"]))
            self.assertTrue(any(file.startswith("LICENSE") for file in model["files"]))

    def test_the_search_package_needs_the_values_of_the_guides(self):
        self.assertEqual(len(tool.search_manifest(1)["name"]), 28)
        with tempfile.TemporaryDirectory() as folder:
            vectors = Path(folder) / "vectors.bin"
            for data in (b"", b"0" * (tool.VECTOR_SIZE + 1)):
                vectors.write_bytes(data)
                with self.assertRaises(ValueError):
                    tool.fill_search(Path(folder), vectors)


if __name__ == "__main__":
    unittest.main()
