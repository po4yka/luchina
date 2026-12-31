# Water treatment calculator

Open **Now → Tools → Water treatment**. The first step of the guide [Make water safer](../Luchina/Resources/Guides/safer-water.json) also opens it. The plan can stay locked. The [screen](../Luchina/Features/Tools/WaterView.swift) saves no input and sends no data. [The core](../Core/src/water.rs) holds the values and the limits.

The calculator is only for germs. It says at the top that boiling and chlorine do not remove fuel, toxic chemicals, salt, radioactive material or algal toxins. No medical professional has reviewed it.

## Values and sources

All sources were read on 31 December 2026. Use the exact values. Do not add a value from memory.

| Value | Source | Text of the source |
| --- | --- | --- |
| 5% to 9% sodium hypochlorite: 2 drops or 0.1 mL for 1 litre, 8 drops or 0.5 mL for 1 US gallon, 40 drops or 2.5 mL for 5 gallons | [CDC](https://www.cdc.gov/water-emergency/about/index.html) | Table for a concentration of 5% to 9% |
| 1% sodium hypochlorite: 10 drops or 0.5 mL for 1 litre, 40 drops or 2.5 mL for 1 US gallon, 200 drops or 12.5 mL for 5 gallons | CDC | Table for a concentration of 1% |
| Two times the dose for cloudy, coloured or very cold water | CDC, [EPA](https://www.epa.gov/ground-water-and-drinking-water/emergency-disinfection-drinking-water) | “Double the amount of bleach if the water is cloudy, colored, or very cold.” |
| Wait at least 30 minutes | CDC, EPA | “Stir and let stand for 30 minutes.” |
| Bleach without scent, colour protection or cleaner, stored for less than one year | EPA | Section on household bleach |
| Largest volume: 30 litres | EPA | The largest row is 8 US gallons (30.3 litres). |
| Boil for 1 minute, or for 3 minutes above 6,500 feet (1,981 metres) | CDC, [CDC on Cryptosporidium](https://www.cdc.gov/cryptosporidium/prevention/) | “At elevations above 6,500 feet (1,981 meters), boil for 3 minutes.” |
| Boil for 3 minutes above 1,000 metres | EPA | “At altitudes above 5,000 feet (1,000 meters)” |
| Ukraine: boil for at least 10 minutes | [Ministry of Health](https://moz.gov.ua/uk/sposobi-znezarazhennja-vodi) | «протягом мінімум 10 хвилин» |
| Ukraine: do not drink water that is coloured or that foams after shaking | Ministry of Health | Section on the check of the water |
| Do not use dark water, water with an unusual smell or water with floating material | EPA | Section “Additional Water Guidance” |
| Russia: boil for 10 to 15 minutes | [Rospotrebnadzor](https://cgon.rospotrebnadzor.ru/upload/iblock/921/ki51wri344f1ycilbljs01oxud1epjhl/%D0%9E%D1%87%D0%B8%D1%81%D1%82%D0%BA%D0%B0%20%D0%B8%20%D0%BE%D0%B1%D0%B5%D0%B7%D0%B7%D0%B0%D1%80%D0%B0%D0%B6%D0%B8%D0%B2%D0%B0%D0%BD%D0%B8%D0%B5%20%D0%B2%D0%BE%D0%B4%D1%8B%20%D0%B2%20%D0%B1%D1%8B%D1%82%D1%83.pdf) | «в течение 10–15 минут» |

## Rules

- A dose needs a volume, a percentage and the condition of the water. There is no default for any of them.
- An unknown percentage gives no dose. A percentage that is not 1 and is not from 5 to 9 also gives no dose. The app does not interpolate. For example, it gives no dose for French bleach with 2.6% active chlorine.
- Active chlorine, chlorometric degrees and grams for each litre are different measures. The app does not convert them.
- The app accepts 1 to 30 litres. It rounds drops up to a full drop. It shows drops only up to 40, because a larger number is not practical to count.
- The two values in millilitres are a range. The lower value uses the litre row of the CDC table. The higher value uses the gallon row, which is rounded differently. The drops use the litre row, as the guide does. Thus 5 gallons get 38 drops, and the CDC row gives 40.
- For an unknown altitude, the app shows 3 minutes. This is the longest time in the CDC and EPA advice, so it is sufficient at each altitude. An empty field is not an unknown altitude and gives no time. The field accepts only a whole number, because “2.500” can mean 2,500 or 2.5.
- For Ukraine and Russia, the current country adds the longer time of the national authority. The first value stays the same as in the guide.

## Differences between sources

- **Altitude limit.** The guide and the calculator use the CDC limit. The EPA page gives 5,000 feet and also 1,000 metres, but 5,000 feet is 1,524 metres. Between 1,000 and 1,981 metres, the calculator shows the CDC time and recommends the EPA time if there is enough fuel.
- **Boiling time.** The [WHO guidelines](https://iris.who.int/server/api/core/bitstreams/c60cc28e-defe-45ed-b157-71fdd43902bf/content) say that it is sufficient to reach a rolling boil. The Ukrainian and Russian authorities give longer times. The guide does not contain these national times.
- **Dose for 8.25%.** EPA gives 6 drops for 1 gallon. CDC gives 8 drops. The calculator and the guide use the CDC value. Both sources give 2 drops for 1 litre.
- **Cold water.** WHO recommends a longer wait or a larger dose for water below 25 °C, for example two times longer for each 10 °C less (table 6.1). CDC and EPA double the dose for very cold water and keep the 30 minutes. The calculator follows CDC and EPA and shows the WHO advice below the result.
- **Bleach with 1%.** The calculator uses the CDC table for 1%. The guide gives a dose only for 5% to 9%.
- **Second dose.** The guide repeats the dose only for 6% and 8.25%, which are the EPA concentrations. For other bleach, the calculator tells the user to discard water without a chlorine smell.
- **Georgia and the other countries.** No national instruction with a bleach dose for drinking water was found for Georgia. The search did not cover each country. The screen tells the user to follow the local authority if its instructions are different.

After a change to a value, change the guide too. [WaterToolTests](../LuchinaTests/WaterToolTests.swift) compare the guide with the core. The core tests compare the 1% dose with the CDC table.
