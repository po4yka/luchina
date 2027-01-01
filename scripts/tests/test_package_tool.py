"""Check the signing tool with a temporary key. It needs the Swift compiler of a Mac."""

import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / "scripts" / "package.sh"


@unittest.skipUnless(sys.platform == "darwin" and shutil.which("xcrun"), "Needs a Mac with Xcode")
class PackageToolTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        self.key = self.base / "test.key"
        self.output = self.base / "output"
        self.files = self.base / "files"
        (self.files / "tiles").mkdir(parents=True)
        (self.files / "tiles" / "a.bin").write_bytes(b"synthetic" * 1000)
        self.manifest = {
            "format": 1, "id": "map.test", "type": "map", "version": 1, "minimumApp": "0.5.0",
            "name": {"en": "Test map"}, "published": "2026-12-26", "license": "CC0-1.0",
            "attribution": "Synthetic data", "source": "https://example.com/",
        }

    def run_tool(self, *arguments, ok=True):
        result = subprocess.run([TOOL, *map(str, arguments)], capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, ok, result.stderr)
        return (result.stdout if ok else result.stderr).strip()

    def sign(self, ok=True, **changes):
        path = self.base / "manifest.json"
        path.write_text(json.dumps(self.manifest | changes))
        return self.run_tool("sign", self.key, path, self.files, self.output, ok=ok)

    def test_key_signature_and_refusals(self):
        public = self.run_tool("create-key", self.key)
        self.assertEqual(self.key.stat().st_mode & 0o777, 0o600)
        saved = self.key.read_text()
        self.run_tool("create-key", self.key, ok=False)
        self.assertEqual(self.key.read_text(), saved)
        self.assertIn("Git worktree", self.run_tool("create-key", ROOT / "docs" / "test.key", ok=False))
        self.assertFalse((ROOT / "docs" / "test.key").exists())

        # macOS adds these files, for example on an exFAT disk.
        (self.files / "tiles" / "._a.bin").write_bytes(b"service data")
        (self.files / ".DS_Store").write_bytes(b"service data")
        self.sign()
        self.assertEqual([file.name for file in (self.output / "map.test" / "1").rglob("*") if file.is_file()], ["a.bin"])
        self.assertIn("map.test version 1 is correct", self.run_tool("verify", public, self.output))
        # A folder with new packages and the full catalog does not have the files of the other packages.
        self.sign(id="map.other")
        (self.output / "map.test" / "1").rename(self.base / "elsewhere")
        self.assertEqual(self.run_tool("verify", public, self.output, "map.other"), "map.other version 1 is correct")
        self.run_tool("verify", public, self.output, ok=False)
        self.assertIn("map.missing", self.run_tool("verify", public, self.output, "map.other", "map.missing", ok=False))
        (self.base / "elsewhere").rename(self.output / "map.test" / "1")
        catalog = (self.output / "catalog.json").read_bytes()
        self.sign(ok=False)
        self.sign(ok=False, id="../other", version=2)
        self.sign(ok=False, version=2, source="http://example.com/")
        self.assertEqual((self.output / "catalog.json").read_bytes(), catalog)
        self.sign(version=2)

        other = self.run_tool("create-key", self.base / "other.key")
        self.assertIn("untrusted", self.run_tool("verify", other, self.output, ok=False))
        (self.output / "map.test" / "2" / "tiles" / "a.bin").write_bytes(b"synthetiX" * 1000)
        self.assertIn("not correct", self.run_tool("verify", public, self.output, ok=False))


    def test_bulletin(self):
        public = self.run_tool("create-key", self.key)
        text, signed = self.base / "bulletin.json", self.base / "signed.json"
        value = {
            "format": 1, "id": "water.test", "version": 1, "title": {"en": "Synthetic notice"}, "text": {"en": "This is a test."},
            "published": "2026-12-27", "expires": "2027-01-05", "source": "Synthetic source", "link": "https://example.com/",
        }
        text.write_text(json.dumps(value | {"expires": "2026-12-01"}))
        self.run_tool("sign-bulletin", self.key, text, signed, ok=False)
        self.assertFalse(signed.exists())
        text.write_text(json.dumps(value))
        self.run_tool("sign-bulletin", self.key, text, signed)
        self.run_tool("sign-bulletin", self.key, text, signed, ok=False)
        self.assertIn("water.test version 1 is correct", self.run_tool("verify-bulletin", public, signed))
        other = self.run_tool("create-key", self.base / "other.key")
        self.assertIn("untrusted", self.run_tool("verify-bulletin", other, signed, ok=False))


if __name__ == "__main__":
    unittest.main()
