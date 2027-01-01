import argparse
import importlib.util
import re
import struct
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

    def test_one_area_has_one_side(self):
        self.assertEqual([tool.side_of(text) for text in ("FR", "FR,ES", "CY", "ZA,LS")], ["right", "right", "left", "left"])
        for text in ("FR,GB", "EU", "", "fr", "CY,"):
            with self.assertRaises(argparse.ArgumentTypeError, msg=text):
                tool.side_of(text)

    def test_the_app_has_the_same_countries(self):
        source = (SCRIPT.parents[1] / "Luchina/Data/Routes.swift").read_text(encoding="utf-8")
        text = re.search(r'leftSide = Set\("""(.*?)"""', source, re.S)[1].replace("\\", "")
        self.assertEqual(set(text.split()), tool.LEFT)

    def test_finds_a_crossing_with_the_wrong_side(self):
        def tile(*sides):
            header = bytearray(272)
            header[16:21] = b"3.9.3"
            header[40:48] = struct.pack("<Q", len(sides) | 7 << 21)
            return bytes(header) + b"".join(struct.pack("<4Q", 0, 0, 5 | (side == "right") << 43, 0) for side in sides)

        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "1.gph"
            path.write_bytes(tile("left", "left"))
            self.assertEqual(tool.check_side(Path(folder), "left"), 2)
            path.write_bytes(tile("left", "right"))
            for side in ("left", "right"):
                with self.assertRaisesRegex(ValueError, "wrong side"):
                    tool.check_side(Path(folder), side)
            path.write_bytes(bytes(300))
            with self.assertRaisesRegex(ValueError, "another format"):
                tool.check_side(Path(folder), "left")


if __name__ == "__main__":
    unittest.main()
