# Maps

The Map tab shows a saved area with streets and paths, and lists the places in it. It works without internet and with a locked plan. Only the meeting points, the [tracks](#tracks) and a position from a family status need an unlocked plan.

## Files of a map package

A map is a [package](PACKAGES.md) of the type `map`. The date in `published` is the date of the map data.

| File | Content |
| --- | --- |
| `map.pmtiles` | Required. A PMTiles 3 archive with vector tiles in the [Protomaps schema](https://docs.protomaps.com/basemaps/layers) 4, compressed with gzip. |
| `places.json` | Optional. Hospitals, clinics, pharmacies, water points, police, fire stations, fuel, food shops and transport from OpenStreetMap. |
| `routes.tar` | Optional. The road tiles of [Valhalla](https://github.com/valhalla/valhalla) 3. Without this file, the map has no routes and tells the user the reason. |
| `roads.json` | The side of the traffic in `routes.tar`, for example `{"format": 1, "side": "left"}`. Required for an area with traffic on the left side. |
| `addresses.sqlite` | Optional. Streets and house numbers for the [address search](#addresses). Without this file, the search finds only the listed places and tells the user the reason. |

All optional files can be missing, so an earlier package still opens. An earlier version of the app ignores the files that it does not know.

```json
{
  "format": 1,
  "date": "2026-12-25",
  "places": [
    { "id": "w194554955", "kind": "hospital", "lon": 1.533933, "lat": 42.511468, "area": true,
      "name": "Hospital de Nostra Senyora de Meritxell", "names": { "en": "Hospital of Our Lady of Meritxell" }, "address": "Avinguda Fiter i Rossell 13" }
  ]
}
```

`id` is the type and the number of the OpenStreetMap object. `area` means that the position is the middle of an outline and not the entrance. A water point also has `water` (`tap`, `spring` or `well`) and `notForDrinking` if the data says so. The app ignores a place with an unknown `kind` or a wrong position. If this file is damaged, the map still opens and the list shows an error.

Before the map opens, the app checks each directory of the archive and the metadata: all lengths must be in the file, a packed tile has a maximum of 2 MB, and the metadata cannot contain an address of tiles. If a check fails, the app shows that the file is damaged. The app does not unpack all tiles, so the signature and the check of the script protect against a tile that is very large after unpacking.

## Make a package

You need `pmtiles`, Python 3, an OpenStreetMap extract, for example from [Geofabrik](https://download.geofabrik.de), and a [Protomaps build](https://maps.protomaps.com/builds/). `--tiles` accepts a file or an HTTPS address. With an address, `pmtiles` downloads only the selected area. The server stops long requests, so the extract of a large country can fail each time. Then start [tile-relay.py](../scripts/tile-relay.py) with a port, for example `8765`, and use `--tiles http://127.0.0.1:8765/20261225.pmtiles`. The OpenStreetMap extract must cover the complete box. An extract of one country has no places on the other side of the border, but the tiles show that area. The extract of Spain does not contain the Canary Islands, so the map and the images of Spain do not show them.

For a country, use `--outline` with the `.poly` file of the same Geofabrik extract in place of `--box`. The map then has only the tiles that touch the outline. The box of France needs 11 GB, because it has parts of its neighbors, and the outline needs 5.4 GB.

```sh
./scripts/build-map.py --osm andorra-latest.osm.pbf --tiles 20261225.pmtiles --box 1.40,42.42,1.79,42.66 files/
./scripts/build-map.py --osm cyprus-latest.osm.pbf --tiles 20261225.pmtiles --outline cyprus.poly files/
```

Then write the manifest and [sign the package](PACKAGES.md#create-a-key-and-sign). Set `published` to the older one of the two dates that the script prints. Use the license `ODbL-1.0`, the attribution `© OpenStreetMap contributors` and the source `https://www.openstreetmap.org/copyright`. The script unpacks each tile and stops if a tile is damaged, larger than 2 MB, or larger than 8 MB after unpacking. It prints the date of each input and the number of places of each kind. Compare it with the previous version before you sign.

The script leaves out places with the access `private` or `no` and places that are marked as closed, disused or abandoned. A place is a hospital only with the tag `amenity=hospital`. A hospital point without a name and without `emergency=yes` is in the list of clinics, because the data does not show what it is. In the data of Andorra, 11 places have a hospital tag. The rules keep four of them. The others are six points without a name and a Reiki practice. If a place has an outline and a point with the same name within 200 m, the script removes the point. Two points or two outlines with the same name stay, because they can be two places. The reader is plain Python and uses all processor cores. Andorra (3.5 MB) takes less than one second. France (5.1 GB) took 28 minutes with the download of the tiles, at a low priority on a busy Mac.

| Area | `map.pmtiles` | `places.json` | Places |
| --- | --- | --- | --- |
| Andorra, zoom 0–15 | 8.7 MB | 30 KB | 309 |
| Georgia, zoom 0–15, box `39.9,41.0,46.8,43.6` | 338 MB | 1.8 MB | 17,097 |
| Armenia, zoom 0–15, outline | 93 MB | 0.9 MB | 9,278 |
| Cyprus, zoom 0–15, outline | 56 MB | 0.4 MB | 3,980 |
| France, zoom 0–15, outline | 5.4 GB | 18 MB | 178,822 |
| Azerbaijan, zoom 0–15, outline | 120 MB | 1.1 MB | 10,892 |
| Belgium, zoom 0–15, outline | 766 MB | 2.3 MB | 21,727 |
| Luxembourg, zoom 0–15, outline | 71 MB | 0.2 MB | 2,049 |
| Malta, zoom 0–15, outline | 8.4 MB | 0.1 MB | 1,034 |
| Moldova, zoom 0–15, outline | 167 MB | 1.5 MB | 14,175 |
| Netherlands, zoom 0–15, outline | 1.2 GB | 2.6 MB | 23,963 |
| Slovakia, zoom 0–15, outline | 459 MB | 2.7 MB | 28,346 |
| Slovenia, zoom 0–15, outline | 436 MB | 0.8 MB | 7,119 |
| Austria, zoom 0–15, outline | 1.0 GB | 4.4 MB | 41,730 |
| Bulgaria, zoom 0–15, outline | 370 MB | 2.1 MB | 22,123 |
| Croatia, zoom 0–15, outline | 384 MB | 1.3 MB | 12,393 |
| Czechia, zoom 0–15, outline | 1.1 GB | 3.6 MB | 38,742 |
| Estonia, zoom 0–15, outline | 242 MB | 0.4 MB | 3,355 |
| Hungary, zoom 0–15, outline | 512 MB | 4.0 MB | 41,227 |
| Latvia, zoom 0–15, outline | 294 MB | 0.6 MB | 5,459 |
| Lithuania, zoom 0–15, outline | 445 MB | 0.7 MB | 6,061 |
| Germany, zoom 0–15, outline | 5.3 GB | 25 MB | 225,306 |
| Italy, zoom 0–15, outline | 2.7 GB | 17 MB | 177,216 |
| Poland, zoom 0–15, outline | 2.9 GB | 12 MB | 112,751 |
| Spain, zoom 0–15, outline | 2.2 GB | 15 MB | 144,138 |
| Ukraine, zoom 0–15, outline | 2.0 GB | 11 MB | 96,097 |
| Belarus, zoom 0–15, outline | 822 MB | 3.9 MB | 30,416 |
| Denmark, zoom 0–15, outline | 601 MB | 1.1 MB | 11,872 |
| Kyrgyzstan, zoom 0–15, outline | 194 MB | 0.8 MB | 8,373 |
| Romania, zoom 0–15, outline | 739 MB | 3.5 MB | 35,816 |
| Russia, Central, zoom 0–15, outline | 2.0 GB | 10 MB | 94,853 |
| Russia, North Caucasus, zoom 0–15, outline | 303 MB | 1.3 MB | 12,703 |
| Russia, Northwest, zoom 0–15, outline | 2.5 GB | 4.6 MB | 41,717 |
| Russia, South, zoom 0–15, outline | 712 MB | 3.6 MB | 32,292 |
| Russia, Ural, zoom 0–15, outline | 1.4 GB | 3.2 MB | 29,095 |
| Russia, Volga, zoom 0–15, outline | 2.2 GB | 7.2 MB | 65,728 |
| Tajikistan, zoom 0–15, outline | 125 MB | 0.5 MB | 5,083 |
| Turkmenistan, zoom 0–15, outline | 83 MB | 0.3 MB | 2,375 |
| Uzbekistan, zoom 0–15, outline | 280 MB | 2.2 MB | 20,175 |

The app accepts 250,000 places at most (`PlaceIndex.countLimit`), because it keeps the list in memory: the 225,306 places of Germany need about 200 MB. `build-map.py` stops if an area has more places. Without zoom 15, the tiles of France need 2.5 GB.

### Road tiles

`build-map.py` does not make `routes.tar`. Use [build-routes.py](../scripts/build-routes.py) with the same OpenStreetMap file, so that the dates agree:

```bash
./scripts/build-routes.py --osm andorra-latest.osm.pbf --regions AD --tool pyvalhalla-3.9.3-cp312-abi3-macosx_15_0_arm64.whl files/routes.tar
```

`--regions` has the same country codes as `regions` in the manifest. Name each country in the area, for example `--regions TH,LA`. The script also writes `roads.json` next to `routes.tar`. Put both files in the package.

The tool is the builder in [pyvalhalla 3.9.3](https://pypi.org/project/pyvalhalla/3.9.3/) (MIT, 26 MB). The script checks its SHA-256 `6dd2f5178fceef31a0b0cdfb905243a1603dfbd9f6e77f598507f97fd0eb134f` and downloads nothing. The tool is not in the app and not in the repository. It works without a network. Andorra takes about 16 seconds and gives 3.1 MB. Georgia takes about 1.5 minutes and gives 128.7 MB. The same input gives the same file.

The app uses the released binary of valhalla-mobile 0.6.6 (22.4 MB) through the local package [RouteLibrary](../Packages/RouteLibrary/Package.swift). Swift Package Manager checks its SHA-256. The package of that project needs the complete Git history of Valhalla (1.2 GB), so the app does not use it. The binary contains Valhalla 3.9.2. The five changes between 3.9.2 and 3.9.3 do not touch the tile format, and the library compares only the first number of the version.

The script uses no file for time zones and heights, because each of them needs a separate download. It makes its own [border](#side-of-the-traffic). The effects on the routes are:

- The rules that a country has for unmarked roads are not applied, for example the default access on foot. Only the marks in the data count.
- A border crossing adds no time.
- A restriction for some hours of the day is not applied.
- Slopes do not change the time or the choice of the route.

The road tiles have a fixed grid, so they can cover more than the map. The app refuses a start or an end outside the map.

### Side of the traffic

Valhalla reads the side from a file with the borders of the countries. Each crossing in the tiles then has a mark for it. Without that file, all crossings have the mark for the right side. The side changes the penalties of the turns, the numbers of the exits at a roundabout and the choice between similar roads. One-way streets come from the marks in OpenStreetMap and not from the side.

The borders in a Geofabrik extract are not reliable for this. In the extract of the Channel Islands, Jersey has no complete border, and in the extract of Cyprus, one area has the wrong side. The script thus makes one border around the complete area and gives it the side of `--regions`. It stops if the countries have different sides or if a code is not known. After the build, it reads the mark of each crossing and stops if one of them has the wrong side. An area with both sides, for example a box at the border of Thailand and Laos, needs two packages.

The app gives routes only in these cases:

| `regions` in the manifest | `roads.json` | Routes |
| --- | --- | --- |
| Only countries with traffic on the right side | Missing, or `right` | Yes. Earlier road tiles always have the right side. |
| Only countries with traffic on the left side | `left` | Yes |
| Only countries with traffic on the left side | Missing, damaged, or `right` | No. The app tells the user the reason. |
| Missing, not known, or countries with different sides | Any | No. The app tells the user the reason. |

The list of countries with traffic on the left side is in [Routes.swift](../Luchina/Data/Routes.swift) and in the script. A test compares the two lists.

| Area | Side | Crossings, all with the correct side | `routes.tar` |
| --- | --- | --- | --- |
| Malta | Left | 67,696 | 13.2 MB |
| Cyprus | Left | 346,322 | 71.5 MB |
| Jersey and Guernsey | Left | 34,020 | 6.3 MB |
| Andorra | Right | 13,810 | 3.1 MB, the same file as before this change |

Sample routes in Malta and on the Isle of Man were calculated with both sides. Their roads and lengths are the same. With the wrong side, almost each roundabout had the exit number 2. With the left side, the numbers were 1, 2 and 3. Cars followed the one-way streets with both sides, and walks did not change. A test in the app uses the roads of Alderney: a car can use Victoria Street in one direction only.

### Lines that routes must not cross

Some lines on the map are closed to travel, and it can be dangerous to cross them. The roads in OpenStreetMap often continue over such a line. In the first road tiles of Georgia, two walks between towns near Gori went through South Ossetia for 82 km and 108 km.

`LINES` in [build-routes.py](../scripts/build-routes.py) has the relations in OpenStreetMap for these lines, by the country code in `--regions`. The script cuts each road and ferry at the border of the relation and keeps the longest part on one side. The roads on the two sides stay, so a route in the region is possible, but no route goes over the line. The build stops if the file does not contain the complete border.

| Country | Relations |
| --- | --- |
| Georgia | 1152717 (South Ossetia), 1152720 (Abkhazia) |

The borders are the ones in OpenStreetMap. The line on the ground can be at a different place and can move. A route can thus go very near to the line, and the app does not show a warning for it. The list tells only where the script cuts the roads. It is not a statement about the status of a territory.

Examine each country with a front line, a closed border or a closed region before you publish its road tiles. In Georgia, 440 trips with random ends near the two lines were calculated on foot and by car. Of these 880 requests, 197 gave a route, and no route crossed a line. This check is not done for the other countries, for example Ukraine, Moldova, Armenia, Azerbaijan and Cyprus.

### Address data

Use [build-addresses.py](../scripts/build-addresses.py) with the same OpenStreetMap file and the same box or outline as the map:

```bash
./scripts/build-addresses.py --osm andorra-latest.osm.pbf files/addresses.sqlite
```

The script needs only Python 3. It collects house numbers from points, buildings and relations, and the names of streets and settlements. A house number without a street and without a settlement is not in the file, and the script prints how many there are. It does not use `addr:interpolation`. If an address has no town, the script uses the nearest settlement.

| Area | Streets | House numbers | `addresses.sqlite` | Time |
| --- | --- | --- | --- | --- |
| Andorra | 1,048 | 343 | 0.1 MB | 2 s |
| Malta | 8,397 | 5,351 | 0.6 MB | 2 s |
| Isle of Man | 2,232 | 6,720 | 0.2 MB | 2 s |
| Bremen | 6,307 | 148,215 | 1.3 MB | 4 s |
| Cyprus | 25,456 | 28,479 | 1.8 MB | 5 s |
| Georgia | 28,239 | 136,373 | 5.5 MB | 12 s |
| Synthetic data of the size of Germany | 1,440,000 | 20,160,000 | 167 MB | – |

The last row is not real data. It repeats the structure of Bremen to measure the limits before the format was fixed. The file adds about 3 % to the map of Germany. On a Mac, the file opened in 5 ms. A search for one frequent street name with 12,190 results took 5 ms, and a search for one letter with 499,361 results took 0.18 s. An iPhone can need several times as long. The real file of Germany was not built.

### Packages that need a new version

No published map has `routes.tar`, `roads.json` or `addresses.sqlite`. Tracks work with all published maps and without a map. Routes, guidance and the address search need a new version of all 36 published maps. For each map, run the commands for the [road tiles](#road-tiles) and the [address data](#address-data) with the OpenStreetMap file of the map, add the three files to its package, increase the version and [sign it](PACKAGES.md#create-a-key-and-sign). Cyprus and Malta need `--regions CY` and `--regions MT`. They are the published countries with traffic on the left side. A new version downloads the complete map again.

## Satellite images

Images are a separate [package](PACKAGES.md) of the type `images` with one file, `images.pmtiles`. The user downloads them separately, because they have their own date and license, and a new map must not repeat their download. An image package adds a layer to a map. Without a map of the same area, the app does not show it. If the box of an image package overlaps the open map, the map has a button that shows and hides the images. The options of the map have the same switch. At accessibility text sizes, only the options have it, because the map has no space for the button. If more than one package overlaps the map, a package with the same country in `regions` wins, then the one that covers most of the map, and then the latest date. The country is first, because the box of a large country can cover a neighbor where its archive has no images. The app stores this choice.

The images replace the colors of the ground, water and vegetation. Streets, buildings, names, places and routes stay on top, in the light colors also in the dark appearance, because the dark streets have too little contrast on forest. While the images are visible, the map shows their attribution, the last day of their period and a text that they do not show the present situation. An image has 10 m for each pixel. It shows forest, fields, snow, lakes and large rivers, but no houses and no paths. It is sharp up to zoom 13. Below zoom 5, the map shows no images.

`images.pmtiles` is a PMTiles 3 archive with WebP tiles of 512 pixels, zoom 5–13. The app checks its header, directories and metadata in the same way as those of the map. A version with tiles that the app refuses does not install, and the earlier version stays. The app does not check the size of a picture after unpacking. As for the map tiles, only the signature and the script protect against a picture that is too large.

| Source | License | Use |
| --- | --- | --- |
| [Sentinel-2 quarterly mosaics](https://documentation.dataspace.copernicus.eu/Data/SentinelMissions/Sentinel2.html) of the Copernicus Data Space | [Legal notice](https://sentinels.copernicus.eu/documents/247904/690755/Sentinel_Data_Legal_Notice). Attribution: `Contains modified Copernicus Sentinel data [Year]` | For the packages. The download needs a free account. |
| [ESA WorldCover composites](https://registry.opendata.aws/esa-worldcover-vito-composites/) of 2021 | CC BY 4.0 | For tests, without an account |

You need `uv` and `pmtiles`. The script gets `rasterio`, `numpy` and `scipy` (all BSD-3-Clause) into a separate environment. They are not in the app. A source is one file with red, green and blue, or a folder with `B04.tif`, `B03.tif` and `B02.tif`. With more than one source, the first one with data for a pixel wins.

```sh
./scripts/build-images.py mosaic-31TCH --box 1.40,42.42,1.79,42.66 --output files/
```

The script prints the size and the share of pixels without data. Look at the result before you sign it: a mosaic can have clouds, gaps and different colors at the edge of two satellite passes. The share includes the edges of the outer tiles that are outside the box. Set `published` to the last day of the quarter. A mosaic uses images of three months, so a single place has no exact date.

The box of Andorra with the four mosaics of the third quarter of 2026 has 3.0 MB (147 tiles) and no pixel without data. The four mosaics have 3.1 GB. With the composite of 2021, the same box has 3.2 MB. The script fills the complete box. The box of Georgia (`39.9,41.0,46.8,43.6`, about 157,000 km²) with 30 mosaics of the same quarter has 257 MB (17,264 tiles) and 0.0 % of pixels without data. The 30 mosaics have 21 GB. The build of version 1, without the correction of the colors below, took 24 minutes with the mosaics on an external disk and needed 2.2 GB of memory. Version 2 has the correction. A part of this box is sea, which needs little space, so other countries can need more for each square kilometer. The limits of the script: a box cannot cross the date line. The script keeps the tiles of low zoom levels in memory, so a large country needs several gigabytes. `--white` is the value of the source that becomes white. The default of 3000 is for reflectance values, and a file with 8 bits needs about 255. The simulator installed version 1 of the file of Georgia from a local server as a package with a temporary key, and the map scrolled in Tbilisi, Batumi, Poti and at Kazbek without gaps. In a later check, the images were below the streets, names and places of the complete map of Georgia, at Tbilisi and in the east of the country. Snow has no visible detail with the default of `--white`.

### Colors of neighboring mosaics

A Copernicus mosaic consists of scenes, and each scene has its own correction of the haze. The first 16 rows of a mosaic and its first 962 or 968 columns come from the scenes of its neighbors. This position is the same in all 135 mosaics of Armenia, Cyprus and France. At the edge of a UTM zone, the columns have no such line. The change is up to 6 % of white on the sea and is visible as a straight line. The script removes it in two steps:

1. It measures the change along each line and adds it to the rows and columns of the neighbor. A mosaic then has one level of colors.
2. It compares the mosaics where they overlap and gives each one a smooth correction. The correction is complete at the edge and becomes three times smaller each 20–30 km.

The correction changes the colors a little and no shapes. It does not apply to a file that is not a complete Copernicus mosaic. The slanted edges between two passes of the satellite stay. They are weak and visible mostly on the sea.

### Images of a country

`build-country-images.py` does all steps for a country in [image-countries.json](../scripts/image-countries.json): it finds the mosaics, downloads their three bands, makes `files/images.pmtiles` and writes `manifest.json`. It signs and publishes nothing. A second start downloads only the files that are missing.

```sh
./scripts/build-country-images.py cyprus --folder /Volumes/Disk/images --list
./scripts/build-country-images.py cyprus --folder /Volumes/Disk/images
```

`--list` shows the number of mosaics and tiles, and needs no account. The download needs `aws` and the profile `copernicus` with [S3 keys](https://documentation.dataspace.copernicus.eu/APIs/S3.html) of a free Copernicus account. An account can load 12 TB in 30 days with four connections, so set `s3.max_concurrent_requests` of the profile to 4. A mosaic has about 0.5 GB in three bands. Delete the folder `mosaics` after you accept the result.

The outline is the `.poly` file of the [Geofabrik](https://download.geofabrik.de) extract that also supplies the places of the map. The archive has the complete tiles that touch the outline, so the images continue for some kilometers after the border. Without the outline, the archive of a country has all images of its box. An outline with a border at 180 degrees east does not work, so Russia needs parts.

Select a quarter with few clouds and no snow: the third quarter in the north, the first in the south and the dry season near the equator.

| Country | Mosaics | Download | Tiles of zoom 13 | Archive |
| --- | --- | --- | --- | --- |
| Armenia | 11 | 5.5 GB | 2,422 | 58 MB |
| Austria | 21 | 11 GB | 8,237 | 253 MB |
| Azerbaijan | 36 | 17 GB | 10,636 | 213 MB |
| Belarus | 42 | 19 GB | 25,537 | 383 MB |
| Belgium | 14 | 6.8 GB | 3,663 | 102 MB |
| Bulgaria | 24 | 11 GB | 10,226 | 213 MB |
| Croatia | 27 | 12 GB | 9,132 | 149 MB |
| Cyprus | 8 | 3.1 GB | 2,356 | 34 MB |
| Czechia | 22 | 11 GB | 8,417 | 201 MB |
| Denmark | 22 | 8.7 GB | 13,911 | 145 MB |
| Estonia | 20 | 8.0 GB | 12,667 | 118 MB |
| France | 116 | 53 GB | 70,307 | 1.6 GB |
| Germany | 70 | 36 GB | 42,621 | 957 MB |
| Hungary | 22 | 11 GB | 8,874 | 218 MB |
| Italy | 117 | 51 GB | 54,814 | 924 MB |
| Kyrgyzstan | 46 | 25 GB | 16,278 | 560 MB |
| Latvia | 19 | 7.9 GB | 12,907 | 166 MB |
| Lithuania | 18 | 8.1 GB | 9,131 | 156 MB |
| Luxembourg | 5 | 2.5 GB | 320 | 9.0 MB |
| Malta | 2 | 0.8 GB | 364 | 2.6 MB |
| Moldova | 11 | 5.3 GB | 3,432 | 63 MB |
| Netherlands | 17 | 7.7 GB | 6,710 | 113 MB |
| Poland | 57 | 29 GB | 38,543 | 776 MB |
| Romania | 41 | 19 GB | 22,034 | 455 MB |
| Russia, Central | 111 | 50 GB | 86,232 | 1.1 GB |
| Russia, North Caucasus | 36 | 17 GB | 15,709 | 310 MB |
| Russia, Northwest | 278 | 126 GB | 438,662 | 3.9 GB |
| Russia, South | 79 | 36 GB | 42,965 | 610 MB |
| Russia, Ural | 251 | 120 GB | 350,181 | 4.2 GB |
| Russia, Volga | 174 | 77 GB | 142,594 | 1.7 GB |
| Slovakia | 15 | 7.3 GB | 5,039 | 111 MB |
| Slovenia | 7 | 3.4 GB | 2,022 | 56 MB |
| Spain | 112 | 56 GB | 54,763 | 1.5 GB |
| Tajikistan | 33 | 18 GB | 10,924 | 427 MB |
| Turkmenistan | 94 | 46 GB | 40,820 | 682 MB |
| Ukraine | 111 | 53 GB | 67,382 | 989 MB |
| Uzbekistan | 87 | 45 GB | 36,833 | 974 MB |

These are the results of the third quarter of 2026. On one Mac, all steps took 12 minutes for Cyprus and about 3 hours for France, Italy or Ukraine. Less than 0.1% of the pixels of each archive have no data. The archives have no visible straight line on land. This was a check of small overview pictures of each country, not of all tiles. A weak straight line stays on the sea of France near Saint-Tropez, and slanted edges stay on the sea of Malta, Azerbaijan, Croatia, Denmark, Georgia, Italy, Romania, the South of Russia, Spain, Turkmenistan and Ukraine.

Russia is too large for one package, so each package contains one federal district. The map and the images of a district have the same outline, but the images of Northwest and Ural stop at 70 degrees north. The `north` key in `scripts/image-countries.json` sets this limit. The maps of these two districts are complete.

Run the test of the scripts with `uv run --no-project --with rasterio==1.5.2 --with scipy==1.18.1 python -B -m unittest scripts/tests/test_image_tool.py`. `scripts/check.sh` and GitHub skip it, because `rasterio`, `scipy` or `pmtiles` is not installed there.

## Display

- [MapLibre Native](DEPENDENCIES.md) 7.1.0 draws the map. [MapStyle.json](../Luchina/Resources/MapStyle.json) contains the layers, and [MapStyle.swift](../Luchina/Features/Maps/MapStyle.swift) adds the colors, the language of the names and the addresses of the files.
- The map has no font files. [MapGlyphs](../Luchina/Features/Maps/MapGlyphs.swift) draws the letters with the system font and keeps them in the cache folder. It draws Latin, Greek, Cyrillic, Armenian and Georgian. A name in another writing system is not visible on the map, but it is in the list of places. If the app cannot save the letters, the map opens without names and tells the user the reason. The icons are system symbols, so the style needs no sprite file.
- The map makes no network request. The style contains only `file:` addresses, and `ClosedMapNetwork` refuses each request of the library. `MapNetworkTests` draws the sample map, checks that streets and names are visible, and fails if the library starts a request. A second test proves that the check sees a request.
- The attribution and the data date are always visible below the map.

## Places and distances

Distances are in a straight line. They start from the center of the visible map, from a point that the user holds on the map, from a selected place, or from the position of the iPhone. The app reads the position once after a tap on My position, and shows its time and accuracy. It does not save or send the position. If the user refuses the permission, all other start points work.

The app never says that a place is open or that water is safe. Each list shows the data date. A list of hospitals tells the user that a small clinic can be marked as a hospital. The app also says that a nearer place can be outside the map. Each water point has a warning, and a mark in the data that the water is not for drinking has its own warning.

The meeting points are on the map only while the plan is unlocked. After a lock, the app removes them from the map. If the map showed meeting points or a route to one, it goes back to the complete saved area, because its position can tell where a point is. A route to a public place stays, with its start.

A report with a location can [put this position on the map](ARCHITECTURE.md#location-in-a-status). The mark has the name of the person and the time of the position. A lock removes the mark. It also removes a route that starts at a selected point, because this point can be the position of the person.

## Addresses

[AddressIndex](../Luchina/Data/Addresses.swift) reads `addresses.sqlite` from the disk with the SQLite library of iOS. The search finds streets, settlements and house numbers, without internet and with a locked plan. Each word of the search must start a word of the street, its other names, its town or its postal code. Case and accents do not count. The nearest results are first, and the list has 50 results at most.

If the street is in the data and the number is not, the app shows the street and tells that the number is missing. It does not estimate a position. Each list shows the data date and the text that an address can be missing or in a wrong position. The position of a building is its middle and not the entrance.

The file has the table `streets`, a table of towns, and a full-text index of the words. `positions` has the coordinates of all streets, so that the app can sort the results before it reads them. The houses of a street are in one field. The app opens the file as read-only, accepts only the application ID and the format of the script, and treats an error in the file as a damaged file. The map then still opens.

## Routes

[RouteEngine](../Luchina/Data/Routes.swift) finds a route on foot or by car on the iPhone. The end is a listed place, a selected point on the map, or a meeting point of the unlocked plan. The start is the same point that the distances use, and it does not move when the user moves the map. After a lock, the app removes a route to a meeting point.

| Case | Message |
| --- | --- |
| The start or the end is outside the saved map | Download a larger map, or select another point. |
| No road within 1 km of the start or the end | The data has no road or path there. |
| The roads do not connect the points | A way can exist outside the saved area. |
| More than 250 km on foot or 5000 km by car | The distance is too long. |
| `routes.tar` does not have the hash of the manifest | Remove the map and download it again. |
| The road data does not confirm the [side of the traffic](#side-of-the-traffic) | The app gives no routes on this map. |

If the nearest road is 50 m or more from the start or the end, the app shows this distance. The time has no stops and no traffic. Each route has a warning that the app does not know about closed roads, damage or danger.

The tests compare routes with known roads: about 1.7 km on foot from the capital to Escaldes, 6.7 km by car to Encamp, and 21 km by car from Encamp to Pas de la Casa on the CG-2.

The setup of the engine has no address of a server. The app also gives the engine no network client, so the engine cannot load a tile from a server. The engine trusts the offsets in `routes.tar`, so the app compares the file with the signed manifest before it opens the file. [routes.json](../Luchina/Resources/routes.json) has the settings of the library with 64 MB for tiles. `TimeZones` has the time zone files 2025b from valhalla-mobile. The engine cannot find a road without them.

A comparison of about 1,160 requests in Andorra with the marks in OpenStreetMap found no car against a one-way street, on stairs or on a footpath, and no person on a motorway. A route uses a private road only if the start or the end is near it. One walk of 21 m used a driveway that is closed to walkers. Walks often follow a main road without a sidewalk, and the app tells this.

## Guidance

[Navigator](../Luchina/Features/Maps/Navigator.swift) leads the user along a route that is open. It starts only after a tap on Start the guidance. The panel on the map shows the next turn, its distance and street, the remaining distance and the time. The list of steps marks the next one. The warning that the app does not know about closed roads or danger stays in the route and in the list. For a car, the app also tells the user not to operate the iPhone during the drive.

- The app speaks a turn two times: early, and at the turn. It uses a voice that is on the iPhone. Without a voice for the language, the panel tells that the directions are only text. If VoiceOver is on, VoiceOver reads each turn, also if the spoken directions are off.
- The user is off the route after three positions in at least 4 seconds that are more than 30 m (on foot) or 40 m (by car) from the line. An inaccurate position increases this limit. The app then finds a new route from the position. While the user is off the route, it tries again each 15 seconds.
- A position with an error of more than 50 m is not used for the guidance or for a track.
- If there is no good position for 15 seconds, the panel and the voice tell it. The guidance continues with the next good position.
- The [quick close](DIGITAL_SAFETY.md) ends each guidance and its voice at once. It also removes each route, place, address and family position from the map, and closes the panels of the map. A recording continues.
- The guidance and the voice continue while the iPhone is locked or another app is open. They end with the button End the guidance. During a direction, music becomes quiet and a podcast stops. Then the app releases the sound.
- The app puts no text on the lock screen. iOS shows only its own sign for the use of the position. After the iPhone locks, the panel for a way back or a meeting point shows only that the guidance continues. The user must open the plan to see the way.
- A guidance to the position of a person always ends with the lock. If the user selected the start on the map, the app finds a route from the position of the iPhone first. Until then, the lock ends the guidance, because this start can be the position of a person.
- If the user locks the plan with the button, the guidance to a meeting point and the way back end.

## Tracks

A track records the way of the user, and leads back to its start. It needs no map and no internet, but it needs an unlocked plan, because it tells where a person was.

The way back shows the remaining distance along the track, the direction to the next point and the distance to the track. If the iPhone has a compass, the arrow points to the track. If not, north is at the top. The app tells when the user leaves the track, returns to it, comes to a part without a recorded position, and is at the start. It also tells that the way can be closed or unsafe now. In a part without a recorded position, the way is not known. There, the app shows the direction to the next recorded point and reports no deviation.

| Case | Behavior |
| --- | --- |
| The plan is locked, and the app is open | The recording continues, and the app can write but not read the track. The line, the list of tracks and the way back are not visible. |
| The iPhone is locked, or another app is open | The recording continues until the user taps Stop. The app writes to a file that is already open and has only the public key. |
| Low Power Mode | The app asks for an accuracy of 10 m and keeps one point for each 20 m. Without Low Power Mode, it keeps one point for each 5 m. |
| The user closes the app fully, or iOS ends it | The recording stops. The saved part stays. At most 15 seconds of the way are missing. The recording does not start by itself. The list offers to continue the track. |
| No good position for more than 60 seconds | A new part starts with the next good position. The map shows a dashed straight line, and the distance does not contain the gap. |
| The track cannot be saved | The recording stops, and the app tells the reason. |

The app asks for the location permission only when a recording or a guidance starts. It uses only the permission While Using the App and never asks for Always. The screen stays on during a guidance, but not during a recording. Before the start, the app tells that it uses much battery power.

### Background modes

`Luchina/Info.plist` and `Luchina/WiFiAware/Info.plist` have the same two background modes. The owner approved them on 1 January 2027. Use these reasons for App Review:

| Mode | Reason | Start and end |
| --- | --- | --- |
| `location` | The user records a track or follows a route, and puts the locked iPhone into a pocket. Without the mode, the track has a gap and the next turn is missing. | It starts only after a tap on Record, Go back or Start the guidance. After the end, the app stops the position updates. |
| `audio` | The app speaks the next turn while the iPhone is locked. | The sound is active only during a direction. The app plays no silence to stay active. |

[SECURITY.md](SECURITY.md) describes the protection of the files.

## Size and memory

These values are from 26 December 2026. The app size is a Release build for iPhone without a signature. The memory is a Debug build in the iPhone Air simulator with the sample area from `TestSupport/Map/`. A physical iPhone can give other values.

| Value | Without maps | With maps | With maps and routes |
| --- | --- | --- | --- |
| App on the iPhone | 20.3 MB | 29.4 MB | 38.9 MB |
| Compressed app | 9.3 MB | 12.8 MB | 15.2 MB |
| Memory on the Now tab | – | 43 MB | Not measured |
| Memory with the open map | – | 50 MB, and 56 MB after two zoom steps | Not measured |

The last column also contains 22 guides that came to `main` after the first two columns.

The first map also stores 1.7 MB of drawn letters in the caches folder.

The route engine added at most 20 MB of memory during 700 requests in Andorra, measured with a small program in the simulator. A large country can need more. The limit for the tiles is 64 MB.

## Limits

- The address search finds only what OpenStreetMap contains. In many countries, most house numbers are missing.
- The search for the listed places looks at the name, the street and the type.
- The search for places reads all places. The app refuses a list with more than 250,000 places and tells the user that the list cannot be opened.
- The map gets its places by tile. Below zoom 14, a square of 8 points shows only its most important place, such as a hospital before a shop.
- A route has no data about traffic. The app finds one route and no alternatives.
- No check outdoors on a physical iPhone exists yet. This includes a recording with a locked iPhone and the use of the battery.
- The tests use synthetic positions. They do not show how accurate the position is between high buildings, in a forest or in a car.
- A search of the 225,306 places of Germany took less than 0.2 seconds and the read of the list took 1.3 seconds on a Mac with an M-series processor. An old iPhone can need two to three times as long. This is an estimate.
- Two saved maps do not show at the same time.
- VoiceOver cannot read the drawn map. The list of places gives the same places with distance and direction.
