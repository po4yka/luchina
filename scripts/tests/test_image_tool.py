"""Check the image tool with synthetic mosaics. Run with: uv run --with rasterio==1.5.2 python -B -m unittest scripts/tests/test_image_tool.py"""

import importlib.util
import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

READY = all(importlib.util.find_spec(name) for name in ("rasterio", "numpy")) and shutil.which("pmtiles")
if READY:
    import numpy
    import rasterio
    from rasterio.transform import from_origin

    spec = importlib.util.spec_from_file_location("build_images", Path(__file__).resolve().parents[1] / "build-images.py")
    tool = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tool)

BOX = (1.51, 42.485, 1.54, 42.515)


def mosaic(folder, columns, colors, empty=-32768):
    """A folder as Copernicus sends it: one file for each band, UTM, 10 m. Only some columns have data."""
    folder.mkdir()
    for name, value in zip(("B04", "B03", "B02"), colors):
        data = numpy.full((600, 600), empty, "int16")
        data[:, columns] = value
        # UTM zone 31 north. The square covers the box.
        with rasterio.open(folder / f"{name}.tif", "w", driver="GTiff", width=600, height=600, count=1, dtype="int16", nodata=empty,
                           crs="EPSG:32631", transform=from_origin(375500, 4708500, 10, 10)) as file:
            file.write(data, 1)
    return folder


@unittest.skipUnless(READY, "rasterio or pmtiles is not installed")
class ImageToolTests(unittest.TestCase):
    def setUp(self):
        self.folder = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.folder)

    def test_two_mosaics_become_one_archive(self):
        west = mosaic(self.folder / "west", slice(0, 300), (3000, 0, 0))
        all_columns = mosaic(self.folder / "all", slice(0, 600), (0, 3000, 0))
        table, target = self.folder / "a.mbtiles", self.folder / "a.pmtiles"
        count, missing = tool.build([west, all_columns], BOX, table, 3000, 75)
        self.assertEqual(count, sum(len(tool.tiles(BOX, zoom)) for zoom in tool.ZOOMS))
        subprocess.run(["pmtiles", "convert", table, target], check=True, capture_output=True)
        subprocess.run(["pmtiles", "verify", target], check=True, capture_output=True)
        # The rows of the table start in the south, and the rows of the archive start in the north.
        for zoom, x, y in tool.tiles(BOX, 13):
            tile = subprocess.run(["pmtiles", "tile", target, str(zoom), str(x), str(y)], check=True, capture_output=True).stdout
            self.assertEqual(tile[8:12], b"WEBP")
        header = json.loads(subprocess.run(["pmtiles", "show", "--header-json", target], check=True, capture_output=True).stdout)
        self.assertEqual((header["minzoom"], header["maxzoom"], header["tile_type"]), (5, 13, "webp"))
        metadata = json.loads(subprocess.run(["pmtiles", "show", "--metadata", target], check=True, capture_output=True).stdout)
        # The app refuses an archive with one of these values.
        self.assertFalse({"tiles", "bounds", "center", "minzoom", "maxzoom", "scheme", "encoding"} & metadata.keys())

    def test_first_source_wins_and_gaps_are_clear(self):
        west = mosaic(self.folder / "west", slice(0, 300), (3000, 0, 0))
        tile = tool.tiles(BOX, 13)[0]
        alone = tool.picture([tool.open_source(west)], tile, 3000)
        self.assertTrue((alone[3] == 0).any() and (alone[3] == 255).any())
        other = mosaic(self.folder / "other", slice(0, 600), (0, 3000, 0))
        both = tool.picture([tool.open_source(source) for source in (west, other)], tile, 3000)
        red = alone[3] == 255
        self.assertTrue((both[0][red] == 255).all() and (both[1][red] == 0).all())
        self.assertTrue((both[1][~red & (both[3] == 255)] == 255).all())

    def test_smaller_tile_keeps_the_order_of_its_children(self):
        def child(value):
            return numpy.concatenate([numpy.full((3, 512, 512), value, "uint8"), numpy.full((1, 512, 512), 255, "uint8")])
        image = tool.smaller([child(10), child(20), child(30), None])
        self.assertEqual([image[0, y, x] for y in (0, 511) for x in (0, 511)], [10, 20, 30, 0])
        self.assertEqual([image[3, y, x] for y in (0, 511) for x in (0, 511)], [255, 255, 255, 0])


if __name__ == "__main__":
    unittest.main()
