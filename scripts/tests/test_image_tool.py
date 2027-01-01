"""Check the image tool with synthetic mosaics. Run with: uv run --with rasterio==1.5.2 --with scipy==1.18.1 python -B -m unittest scripts/tests/test_image_tool.py"""

import importlib.util
import io
import json
import shutil
import subprocess
import tempfile
import unittest
import urllib.error
from pathlib import Path
from unittest import mock

READY = all(importlib.util.find_spec(name) for name in ("rasterio", "numpy", "scipy")) and shutil.which("pmtiles")
if READY:
    import numpy
    import rasterio
    from rasterio.transform import from_origin

    def load(name):
        spec = importlib.util.spec_from_file_location(name.replace("-", "_"), Path(__file__).resolve().parents[1] / f"{name}.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module

    tool, country = load("build-images"), load("build-country-images")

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

    def test_lines_between_scenes_disappear(self):
        for name, value in dict(MOSAIC=600, TOP=16, LEFT=(100, 106), PART=100).items():
            self.addCleanup(setattr, tool, name, getattr(tool, name))
            setattr(tool, name, value)
        # The first columns of the mosaic come from a scene with more haze.
        source = mosaic(self.folder / "east", slice(0, 106), (300, 400, 600))
        for name, value in zip(("B04", "B03", "B02"), (200, 260, 300)):
            with rasterio.open(source / f"{name}.tif", "r+") as file:
                file.write(numpy.full((584, 494), value, "int16"), 1, window=tool.Window(106, 16, 494, 584))
                file.write(numpy.full((16, 600), 500, "int16"), 1, window=tool.Window(0, 0, 600, 16))
        line, (_, down), (_, across) = lines = tool.steps(source)
        self.assertEqual(line, 106)
        numpy.testing.assert_allclose(down.mean(1), (-100, -140, -300))
        numpy.testing.assert_allclose(across[:, -1], (-300, -240, -200))
        changes = tool.corrections([source], [lines])
        # Without a neighbor, the main part keeps its colors.
        self.assertFalse(changes[0][2].any())
        for tile in tool.tiles(BOX, 13):
            image = tool.picture([tool.open_source(source, changes[0], lines)], tile, 3000)
            self.assertLessEqual(numpy.ptp(image[:3, image[3] > 0], axis=1).max(), 1)

    def test_other_sources_and_mosaics_without_a_line_keep_their_colors(self):
        for name, value in dict(MOSAIC=600, LEFT=(100, 106), PART=30).items():
            self.addCleanup(setattr, tool, name, getattr(tool, name))
            setattr(tool, name, value)
        source = mosaic(self.folder / "ground", slice(0, 600), (200, 200, 200))
        for seed, name in enumerate(("B04", "B03", "B02")):
            with rasterio.open(source / f"{name}.tif", "r+") as file:
                file.write(numpy.random.default_rng(seed).integers(100, 900, (600, 600), "int16"), 1)
        self.assertFalse(tool.steps(source)[1][1].any())
        plain = self.folder / "plain.tif"
        with rasterio.open(plain, "w", driver="GTiff", width=600, height=600, count=3, dtype="int16", nodata=0,
                           crs="EPSG:32631", transform=from_origin(375500, 4708500, 10, 10)) as file:
            file.write(numpy.full((3, 600, 600), 2000, "int16"))
        self.assertIsNone(tool.steps(plain))
        for _, _, change in tool.corrections([source, plain], [tool.steps(source), None]):
            self.assertFalse(change.any())

    def test_neighbors_agree_at_their_edge(self):
        for name, value in dict(MOSAIC=600, LEFT=(100, 106), PART=100).items():
            self.addCleanup(setattr, tool, name, getattr(tool, name))
            setattr(tool, name, value)
        west, east = (mosaic(self.folder / name, slice(0, 600), (200, 200, 200)) for name in ("west", "east"))
        # The complete overlap is in the strip of the second mosaic, which changes by 100.
        places, flat = numpy.array([0, 600]), numpy.zeros((3, 2))
        lines = (106, (places, flat), (places, flat)), (600, (places, flat + 100), (places, flat))
        one, two = (change[2] for change in tool.corrections([west, east], lines))
        numpy.testing.assert_allclose(one, two + 100, atol=6)
        numpy.testing.assert_allclose(one, 50, atol=4)

    def test_outline_removes_the_tiles_outside(self):
        path = self.folder / "area.poly"
        # The outline is in the west half of the box. The hole and its tiles stay.
        path.write_text("none\n1\n  1.500E+00  42.48\n  1.522  42.48\n  1.522  42.52\n  1.500  42.52\n  1.500  42.48\nEND\n!2\n  1.51  42.49\n  1.52  42.49\n  1.52  42.50\n  1.51  42.49\nEND\nEND\n")
        rings = tool.read_outline(path)
        self.assertEqual(len(rings), 1)
        levels = tool.cover(BOX, rings)
        east = max(x for _, x, _ in tool.tiles(BOX, 13))
        self.assertEqual(levels[-1], {tile for tile in tool.tiles(BOX, 13) if tile[1] < east})
        self.assertEqual(tool.cover(BOX), [set(tool.tiles(BOX, zoom)) for zoom in tool.ZOOMS])
        source = mosaic(self.folder / "all", slice(0, 600), (0, 3000, 0))
        count, _ = tool.build([source], BOX, self.folder / "a.mbtiles", 3000, 75, rings)
        self.assertEqual(count, sum(map(len, levels)))

    def test_country_uses_only_the_mosaics_that_touch_it(self):
        def product(name, west, east):
            ring = [[west, 42], [east, 42], [east, 43], [west, 43], [west, 42]]
            return {"Name": name, "S3Path": f"/eodata/{name}", "GeoFootprint": {"type": "Polygon", "coordinates": [ring]}}
        pages = [{"value": [product("near", 1.4, 1.515)], "@odata.nextLink": "next"}, {"value": [product("far", 1.6, 1.7)]}]
        addresses = []

        def get(address):
            addresses.append(address)
            return json.dumps(pages[len(addresses) - 1])
        found = country.find_mosaics("2026-Q3", BOX, tool.cover(BOX)[-1], get)
        self.assertEqual(found, {"near": "/eodata/near"})
        self.assertIn("Sentinel-2_mosaic_2026_Q3_", addresses[0])
        self.assertEqual(addresses[1:], ["next"])

    def test_north_limit_removes_the_arctic(self):
        ring = [(60, 66), (61, 66), (61, 73), (60, 73), (60, 66)]
        self.assertEqual(country.box_of([ring]), (60, 66, 61, 73))
        box = country.box_of([ring], 70)
        self.assertEqual(box, (60, 66, 61, 70))
        self.assertLess(len(tool.cover(box, [ring])[-1]), len(tool.cover(country.box_of([ring]), [ring])[-1]))

    def test_a_lost_connection_starts_again(self):
        missing = urllib.error.HTTPError("https://example.org", 404, "Not Found", {}, None)
        for errors, calls in (([TimeoutError(), io.BytesIO(b"page")], 2), ([missing], 1), ([TimeoutError()] * 3, 3)):
            with mock.patch("urllib.request.urlopen", side_effect=errors) as opened:
                if calls == 2:
                    self.assertEqual(country.get("https://example.org", 3, 0), b"page")
                else:
                    with self.assertRaises(type(errors[0])):
                        country.get("https://example.org", 3, 0)
                self.assertEqual(opened.call_count, calls)

    def test_a_failed_download_starts_again(self):
        with tempfile.TemporaryDirectory() as folder:
            # Each start adds one line, and the third start is the first that is correct.
            command = ["sh", "-c", 'echo x >> "$0/n"; [ $(wc -l < "$0/n") -ge 3 ]', folder]
            with self.assertRaises(subprocess.CalledProcessError):
                country.load(command, None, 2, 0)
            country.load(command, None, 2, 0)
            self.assertEqual((Path(folder) / "n").read_text(), "x\n" * 3)

    def test_each_country_has_a_manifest(self):
        self.assertEqual([country.last_day(f"2028-Q{number}") for number in (1, 2, 3, 4)], ["2028-03-31", "2028-06-30", "2028-09-30", "2028-12-31"])
        for slug, values in country.COUNTRIES.items():
            manifest = country.manifest(slug, values)
            self.assertRegex(manifest["regions"][0], "^[A-Z]{2}$")
            self.assertTrue(manifest["name"]["en"] and manifest["name"]["ru"])

    def test_smaller_tile_keeps_the_order_of_its_children(self):
        def child(value):
            return numpy.concatenate([numpy.full((3, 512, 512), value, "uint8"), numpy.full((1, 512, 512), 255, "uint8")])
        image = tool.smaller([child(10), child(20), child(30), None])
        self.assertEqual([image[0, y, x] for y in (0, 511) for x in (0, 511)], [10, 20, 30, 0])
        self.assertEqual([image[3, y, x] for y in (0, 511) for x in (0, 511)], [255, 255, 255, 0])


if __name__ == "__main__":
    unittest.main()
