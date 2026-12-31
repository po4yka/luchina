#!/usr/bin/env python3
"""Makes the files of a map package from a Protomaps archive and an OpenStreetMap file. See docs/MAPS.md."""

import argparse
import json
import math
import os
import re
import shutil
import struct
import subprocess
import time
import zlib
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

LANGUAGES = "en ru de fr es it pl uk ka".split()
# The first match wins. The app has a title for each kind.
KINDS = [
    ("hospital", {("amenity", "hospital")}),
    ("clinic", {("amenity", "clinic"), ("amenity", "doctors"), ("healthcare", "hospital"), ("healthcare", "clinic"), ("healthcare", "doctor"), ("healthcare", "centre")}),
    ("pharmacy", {("amenity", "pharmacy"), ("healthcare", "pharmacy")}),
    ("water", {("amenity", "drinking_water"), ("amenity", "water_point"), ("man_made", "water_tap"), ("man_made", "water_well"), ("natural", "spring")}),
    ("police", {("amenity", "police")}),
    ("fire", {("amenity", "fire_station")}),
    ("fuel", {("amenity", "fuel")}),
    ("shop", {("shop", "supermarket"), ("shop", "convenience")}),
    ("transport", {("amenity", "bus_station"), ("amenity", "ferry_terminal"), ("railway", "station"), ("railway", "halt"), ("aeroway", "aerodrome")}),
]
WATER = {"water_well": "well", "spring": "spring"}
DUPLICATE_METERS = 200
# The app refuses a longer list: PlaceIndex.countLimit.
MAX_PLACES = 250_000
MAX_BLOB = 32 << 20
# The app refuses an archive with a larger packed tile, and it unpacks a tile without a limit.
MAX_TILE = 2 << 20
MAX_UNPACKED_TILE = 8 << 20
# The library of the app reads these values from the metadata and not from the header.
REFUSED_METADATA = {"tiles", "bounds", "center", "minzoom", "maxzoom", "scheme", "encoding"}


# MARK: OpenStreetMap PBF, https://wiki.openstreetmap.org/wiki/PBF_Format

def varint(data, i):
    value = shift = 0
    while True:
        byte = data[i]
        i += 1
        value |= (byte & 127) << shift
        if byte < 128:
            return value, i
        shift += 7


def fields(data):
    i = 0
    while i < len(data):
        key, i = varint(data, i)
        kind = key & 7
        if kind == 0:
            value, i = varint(data, i)
        elif kind == 2:
            size, i = varint(data, i)
            if i + size > len(data):
                raise ValueError("The OpenStreetMap file is damaged")
            value, i = data[i:i + size], i + size
        elif kind in (1, 5):
            size = 8 if kind == 1 else 4
            value, i = data[i:i + size], i + size
        else:
            raise ValueError("The OpenStreetMap file is damaged")
        yield key >> 3, value


def packed(data):
    result, value, shift = [], 0, 0
    for byte in data:
        value |= (byte & 127) << shift
        if byte < 128:
            result.append(value)
            value = shift = 0
        else:
            shift += 7
    return result


def signed(value):
    return value >> 1 ^ -(value & 1)


def deltas(values):
    result, total = [], 0
    for value in values:
        total += signed(value)
        result.append(total)
    return result


def blobs(path):
    """Yields the type of each block, its position and its size."""
    with open(path, "rb") as file:
        while head := file.read(4):
            header = dict(fields(file.read(struct.unpack(">I", head)[0])))
            if header[3] > MAX_BLOB:
                raise ValueError("The OpenStreetMap file is damaged")
            yield header[1].decode(), file.tell(), header[3]
            file.seek(header[3], 1)


def block(path, position, size):
    with open(path, "rb") as file:
        file.seek(position)
        blob = dict(fields(file.read(size)))
    if 1 in blob:
        return blob[1]
    if 3 not in blob:
        raise ValueError("The compression of the OpenStreetMap file is not supported")
    return zlib.decompressobj().decompress(blob[3], MAX_BLOB)


def groups(data):
    """The strings, the scale and the groups of one block."""
    strings, parts, scale = [], [], [100, 0, 0]
    for number, value in fields(data):
        if number == 1:
            strings = [text.decode("utf-8", "replace") for _, text in fields(value)]
        elif number == 2:
            parts.append(value)
        elif number in (17, 19, 20):
            scale[{17: 0, 19: 1, 20: 2}[number]] = value
    return strings, scale, parts


def kind_of(tags):
    if tags.get("access") in ("private", "no") or tags.get("disused") == "yes" or tags.get("abandoned") == "yes":
        return None
    if tags.get("opening_hours", "").strip().lower() in ("closed", "off"):
        return None
    return next((name for name, pairs in KINDS if any(tags.get(key) == value for key, value in pairs)), None)


def read_shapes(job):
    """Pass 1: the ways and relations that are places."""
    strings, _, parts = groups(block(*job))
    ways, relations = [], []
    for part in parts:
        for number, value in fields(part):
            if number not in (3, 4):
                continue
            item = dict(fields(value))
            tags = dict(zip((strings[k] for k in packed(item.get(2, b""))), (strings[v] for v in packed(item.get(3, b"")))))
            if not kind_of(tags):
                continue
            if number == 3:
                ways.append((item[1], tags, deltas(packed(item.get(8, b"")))))
            else:
                members = zip(packed(item.get(8, b"")), deltas(packed(item.get(9, b""))), packed(item.get(10, b"")))
                relations.append((item[1], tags, [ref for role, ref, kind in members if kind == 1 and strings[role] != "inner"]))
    return ways, relations


def read_members(job, wanted):
    """Pass 2: the ways that are parts of these relations."""
    _, _, parts = groups(block(*job))
    found = {}
    for part in parts:
        for number, value in fields(part):
            if number == 3:
                item = dict(fields(value))
                if item[1] in wanted:
                    found[item[1]] = deltas(packed(item.get(8, b"")))
    return found


def read_nodes(job, wanted):
    """Pass 3: the nodes that are places, and the positions of the nodes in the shapes."""
    strings, (granularity, lat0, lon0), parts = groups(block(*job))
    places, positions = [], {}

    def add(number, lat, lon, tags):
        point = ((lon0 + granularity * lon) / 1e9, (lat0 + granularity * lat) / 1e9)
        if number in wanted:
            positions[number] = point
        if tags and kind_of(tags):
            places.append((number, tags, point))

    for part in parts:
        for number, value in fields(part):
            item = dict(fields(value)) if number in (1, 2) else {}
            if number == 1:
                tags = {strings[k]: strings[v] for k, v in zip(packed(item.get(2, b"")), packed(item.get(3, b"")))}
                add(signed(item[1]), signed(item[8]), signed(item[9]), tags)
            elif number == 2:
                texts = iter(packed(item.get(10, b"")))
                for node, lat, lon in zip(*(deltas(packed(item[key])) for key in (1, 8, 9))):
                    tags = {}
                    while key := next(texts, 0):
                        tags[strings[key]] = strings[next(texts)]
                    add(node, lat, lon, tags)
    return places, positions


# MARK: PMTiles, https://github.com/protomaps/PMTiles/blob/main/spec/v3/spec.md

def unpack(data, limit):
    stream = zlib.decompressobj(31)
    result = stream.decompress(data, limit)
    if not stream.eof:
        raise ValueError("A block of the tile archive is damaged or too large")
    return result

def check_tiles(path):
    """Unpacks each tile and returns the date of the OpenStreetMap data in the archive."""
    with open(path, "rb") as file:
        def read(start, size):
            file.seek(start)
            return file.read(size)
        root, root_size, meta, meta_size, leaves, _, tiles, _ = struct.unpack("<8Q", read(8, 64))
        metadata = json.loads(unpack(read(meta, meta_size), MAX_BLOB))
        if found := REFUSED_METADATA & metadata.keys():
            raise ValueError(f"The app refuses the metadata {', '.join(sorted(found))}")
        directories, seen = [(root, root_size)], set()
        while directories:
            data = unpack(read(*directories.pop()), MAX_BLOB)
            count, i = varint(data, 0)
            values = packed(data[i:])
            runs, sizes, starts = (values[count * part:count * (part + 1)] for part in (1, 2, 3))
            end = 0
            for run, size, start in zip(runs, sizes, starts):
                start = start - 1 if start else end
                end = start + size
                if run == 0:
                    directories.append((leaves + start, size))
                elif start not in seen:
                    seen.add(start)
                    if size > MAX_TILE:
                        raise ValueError("A tile is too large for the app")
                    unpack(read(tiles + start, size), MAX_UNPACKED_TILE)
    return metadata.get("planetiler:osm:osmosisreplicationtime", "")[:10] or "an unknown date"

# MARK: Places

def distance(a, b):
    """Meters between two near points."""
    x = math.radians(b[0] - a[0]) * math.cos(math.radians((a[1] + b[1]) / 2))
    return 6_371_000 * math.hypot(x, math.radians(b[1] - a[1]))


def entry(prefix, number, tags, point):
    kind = kind_of(tags)
    # A hospital point without a name can be a first-aid post, so its type is uncertain.
    if kind == "hospital" and prefix == "n" and not tags.get("name", "").strip() and tags.get("emergency") != "yes":
        kind = "clinic"
    result = {"id": f"{prefix}{number}", "kind": kind, "lon": round(point[0], 6), "lat": round(point[1], 6)}
    # The position of an outline is its middle and not the entrance.
    if prefix != "n":
        result["area"] = True
    if name := tags.get("name", "").strip():
        result["name"] = name
    names = {code: tags[f"name:{code}"].strip() for code in LANGUAGES if tags.get(f"name:{code}", "").strip() not in ("", name)}
    if names:
        result["names"] = names
    if street := tags.get("addr:street", "").strip():
        result["address"] = " ".join(filter(None, [street, tags.get("addr:housenumber", "").strip()]))
    if result["kind"] == "water":
        result["water"] = WATER.get(tags.get("man_made")) or WATER.get(tags.get("natural")) or "tap"
        if "no" in (tags.get("drinking_water"), tags.get("drinking_water:legal")):
            result["notForDrinking"] = True
    return result


def without_duplicates(places):
    """Some places are in the data as an outline and as a point. The outline stays."""
    kept, seen = [], {}
    for place in sorted(places, key=lambda item: (not item.get("area", False), item["id"])):
        same = seen.setdefault((place["kind"], place["name"].casefold()), []) if "name" in place else []
        point = (place["lon"], place["lat"])
        if place.get("area"):
            same.append(point)
        elif any(distance(point, outline) < DUPLICATE_METERS for outline in same):
            continue
        kept.append(place)
    return sorted(kept, key=lambda item: item["id"])


def extract(command, tries=5, pause=30):
    """One lost connection stops the extract, and the places before it take long. Each start writes the file again."""
    for left in reversed(range(tries)):
        if not subprocess.run(command, check=not left).returncode:
            return
        time.sleep(pause)


def build_places(path, box):
    with ProcessPoolExecutor() as pool:
        # A chunk has one copy of the wanted objects. One copy for each block of a large country never ends.
        return find_places(path, box, lambda work, *lists: pool.map(work, *lists, chunksize=len(lists[0]) // (4 * os.cpu_count()) + 1))


def find_places(path, box, run=map):
    west, south, east, north = box
    jobs, date = [], None
    for kind, position, size in blobs(path):
        if kind == "OSMData":
            jobs.append((path, position, size))
        elif stamp := dict(fields(block(path, position, size))).get(32):
            date = datetime.fromtimestamp(stamp, timezone.utc).date().isoformat()
    if not date:
        raise ValueError("The OpenStreetMap file has no data date")
    ways, relations = [], []
    for some_ways, some_relations in run(read_shapes, jobs):
        ways += some_ways
        relations += some_relations
    members = {ref for _, _, refs in relations for ref in refs}
    lines = {}
    if members:
        for found in run(read_members, jobs, [members] * len(jobs)):
            lines |= found
    wanted = {node for _, _, nodes in ways for node in nodes} | {node for nodes in lines.values() for node in nodes}
    places, positions = [], {}
    for some_places, some_positions in run(read_nodes, jobs, [wanted] * len(jobs)):
        places += [entry("n", *place) for place in some_places]
        positions |= some_positions
    shapes = [("w", number, tags, nodes) for number, tags, nodes in ways]
    shapes += [("r", number, tags, [node for ref in refs for node in lines.get(ref, [])]) for number, tags, refs in relations]
    for prefix, number, tags, nodes in shapes:
        points = [positions[node] for node in nodes if node in positions]
        if points:
            lons, lats = zip(*points)
            places.append(entry(prefix, number, tags, ((min(lons) + max(lons)) / 2, (min(lats) + max(lats)) / 2)))
    inside = [place for place in places if west <= place["lon"] <= east and south <= place["lat"] <= north]
    return {"format": 1, "date": date, "places": without_duplicates(inside)}


def read_outline(path):
    """The rings of a .poly file of Geofabrik. A hole (!) stays filled, because its tiles do no harm."""
    rings, ring = [], None
    for line in path.read_text().splitlines()[1:]:
        words = line.split()
        if len(words) == 2:
            if ring is not None:
                ring.append(tuple(map(float, words)))
        elif words == ["END"]:
            if ring:
                rings.append(ring)
            ring = None
        elif words:
            ring = None if words[0].startswith("!") else []
    if not rings or any(len(ring) < 4 for ring in rings):
        raise SystemExit(f"{path} has no correct outline")
    return rings


def read_box(text):
    if not re.fullmatch(r"-?[\d.]+(,-?[\d.]+){3}", text):
        raise argparse.ArgumentTypeError("Use west,south,east,north")
    west, south, east, north = box = tuple(map(float, text.split(",")))
    if not (-180 <= west < east <= 180 and -85 <= south < north <= 85):
        raise argparse.ArgumentTypeError("The box is not correct")
    return box


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--osm", required=True, type=Path, help="OpenStreetMap file (.osm.pbf)")
    parser.add_argument("--tiles", required=True, help="Protomaps archive: a file or an HTTPS address")
    area = parser.add_mutually_exclusive_group(required=True)
    area.add_argument("--outline", type=Path, help="Outline of a country (.poly). The map has only the tiles that touch it.")
    area.add_argument("--box", type=read_box, help="west,south,east,north in degrees. Write --box=-1,2,3,4 for a negative number.")
    parser.add_argument("--maxzoom", type=int, default=15)
    parser.add_argument("output", type=Path, help="a new folder")
    options = parser.parse_args()
    if not shutil.which("pmtiles"):
        parser.error("Install pmtiles")
    if options.output.exists():
        parser.error("The output folder exists")
    rings = read_outline(options.outline) if options.outline else []
    lons, lats = zip(*(point for ring in rings for point in ring)) if rings else ((), ())
    box = options.box or (min(lons), min(lats), max(lons), max(lats))
    places = build_places(options.osm, box)
    if len(places["places"]) > MAX_PLACES:
        raise SystemExit(f"The app accepts {MAX_PLACES} places at most, and this area has {len(places['places'])}")
    # A failed run leaves no output folder.
    work = options.output.with_name(options.output.name + ".part")
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    (work / "places.json").write_text(json.dumps(places, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    region = work / "region.json"
    region.write_text(json.dumps({"type": "MultiPolygon", "coordinates": [[ring] for ring in rings]}))
    extract(["pmtiles", "extract", options.tiles, work / "map.pmtiles",
             f"--region={region}" if rings else "--bbox=" + ",".join(map(str, box)), f"--maxzoom={options.maxzoom}"])
    region.unlink()
    tiles_date = check_tiles(work / "map.pmtiles")
    work.rename(options.output)
    counts = {name: sum(place["kind"] == name for place in places["places"]) for name, _ in KINDS}
    print(f"{options.tiles}: data of {tiles_date}")
    print(f"{options.osm}: data of {places['date']}")
    print("Places:", ", ".join(f"{name} {count}" for name, count in counts.items()))


if __name__ == "__main__":
    main()
