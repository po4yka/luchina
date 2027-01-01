# Household calculators

Open **Now → Tools**. The list has a search field. It finds a tool by its title, its description and other words, in the interface language. One guide step also links to each tool, through `Tool.guides`.

All seven tools work without a network and with a locked plan. They save no input and send no data. A tool must not read the private plan, and a [boundary test](../scripts/tests/test_tools.py) checks this. Thus the user enters each value, and the tools do not offer to read the plan. No specialist has reviewed the tools, and each screen says this.

## Common rules

[CalculatorSupport](../Luchina/Features/Tools/CalculatorSupport.swift) holds the units, the text input, the rounding and the result rows. The calculations are in Rust.

- An empty field is a missing value. It gives no result. Zero is a value where it is possible, for example for a detour or an empty stock. An item without a weight makes the load of its carrier incomplete. The screen says this, and the carrier receives no other item.
- The region selects metric or US units at the start. A change of units clears the values that have a unit, because the same digits then have a different meaning. The digits use the selected number format. The unit symbols use the interface language.
- Loads and needs round up. Ranges, supplies and days round down. Wind chill and heat index round to the nearest degree, because the two weather services publish whole degrees and set the levels for them.
- `MARGIN` in [units.rs](../Core/src/units.rs) is one third. It makes the worse end of a range worse if there is no sourced value. It is our decision and has no source. The screens call it an assumption of the app.
- No text calls a result safe.

All sources were read on 1 January 2027.

## Backpack weight

[PackView](../Luchina/Features/Tools/PackView.swift), [pack.rs](../Core/src/pack.rs). Guide: `go-bag`.

| Value | Source | Limits |
| --- | --- | --- |
| Child: 15% of the body weight | [American Academy of Pediatrics](https://www.healthychildren.org/English/safety-prevention/at-play/Pages/Backpack-Safety.aspx) | For school backpacks |
| Adult: 20% of the body weight | [Scouting America](https://www.scouting.org/health-and-safety/gen-faq/) gives 20% to 25% for backpacking. This is the lower value. | A youth organization and not an authority. [Isle Royale National Park](https://www.nps.gov/isro/planyourvisit/packing-guide.htm) gives 30%. |
| 1 litre of water weighs 1 kg | [USGS](https://www.usgs.gov/water-science-school/science/water-density) | The container is a separate item |

The user can enter a tested limit in place of these percentages. A change between the body weight and a tested limit clears the field, and so does a change between an item and water. A person without a weight has an unknown limit and receives nothing. The core moves one item at a time from the largest excess to the largest free capacity. It selects the lightest item that is sufficient, or else the heaviest item that fits. No move puts another person above the limit. An item that the user marks stays with its carrier. The result is one possible division and not always the best one. The screen shows the excess that remains. The core adds whole micrograms, so a load of whole pounds can be equal to the limit.

## Cooking fuel

[CookingFuelView](../Luchina/Features/Tools/CookingFuelView.swift), [fuel.rs](../Core/src/fuel.rs). Guide: `cook-without-power`.

The input is the user's own measurement: the weight of the canister before and after a number of boils. There is no default consumption, because the stoves, pots and conditions differ. There is no default for the empty weight, because published weights of the same size differ.

- Each weight can be wrong by one step of the scale. If the difference is less than ten steps, the tool gives no result and asks for a longer test.
- The higher use includes the margin of one third.
- For more wind, colder air or snow, the higher use is 4 times the measurement. [MSR](https://cascadedesigns.com/blogs/msr-gear-guides/stoves-101-how-much-fuel-should-i-carry), a stove manufacturer, gives 3 to 4 times.
- The first line of the screen tells the user to use the stove only outdoors, at least 20 feet from windows. The source is [Ready.gov](https://www.ready.gov/power-outages).

## Evacuation by car

[CarFuelView](../Luchina/Features/Tools/CarFuelView.swift), [drive.rs](../Core/src/drive.rs). Guide: `evacuation-by-car`.

| Value | Source | Limits |
| --- | --- | --- |
| 10% to 40% less distance for the same fuel. The worst case uses 40%. | [US DOE and EPA](https://www.fueleconomy.gov/feg/driveHabits.jsp) | For aggressive driving in stop-and-go traffic |
| 0.25 to 0.5 US gallon for each hour of a stationary engine. The worst case uses 0.5. | Same page | Depends on the engine and the air conditioner |
| 235.215 divided by miles for one US gallon gives litres for 100 km | [NIST SP 811](https://www.nist.gov/pml/special-publication-811/nist-guide-si-appendix-b-conversion-factors/nist-guide-si-appendix-b8) | The core uses the exact definitions |

The best case is the distance at the average consumption of the user. The worst case adds the detour, the delay and the slow traffic. The tool says that the fuel covers the route only if the worst case leaves the reserve in the tank. Cold, air conditioning, a roof box and mountains are not in the estimate, and the screen says this. The user enters the distance by road. The map has no stable entry point for a car route, so the tool does not open from it. The tool does not cover electric cars.

## Firewood and heating

[HeatingView](../Luchina/Features/Tools/HeatingView.swift), [heating.rs](../Core/src/heating.rs). Guides: `light-and-heat-without-power`, `wood-stove`.

The input is the stock before and after a number of days, in any measure of the user. The higher use includes the margin of one third. Two optional average temperatures increase the higher use in proportion to the heating degree days with a base of 65 °F. The base is from the [EIA](https://www.eia.gov/energyexplained/units-and-calculators/degree-days.php) and the [US National Weather Service](https://www.weather.gov/ffc/degdays). They say that more degree days need more energy. The exact proportion is our assumption. Warmer weather never adds days.

## Wind chill and heat

[FeltTemperatureView](../Luchina/Features/Tools/FeltTemperatureView.swift), [weather.rs](../Core/src/weather.rs). Guides: `extreme-cold`, `exposed-heat`.

| Value | Source | Range of validity |
| --- | --- | --- |
| Wind chill equations | [Environment and Climate Change Canada](https://climate.weather.gc.ca/glossary_e.html) | 0 °C or colder. A second equation covers a wind below 5 km/h. |
| The same index up to 10 °C | [US National Weather Service](https://www.weather.gov/safety/cold-faqs) | 50 °F or colder and a wind above 3 mph |
| Six levels and the times to frostbite, for air at 0 °C or colder | [Canada](https://www.canada.ca/en/services/environment/weather/severeweather/wind-chill-index.html) | The index from 0. There is no level above 0. |
| Heat index equation with two adjustments | [US Weather Prediction Center](https://www.wpc.ncep.noaa.gov/html/heatindex_equation.shtml) | The simple index must be 80 °F or more, or the air 80 °F or hotter. The service gives no upper limit. The limit of 112 °F is ours. The adjustment for dry air ends there. |
| Caution 80, extreme caution 90, danger 103, extreme danger 125 °F | [Amarillo office](https://www.weather.gov/ama/heatindex) | Other offices use 105 and 130. The app uses the lower values. |
| Up to 15 °F more in full sunshine | [US National Weather Service](https://www.weather.gov/safety/heat-index) | The index is for shade and light wind |

The tests compare the results with six values of each official chart and with the three examples of Canada. Above 137 °F, the highest value of the chart, the tool shows the level without a number. Above 112 °F of air temperature, it gives neither. Without wind, the wind chill is the air temperature. Strong hot wind is not in the heat index, and the screen says this. The equations use the forecast wind at a height of 10 m. The screen tells the user not to enter the wind of a hand-held meter. The tool gives no medical advice and links to the guides.

## Water for washing and toilet

[HygieneWaterView](../Luchina/Features/Tools/HygieneWaterView.swift), [hygiene.rs](../Core/src/hygiene.rs). Guides: `hygiene-without-water`, `toilet-without-water`.

| Value | Source |
| --- | --- |
| Basic hygiene: 2 to 6 litres for each person each day | [WHO Technical Note 9](https://cdn.who.int/media/docs/default-source/wash-documents/who-tn-09-how-much-water-is-needed.pdf), [Sphere 2018](https://www.unicef.org/media/61556/file) |
| Pour-flush toilet: 3 to 5 litres for each user each day | Same sources. WHO lists it for uses outside the home. |
| Bucket flush: the user's own measurement. One to two gallons often work. | [US National Park Service](https://www.nps.gov/grca/getinvolved/upload/Grand-Canyon-Community-At-Home-Conservation-Guide-Bucket-Flush.pdf) |

The budget never includes drinking water, and it does not change the supplies or the readiness estimate. The stock for washing and the stock for the toilet are separate, because only the toilet can use water that is not clean. An empty stock field gives no days.

## Solar panel

[SolarView](../Luchina/Features/Tools/SolarView.swift), [solar.rs](../Core/src/solar.rs). Guide: `solar-outage`.

| Value | Source | Limits |
| --- | --- | --- |
| Radiation above the atmosphere, equations 21 to 25 | [FAO 56, chapter 3](https://www.fao.org/4/x0490e/x0490e07.htm) | Limited validity in winter above 55° of latitude. The screen shows a warning. |
| 25% reaches the ground on an overcast day and 75% on a clear day | Same chapter, equation 35 | Recommended if there is no local calibration |
| Losses of 14% | [PVWatts](https://pvwatts.nlr.gov/docs/help_system_sysloss.php) | Without the temperature of the panel and the losses of the power station. The screen says this. |

The lower value also includes the margin. The panel lies flat. The user must select the hemisphere. There is no default, because the wrong one gives the opposite season. The user can enter the energy of one clear day in place of the rating. The overcast value is then one third of it, with the margin. The tests compare the radiation with two worked examples and five table values of the FAO. The time to charge rounds up to full days. The value is for the 15th day of the month. If the Sun does not rise on that day, the tool says that there is no energy.
