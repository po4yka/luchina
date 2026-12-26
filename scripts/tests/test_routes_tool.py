import importlib.util
import tarfile
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "build-routes.py"
spec = importlib.util.spec_from_file_location("build_routes", SCRIPT)
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


class RoutesToolTests(unittest.TestCase):
    def test_refuses_another_tool(self):
        with tempfile.TemporaryDirectory() as folder:
            wheel = Path(folder) / tool.TOOL
            wheel.write_bytes(b"another file")
            with self.assertRaisesRegex(ValueError, "checksum"):
                tool.unpack(wheel, Path(folder) / "tool")
            self.assertFalse((Path(folder) / "tool").exists())

    def test_makes_the_same_archive_again(self):
        with tempfile.TemporaryDirectory() as folder:
            tiles = Path(folder) / "tiles"
            for name, data in (("2/000/763/926.gph", b"b"), ("0/003/015.gph", b"a"), ("note.txt", b"c")):
                (tiles / name).parent.mkdir(parents=True, exist_ok=True)
                (tiles / name).write_bytes(data)
            first, second = Path(folder) / "1.tar", Path(folder) / "2.tar"
            self.assertEqual(tool.pack(tiles, first), 2)
            tool.pack(tiles, second)
            self.assertEqual(first.read_bytes(), second.read_bytes())
            # The app looks for this mark.
            self.assertEqual(first.read_bytes()[257:262], b"ustar")
            with tarfile.open(first) as archive:
                self.assertEqual(archive.getnames(), ["0/003/015.gph", "2/000/763/926.gph"])
            with self.assertRaisesRegex(ValueError, "no road tiles"):
                tool.pack(Path(folder) / "empty", Path(folder) / "3.tar")


if __name__ == "__main__":
    unittest.main()
