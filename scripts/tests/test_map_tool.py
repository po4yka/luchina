"""Check the OpenStreetMap reader of the map tool with a small synthetic file."""

import contextlib
import gzip
import importlib.util
import io
import json
import struct
import subprocess
import tempfile
import unittest
import zlib
from pathlib import Path
from unittest import mock

SCRIPT = Path(__file__).resolve().parents[1] / "build-map.py"
spec = importlib.util.spec_from_file_location("build_map", SCRIPT)
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


def number(value):
    data = bytearray()
    while value > 127:
        data.append(value & 127 | 128)
        value >>= 7
    return bytes(data + bytes([value]))


def zigzag(value):
    return value * 2 if value >= 0 else -value * 2 - 1


def field(key, value):
    if isinstance(value, int):
        return number(key << 3) + number(value)
    return number(key << 3 | 2) + number(len(value)) + value


def packed(values):
    return b"".join(map(number, values))


def delta(values):
    return packed(zigzag(b - a) for a, b in zip([0, *values], values))


class File:
    """Writes the few parts of the PBF format that the tests need."""

    def __init__(self):
        self.strings = [""]

    def text(self, value):
        if value not in self.strings:
            self.strings.append(value)
        return self.strings.index(value)

    def tags(self, tags):
        return field(2, packed(self.text(key) for key in tags)) + field(3, packed(self.text(value) for value in tags.values()))

    def dense(self, nodes):
        marks = packed(mark for _, _, _, tags in nodes for mark in [*(self.text(x) for pair in tags.items() for x in pair), 0])
        ids, lons, lats = ([node[i] for node in nodes] for i in range(3))
        return field(2, field(1, delta(ids)) + field(8, delta([round(lat * 1e7) for lat in lats])) + field(9, delta([round(lon * 1e7) for lon in lons])) + field(10, marks))

    def way(self, number, refs, tags):
        return field(3, field(1, number) + self.tags(tags) + field(8, delta(refs)))

    def relation(self, number, refs, tags):
        roles = packed(self.text(role) for _, role in refs)
        return field(4, field(1, number) + self.tags(tags) + field(8, roles) + field(9, delta([ref for ref, _ in refs])) + field(10, packed(1 for _ in refs)))

    def save(self, path, *groups, stamp=1_766_620_800):
        def part(kind, data):
            blob = field(2, len(data)) + field(3, zlib.compress(data))
            header = field(1, kind) + field(3, len(blob))
            return struct.pack(">I", len(header)) + header + blob
        table = field(1, b"".join(field(1, text.encode()) for text in self.strings))
        path.write_bytes(part(b"OSMHeader", field(32, stamp) if stamp else b"") + b"".join(part(b"OSMData", table + field(2, group)) for group in groups))


class MapToolTests(unittest.TestCase):
    def places(self, *groups, file, **options):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "test.osm.pbf"
            file.save(path, *groups, **options)
            return tool.find_places(path, (-2.0, 40.0, 2.0, 43.0))

    def test_reads_points_outlines_and_relations(self):
        file = File()
        nodes = [
            (1, -1.5, 42.1, {"amenity": "pharmacy", "name": "Farmàcia", "name:ru": "Аптека", "name:ja": "薬局", "addr:street": "Carrer Major", "addr:housenumber": "5"}),
            (2, 1.0, 42.0, {}), (3, 1.2, 42.0, {}), (4, 1.2, 42.4, {}),
            (5, 0.1, 41.0, {"natural": "spring", "drinking_water": "no"}),
            (6, 1.5, 44.0, {"amenity": "hospital", "name": "Outside the box"}),
            (7, 0.0, 41.0, {"amenity": "drinking_water", "access": "private"}),
            (8, 0.0, 41.5, {"amenity": "bench"}),
        ]
        result = self.places(
            file.dense(nodes),
            file.way(20, [2, 3, 4, 2], {"amenity": "hospital", "name": "Way"}) + file.way(21, [2, 3], {}) + file.way(22, [4, 5], {}),
            file.relation(30, [(21, "outer"), (22, "inner")], {"amenity": "police"}),
            file=file)
        self.assertEqual(result["date"], "2025-12-25")
        self.assertEqual({place["id"]: place for place in result["places"]}, {
            "n1": {"id": "n1", "kind": "pharmacy", "lon": -1.5, "lat": 42.1, "name": "Farmàcia", "names": {"ru": "Аптека"}, "address": "Carrer Major 5"},
            "n5": {"id": "n5", "kind": "water", "lon": 0.1, "lat": 41.0, "water": "spring", "notForDrinking": True},
            "w20": {"id": "w20", "kind": "hospital", "lon": 1.1, "lat": 42.2, "area": True, "name": "Way"},
            "r30": {"id": "r30", "kind": "police", "lon": 1.1, "lat": 42.0, "area": True},
        })

    def test_an_uncertain_place_is_not_a_hospital(self):
        file = File()
        tags = [
            {"amenity": "hospital", "healthcare": "hospital"},
            {"healthcare": "hospital", "healthcare:speciality": "reiki", "name": "Reiki"},
            {"amenity": "clinic", "healthcare": "hospital", "name": "Clinic"},
            {"amenity": "hospital", "name": "Closed", "opening_hours": "closed"},
            {"amenity": "hospital", "emergency": "yes"},
            {"amenity": "hospital", "name": "Named"},
            {"natural": "spring", "drinking_water": "yes", "drinking_water:legal": "no"},
        ]
        result = self.places(file.dense([(i + 1, 1.0, 42 + i / 100, item) for i, item in enumerate(tags)]), file=file)
        self.assertEqual([place["kind"] for place in result["places"]], ["clinic", "clinic", "clinic", "hospital", "hospital", "water"])
        self.assertTrue(result["places"][-1]["notForDrinking"])

    def archive(self, tile, metadata=b"{}"):
        parts = [gzip.compress(packed([1, 5, 1, len(tile), 1])), gzip.compress(metadata), b"", tile]
        header, start = b"PMTiles\x03", 127
        for part in parts:
            header += struct.pack("<2Q", start, len(part))
            start += len(part)
        return header.ljust(127, b"\0") + b"".join(parts)

    def test_checks_each_tile(self):
        date = b'{"planetiler:osm:osmosisreplicationtime":"2026-12-25T04:00:00Z"}'
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "map.pmtiles"
            path.write_bytes(self.archive(gzip.compress(b"tile"), date))
            self.assertEqual(tool.check_tiles(path), "2026-12-25")
            for tile, metadata in [(gzip.compress(bytes(9 << 20)), b"{}"), (gzip.compress(b"tile")[:-9], b"{}"), (gzip.compress(b"tile"), b'{"tiles":["https://example.invalid"]}')]:
                path.write_bytes(self.archive(tile, metadata))
                with self.assertRaises(ValueError):
                    tool.check_tiles(path)

    def test_keeps_one_of_an_outline_and_its_point(self):
        file = File()
        tags = {"amenity": "hospital", "name": "Central"}
        nodes = [(1, 1.0, 42.0, tags), (2, 1.0, 42.0, {}), (3, 1.001, 42.001, {}), (4, 1.0, 42.5, tags), (5, 1.0, 42.5005, tags)]
        result = self.places(file.dense(nodes), file.way(9, [2, 3], tags), file=file)
        self.assertEqual([place["id"] for place in result["places"]], ["n4", "n5", "w9"])

    def test_refuses_a_file_without_a_date(self):
        file = File()
        with self.assertRaisesRegex(ValueError, "date"):
            self.places(file.dense([(1, 1.0, 42.0, {})]), file=file, stamp=None)

    def test_checks_the_box(self):
        self.assertEqual(tool.read_box("-1.5,42,2,43"), (-1.5, 42.0, 2.0, 43.0))
        for text in ("1,2,3", "2,42,1,43", "1,42,2,95", "a,b,c,d"):
            with self.assertRaises(Exception):
                tool.read_box(text)

    def test_the_map_of_an_outline(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            (folder / "area.poly").write_text("none\n1\n 1 42\n 2 42\n 2 43\n 1 42\nEND\n!2\n 1.8 42.3\n 1.9 42.3\n 1.9 42.4\n 1.8 42.3\nEND\n3\n 5 44\n 6 44\n 6 45\n 5 44\nEND\nEND\n")
            regions = []

            def extract(command, check):
                regions.append(json.loads(Path(command[4].removeprefix("--region=")).read_text()))
                Path(command[3]).write_bytes(self.archive(gzip.compress(b"tile"), b"{}"))
                return subprocess.CompletedProcess(command, 0)

            with mock.patch.object(tool, "build_places", return_value={"date": "2026-12-25", "places": []}) as places, \
                    mock.patch.object(tool.shutil, "which", return_value="pmtiles"), mock.patch.object(tool.subprocess, "run", extract), \
                    mock.patch("sys.argv", ["", "--osm=a.pbf", "--tiles=b", f"--outline={folder / 'area.poly'}", str(folder / "files")]), \
                    contextlib.redirect_stdout(io.StringIO()):
                tool.main()
            self.assertEqual(places.call_args.args[1], (1, 42, 6, 45))
            self.assertEqual([len(polygon[0]) for polygon in regions[0]["coordinates"]], [4, 4])
            self.assertEqual({path.name for path in (folder / "files").iterdir()}, {"map.pmtiles", "places.json"})

    def test_the_app_can_open_the_list(self):
        source = (SCRIPT.parents[1] / "Luchina/Data/Maps.swift").read_text(encoding="utf-8")
        self.assertIn(f"countLimit = {tool.MAX_PLACES:_}\n", source)
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(tool, "MAX_PLACES", 1), \
                mock.patch.object(tool, "build_places", return_value={"date": "2026-12-25", "places": [{}, {}]}), \
                mock.patch.object(tool.shutil, "which", return_value="pmtiles"), \
                mock.patch("sys.argv", ["", "--osm=a.pbf", "--tiles=b", "--box=1,42,2,43", f"{folder}/files"]):
            with self.assertRaisesRegex(SystemExit, "1 places at most"):
                tool.main()
            self.assertFalse(Path(folder, "files").exists())

    def test_the_app_knows_each_kind(self):
        source = (SCRIPT.parents[1] / "Luchina/Data/Maps.swift").read_text(encoding="utf-8")
        kinds = source.split("enum PlaceKind", 1)[1].split("case ", 1)[1].split("\n", 1)[0].split(", ")
        self.assertEqual(kinds, [name for name, _ in tool.KINDS])

    def test_a_failed_extract_starts_again(self):
        with tempfile.TemporaryDirectory() as folder:
            # Each start adds one line, and the third start is the first that is correct.
            command = ["sh", "-c", 'echo x >> "$0/n"; [ $(wc -l < "$0/n") -ge 3 ]', folder]
            with self.assertRaises(subprocess.CalledProcessError):
                tool.extract(command, 2, 0)
            tool.extract(command, 2, 0)
            self.assertEqual((Path(folder) / "n").read_text(), "x\n" * 3)


if __name__ == "__main__":
    unittest.main()
