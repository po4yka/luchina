#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["rasterio==1.5.2", "numpy==2.5.5"]
# ///
"""Makes the file of an image package from Sentinel-2 mosaics. See docs/MAPS.md."""

import argparse
import json
import math
import resource
import shutil
import sqlite3
import subprocess
import tempfile
import threading
import warnings
from concurrent.futures import ThreadPoolExecutor
from contextlib import closing
from pathlib import Path

import numpy
import rasterio
from rasterio.enums import Resampling
from rasterio.errors import NotGeoreferencedWarning
from rasterio.features import rasterize
from rasterio.io import MemoryFile
from rasterio.transform import Affine, from_bounds
from rasterio.vrt import WarpedVRT
from rasterio.warp import transform_bounds
from rasterio.windows import Window

SIDE = 512
# A tile of 512 pixels has 7 m for each pixel at a latitude of 42 degrees. The images have 10 m.
ZOOMS = range(5, 14)
EDGE = math.pi * 6378137
# The app refuses an archive with a larger tile.
MAX_TILE = 2 << 20


def read_box(text):
    try:
        west, south, east, north = box = tuple(map(float, text.split(",")))
    except ValueError:
        raise argparse.ArgumentTypeError("Use west,south,east,north") from None
    if not (-180 <= west < east <= 180 and -85 <= south < north <= 85):
        raise argparse.ArgumentTypeError("The box is not correct")
    return box


def place(longitude, latitude, zoom):
    """The column and the row of a point, with a fraction."""
    return (longitude + 180) / 360 * 2 ** zoom, (1 - math.asinh(math.tan(math.radians(latitude))) / math.pi) / 2 * 2 ** zoom


def tiles(box, zoom):
    """The columns and the rows of the tiles that cover the box."""
    west, south, east, north = box
    (left, top), (right, bottom) = place(west, north, zoom), place(east, south, zoom)
    return [(zoom, x, y) for x in range(math.floor(left), math.ceil(right)) for y in range(math.floor(top), math.ceil(bottom))]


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


def cover(box, rings=None):
    """The tiles of each zoom level that touch the box and, if there are rings, one of the rings."""
    last = tiles(box, ZOOMS[-1])
    if rings:
        left, top = last[0][1:]
        shape = last[-1][2] - top + 1, last[-1][1] - left + 1
        shapes = [{"type": "Polygon", "coordinates": [[place(*point, ZOOMS[-1]) for point in ring]]} for ring in rings]
        # One pixel of this picture is one tile.
        touched = rasterize(shapes, shape, transform=Affine.translation(left, top), all_touched=True, dtype="uint8")
        last = [tile for tile in last if touched[tile[2] - top, tile[1] - left]]
    levels = [set(last)]
    for zoom in reversed(ZOOMS[:-1]):
        levels.insert(0, {(zoom, x // 2, y // 2) for _, x, y in levels[0]})
    return levels


def bands(source):
    """The files and the band numbers of red, green and blue. A Copernicus mosaic is a folder with one file for each band."""
    if source.is_dir():
        return [(source / f"{name}.tif", 1) for name in ("B04", "B03", "B02")]
    return [(source, 1), (source, 2), (source, 3)]


def open_source(source):
    size = SIDE * 2 ** ZOOMS[-1]
    grid = dict(crs="EPSG:3857", transform=from_bounds(-EDGE, -EDGE, EDGE, EDGE, size, size), width=size, height=size)
    result, extent = [], None
    for path, band in bands(source):
        file = rasterio.open(path)
        empty = 0 if file.nodata is None else file.nodata
        if math.isnan(empty):
            raise SystemExit(f"{path} marks missing data with NaN. Convert it first")
        extent = extent or transform_bounds(file.crs, "EPSG:3857", *file.bounds)
        result.append((WarpedVRT(file, src_nodata=empty, nodata=empty, resampling=Resampling.bilinear, **grid), band, empty))
    return extent, result


def picture(sources, tile, white):
    """Red, green, blue and alpha. The first source with data for a pixel wins."""
    _, x, y = tile
    window = Window(x * SIDE, y * SIDE, SIDE, SIDE)
    color, seen = numpy.zeros((3, SIDE, SIDE), "float32"), numpy.zeros((SIDE, SIDE), bool)
    side = 2 * EDGE / 2 ** ZOOMS[-1]
    west, north = x * side - EDGE, EDGE - y * side
    for (left, bottom, right, top), source in sources:
        if left > west + side or right < west or bottom > north or top < north - side:
            continue
        layers = [(vrt.read(band, window=window).astype("float32"), empty) for vrt, band, empty in source]
        new = ~seen & numpy.all([layer != empty for layer, empty in layers], axis=0)
        for target, (layer, _) in zip(color, layers):
            target[new] = layer[new]
        seen |= new
        if seen.all():
            break
    # A display is brighter than the reflectance of the ground, so the dark parts need more light.
    light = numpy.clip(color / white, 0, 1) ** (1 / 1.5) * 255
    return numpy.concatenate([light.round().astype("uint8"), seen[None] * numpy.uint8(255)])


def encode(image, quality):
    count = 3 if image[3].all() else 4
    with MemoryFile() as memory:
        options = dict(driver="WEBP", width=SIDE, height=SIDE, count=count, dtype="uint8", quality=quality)
        with memory.open(**options) as file:
            file.write(image[:count])
        return memory.read()


def smaller(children):
    """One tile from the four tiles of the next zoom level. A pixel is the mean of the pixels with data."""
    empty = numpy.zeros((4, SIDE, SIDE), "uint8")
    top, bottom = ([empty if child is None else child for child in pair] for pair in (children[:2], children[2:]))
    large = numpy.block([top, bottom]).astype("float32").reshape(4, SIDE, 2, SIDE, 2)
    alpha = large[3]
    weight = alpha.sum((1, 3))
    color = (large[:3] * alpha).sum((2, 4)) / numpy.maximum(weight, 1)
    return numpy.concatenate([color.round(), (weight > 0)[None] * 255]).astype("uint8")


def build(sources, box, output, white, quality, rings=None):
    local, lock, wanted = threading.local(), threading.Lock(), cover(box, rings)
    missing = []

    def make(tile, save, ready=None):
        """Makes a tile from its children, so only the largest zoom level reads the sources."""
        zoom, x, y = tile
        if tile not in wanted[zoom - ZOOMS[0]]:
            return None
        if ready and tile in ready:
            return ready[tile]
        if zoom == ZOOMS[-1]:
            if not hasattr(local, "sources"):
                # A dataset works in one thread only.
                with lock:
                    local.sources = [open_source(source) for source in sources]
            image = picture(local.sources, tile, white)
            missing.append(int((image[3] == 0).sum()))
        else:
            image = smaller([make((zoom + 1, 2 * x + right, 2 * y + down), save, ready) for down in (0, 1) for right in (0, 1)])
        if not image[3].any():
            return None
        save.append((zoom, x, 2 ** zoom - 1 - y, encode(image, quality)))
        return image

    def branch(tile):
        save = []
        return tile, make(tile, save), save

    with closing(sqlite3.connect(output)) as data, data:
        data.execute("CREATE TABLE metadata (name TEXT, value TEXT)")
        data.execute("CREATE TABLE tiles (zoom_level INTEGER, tile_column INTEGER, tile_row INTEGER, tile_data BLOB)")
        # The app refuses zoom levels in the metadata. The archive has them in its header.
        rows = dict(name="Luchina images", format="webp", type="baselayer", bounds=",".join(map(str, box)))
        data.executemany("INSERT INTO metadata VALUES (?, ?)", [(key, str(value)) for key, value in rows.items()])

        def write(save):
            if large := [tile[:3] for tile in save if len(tile[3]) > MAX_TILE]:
                raise SystemExit(f"These tiles are too large: {large}")
            data.executemany("INSERT INTO tiles VALUES (?, ?, ?, ?)", save)

        ready = {}
        with ThreadPoolExecutor() as pool:
            for tile, image, save in pool.map(branch, sorted(wanted[-3])):
                ready[tile] = image
                write(save)
        for tile in sorted(wanted[0]):
            make(tile, save := [], ready)
            write(save)
        count = data.execute("SELECT count(*) FROM tiles").fetchone()[0]
    return count, sum(missing) / (len(wanted[-1]) * SIDE * SIDE)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, nargs="+", help="a file with red, green and blue, or a folder with B04.tif, B03.tif and B02.tif")
    parser.add_argument("--box", type=read_box, required=True, help="west,south,east,north in degrees")
    parser.add_argument("--outline", type=Path, help="a .poly file of Geofabrik. The archive has only the tiles that touch the outline")
    parser.add_argument("--white", type=float, default=3000, help="the value of the source that becomes white")
    parser.add_argument("--quality", type=int, default=75, choices=range(1, 101), metavar="1-100")
    parser.add_argument("--output", type=Path, required=True, help="the folder for images.pmtiles")
    options = parser.parse_args()
    if not shutil.which("pmtiles"):
        parser.error("Install pmtiles")
    # Each thread opens each band of each source.
    _, most = resource.getrlimit(resource.RLIMIT_NOFILE)
    resource.setrlimit(resource.RLIMIT_NOFILE, (10240 if most == resource.RLIM_INFINITY else min(10240, most), most))
    warnings.simplefilter("ignore", NotGeoreferencedWarning)
    target = options.output / "images.pmtiles"
    if target.exists():
        raise SystemExit(f"{target} exists")
    options.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        table = Path(folder) / "images.mbtiles"
        count, missing = build(options.sources, options.box, table, options.white, options.quality, options.outline and read_outline(options.outline))
        if not count:
            raise SystemExit("The sources have no data in this box")
        # The file gets its name only after the check.
        part = options.output / "part.pmtiles"
        part.unlink(missing_ok=True)
        for command in (["convert", table, part], ["verify", part]):
            if subprocess.run(["pmtiles", *command], stdout=subprocess.DEVNULL).returncode:
                raise SystemExit("pmtiles failed")
        part.rename(target)
    print(json.dumps({"tiles": count, "bytes": target.stat().st_size, "without data": f"{missing:.1%}"}))


if __name__ == "__main__":
    main()
