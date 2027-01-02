#!/usr/bin/env python3
"""Builds the `routes.tar` file of a map package from an OpenStreetMap file. See docs/MAPS.md."""

import argparse
import hashlib
import importlib.util
import io
import json
import math
import re
import sqlite3
import struct
import subprocess
import sys
import tarfile
import tempfile
import zipfile
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

spec = importlib.util.spec_from_file_location("build_map", Path(__file__).with_name("build-map.py"))
osm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(osm)

# The builder is a tool for a Mac only. It is no part of the app, and this script downloads nothing.
# valhalla-mobile 0.6.6 in the app contains Valhalla 3.9.2. Compare the tile format before you change this version.
TOOL = "pyvalhalla-3.9.3-cp312-abi3-macosx_15_0_arm64.whl"
SOURCE = "https://pypi.org/project/pyvalhalla/3.9.3/"
SHA256 = "6dd2f5178fceef31a0b0cdfb905243a1603dfbd9f6e77f598507f97fd0eb134f"


# Countries and territories with traffic on the left side. RouteTiles in the app has the same list.
LEFT = set("""
GB IE MT CY IM JE GG ZA NA BW ZW ZM MZ MW TZ KE UG LS SZ MU SC SH JP TH MY SG ID BN TL IN PK BD LK NP BT MV HK MO
AU NZ PG SB FJ TO WS KI TV NR CK NU TK NF PN CX CC GY SR JM BS BB TT LC VC GD DM AG KN AI MS KY TC VG VI BM FK IO GS
""".split())

# A route must not cross these lines, because the crossing can be closed or dangerous. The numbers are relations in OpenStreetMap.
LINES = {"GE": {1152717: "South Ossetia", 1152720: "Abkhazia"}}

# Valhalla makes roads from ways with these tags.
ROADS = {"highway", "route", "railway", "public_transport", "man_made"}


def side_of(regions):
    """The side is one for the complete area, because the extract of a country can have no correct border."""
    codes = regions.split(",")
    if wrong := [code for code in codes if not re.fullmatch("[A-Z]{2}", code) or code in ("EU", "UN")]:
        raise argparse.ArgumentTypeError(f"{', '.join(wrong)} is not the code of a country, for example CY or ZA,LS")
    sides = {"left" if code in LEFT else "right" for code in codes}
    if len(sides) > 1:
        raise argparse.ArgumentTypeError("The countries have traffic on different sides. Make a separate map for each side")
    return sides.pop()


def area_of(regions):
    return side_of(regions), [number for code in regions.split(",") for number in LINES.get(code, {})]


def unpack(wheel, folder):
    data = wheel.read_bytes()
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise ValueError(f"The checksum of the tool is not correct. Use {TOOL} from {SOURCE}")
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        archive.extractall(folder)
    builder = folder / "valhalla/bin/valhalla_build_tiles"
    for tool in builder.parent.iterdir():
        tool.chmod(0o755)
    return builder


def number(value):
    data = bytearray()
    while value > 127:
        data.append(value & 127 | 128)
        value >>= 7
    return bytes(data + bytes([value]))


def field(key, value):
    return number(key << 3) + number(value) if isinstance(value, int) else number(key << 3 | 2) + number(len(value)) + value


def packed(values):
    return b"".join(map(number, values))


def steps(values):
    return packed(b - a << 1 if b >= a else (a - b << 1) - 1 for a, b in zip([0, *values], values))


def part(kind, data):
    blob = field(2, len(data)) + field(3, zlib.compress(data))
    header = field(1, kind) + field(3, len(blob))
    return struct.pack(">I", len(header)) + header + blob


def area_file():
    """An OpenStreetMap file with one border around the complete world. The border tool makes its database from this file."""
    texts = ["", "type", "boundary", "administrative", "admin_level", "2", "name", "Area", "outer"]
    tags = field(2, packed([1, 2, 4, 6])) + field(3, packed([2, 3, 5, 7]))
    degrees = 10_000_000
    nodes = field(1, steps([1, 2, 3, 4])) + field(8, steps([y * degrees for y in (-89, -89, 89, 89)])) + field(9, steps([x * degrees for x in (-180, 180, 180, -180)]))
    way = field(1, 1) + tags + field(8, steps([1, 2, 3, 4, 1]))
    relation = field(1, 1) + tags + field(8, packed([8])) + field(9, steps([1])) + field(10, packed([1]))
    table = field(1, b"".join(field(1, text.encode()) for text in texts))
    return part(b"OSMHeader", field(4, b"OsmSchema-V0.6") + field(4, b"DenseNodes")) + b"".join(
        part(b"OSMData", table + field(2, group)) for group in (field(2, nodes), field(3, way), field(4, relation)))


class Outline:
    """The border of one region. The edges are in rows of 0.01 degrees, so a check reads only the near ones."""

    def __init__(self, lines):
        self.rows, ends = {}, {}
        for line in lines:
            for point in (line[0], line[-1]):
                ends[point] = ends.get(point, 0) + 1
            for a, b in zip(line, line[1:]):
                for row in range(self.row(min(a[1], b[1])), self.row(max(a[1], b[1])) + 1):
                    self.rows.setdefault(row, []).append((a, b))
        if not lines or any(count % 2 for count in ends.values()):
            raise ValueError("The border of a region is not complete in the OpenStreetMap file")
        longitudes, latitudes = zip(*(point for line in lines for point in line))
        # An edge of a road can start a short distance outside the region.
        self.west, self.east = min(longitudes) - 0.05, max(longitudes) + 0.05
        self.south, self.north = min(latitudes) - 0.05, max(latitudes) + 0.05

    @staticmethod
    def row(latitude):
        return math.floor(latitude * 100)

    def near(self, point):
        return self.west <= point[0] <= self.east and self.south <= point[1] <= self.north

    def contains(self, point):
        x, y = point
        inside = False
        for (ax, ay), (bx, by) in self.rows.get(self.row(y), ()) if self.near(point) else ():
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                inside = not inside
        return inside

    def meets(self, a, b):
        def turn(p, q, r):
            return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])

        rows = range(self.row(min(a[1], b[1])), self.row(max(a[1], b[1])) + 1)
        return any(turn(a, b, c) * turn(a, b, d) < 0 and turn(c, d, a) * turn(c, d, b) < 0 for row in rows for c, d in self.rows.get(row, ()))


def read_lines(job, wanted):
    """Pass 1: the ways in the borders of these relations."""
    strings, _, parts = osm.groups(osm.block(*job))
    found = {}
    for group in parts:
        for key, value in osm.fields(group):
            if key == 4 and (item := dict(osm.fields(value)))[1] in wanted:
                members = [(strings[role], ref, kind) for role, ref, kind in zip(
                    osm.packed(item.get(8, b"")), osm.deltas(osm.packed(item.get(9, b""))), osm.packed(item.get(10, b"")))]
                if any(kind and role not in (("outer", "inner", "") if kind == 1 else ("subarea",)) for role, _, kind in members):
                    raise ValueError(f"The border of the relation {item[1]} has a part with an unknown role")
                found[item[1]] = list(dict.fromkeys(ref for _, ref, kind in members if kind == 1))
    return found


def read_ways(job, wanted):
    """Pass 2: the nodes of these ways."""
    return {item[1]: osm.deltas(osm.packed(item.get(8, b""))) for group in osm.groups(osm.block(*job))[2]
            for key, value in osm.fields(group) if key == 3 and (item := dict(osm.fields(value)))[1] in wanted}


def read_ferries(job):
    """The nodes of the ferries. One edge of a ferry can be longer than a region."""
    strings, _, parts = osm.groups(osm.block(*job))
    found = {}
    for group in parts:
        for key, value in osm.fields(group):
            if key == 3:
                item = dict(osm.fields(value))
                if "route" in {strings[index] for index in osm.packed(item.get(2, b""))}:
                    found |= dict.fromkeys(osm.deltas(osm.packed(item.get(8, b""))), True)
    return found


def read_points(job, wanted, outlines=()):
    """Passes 3 and 4: the positions of the nodes that are in a set or near an outline."""
    _, (scale, south, west), parts = osm.groups(osm.block(*job))
    found = {}
    for group in parts:
        for key, value in osm.fields(group):
            if key == 1:
                item = dict(osm.fields(value))
                nodes = [(osm.signed(item[1]), osm.signed(item[8]), osm.signed(item[9]))]
            elif key == 2:
                item = dict(osm.fields(value))
                nodes = zip(*(osm.deltas(osm.packed(item[name])) for name in (1, 8, 9)))
            else:
                continue
            for node, y, x in nodes:
                point = ((west + scale * x) / 1e9, (south + scale * y) / 1e9)
                if node in wanted or any(outline.near(point) for outline in outlines):
                    found[node] = point
    return found


def middle(a, b):
    return (a[0] + b[0]) / 2, (a[1] + b[1]) / 2


def longest_part(nodes, points, outlines):
    """The longest part of a road that crosses no outline. A node without a position is at least 4 km from each region."""
    places = [points.get(node) for node in nodes]
    sides = [[point is not None and outline.contains(point) for outline in outlines] for point in places]
    parts, start = [], 0
    for index in range(1, len(nodes)):
        a, b = places[index - 1], places[index]
        if sides[index - 1] != sides[index] or a and b and any(outline.meets(a, b) or outline.contains(middle(a, b)) != side for outline, side in zip(outlines, sides[index])):
            parts.append((start, index))
            start = index
    if not parts:
        return nodes
    parts.append((start, len(nodes)))

    def length(part):
        line = places[part[0]:part[1]]
        return sum(math.dist(a, b) if a and b else 1 for a, b in zip(line, line[1:]))

    first, end = max(parts, key=length)
    return nodes[first:end] if end - first > 1 else []


def cut_block(job, points, outlines):
    """Pass 5: the block with the roads and ferries cut at the outlines, or None if the block does not change."""
    data = osm.block(*job)
    strings, _, parts = osm.groups(data)
    kinds = {index for index, text in enumerate(strings) if text in ROADS}
    cut, groups = [], []
    for group in parts:
        kept = []
        for key, value in osm.fields(group):
            if key == 3:
                item = dict(osm.fields(value))
                nodes = osm.deltas(osm.packed(item.get(8, b"")))
                if kinds.intersection(osm.packed(item.get(2, b""))) and any(node in points for node in nodes):
                    rest = longest_part(nodes, points, outlines)
                    if rest != nodes:
                        cut.append(item[1])
                        if not rest:
                            continue
                        value = b"".join(field(name, steps(rest) if name == 8 else old) for name, old in osm.fields(value))
            kept.append(field(key, value))
        groups.append(b"".join(kept))
    if not cut:
        return None, []
    rest = b"".join(field(key, value) for key, value in osm.fields(data) if key != 2)
    return rest + b"".join(field(2, group) for group in groups if group), cut


def for_each(function, jobs, values):
    return [function(job, *values) for job in jobs]


def cut_crossings(source, output, relations, run=map):
    """Copies the OpenStreetMap file and cuts the roads that cross the borders of these regions."""
    blocks = list(osm.blobs(source))
    jobs = [(source, position, size) for kind, position, size in blocks if kind == "OSMData"]
    # Each part goes to another process together with a copy of all positions, so a few large parts are faster.
    parts = [jobs[start:start + len(jobs) // 24 + 1] for start in range(0, len(jobs), len(jobs) // 24 + 1)]

    def each(function, *values):
        for some in run(for_each, [function] * len(parts), parts, [values] * len(parts)):
            yield from some

    def read(function, *values):
        found = {}
        for some in each(function, *values):
            found |= some
        return found

    borders = read(read_lines, set(relations))
    if missing := set(relations) - set(borders):
        raise ValueError(f"The OpenStreetMap file has no relation {min(missing)}")
    ways = read(read_ways, {way for members in borders.values() for way in members})
    places = read(read_points, {node for nodes in ways.values() for node in nodes})
    if any(way not in ways for members in borders.values() for way in members) or any(node not in places for nodes in ways.values() for node in nodes):
        raise ValueError("The border of a region is not complete in the OpenStreetMap file")
    outlines = [Outline([[places[node] for node in ways[way]] for way in borders[relation]]) for relation in relations]
    points = read(read_points, set(read(read_ferries)), outlines)
    changes = each(cut_block, points, outlines)
    cut = []
    with open(source, "rb") as file, open(output, "xb") as copy:
        start = 0
        for kind, position, size in blocks:
            data, ids = next(changes) if kind == "OSMData" else (None, [])
            file.seek(start)
            copy.write(part(b"OSMData", data) if data is not None else file.read(position + size - start))
            start = position + size
            cut += ids
    return sorted(cut)


def run(*command):
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        sys.exit(result.stderr[-4000:] or result.stdout[-4000:])


def borders(builder, work):
    """The database of borders gives the builder only the side of the traffic and no other rule of a country."""
    database, source, setup = (work / name for name in ("borders.sqlite", "area.osm.pbf", "borders.json"))
    source.write_bytes(area_file())
    setup.write_text(json.dumps({"mjolnir": {"admin": str(database), "logging": {"type": "std_err", "color": False}}}), encoding="utf-8")
    run(builder.with_name("valhalla_build_admins"), "-c", setup, source)
    with sqlite3.connect(database) as base:
        count = base.execute("UPDATE admins SET drive_on_right = 0").rowcount
        base.execute("DELETE FROM admin_access")
    base.close()
    if count != 1:
        raise ValueError("The tool made no border for the area")
    return database


def check_side(tiles, side):
    """Reads the side at each crossing. The positions of the values belong to the tile format of Valhalla 3."""
    count = 0
    for path in tiles.rglob("*.gph"):
        data = path.read_bytes()
        if data[16:18] != b"3.":
            raise ValueError("The road tiles have another format")
        nodes = struct.unpack_from("<Q", data, 40)[0] & 0x1FFFFF
        for index in range(nodes):
            if struct.unpack_from("<Q", data, 272 + index * 32 + 16)[0] >> 43 & 1 != (side == "right"):
                raise ValueError("The road tiles have a crossing with traffic on the wrong side")
        count += nodes
    return count


def config(tiles, database=None):
    """There are no files for borders, time zones and heights. docs/MAPS.md describes the effect."""
    return {
        "mjolnir": {
            **({"admin": str(database)} if database else {}),
            "tile_dir": str(tiles), "concurrency": 4, "id_table_size": 1_300_000_000, "hierarchy": True, "shortcuts": True,
            "include_bicycle": False, "include_pedestrian": True, "include_driving": True, "include_driveways": True,
            "data_processing": {"use_admin_db": database is not None},
            "logging": {"type": "std_err", "color": False},
        },
    }


def pack(tiles, output):
    """The same tiles always give the same archive."""
    paths = sorted(tiles.rglob("*.gph"))
    if not paths:
        raise ValueError("The tool made no road tiles")
    with tarfile.open(output, "x", format=tarfile.USTAR_FORMAT) as archive:
        for path in paths:
            entry = tarfile.TarInfo(path.relative_to(tiles).as_posix())
            entry.size = path.stat().st_size
            with path.open("rb") as file:
                archive.addfile(entry, file)
    return len(paths)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--osm", required=True, type=Path, help="OpenStreetMap file (.osm.pbf), the same as for build-map.py")
    parser.add_argument("--tool", required=True, type=Path, help=f"{TOOL} from {SOURCE}")
    parser.add_argument("--regions", required=True, type=area_of, dest="area", help="the countries of the area as in the manifest, for example CY or FR,ES")
    parser.add_argument("output", type=Path, help="a new file, for example routes.tar. The script also writes roads.json next to it.")
    options = parser.parse_args()
    side, relations = options.area
    facts = options.output.with_name("roads.json")
    if options.output.exists() or facts.exists():
        parser.error("The output file exists")
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        builder = unpack(options.tool, work / "tool")
        tiles = work / "tiles"
        tiles.mkdir()
        setup = work / "valhalla.json"
        database = borders(builder, work) if side == "left" else None
        setup.write_text(json.dumps(config(tiles, database)), encoding="utf-8")
        source = options.osm
        if relations:
            source = work / "roads.osm.pbf"
            with ProcessPoolExecutor(6) as pool:
                cut = cut_crossings(options.osm, source, relations, pool.map)
            print(f"{len(cut)} roads cross a line that routes must not cross, so the file has only one part of each")
        run(builder, "-c", setup, source)
        crossings = check_side(tiles, side)
        count = pack(tiles, options.output)
    # The app gives routes in a country with traffic on the left side only if this file confirms the side.
    facts.write_text(json.dumps({"format": 1, "side": side}) + "\n", encoding="utf-8")
    print(f"{count} road tiles, {options.output.stat().st_size} bytes, traffic on the {side} side at {crossings} crossings")


if __name__ == "__main__":
    main()
