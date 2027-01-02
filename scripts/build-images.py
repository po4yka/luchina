#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["rasterio==1.5.2", "numpy==2.5.5", "scipy==1.18.1"]
# ///
"""Makes the file of an image package from Sentinel-2 mosaics. See docs/MAPS.md."""

import argparse
import importlib.util
import json
import os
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
from functools import lru_cache
from itertools import combinations
from pathlib import Path

import numpy
import rasterio
from rasterio.enums import Resampling
from rasterio.errors import NotGeoreferencedWarning
from rasterio.features import rasterize
from rasterio.io import MemoryFile
from rasterio.transform import Affine, from_bounds
from rasterio.vrt import WarpedVRT
from rasterio.warp import transform, transform_bounds
from rasterio.windows import Window
from scipy.sparse import coo_array
from scipy.sparse.linalg import splu

spec = importlib.util.spec_from_file_location("build_map", Path(__file__).resolve().parent / "build-map.py")
maps = importlib.util.module_from_spec(spec)
spec.loader.exec_module(maps)
read_outline = maps.read_outline

SIDE = 512
# A tile of 512 pixels has 7 m for each pixel at a latitude of 42 degrees. The images have 10 m.
ZOOMS = range(5, 14)
EDGE = math.pi * 6378137
# The app refuses an archive with a larger tile.
MAX_TILE = 2 << 20
# The grid for the correction of the colors, in meters of the Web Mercator map.
CELL = 4000
# A correction becomes three times smaller at this number of cells from the edge of a mosaic.
REACH = 8
# A Copernicus mosaic has this number of rows and columns. Its first rows and its first columns come from the scenes of the
# neighbors, which have a different correction of the haze. The scenes meet after this row and after one of these columns.
MOSAIC = 10008
TOP = 16
LEFT = 962, 968
# The number of pixels along such a line for one measurement.
PART = 400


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


def steps(source):
    """The change of the colors at the two lines in a mosaic where the scenes meet: (column of the first line, its curve, curve of the second line).

    A curve has the places along the line and the changes of red, green and blue at these places.
    """
    if not source.is_dir():
        return None

    def change(before, after):
        return numpy.where((before == empty) | (after == empty), numpy.nan, after.astype("float32") - before)

    def curve(changes, start):
        # The median ignores the borders of fields and houses, because they have no common direction.
        parts = numpy.split(changes, range(PART, changes.shape[1], PART), axis=1)
        values = numpy.array([[numpy.median(known) if len(known := line[~numpy.isnan(line)]) >= 30 else numpy.nan for line in part] for part in parts]).T
        spots = start + numpy.arange(len(parts)) * PART + numpy.array([part.shape[1] / 2 for part in parts])
        known = ~numpy.isnan(values).any(0)
        return (spots[known], values[:, known]) if known.any() else (spots[:1], numpy.zeros((3, 1)))

    rows, columns = [], []
    for path, band in bands(source):
        with rasterio.open(path) as file:
            if file.shape != (MOSAIC, MOSAIC):
                return None
            empty = 0 if file.nodata is None else file.nodata
            above, below = file.read(band, window=Window(0, TOP - 1, MOSAIC, 2))
            rows.append(change(above, below))
            strip = file.read(band, window=Window(LEFT[0] - 1, TOP, LEFT[-1] - LEFT[0] + 2, MOSAIC - TOP))
            columns.append([change(strip[:, line - LEFT[0]], strip[:, line - LEFT[0] + 1]) for line in LEFT])

    rows, columns = numpy.array(rows), numpy.array(columns)
    found = sorted(((numpy.abs(result[1]).mean(), line, result) for line, result in ((line, curve(columns[:, i], TOP)) for i, line in enumerate(LEFT))), key=lambda one: one[0])
    (noise, *_), (size, line, down) = found
    if size < 1.5 * noise:
        # A mosaic at the edge of a UTM zone has no line, and both places have only the noise of the ground. In 135 mosaics, the
        # largest value without a line was 1.46 and the smallest one with a line was 1.51.
        down = down[0], numpy.zeros_like(down[1])
    # The first line crosses the second one, so the second one has a curve for each side.
    (left, before), (right, after) = curve(rows[:, :line], 0), curve(rows[:, line:], line)
    across = numpy.concatenate([left, [line - 0.5, line + 0.5], right]), numpy.concatenate([before, before[:, -1:], after[:, :1], after], axis=1)
    return line, down, across


def level(change, column, row):
    """The values that remove the lines of a mosaic. The column and the row are places in the mosaic, with a fraction."""
    line, (rows, down), (columns, across) = change
    # The resampling mixes the two pixels at a line, so the change has the width of one pixel.
    left, top = numpy.clip(line + 0.5 - column, 0, 1), numpy.clip(TOP + 0.5 - row, 0, 1)
    if not left.any() and not top.any():
        return numpy.zeros((3,) + (1,) * column.ndim, "float32")
    return numpy.array([left * numpy.interp(row, rows, one) + top * numpy.interp(column, columns, two) for one, two in zip(down, across)], "float32")


def differences(first, second, changes):
    """The color of the second source minus the color of the first one, for each cell where both have data: {(column, row): (red, green, blue)}.

    The mosaics have the same data where they overlap. The difference is there because `level` changes the first rows and columns.
    """
    values, points = [], None
    for (path, band), (other, other_band) in zip(bands(first), bands(second)):
        with rasterio.open(path) as a, rasterio.open(other) as b:
            box = transform_bounds(b.crs, a.crs, *b.bounds)
            left, bottom, right, top = max(a.bounds[0], box[0]), max(a.bounds[1], box[1]), min(a.bounds[2], box[2]), min(a.bounds[3], box[3])
            size = a.res[0]
            columns, rows = round((right - left) / size), round((top - bottom) / size)
            if columns < 1 or rows < 1:
                return {}
            # Mosaics of one zone share a strip of 8 pixels. Other pairs can share a large area, and a part of its pixels is enough.
            step = max(1, min(columns, rows) // 400)
            columns, rows = max(1, columns // step), max(1, rows // step)
            grid = dict(crs=a.crs, transform=Affine(size * step, 0, left, 0, -size * step, top), width=columns, height=rows)
            layers = []
            for file, number in ((a, band), (b, other_band)):
                empty = 0 if file.nodata is None else file.nodata
                with WarpedVRT(file, src_nodata=empty, nodata=empty, resampling=Resampling.nearest, **grid) as vrt:
                    layers.append(numpy.ma.masked_equal(vrt.read(number).astype("float32"), empty))
            values.append(layers[1] - layers[0])
            points = points or (a.crs, grid["transform"])
    seen = ~numpy.any([numpy.ma.getmaskarray(layer) for layer in values], axis=0)
    down, across = numpy.nonzero(seen)
    if not len(down):
        return {}
    crs, place_of = points
    spots = place_of @ (across + 0.5, down + 0.5)
    colors = numpy.array([layer.data[seen] for layer in values])
    for source, change, sign in zip((first, second), changes, (-1, 1)):
        if change:
            with rasterio.open(bands(source)[0][0]) as file:
                colors += sign * level(change, *(~file.transform @ numpy.array(transform(crs, file.crs, *spots))))
    x, y = transform(crs, "EPSG:3857", *spots)
    cells = numpy.floor(numpy.array([x, y]) / CELL).astype(int)
    order = numpy.lexsort(cells)
    cells, colors = cells[:, order], colors[:, order]
    starts = numpy.flatnonzero(numpy.any(numpy.diff(cells, axis=1, prepend=cells[:, :1] - 1), axis=0))
    parts = zip(starts, [*starts[1:], len(order)])
    # The median ignores a cloud or a ship in one of the mosaics.
    return {tuple(cells[:, start].tolist()): numpy.median(colors[:, start:end], axis=1) for start, end in parts if end - start >= 30}


def corrections(sources, lines):
    """A smooth change of the colors for each source, so that neighbors agree at their edge: [(column, row, colors)].

    Two scenes can have a different correction of the haze. The difference is small, but it is a visible line on the dark sea.
    """
    boxes = []
    for source in sources:
        with rasterio.open(bands(source)[0][0]) as file:
            left, bottom, right, top = (math.floor(value / CELL) for value in transform_bounds(file.crs, "EPSG:3857", *file.bounds))
            boxes.append((left, bottom, right - left + 1, top - bottom + 1))
    starts = numpy.cumsum([0] + [width * height for _, _, width, height in boxes])
    numbers = [numpy.arange(start, end).reshape(height, width) for start, end, (_, _, width, height) in zip(starts, starts[1:], boxes)]
    pairs = [(i, j) for i, j in combinations(range(len(sources)), 2)
             if lines[i] and lines[j] and all(boxes[i][k] < boxes[j][k] + boxes[j][k + 2] and boxes[j][k] < boxes[i][k] + boxes[i][k + 2] for k in (0, 1))]
    with ThreadPoolExecutor() as pool:
        found = list(pool.map(lambda pair: differences(sources[pair[0]], sources[pair[1]], (lines[pair[0]], lines[pair[1]])), pairs))
    # Each row of the equations: first cell - second cell = difference.
    near = [(a.ravel(), b.ravel()) for grid in numbers for a, b in ((grid[1:], grid[:-1]), (grid[:, 1:], grid[:, :-1]))]
    one, two = (numpy.concatenate(side) for side in zip(*near))
    edges = [(numbers[i][y - boxes[i][1], x - boxes[i][0]], numbers[j][y - boxes[j][1], x - boxes[j][0]], value)
             for (i, j), cells in zip(pairs, found) for (x, y), value in cells.items()]
    count = starts[-1]
    if not edges:
        return [(left, bottom, numpy.zeros((3, height, width), "float32")) for left, bottom, width, height in boxes]
    first, second, value = numpy.array([edge[0] for edge in edges]), numpy.array([edge[1] for edge in edges]), numpy.array([edge[2] for edge in edges])
    one, two = numpy.concatenate([one, first]), numpy.concatenate([two, second])
    # The agreement at the edge is more important than a flat correction.
    weight = numpy.concatenate([numpy.ones(len(one) - len(first)), numpy.full(len(first), 10.0)])
    own = numpy.arange(count)
    matrix = coo_array((numpy.concatenate([weight, weight, -weight, -weight, numpy.full(count, REACH ** -2.0)]),
                        (numpy.concatenate([one, two, one, two, own]), numpy.concatenate([one, two, two, one, own]))), shape=(count, count))
    target = numpy.zeros((count, 3))
    numpy.add.at(target, first, 10 * value)
    numpy.add.at(target, second, -10 * value)
    result = splu(matrix.tocsc()).solve(target).astype("float32")
    return [(left, bottom, result[start:end].T.reshape(3, height, width)) for start, end, (left, bottom, width, height) in zip(starts, starts[1:], boxes)]


def correction(change, west, north, side):
    """The correction for each pixel of a tile."""
    left, bottom, colors = change
    offset = (numpy.arange(SIDE) + 0.5) * side / SIDE

    def between(position, count):
        position = numpy.clip(position / CELL - 0.5, 0, count - 1)
        low = numpy.minimum(position.astype(int), max(count - 2, 0))
        return low, numpy.minimum(low + 1, count - 1), (position - low).astype("float32")

    x, x2, across = between(west + offset - left * CELL, colors.shape[2])
    y, y2, down = between(north - offset - bottom * CELL, colors.shape[1])
    rows = colors[:, y] * (1 - down)[:, None] + colors[:, y2] * down[:, None]
    return rows[:, :, x] * (1 - across) + rows[:, :, x2] * across


def places(file, west, north, side):
    """The column and the row in a file for each pixel of a tile."""
    # The map projection is almost straight in a tile, so a few exact points are enough.
    points = numpy.linspace(0, SIDE, 9)
    x, y = numpy.meshgrid(west + points * side / SIDE, north - points * side / SIDE)
    column, row = ~file.transform @ numpy.array(transform("EPSG:3857", file.crs, x.ravel(), y.ravel()))
    weight = numpy.array([numpy.interp(numpy.arange(SIDE) + 0.5, points, one) for one in numpy.eye(9)]).T
    return tuple(weight @ values.reshape(9, 9) @ weight.T for values in (column, row))


def open_source(source, change=None, line=None):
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
    return extent, result, change, line


def touches(extent, tile):
    left, bottom, right, top = extent
    side = 2 * EDGE / 2 ** tile[0]
    west, north = tile[1] * side - EDGE, EDGE - tile[2] * side
    return left <= west + side and right >= west and bottom <= north and top >= north - side


def picture(sources, tile, white):
    """Red, green, blue and alpha. The first source with data for a pixel wins."""
    _, x, y = tile
    window = Window(x * SIDE, y * SIDE, SIDE, SIDE)
    color, seen = numpy.zeros((3, SIDE, SIDE), "float32"), numpy.zeros((SIDE, SIDE), bool)
    side = 2 * EDGE / 2 ** ZOOMS[-1]
    west, north = x * side - EDGE, EDGE - y * side
    for extent, source, change, line in sources:
        if not touches(extent, tile):
            continue
        layers = [(vrt.read(band, window=window).astype("float32"), empty) for vrt, band, empty in source]
        new = ~seen & numpy.all([layer != empty for layer, empty in layers], axis=0)
        shift = numpy.zeros((3, 1, 1), "float32") if change is None else correction(change, west, north, side)
        if line:
            shift = shift + level(line, *places(source[0][0].src_dataset, west, north, side))
        for target, (layer, _), more in zip(color, layers, shift):
            target[new] = (layer + more)[new]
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
    local, wanted = threading.local(), cover(box, rings)
    with ThreadPoolExecutor() as pool:
        lines = list(pool.map(steps, sources))
        extents = list(pool.map(lambda source: open_source(source)[0], sources))
    missing, changes = [], corrections(sources, lines)

    def make(tile, save, ready=None):
        """Makes a tile from its children, so only the largest zoom level reads the sources."""
        zoom, x, y = tile
        if tile not in wanted[zoom - ZOOMS[0]]:
            return None
        if ready and tile in ready:
            return ready[tile]
        if zoom == ZOOMS[-1]:
            if not hasattr(local, "open"):
                # A dataset works in one thread only. All mosaics of a large country, open in each thread, need more than 25 GB of memory.
                local.open = lru_cache(16)(lambda number: open_source(sources[number], changes[number], lines[number]))
            image = picture([local.open(number) for number, extent in enumerate(extents) if touches(extent, tile)], tile, white)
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

    # On an exFAT disk the identity of an empty file changes at the first write, and SQLite then refuses this connection.
    with closing(sqlite3.connect(output)) as data:
        data.execute("CREATE TABLE metadata (name TEXT, value TEXT)")
    with closing(sqlite3.connect(output)) as data, data:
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
        # Without it, pmtiles reads the full table for each tile.
        data.execute("CREATE UNIQUE INDEX tile_index ON tiles (zoom_level, tile_column, tile_row)")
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
    # Each thread keeps the bands of 16 sources open.
    _, most = resource.getrlimit(resource.RLIMIT_NOFILE)
    resource.setrlimit(resource.RLIMIT_NOFILE, (10240 if most == resource.RLIM_INFINITY else min(10240, most), most))
    warnings.simplefilter("ignore", NotGeoreferencedWarning)
    target = options.output / "images.pmtiles"
    if target.exists():
        raise SystemExit(f"{target} exists")
    options.output.mkdir(parents=True, exist_ok=True)
    # The table and the copy that pmtiles makes have the size of the archive, and the system disk can be too small for them.
    with tempfile.TemporaryDirectory(dir=options.output, ignore_cleanup_errors=True) as folder:
        table = Path(folder) / "images.mbtiles"
        count, missing = build(options.sources, options.box, table, options.white, options.quality, options.outline and read_outline(options.outline))
        if not count:
            raise SystemExit("The sources have no data in this box")
        # The file gets its name only after the check.
        part = options.output / "part.pmtiles"
        part.unlink(missing_ok=True)
        for command in (["convert", table, part], ["verify", part]):
            result = subprocess.run(["pmtiles", *command], env=os.environ | {"TMPDIR": folder}, stdout=subprocess.PIPE, text=True)
            if result.returncode:
                raise SystemExit(f"pmtiles failed: {result.stdout[-500:]}")
        part.rename(target)
    print(json.dumps({"tiles": count, "bytes": target.stat().st_size, "without data": f"{missing:.1%}"}))


if __name__ == "__main__":
    main()
