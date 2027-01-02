"""Check the address tool with a small synthetic file."""

import importlib.util
import json
import sqlite3
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
from test_map_tool import File  # noqa: E402

spec = importlib.util.spec_from_file_location("build_addresses", ROOT / "scripts/build-addresses.py")
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


def houses(data, lat, lon):
    """Reads the packed houses, as the app does."""
    result, i = [], 0
    while i < len(data):
        size, i = tool.osm.varint(data, i)
        number, i = data[i:i + size].decode(), i + size
        a, i = tool.osm.varint(data, i)
        b, i = tool.osm.varint(data, i)
        lat, lon = lat + tool.osm.signed(a), lon + tool.osm.signed(b)
        result.append((number, lat, lon))
    return result


class AddressToolTests(unittest.TestCase):
    def build(self, *groups, file, box=None):
        with tempfile.TemporaryDirectory() as folder, redirect_stdout(StringIO()) as output:
            path, result = Path(folder) / "test.osm.pbf", Path(folder) / "addresses.sqlite"
            file.save(path, *groups)
            tool.write(result, tool.data_date(path), tool.find(path, box, Path(folder)))
            base = sqlite3.connect(result)
            rows = base.execute("SELECT s.id, s.place, s.name, s.names, t.name, s.code, s.count, s.houses FROM streets s LEFT JOIN towns t ON t.id = s.town ORDER BY s.id").fetchall()
            positions = tool.array("i", base.execute("SELECT positions FROM facts").fetchone()[0])
            self.find = {word: [row for row, in base.execute("SELECT rowid FROM words WHERE words MATCH ?", (word,))] for word in ("haup*", "altdorf", "mair*", "old*", "12345")}
            self.facts = base.execute("SELECT date, streets, houses FROM facts").fetchone(), base.execute("PRAGMA application_id").fetchone()[0], base.execute("PRAGMA user_version").fetchone()[0]
            base.close()
            self.output = output.getvalue()
            return [(*row[1:7], houses(row[7] or b"", positions[row[0] * 2 - 2], positions[row[0] * 2 - 1])) for row in rows]

    def test_georgian_variants(self):
        self.assertEqual("tbilisi", "თბილისი".translate(tool.GEORGIAN))
        self.assertEqual("shota rustavelis gamziri", "შოთა რუსთაველის გამზირი".translate(tool.GEORGIAN))
        self.assertIn("Тифлис", tool.names_of({"name": "თბილისი", "old_name:ru": "Тифлис"})[2])
        station = tool.osm.entry("n", 8, {"railway": "station", "name": "თბილისი", "alt_name": "Tbilisi;Tiflis"}, (44, 42))
        self.assertEqual(station["aliases"], ["Tbilisi", "Tiflis"])

    def test_collects_points_buildings_and_streets(self):
        file = File()
        street = {"addr:street": "Hauptstraße", "addr:city": "Altdorf", "addr:postcode": "12345"}
        nodes = [
            (1, 1.0, 42.0, {**street, "addr:housenumber": "10"}), (2, 1.0002, 42.0, {**street, "addr:housenumber": "2;4"}),
            (3, 1.001, 42.0, {}), (4, 1.0012, 42.0, {}), (5, 1.0012, 42.0002, {}), (6, 1.001, 42.0002, {}),
            (7, 1.5, 42.5, {"addr:street": "Hauptstraße", "addr:housenumber": "1"}), (8, 1.51, 42.5, {"place": "village", "name": "Neudorf", "name:ru": "Нойдорф"}),
            (9, 1.3, 42.3, {"addr:place": "Weiler", "addr:housenumber": "7"}), (10, 1.3, 42.3001, {"place": "hamlet", "name": "Weiler"}),
            (11, 1.7, 42.7, {"addr:housenumber": "99"}), (12, 1.2, 42.2, {"addr:housenumber": "5"}),
            (13, 1.2, 42.201, {}), (14, 1.2, 42.202, {}), (15, 1.2, 42.203, {}),
        ]
        ways = file.way(20, [3, 4, 5, 6, 3], {"building": "yes", **street, "addr:housenumber": "12"}) \
            + file.way(21, [3, 4], {"highway": "residential", "name": "Hauptstraße", "name:en": "Main Street", "alt_name": "Old Road"}) \
            + file.way(22, [13, 14, 15], {"highway": "residential", "name": "Carrer Major"}) + file.way(23, [13, 14], {"highway": "platform", "name": "Gleis"}) \
            + file.way(24, [3, 4, 5, 6, 3], {})
        relation = file.relation(30, [(24, "outer")], {"type": "multipolygon", **street, "addr:housenumber": "14"})
        group = tool_group(file, 31, [(12, 0, "house"), (22, 1, "street")], {"type": "associatedStreet", "name": "Carrer Major"})
        rows = self.build(file.dense(nodes), ways, relation + group, file=file)
        by_name = {(row[1], row[3]): row for row in rows}
        self.assertEqual(set(by_name), {("Hauptstraße", "Altdorf"), ("Hauptstraße", "Neudorf"), ("Carrer Major", "Weiler"), ("Weiler", None), ("Neudorf", None)})
        main = by_name["Hauptstraße", "Altdorf"]
        self.assertEqual((main[2], main[4], main[5]), ('{"en":"Main Street"}', "12345", 5))
        self.assertEqual([house[0] for house in main[6]], ["2", "4", "10", "12", "14"])
        self.assertEqual(main[6][3], ("12", 4200010, 100110))
        self.assertEqual([house[0] for house in by_name["Carrer Major", "Weiler"][6]], ["5"])
        self.assertEqual((by_name["Weiler", None][0], by_name["Weiler", None][6]), (1, [("7", 4230000, 130000)]))
        self.assertEqual({word: len(found) for word, found in self.find.items()}, {"haup*": 2, "altdorf": 1, "mair*": 0, "old*": 1, "12345": 1})
        self.assertEqual(self.facts, (("2025-12-25", 5, 8), 0x4C554348, 1))
        self.assertIn("1 house numbers have no street", self.output)

    def test_two_towns_side_by_side_have_two_streets(self):
        file = File()
        nodes = [(i + 1, 1 + i * 0.001, 42.0, {"addr:street": "Ring", "addr:housenumber": str(i + 1), **({"addr:city": "A" if i < 10 else "B"} if i % 2 else {})}) for i in range(20)]
        rows = self.build(file.dense(nodes), file=file)
        self.assertEqual(sorted(row[3] for row in rows), ["A", "B"])
        self.assertEqual(sum(row[5] for row in rows), 20)
        self.assertGreaterEqual(min(row[5] for row in rows), 5)

    def test_a_long_street_in_the_east_stays_one_street(self):
        points = [(35 + i * tool.CELL * 0.9, 139.7, str(i), "") for i in range(20)]
        self.assertEqual([len(group) for group in tool.clusters(points)], [20])

    def test_keeps_only_the_box(self):
        file = File()
        nodes = [(i + 1, 1.0 + i, 42.0, {"addr:street": f"S{i}", "addr:housenumber": "1"}) for i in range(2)]
        self.assertEqual([row[1] for row in self.build(file.dense(nodes), file=file, box=(0.5, 41, 1.5, 43))], ["S0"])
        with self.assertRaisesRegex(ValueError, "no streets"):
            self.build(file.dense(nodes), file=file, box=(5, 41, 6, 43))

    def test_the_app_folds_words_in_the_same_way(self):
        for text, words in json.loads((ROOT / "TestSupport/Map/address-words.json").read_text(encoding="utf-8")).items():
            self.assertEqual(tool.fold(text), words, text)
        source = (ROOT / "Luchina/Data/Addresses.swift").read_text(encoding="utf-8")
        self.assertIn(f"application: Int32 = 0x{tool.APPLICATION >> 16:X}_{tool.APPLICATION & 0xFFFF:X}", source)
        self.assertIn(f"format: Int32 = {tool.FORMAT}\n", source)
        self.assertIn(f"(1 ... {tool.MAX_NUMBER}).contains(count)", source)

    def test_numbers(self):
        self.assertEqual(tool.house_numbers("1; 3,5 a;;1"), ["1", "3", "5 a"])
        self.assertEqual(tool.house_numbers("x" * 25), [])
        self.assertEqual(sorted(["10a", "2", "10", "A1", "1"], key=tool.natural), ["1", "2", "10", "10a", "A1"])


def tool_group(file, number, members, tags):
    """A relation with members of different types."""
    from test_map_tool import delta, field, packed
    roles = packed(file.text(role) for _, _, role in members)
    return field(4, field(1, number) + file.tags(tags) + field(8, roles) + field(9, delta([ref for ref, _, _ in members])) + field(10, packed(kind for _, kind, _ in members)))


if __name__ == "__main__":
    unittest.main()
