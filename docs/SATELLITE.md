# Satellite images

This is the source review for LUC-070 from 26 December 2026. **Recommendation: do not add satellite images now.** The app has no code for them, and LUC-070 is not implemented.

- Free images of the whole world have a resolution of 10 m. Their license, size and age are acceptable, but they do not show a path, a house or a spring. The saved map already shows more.
- Images that show houses and paths are open only in some countries. The review found no clear open license for them in most of the countries of the former USSR that the [country register](COUNTRY_SUPPORT.md) lists. They also need about 60 times more space.

## Sources

"Global" sources cover all countries of the app.

| Source | License for a changed and hosted copy | Resolution | Dates | Result |
| --- | --- | --- | --- | --- |
| [Sentinel-2 quarterly mosaics](https://documentation.dataspace.copernicus.eu/Data/SentinelMissions/Sentinel2.html) of the Copernicus Data Space, global | Permitted by the [legal notice](https://sentinels.copernicus.eu/documents/247904/690755/Sentinel_Data_Legal_Notice). Required text: `Contains modified Copernicus Sentinel data [Year]` | 10 m | Each quarter. The second quarter of 2026 is available. | The best global source, but it gives too little detail |
| [ESA WorldCover composites](https://registry.opendata.aws/esa-worldcover-vito-composites/), global | CC BY 4.0 | 10 m | Median of the year 2020 or 2021, not updated | Older than the mosaics, with the same detail |
| [EOxCloudless](https://cloudless.eox.at/documentation/license), global | CC BY 4.0 only for 2016. CC BY-NC-SA 4.0 from 2018 | 10 m | Each year | The free version is ten years old. The other versions permit only non-commercial use, and a changed copy needs the same license. This would limit each person who copies the project. |
| [BD ORTHO](https://www.data.gouv.fr/datasets/bd-ortho-r), France | Licence Ouverte 2.0 | 20 cm | A new mosaic every 3–6 years | Good detail, one country |
| [Beeldmateriaal](https://data.overheid.nl/en/dataset/80585-luchtfoto-beeldmateriaal-2025-25cm-rgb-open-data), Netherlands | CC BY 4.0 | 25 cm | Each year | Good detail, one country |
| [PNOA](https://pnoa.ign.es/pnoa-imagen/productos-a-descarga), Spain | The map service names CC BY 4.0. The license of the files is not confirmed. | 15–25 cm | Every 3 years | Good detail, one country |
| [Latvian orthophotos](https://www.lgia.gov.lv/en/atvertie-dati) | The open data of the agency use CC BY 4.0 | Not checked | Not checked | One country |
| [OpenAerialMap](https://openaerialmap.org/legal) | CC BY 4.0. Some images have more conditions. | Different for each image | Different for each image | Single places and no complete area |

A search found no clear open license for the orthophotos of Russia, Ukraine, Georgia, Moldova, Armenia and Kazakhstan. In Russia, the [state fund](https://rosreestr.ru/site/ur/materialy-i-dannye-kartografo-geodezicheskogo-fonda/) supplies them under a contract. In Georgia, [OpenStreetMap](https://wiki.openstreetmap.org/wiki/NAPR) uses the national layer because of its reading of the law, not because of a license. The other countries of the register were not checked one by one.

The mosaics remove clouds with a mask and take a low value of three months for each pixel. Therefore one image has no single capture date. The app could show only the quarter. A place with clouds during the full quarter can have a gap or an error.

## What a person can recognize

| Object | Usual size | Image with 10 m | Saved map |
| --- | --- | --- | --- |
| Forest, field, lake, large river, built-up area | More than 50 m | Yes | Yes, if OpenStreetMap has it |
| Main road, narrow river | 10–20 m | A line, if the ground beside it has a different color | Yes, with its name |
| House, yard, small street | 5–15 m | No. It is one mixed pixel. | Yes |
| Path, bridge for walkers, spring, entrance | Less than 5 m | No | Yes, if OpenStreetMap has it |

The sizes are typical values. [A study of Sentinel-2](https://www.mdpi.com/2072-4292/8/6/488) could detect roads from 3 m against some types of ground, but 11 m against bare soil, and water from 11 m. That is a calculation with the values of single pixels. A person who looks at the image cannot do this. [A second study](https://arxiv.org/abs/2310.11622) needed many images of one place and a trained model to find buildings.

On the iPhone, the map draws paths and small streets from zoom 12 and buildings from zoom 14. When the user selects a place, the map opens it at zoom 15.5. At the latitude of Andorra, one pixel of 10 m then has these sizes on the screen:

| Zoom | 13 | 14 | 15 | 15.5 | 16 | 17 |
| --- | --- | --- | --- | --- | --- | --- |
| Points for one image pixel | 1.4 | 2.8 | 5.7 | 8 | 11 | 23 |

The image is sharp only up to zoom 13. At each zoom where the user looks for a street, a house or an entrance, it is a field of colored squares.

The possible benefit is the ground cover where OpenStreetMap has none. In the sample map of Andorra, 73 % of the area has a type of ground, water or a building. Images could add forest, grass or rock in the other 27 %. This share can be larger in countries with less complete data. That was not measured.

## Size

The values are estimates. Lossy images of the Netherlands with 25 cm have [188–254 GB for each year](https://www.beeldmateriaal.nl/dataroom), or about 0.3 bytes for each pixel. The calculation uses this value, square tiles of 256 pixels, all lower zooms and the latitude of Andorra.

| Area | 10 m, zoom 14 | About 1 m, zoom 17 | About 25 cm, zoom 19 |
| --- | --- | --- | --- |
| City, 500 km² | 4 MB | 260 MB | 4 GB |
| Andorra sample box, 850 km² | 7 MB | 440 MB | 7 GB |
| Georgia, 69,700 km² | 560 MB | 36 GB | 580 GB |
| France, 549,000 km² | 4.4 GB | 280 GB | 4.5 TB |

The vector map of the Andorra box has 8.7 MB. Images with 10 m would double the download. Images with 1 m would make it 50 times larger. They are possible for a city, but not for a country.

## Reasons for the decision

1. The images that fit all countries and all sizes do not answer a question that a person has in an emergency: where the path, the entrance, the water or the safe place is.
2. The word "satellite" promises more. People know images from online maps that show single houses. A user would download hundreds of megabytes and find colored squares when the internet is already gone.
3. An image looks like a view of the present. It cannot show a new fire, flood or closed road. A warning decreases this risk but does not remove it. A small benefit does not justify it.
4. The images with real detail need one source, one license check and one import for each country. They are missing where the vector map can also be less complete.
5. The feature would add a package type, a script, a map mode and texts in nine languages. Someone must maintain them and make new images. There is no server yet, and no map package is available.

## When to look at this again

Start LUC-070 again if one of these conditions is true:

- The hosting works, users ask for images of a city, and its country has open images of 1 m or better with a confirmed license. Start with one city and not with a country.
- A global source with 2 m or better permits a changed and hosted copy without a limit on commercial use.

If the only need is the missing ground cover, first examine the [ESA WorldCover classes](https://github.com/ESA-WorldCover/esa-worldcover-datasets) (CC BY 4.0, 10 m, years 2020 and 2021). Forest, grass and bare ground as areas in the vector map use the present map layers and need no new mode. This idea has no size estimate and no test.

The owner can check the decision without a download. Open the same place in the [Copernicus Browser](https://browser.dataspace.copernicus.eu) with a quarterly mosaic, and in the app. Zoom to one known street. If the image helps to find something that the map does not show, this review is wrong. For a test with real data, use the mosaic of the second quarter of 2026 for the tile `31TCH`, which contains Andorra. Its license is the Copernicus legal notice. The size of the file was not checked.

## Limits of this review

- No image was downloaded or examined. The table of objects comes from the pixel size and the two studies.
- The page of the ESA WorldCover composites was read in full. The other pages could not be opened directly from this environment. Their facts come from the text that a web search shows for the same pages. Read the full license before you use a source.
- The sizes were not measured with satellite images. Forest and mountains can need more or less space than the Netherlands.
