#!/usr/bin/env python3
"""Builds the `routes.tar` file of a map package from an OpenStreetMap file. See docs/MAPS.md."""

import argparse
import hashlib
import io
import json
import subprocess
import sys
import tarfile
import tempfile
import zipfile
from pathlib import Path

# The builder is a tool for a Mac only. It is no part of the app, and this script downloads nothing.
# valhalla-mobile 0.6.6 in the app contains Valhalla 3.9.2. Compare the tile format before you change this version.
TOOL = "pyvalhalla-3.9.3-cp312-abi3-macosx_15_0_arm64.whl"
SOURCE = "https://pypi.org/project/pyvalhalla/3.9.3/"
SHA256 = "6dd2f5178fceef31a0b0cdfb905243a1603dfbd9f6e77f598507f97fd0eb134f"


def unpack(wheel, folder):
    data = wheel.read_bytes()
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise ValueError(f"The checksum of the tool is not correct. Use {TOOL} from {SOURCE}")
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        archive.extractall(folder)
    builder = folder / "valhalla/bin/valhalla_build_tiles"
    builder.chmod(0o755)
    return builder


def config(tiles):
    """There are no files for borders, time zones and heights. docs/MAPS.md describes the effect."""
    return {
        "mjolnir": {
            "tile_dir": str(tiles), "concurrency": 4, "id_table_size": 1_300_000_000, "hierarchy": True, "shortcuts": True,
            "include_bicycle": False, "include_pedestrian": True, "include_driving": True, "include_driveways": True,
            "data_processing": {"use_admin_db": False},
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
    parser.add_argument("output", type=Path, help="a new file, for example routes.tar")
    options = parser.parse_args()
    if options.output.exists():
        parser.error("The output file exists")
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        builder = unpack(options.tool, work / "tool")
        tiles = work / "tiles"
        tiles.mkdir()
        setup = work / "valhalla.json"
        setup.write_text(json.dumps(config(tiles)), encoding="utf-8")
        result = subprocess.run([builder, "-c", setup, options.osm], capture_output=True, text=True)
        if result.returncode:
            sys.exit(result.stderr[-4000:] or result.stdout[-4000:])
        count = pack(tiles, options.output)
    print(f"{count} road tiles, {options.output.stat().st_size} bytes")


if __name__ == "__main__":
    main()
