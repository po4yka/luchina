#!/usr/bin/env python3
"""Builds the `routes.tar` file of a map package from an OpenStreetMap file. See docs/MAPS.md."""

import argparse
import hashlib
import io
import json
import re
import sqlite3
import struct
import subprocess
import sys
import tarfile
import tempfile
import zipfile
import zlib
from pathlib import Path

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


def side_of(regions):
    """The side is one for the complete area, because the extract of a country can have no correct border."""
    codes = regions.split(",")
    if wrong := [code for code in codes if not re.fullmatch("[A-Z]{2}", code) or code in ("EU", "UN")]:
        raise argparse.ArgumentTypeError(f"{', '.join(wrong)} is not the code of a country, for example CY or ZA,LS")
    sides = {"left" if code in LEFT else "right" for code in codes}
    if len(sides) > 1:
        raise argparse.ArgumentTypeError("The countries have traffic on different sides. Make a separate map for each side")
    return sides.pop()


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


def area_file():
    """An OpenStreetMap file with one border around the complete world. The border tool makes its database from this file."""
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

    texts = ["", "type", "boundary", "administrative", "admin_level", "2", "name", "Area", "outer"]
    tags = field(2, packed([1, 2, 4, 6])) + field(3, packed([2, 3, 5, 7]))
    degrees = 10_000_000
    nodes = field(1, steps([1, 2, 3, 4])) + field(8, steps([y * degrees for y in (-89, -89, 89, 89)])) + field(9, steps([x * degrees for x in (-180, 180, 180, -180)]))
    way = field(1, 1) + tags + field(8, steps([1, 2, 3, 4, 1]))
    relation = field(1, 1) + tags + field(8, packed([8])) + field(9, steps([1])) + field(10, packed([1]))
    table = field(1, b"".join(field(1, text.encode()) for text in texts))
    return part(b"OSMHeader", field(4, b"OsmSchema-V0.6") + field(4, b"DenseNodes")) + b"".join(
        part(b"OSMData", table + field(2, group)) for group in (field(2, nodes), field(3, way), field(4, relation)))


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
    parser.add_argument("--regions", required=True, type=side_of, dest="side", help="the countries of the area as in the manifest, for example CY or FR,ES")
    parser.add_argument("output", type=Path, help="a new file, for example routes.tar. The script also writes roads.json next to it.")
    options = parser.parse_args()
    facts = options.output.with_name("roads.json")
    if options.output.exists() or facts.exists():
        parser.error("The output file exists")
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        builder = unpack(options.tool, work / "tool")
        tiles = work / "tiles"
        tiles.mkdir()
        setup = work / "valhalla.json"
        database = borders(builder, work) if options.side == "left" else None
        setup.write_text(json.dumps(config(tiles, database)), encoding="utf-8")
        run(builder, "-c", setup, options.osm)
        crossings = check_side(tiles, options.side)
        count = pack(tiles, options.output)
    # The app gives routes in a country with traffic on the left side only if this file confirms the side.
    facts.write_text(json.dumps({"format": 1, "side": options.side}) + "\n", encoding="utf-8")
    print(f"{count} road tiles, {options.output.stat().st_size} bytes, traffic on the {options.side} side at {crossings} crossings")


if __name__ == "__main__":
    main()
