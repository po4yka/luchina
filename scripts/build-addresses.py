#!/usr/bin/env python3
"""Builds the `addresses.sqlite` file of a map package from an OpenStreetMap file. See docs/MAPS.md."""

import argparse
import importlib.util
import json
import math
import re
import sqlite3
import tempfile
import unicodedata
from array import array
from bisect import bisect_left
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime, timezone
from itertools import groupby
from pathlib import Path

spec = importlib.util.spec_from_file_location("build_map", Path(__file__).with_name("build-map.py"))
osm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(osm)

LANGUAGES = "en ru de fr es it pl uk ka ro pt el hu cs uz kk lt lv et sv da fi sl hy az ky tg tk".split()
# A town covers a larger area than a village, so an address without a town gets the lowest distance divided by this number of kilometers.
TOWNS = {"city": 8, "town": 4, "village": 2, "hamlet": 1}
SETTLEMENTS = {*TOWNS, "suburb"}
NO_STREET = {"platform", "services", "rest_area", "construction", "proposed", "elevator", "raceway", "razed", "abandoned"}
# Points of the same name that are nearer than one or two cells of this size belong to one street. 0.005 degrees have about 550 m.
CELL = 0.005
# The app refuses longer values: AddressIndex.
MAX_TEXT = 200
MAX_NUMBER = 24
# The application ID and the version of the format, so that the app can refuse another file.
APPLICATION = 0x4C554348
FORMAT = 1


def fold(text):
    """The words of a text without case and accents. `String.addressWords` in the app must give the same words."""
    text = unicodedata.normalize("NFKD", unicodedata.normalize("NFKD", text).lower())
    result = []
    for letter in text:
        kind = unicodedata.category(letter)
        if letter in SAME:
            result.append(SAME[letter])
        elif kind[0] in "LN":
            result.append(letter)
        elif kind[0] != "M":
            result.append(" ")
    return "".join(result).split()


SAME = {"ß": "ss", "ł": "l", "đ": "d", "ø": "o", "æ": "ae", "œ": "oe", "ı": "i", "ς": "σ", "ʼ": " ", "ʻ": " ", "ʹ": " "}


def clean(text):
    return " ".join(text.split())[:MAX_TEXT]


def house_numbers(text):
    """`1;3` and `1,3` are two houses. `1-3` is one house."""
    numbers = (" ".join(part.split()) for part in re.split("[;,]", text))
    return list(dict.fromkeys(number for number in numbers if number and len(number.encode()) <= MAX_NUMBER))


def names_of(tags):
    """The name in the interface languages, and the other names that the search finds."""
    name = clean(tags.get("name", ""))
    names = {code: clean(tags[f"name:{code}"]) for code in LANGUAGES if clean(tags.get(f"name:{code}", "")) not in ("", name)}
    other = [clean(part) for key in ("alt_name", "old_name", "short_name") for part in tags.get(key, "").split(";") if part.strip()]
    return name, names, other


# MARK: Read. Each function reads one block of the file in its own process.

def read_objects(job):
    """Pass 1: the addresses, the streets and the settlements. A way has the numbers of its nodes and no position yet."""
    strings, (granularity, lat0, lon0), parts = osm.groups(osm.block(*job))
    addresses, streets, towns, groups, nodes, ways = [], [], [], [], [], []

    def add(kind, number, tags, place):
        if numbers := house_numbers(tags.get("addr:housenumber", "")):
            street, village = clean(tags.get("addr:street", "")), clean(tags.get("addr:place", ""))
            addresses.append((kind, number, place, numbers, street or village, bool(not street and village),
                              clean(tags.get("addr:city", "")), clean(tags.get("addr:postcode", ""))))
        if kind == "w" and tags.get("name") and tags.get("highway", "platform") not in NO_STREET and tags.get("area") != "yes":
            streets.append((place, *names_of(tags)))
        if kind == "n" and tags.get("place") in SETTLEMENTS and tags.get("name"):
            towns.append((place, tags["place"], *names_of(tags)))

    def point(lat, lon):
        return (lat0 + granularity * lat) / 1e9, (lon0 + granularity * lon) / 1e9

    for part in parts:
        for number, value in osm.fields(part):
            if number == 2:
                item = dict(osm.fields(value))
                ids = osm.deltas(osm.packed(item[1]))
                nodes += [ids[0], ids[-1]]
                texts = osm.packed(item.get(10, b""))
                if not any(texts):
                    continue
                lats, lons, i = osm.deltas(osm.packed(item[8])), osm.deltas(osm.packed(item[9])), 0
                for node, lat, lon in zip(ids, lats, lons):
                    tags = {}
                    while texts[i]:
                        tags[strings[texts[i]]] = strings[texts[i + 1]]
                        i += 2
                    i += 1
                    if tags:
                        add("n", node, tags, point(lat, lon))
            elif number in (1, 3, 4):
                item = dict(osm.fields(value))
                tags = dict(zip((strings[k] for k in osm.packed(item.get(2, b""))), (strings[v] for v in osm.packed(item.get(3, b"")))))
                if number == 1:
                    node = osm.signed(item[1])
                    nodes.append(node)
                    add("n", node, tags, point(osm.signed(item[8]), osm.signed(item[9])))
                elif number == 3:
                    ways.append(item[1])
                    if "addr:housenumber" in tags or "highway" in tags:
                        refs = osm.deltas(osm.packed(item.get(8, b"")))
                        # Two opposite corners of a building, or the middle of a street.
                        if refs:
                            add("w", item[1], tags, (refs[len(refs) // 2],) if "highway" in tags else (refs[0], refs[len(refs) // 2]))
                elif tags.get("type") == "associatedStreet" or "addr:housenumber" in tags:
                    members = [(strings[role], "nwr"[kind], ref) for role, ref, kind in
                               zip(osm.packed(item.get(8, b"")), osm.deltas(osm.packed(item.get(9, b""))), osm.packed(item.get(10, b"")))]
                    if tags.get("type") == "associatedStreet":
                        if name := clean(tags.get("name", "") or tags.get("addr:street", "")):
                            groups.append((name, [(kind, ref) for role, kind, ref in members if role != "street"]))
                    elif outer := [ref for role, kind, ref in members if kind == "w" and role != "inner"]:
                        add("r", item[1], tags, outer[0])
    return addresses, streets, towns, groups, (min(nodes), max(nodes)) if nodes else None, (min(ways), max(ways)) if ways else None


def read_lines(job, wanted):
    """Another process finds only the functions of this file."""
    return osm.read_members(job, wanted)


def read_positions(job, wanted):
    """Pass 2: the positions of the wanted nodes of this block, in units of 1e-7 degrees."""
    _, (granularity, lat0, lon0), parts = osm.groups(osm.block(*job))
    wanted, found = set(wanted), []
    for part in parts:
        for number, value in osm.fields(part):
            if number == 2:
                item = dict(osm.fields(value))
                rows = zip(*(osm.deltas(osm.packed(item[key])) for key in (1, 8, 9)))
            elif number == 1:
                item = dict(osm.fields(value))
                rows = [tuple(osm.signed(item[key]) for key in (1, 8, 9))]
            else:
                continue
            found += [(node, (lat0 + granularity * lat) // 100, (lon0 + granularity * lon) // 100) for node, lat, lon in rows if node in wanted]
    return found


class Positions:
    """The positions of many nodes in three flat arrays. A dictionary of a large country needs several gigabytes."""

    def __init__(self, nodes):
        self.nodes = array("q", sorted(set(nodes)))
        self.lat = array("i", [0]) * len(self.nodes)
        self.lon = array("i", [0]) * len(self.nodes)
        self.known = bytearray(len(self.nodes))

    def between(self, low, high):
        return self.nodes[bisect_left(self.nodes, low):bisect_left(self.nodes, high + 1)]

    def add(self, rows):
        for node, lat, lon in rows:
            i = bisect_left(self.nodes, node)
            self.lat[i], self.lon[i], self.known[i] = lat, lon, 1

    def middle(self, nodes):
        found = [i for i in (bisect_left(self.nodes, node) for node in nodes) if self.known[i]]
        if found:
            return sum(self.lat[i] for i in found) / len(found) / 1e7, sum(self.lon[i] for i in found) / len(found) / 1e7
        return None


# MARK: Group

class Towns:
    """Finds the settlement of a point that has no town in its tags."""

    def __init__(self, rows):
        self.cells, self.names = {}, {}
        for (lat, lon), kind, name, names, other in rows:
            self.names.setdefault(tuple(fold(name)), []).append((lat, lon, names, other))
            if kind in TOWNS:
                self.cells.setdefault((math.floor(lat * 4), math.floor(lon * 4)), []).append((lat, lon, kind, name))

    def nearest(self, lat, lon):
        x, y = math.floor(lat * 4), math.floor(lon * 4)
        best = min(((osm.distance((lon, lat), (b, a)) / TOWNS[kind], name) for i in (-1, 0, 1) for j in (-1, 0, 1)
                    for a, b, kind, name in self.cells.get((x + i, y + j), [])), default=None)
        return best[1] if best else ""

    def other_names(self, town, lat, lon):
        """Two towns can have the same name, so the nearest one within 30 km counts."""
        near = [(osm.distance((lon, lat), (b, a)), i) for i, (a, b, _, _) in enumerate(self.names.get(tuple(fold(town)), []))]
        if not near or min(near)[0] > 30_000:
            return {}, []
        return self.names[tuple(fold(town))][min(near)[1]][2:]


def clusters(points):
    """Divides the points of one name into streets. Neighboring cells belong together."""
    cells = {}
    # One width for all points. A width for each latitude moves the cells sideways far from the meridian of Greenwich.
    width = math.cos(math.radians(points[0][0]))
    for index, point in enumerate(points):
        cells.setdefault((math.floor(point[0] / CELL), math.floor(point[1] / CELL * width)), []).append(index)
    while cells:
        open_cells, found = [next(iter(cells))], []
        while open_cells:
            x, y = open_cells.pop()
            if (x, y) in cells:
                found += cells.pop((x, y))
                open_cells += [(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1) if (x + i, y + j) in cells]
        yield [points[i] for i in sorted(found)]


def by_town(points):
    """Two towns next to each other can have a street with the same name."""
    known = Counter(point[3] for point in points if point[3])
    if len({tuple(fold(town)) for town in known}) < 2:
        return [points]
    near = {}
    for point in points:
        if point[3]:
            near.setdefault((round(point[0] / CELL), round(point[1] / CELL)), Counter())[point[3]] += 1
    groups = {}
    for point in points:
        town = point[3] or near.get((round(point[0] / CELL), round(point[1] / CELL)), known).most_common(1)[0][0]
        groups.setdefault(tuple(fold(town)), []).append(point)
    return groups.values()


def natural(number):
    """`2` comes before `10`, and `10` before `10a`."""
    return [(0, int(part), "") if part.isdecimal() else (1, 0, part) for part in re.findall(r"\d+|\D+", number.lower())]


def varint(value):
    data = bytearray()
    while value > 127:
        data.append(value & 127 | 128)
        value >>= 7
    return bytes(data + bytes([value]))


def zigzag(value):
    return value * 2 if value >= 0 else -value * 2 - 1


def pack_houses(houses, lat, lon):
    """Each house has the length of its number, the number and the step from the house before it in units of 1e-5 degrees."""
    data = bytearray()
    for number, a, b in houses:
        text = number.encode()
        data += varint(len(text)) + text + varint(zigzag(a - lat)) + varint(zigzag(b - lon))
        lat, lon = a, b
    return bytes(data)


def street_rows(raw, towns):
    """The raw rows are in the order of their names. Each yielded item is one street."""
    for (is_place, _), rows in groupby(raw, key=lambda row: row[:2]):
        # Position, number, town, code, name, names and other names.
        for cluster in clusters([row[2:] for row in rows]):
            for points in by_town(cluster):
                numbers = {}
                for lat, lon, number, *_ in points:
                    if number:
                        numbers.setdefault(number, (round(lat * 1e5), round(lon * 1e5)))
                houses = sorted(((number, *place) for number, place in numbers.items()), key=lambda house: (natural(house[0]), house[0]))
                middle = sum(point[0] for point in points) / len(points), sum(point[1] for point in points) / len(points)
                # The middle of a curved street is not on the street.
                lat, lon = min(((point[0], point[1]) for point in points), key=lambda point: (osm.distance(point[::-1], middle[::-1]), point))
                town = Counter(point[3] for point in points if point[3]).most_common(1)
                town = town[0][0] if town else towns.nearest(lat, lon)
                codes = sorted({point[4] for point in points if point[4]})
                name = Counter(point[5] for point in points).most_common(1)[0][0]
                names, other = {}, []
                for point in points:
                    if point[6]:
                        names = json.loads(point[6]) | names
                    if point[7]:
                        other += json.loads(point[7])
                town_names, town_other = towns.other_names(town, lat, lon) if town else ({}, [])
                texts = [name, *names.values(), *other, town, *town_names.values(), *town_other, *codes]
                words = dict.fromkeys(word for text in texts for word in fold(text))
                if fold(town) == fold(name):
                    town, town_names = "", {}
                yield (is_place, name, names, town, town_names, codes[0] if len(codes) == 1 else "", round(lat * 1e5), round(lon * 1e5), houses, " ".join(words))


# MARK: Write

def write(path, date, streets):
    base = sqlite3.connect(path)
    base.executescript(f"""
    PRAGMA page_size = 4096; PRAGMA journal_mode = OFF; PRAGMA synchronous = OFF;
    PRAGMA application_id = {APPLICATION}; PRAGMA user_version = {FORMAT};
    CREATE TABLE facts (date TEXT NOT NULL, streets INTEGER NOT NULL, houses INTEGER NOT NULL, positions BLOB NOT NULL);
    CREATE TABLE towns (id INTEGER PRIMARY KEY, name TEXT NOT NULL, names TEXT);
    CREATE TABLE streets (id INTEGER PRIMARY KEY, place INTEGER NOT NULL, name TEXT NOT NULL, names TEXT, town INTEGER, code TEXT, count INTEGER NOT NULL, houses BLOB);
    CREATE VIRTUAL TABLE words USING fts5(text, content = '', detail = none, columnsize = 0, tokenize = "unicode61 remove_diacritics 0");
    """)
    positions, houses, count, towns = array("i"), 0, 0, {}

    def text(names):
        return json.dumps(names, ensure_ascii=False, sort_keys=True, separators=(",", ":")) if names else None

    for count, (is_place, name, names, town, town_names, code, lat, lon, numbers, words) in enumerate(streets, 1):
        # Many streets have the same town, and its names in all languages are long.
        place = towns.setdefault((town, text(town_names)), len(towns) + 1) if town else None
        base.execute("INSERT INTO streets VALUES (?, ?, ?, ?, ?, ?, ?, ?)", (count, int(is_place), name, text(names), place, code or None, len(numbers),
                                                                           pack_houses(numbers, lat, lon) if numbers else None))
        base.execute("INSERT INTO words (rowid, text) VALUES (?, ?)", (count, words))
        positions.extend((lat, lon))
        houses += len(numbers)
    if not count:
        raise ValueError("The OpenStreetMap file has no streets in this area")
    base.executemany("INSERT INTO towns VALUES (?, ?, ?)", ((number, *names) for names, number in towns.items()))
    # The app calculates the distance to each street that it finds, so the positions are one block and not in the rows.
    base.execute("INSERT INTO facts VALUES (?, ?, ?, ?)", (date, count, houses, positions.tobytes()))
    base.execute("INSERT INTO words (words) VALUES ('optimize')")
    base.commit()
    base.execute("VACUUM")
    base.close()
    return count, houses


def find(path, box, work, run=map):
    """Yields the streets with their houses. The raw rows are in a file, because those of a large country do not fit in the memory."""
    jobs = [(path, position, size) for kind, position, size in osm.blobs(path) if kind == "OSMData"]
    raw = sqlite3.connect(work / "raw.sqlite")
    raw.executescript("""PRAGMA journal_mode = OFF; PRAGMA synchronous = OFF; PRAGMA cache_size = -200000;
    CREATE TABLE raw (place INTEGER, words TEXT, lat REAL, lon REAL, number TEXT, town TEXT, code TEXT, name TEXT, names TEXT, other TEXT);
    CREATE TABLE later (way INTEGER, place TEXT, nodes TEXT, number TEXT, town TEXT, code TEXT, name TEXT, names TEXT, other TEXT);""")
    west, south, east, north = box or (-180, -90, 180, 90)
    towns, member_of, homeless, in_relations = [], {}, [], []
    wanted, node_ranges, way_ranges = array("q"), [], []
    dropped = 0

    def text(value):
        return json.dumps(value, ensure_ascii=False) if value else None

    def add(place, *rest):
        is_place, name = rest[0], rest[4]
        if place and west <= place[1] <= east and south <= place[0] <= north and fold(name):
            raw.execute("INSERT INTO raw VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", (int(is_place), " ".join(fold(name)), *place, *rest[1:]))

    def add_address(kind, number, place, numbers, name, is_place, town, code):
        for house in numbers:
            row = (is_place, house, town, code, name, None, None)
            if kind == "n":
                add(place, *row)
            else:
                raw.execute("INSERT INTO later VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", (number, int(is_place), " ".join(map(str, place)), *row[1:]))
        if kind != "n":
            wanted.extend(place)

    for addresses, streets, some_towns, groups, nodes, ways in run(read_objects, jobs):
        node_ranges.append(nodes)
        way_ranges.append(ways)
        towns += some_towns
        for name, members in groups:
            member_of |= {member: name for member in members}
        for item in addresses:
            if item[0] == "r":
                in_relations.append(item)
            elif item[4]:
                add_address(*item)
            else:
                homeless.append(item)
        for place, name, names, other in streets:
            raw.execute("INSERT INTO later VALUES (?, 0, ?, NULL, '', '', ?, ?, ?)", (0, str(place[0]), name, text(names), text(other)))
            wanted.append(place[0])
    # The relations come after the nodes and the ways, so their names are known only now.
    buildings = []
    for item in homeless + in_relations:
        kind, number, place, numbers, name, *rest = item
        name = name or member_of.get((kind, number), "")
        if not name:
            dropped += len(numbers)
        elif kind == "r":
            buildings.append((kind, number, place, numbers, name, *rest))
        else:
            add_address(kind, number, place, numbers, name, *rest)
    if buildings:
        # The position of a building with a courtyard comes from its first outer way.
        outer, lines = {item[2] for item in buildings}, {}
        ordered = sorted(outer)
        some = [job for job, limits in zip(jobs, way_ranges) if limits and bisect_left(ordered, limits[0]) < bisect_left(ordered, limits[1] + 1)]
        for found in run(read_lines, some, [outer] * len(some)):
            lines |= found
        for kind, number, way, *rest in buildings:
            if nodes := lines.get(way):
                add_address(kind, number, (nodes[0], nodes[len(nodes) // 2]), *rest)
    positions = Positions(wanted)
    some = [(job, part) for job, limits in zip(jobs, node_ranges) if limits and len(part := positions.between(*limits))]
    for found in run(read_positions, [job for job, _ in some], [part for _, part in some]):
        positions.add(found)
    for _, is_place, nodes, *rest in raw.execute("SELECT * FROM later"):
        add(positions.middle(map(int, nodes.split())), is_place, *rest)
    for place, kind, name, names, other in towns:
        add(place, 1, None, "", "", name, text(names), text(other))
    if dropped:
        print(f"{dropped} house numbers have no street and no place in the data, so they are not in the file")
    rows = raw.execute("SELECT * FROM raw ORDER BY place, words, lat, lon, number, name")
    yield from street_rows(rows, Towns(towns))


def data_date(path):
    for kind, position, size in osm.blobs(path):
        if kind == "OSMHeader" and (stamp := dict(osm.fields(osm.block(path, position, size))).get(32)):
            return datetime.fromtimestamp(stamp, timezone.utc).date().isoformat()
    raise ValueError("The OpenStreetMap file has no data date")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--osm", required=True, type=Path, help="OpenStreetMap file (.osm.pbf), the same as for build-map.py")
    parser.add_argument("--box", type=osm.read_box, help="west,south,east,north in degrees, if the map has only a part of the file")
    parser.add_argument("output", type=Path, help="a new file, for example addresses.sqlite")
    options = parser.parse_args()
    if options.output.exists():
        parser.error("The output file exists")
    date = data_date(options.osm)
    with tempfile.TemporaryDirectory(dir=options.output.parent) as folder, ProcessPoolExecutor() as pool:
        part = Path(folder) / "part.sqlite"
        streets, houses = write(part, date, find(options.osm, options.box, Path(folder), lambda work, *lists: pool.map(work, *lists, chunksize=4)))
        part.rename(options.output)
    print(f"{streets} streets and settlements, {houses} house numbers, {options.output.stat().st_size} bytes, data of {date}")


if __name__ == "__main__":
    main()
