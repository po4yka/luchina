#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["rasterio==1.5.2", "numpy==2.5.5", "scipy==1.18.1"]
# ///
"""Downloads the mosaics of a country and makes the files and the manifest of its image package. It signs and publishes nothing. See docs/MAPS.md."""

import argparse
import calendar
import http.client
import importlib.util
import json
import os
import subprocess
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
COUNTRIES = json.loads((HERE / "image-countries.json").read_text())
CATALOG = "https://catalogue.dataspace.copernicus.eu/odata/v1/Products?"
STORAGE = "https://eodata.dataspace.copernicus.eu"
BANDS = ("B02.tif", "B03.tif", "B04.tif")

spec = importlib.util.spec_from_file_location("build_images", HERE / "build-images.py")
images = importlib.util.module_from_spec(spec)
spec.loader.exec_module(images)


def get(address, tries=5, pause=5):
    """The body of an address. It starts again after a lost connection and after an error of the server."""
    for left in reversed(range(tries)):
        try:
            with urllib.request.urlopen(address, timeout=60) as response:
                return response.read()
        except (OSError, http.client.HTTPException) as error:
            if not left or isinstance(error, urllib.error.HTTPError) and error.code < 500:
                raise
            time.sleep(pause)


def load(command, environment, tries=8, pause=30):
    """The storage closes slow connections. The command gets only files that are missing or have a different size, so each start continues."""
    for left in reversed(range(tries)):
        if not subprocess.run(command, env=environment, check=not left).returncode:
            return
        time.sleep(pause)


def box_of(rings, north=90):
    longitudes, latitudes = zip(*(point for ring in rings for point in ring))
    return min(longitudes), min(latitudes), max(longitudes), min(max(latitudes), north)


def last_day(quarter):
    year, number = quarter.split("-Q")
    month = int(number) * 3
    return f"{year}-{month:02}-{calendar.monthrange(int(year), month)[1]}"


def find_mosaics(quarter, box, wanted, get=get):
    """The names, paths and sizes of the mosaics that touch one of the wanted tiles."""
    west, south, east, north = box
    area = ",".join(f"{x} {y}" for x, y in ((west, south), (east, south), (east, north), (west, north), (west, south)))
    query = (f"Collection/Name eq 'GLOBAL-MOSAICS' and startswith(Name,'Sentinel-2_mosaic_{quarter.replace('-', '_')}_') "
             f"and OData.CSC.Intersects(area=geography'SRID=4326;POLYGON(({area}))')")
    address = CATALOG + urllib.parse.urlencode({"$filter": query, "$orderby": "Name asc", "$top": 1000}, quote_via=urllib.parse.quote)
    found = {}
    while address:
        page = json.loads(get(address))
        for product in page["value"]:
            shape = product["GeoFootprint"]
            parts = [shape["coordinates"]] if shape["type"] == "Polygon" else shape["coordinates"]
            rings = [part[0] for part in parts]
            # The box of the mosaic is small. The box of a large country has millions of tiles.
            if images.cover(box_of(rings), rings)[-1] & wanted:
                found[product["Name"]] = product["S3Path"]
        address = page.get("@odata.nextLink")
    return found


def manifest(slug, country):
    year = country["quarter"][:4]
    return {
        "format": 1, "id": f"images.{slug}", "type": "images", "version": country["version"], "minimumApp": "0.10.0",
        "name": {language: country[language] for language in ("en", "ru")}, "published": last_day(country["quarter"]), "regions": [country["region"]],
        "license": "Copernicus Sentinel Data Legal Notice", "attribution": f"Contains modified Copernicus Sentinel data {year}",
        "source": "https://sentinels.copernicus.eu/documents/247904/690755/Sentinel_Data_Legal_Notice",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("country", choices=COUNTRIES)
    parser.add_argument("--folder", type=Path, required=True, help="the work folder. Each country gets its own folder in it")
    parser.add_argument("--list", action="store_true", help="only show the mosaics")
    options = parser.parse_args()
    country, folder = COUNTRIES[options.country], options.folder / options.country
    folder.mkdir(parents=True, exist_ok=True)
    outline = folder / "outline.poly"
    if not outline.exists():
        outline.write_bytes(get(f"https://download.geofabrik.de/{country['outline']}.poly"))
    rings = images.read_outline(outline)
    box = box_of(rings, country.get("north", 90))
    wanted = images.cover(box, rings)[-1]
    mosaics = find_mosaics(country["quarter"], box, wanted)
    print(json.dumps({"box": box, "tiles of the largest zoom": len(wanted), "mosaics": len(mosaics)}), flush=True)
    if not mosaics:
        raise SystemExit("The catalog has no mosaics for this quarter")
    if options.list:
        return
    # The storage is not from Amazon and does not have the newer checksums.
    environment = os.environ | {"AWS_RESPONSE_CHECKSUM_VALIDATION": "when_required"}
    for number, (name, path) in enumerate(mosaics.items(), 1):
        # A file gets its name only when it is complete, and a check on the server takes 10 seconds.
        if all((folder / "mosaics" / name / band).exists() for band in BANDS):
            continue
        print(f"{number}/{len(mosaics)} {name}", flush=True)
        load(["aws", "s3", "sync", f"s3:/{path}", folder / "mosaics" / name, "--profile", "copernicus", "--endpoint-url", STORAGE, "--no-progress", "--only-show-errors",
              "--exclude", "*", *(word for band in BANDS for word in ("--include", band))], environment)
        if missing := [band for band in BANDS if not (folder / "mosaics" / name / band).exists()]:
            raise SystemExit(f"{name} has no {missing}")
    subprocess.run([HERE / "build-images.py", *(folder / "mosaics" / name for name in mosaics), "--box=" + ",".join(map(str, box)), "--outline", outline,
                    "--output", folder / "files"], check=True)
    (folder / "manifest.json").write_text(json.dumps(manifest(options.country, country), ensure_ascii=False, indent=2) + "\n")
    print(f"Look at {folder / 'files'} before you sign it")


if __name__ == "__main__":
    main()
