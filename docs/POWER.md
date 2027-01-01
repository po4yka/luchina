# Electricity and backup power

Open **Now → Power outage** or **Guides → Browse guides → What is unavailable? → No electricity**. Both lists use the same six groups. Each list uses the current catalog. The reader omits links to missing and withdrawn cards. The region selects the emergency contacts independently of the interface language. The emergency instructions are available in English and Russian. Search words and interface labels cover all interface languages.

## Guide register

[OutageGroup](../Luchina/Features/Experience/Priorities.swift) specifies the order. [GuideTopics](../Luchina/App/GuideTopics.swift) also gives each card a subject and situation tags.

| Group | Guide IDs |
| --- | --- |
| Immediate danger | `medical-devices-without-power`, `electrical-fire`, `electricity-water`, `electric-shock`, `power-line-down`, `carbon-monoxide`, `battery-fire`, `battery-warning`, `storage-fire` |
| First steps | `power-cut`, `local-outage`, `stuck-in-lift` |
| Long outage | `light-and-heat-without-power`, `fridge-without-power`, `cold-medicines`, `insulin-outage`, `cook-without-power`, `outage-communications` |
| Backup power | `backfeed`, `generator-safety`, `generator-fuel`, `power-station`, `ups`, `power-bank`, `extension-cords`, `vehicle-charging`, `solar-outage` |
| Power restored | `power-restored`, `food-after-power-cut` |
| Prepare in advance | `outage-plan`, `power-budget`, `power-saving`, `carbon-monoxide-prevention` |

The three medical guides cover different decisions. Keep the original ID for life support and powered equipment. Follow the product label for storage. Do not calculate a dose. The evacuation guide also covers a person who needs power for equipment.

## Household power budget

Open **Household power budget** from the outage mode or the iPhone battery screen. With a locked plan, this opens a new temporary calculation. Unlock the plan before entering equipment or local contacts if you want to save them. Only Save writes the worksheet to the encrypted household. The app does not query a supplier or a battery. It makes no call and sends no data.

[The core](../Core/src/energy.rs) uses these assumptions.

- Sum running watts and total starting watts separately for all selected appliances. Enter the running value again when no extra starting power is necessary. The calculation allows for simultaneous starts. Check the permitted peak duration, output type and other limits in the equipment manual.
- Daily energy in Wh is the sum of running watts times daily hours for each selected appliance. Include the source's own consumption as a separate continuous load if known. The estimate assumes a repeated daily schedule.
- Subtract the reserve percentage from the charge percentage. Both use full capacity as the reference. The usable fraction cannot be negative. Apply the lower and upper efficiency estimates separately. Divide each usable energy value by average watts to get hours.
- A 1,000 Wh battery at 90% charge with a 10% reserve has 800 Wh before losses. With 75% to 90% efficiency it provides 600 to 720 Wh. A 50 W appliance used for 12 hours each day needs 600 Wh per day. The estimate is 24 to 28.8 hours for this daily schedule. If high loads run first, the battery can run out earlier. A starting load above the peak rating suppresses both times.
- Essential loads only excludes other appliances without deleting them. Missing data for an included load suppresses a partial sum. Zero available energy is a valid result. A missing input is unknown.
- The fuel estimate divides litres by litres per hour at the selected load. It does not predict when the engine must stop for service or cooling. Do not use either estimate as a medical deadline or electrical installation approval.

## Evidence and limits

Use the [guide files](../Luchina/Resources/Guides) for each source, region, date, supporting section and quantity. These examples explain the boundaries of the advice.

| Decision | Evidence |
| --- | --- |
| Avoid exposure to live wiring and avoid returning power to the grid | [CDC electrical hazards](https://www.cdc.gov/natural-disasters/response/what-to-do-protect-yourself-from-electrical-hazards.html) and [CPSC portable generators](https://www.cpsc.gov/s3fs-public/portgen_0.pdf) |
| Distinguish an occupant, a witness, a pedestrian and a forced exit | [BC Hydro vehicle incidents](https://www.bchydro.com/safety-outages/electrical-safety/motor-vehicle-accidents.html) |
| Measure clearance from buildings and openings separately | [Health Canada](https://www.canada.ca/en/health-canada/services/air-quality/pollutants/carbon-monoxide/preventing-exposure.html) and [CDC](https://www.cdc.gov/carbon-monoxide/about/index.html) |
| Separate life support, refrigerated medicine and pump rules | [FDA medical devices](https://www.fda.gov/medical-devices/emergency-situations-medical-devices/fda-offers-tips-about-medical-devices-and-natural-disasters), [Ready.gov](https://www.ready.gov/power-outages) and [FDA insulin](https://www.fda.gov/drugs/emergency-preparedness-drugs/information-regarding-insulin-storage-and-switching-between-products-emergency) |
| Distinguish an unopened refrigerator from food exposed to heat | [CDC emergency food safety](https://www.cdc.gov/food-safety/foods/keep-food-safe-after-emergency.html) and [FoodSafety.gov tables](https://www.foodsafety.gov/food-safety-charts/food-safety-during-power-outage) |
| Distinguish a portable battery from a building storage system | [New York State](https://www.dhses.ny.gov/lithium-ion-battery-fire-warning-signs) and [Fire and Rescue NSW](https://www.fire.nsw.gov.au/fire-safety/home-fire-safety/battery-and-charging-safety/residential-battery-energy-storage-systems) |
| Distinguish an emergency in Georgia from a routine utility report | [Georgia 112](https://112.gov.ge/?lang=en&page_id=1715) and [Telasi](https://www.telasi.ge/ka/call-center) |

Technical dates in this batch use the check date where no stable publication date was established. The source IDs are `access`, `aid`, `auto`, `bess`, `canada`, `carbon`, `charging`, `daily`, `fuelmanual`, `gridge`, `ice`, `pv`, `reel`, `restore`, `runtime`, `socket`, `station`, `telasi`, `telecom`, `time`, `ups`, `watts`, `wet` and `wh`. Check the edition of each device manual before applying a limit to another product.

## Review procedure

Check each path without a network connection. Open the first step and use each choice in the fallen wire guide. From the vehicle choice, open the emergency exit choice and check that the other branches do not show this button. Return from a related card and check the previous step. Repeat with larger text. Listen for both temperature scales, the pump exception and the emergency action before any reference. With a locked plan, verify that saved contacts are absent. Enter an incomplete load, an overload and the example above.

Run `python3 scripts/verify-guides.py`, `python3 scripts/verify-guide-scenes.py --compare origin/main` and `python3 scripts/verify-regions.py`. The files in [Reviews](../Luchina/Resources/Guides/Reviews) identify the exact content for each check. The two model checks apply only to their recorded content codes. They do not constitute professional review or an owner decision. Some source passages were only available as excerpts. A missing passage requires a source check. Apply the [review procedure](GUIDES.md#content-review) before merging. The release build includes the current guides after the merge unless they are withdrawn. The models illustrate the steps. They cannot determine if a real installation is safe.
