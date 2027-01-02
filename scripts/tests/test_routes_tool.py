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

    def map_file(self, path, roads, border=(1, 2, 3, 4, 1), members=((5, 9, 1),)):
        """A region from 1 to 2 degrees in both directions, and roads with their own points."""
        points = {1: (1, 1), 2: (2, 1), 3: (2, 2), 4: (1, 2)} | {100 * way + i: point for way, (_, line) in roads.items() for i, point in enumerate(line)}
        texts = ["", "highway", "track", "building", "yes", "outer", "route", "exclave", "subarea"]
        strings = tool.field(1, b"".join(tool.field(1, text.encode()) for text in texts))
        nodes = tool.field(1, tool.steps(sorted(points))) + tool.field(8, tool.steps([round(points[n][1] * 1e7) for n in sorted(points)])) + tool.field(
            9, tool.steps([round(points[n][0] * 1e7) for n in sorted(points)]))
        ways = tool.field(3, tool.field(1, 9) + tool.field(8, tool.steps(border)))
        for way, (kind, line) in roads.items():
            tags = tool.field(2, tool.packed([{"track": 1, "building": 3, "ferry": 6}[kind]])) + tool.field(3, tool.packed([2 if kind == "track" else 4]))
            ways += tool.field(3, tool.field(1, way) + tags + tool.field(8, tool.steps([100 * way + i for i in range(len(line))])))
        relation = tool.field(1, 7) + tool.field(8, tool.packed([role for role, _, _ in members])) + tool.field(
            9, tool.steps([ref for _, ref, _ in members])) + tool.field(10, tool.packed([kind for _, _, kind in members]))
        path.write_bytes(tool.part(b"OSMHeader", b"") + b"".join(
            tool.part(b"OSMData", strings + tool.field(2, group)) for group in (tool.field(2, nodes), ways, tool.field(4, relation))))

    def roads(self, path):
        jobs = [(path, position, size) for kind, position, size in tool.osm.blobs(path) if kind == "OSMData"]
        return {way: nodes for job in jobs for way, nodes in tool.read_ways(job, set(range(10, 30))).items()}

    def test_no_road_crosses_the_border_of_a_closed_region(self):
        roads = {
            10: ("track", [(0.5, 1.5), (0.7, 1.5), (0.9, 1.5), (1.1, 1.5)]),
            11: ("track", [(1.2, 1.2), (1.5, 1.5), (1.8, 1.8)]),
            12: ("track", [(0.2, 0.2), (0.5, 0.5)]),
            # Both ends are outside, but the road goes over a corner of the region.
            13: ("track", [(0.97, 1.1), (1.1, 0.97)]),
            14: ("building", [(0.9, 1.5), (1.1, 1.5)]),
            15: ("track", [(1.9, 1.5), (2.1, 1.5)]),
            16: ("ferry", [(0.5, 1.5), (2.5, 1.5)]),
            # Both ends are on the border.
            17: ("track", [(2, 1.5), (1.5, 2)]),
        }
        with tempfile.TemporaryDirectory() as folder:
            source, output = Path(folder) / "1.osm.pbf", Path(folder) / "2.osm.pbf"
            self.map_file(source, roads)
            self.assertEqual(tool.cut_crossings(source, output, [7]), [10, 13, 15, 16, 17])
            self.assertEqual(self.roads(output), {10: [1000, 1001, 1002], 11: [1100, 1101, 1102], 12: [1200, 1201], 14: [1400, 1401]})

    def test_a_region_without_a_complete_border_stops_the_build(self):
        with tempfile.TemporaryDirectory() as folder:
            source = Path(folder) / "1.osm.pbf"
            self.map_file(source, {}, border=(1, 2, 3, 4))
            with self.assertRaisesRegex(ValueError, "not complete"):
                tool.cut_crossings(source, Path(folder) / "2.osm.pbf", [7])
            # The same part two times does not close the border.
            self.map_file(source, {}, border=(1, 2, 3, 4), members=((5, 9, 1), (5, 9, 1)))
            with self.assertRaisesRegex(ValueError, "not complete"):
                tool.cut_crossings(source, Path(folder) / "4.osm.pbf", [7])
            for member in ((7, 9, 1), (5, 3, 2)):
                self.map_file(source, {}, members=((5, 9, 1), member))
                with self.assertRaisesRegex(ValueError, "unknown role"):
                    tool.cut_crossings(source, Path(folder) / "5.osm.pbf", [7])
            self.map_file(source, {}, members=((5, 9, 1), (8, 3, 2)))
            self.assertEqual(tool.cut_crossings(source, Path(folder) / "6.osm.pbf", [7]), [])
            with self.assertRaisesRegex(ValueError, "no relation 8"):
                tool.cut_crossings(source, Path(folder) / "3.osm.pbf", [8])

    def test_georgia_has_two_closed_lines(self):
        self.assertEqual(tool.area_of("GE"), ("right", [1152717, 1152720]))
        self.assertEqual(tool.area_of("FR,ES"), ("right", []))


if __name__ == "__main__":
    unittest.main()
