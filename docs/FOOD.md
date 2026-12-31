# Food and storage

The [guide browser](../Luchina/App/GuideTopics.swift) groups the food guides in **Water, food and self-sufficiency**. These are the 20 IDs in the bundle. The app shows valid guides in all builds, subject to the [withdrawal list](GUIDES.md#publication-check). A language does not select a country.

| Section | Guide IDs |
| --- | --- |
| Illness after eating | `botulism`, `wild-food`, `food-poisoning` |
| Check food after an incident | `food-after-flood`, `food-after-fire`, `unsafe-cans` |
| Keep food safe | `fridge-without-power`, `food-after-power-cut`, `thawed-food`, `leftovers`, `travel-food` |
| Prepare food safely | `cook-without-power`, `cooking-temperatures`, `food-hygiene`, `kitchen-cleaning` |
| Stock up on food | `food-supply`, `food-plan`, `dry-food`, `food-dates`, `food-allergies` |

The app shows the guides and their search phrases in all nine interface languages. The [translation records](guide-translations/) include the checks of urgent instructions.

## Decisions for the owner

Use the sources in each [guide file](../Luchina/Resources/Guides) to check the step, scope and conditions. The table explains where two sources differ. The dates, jurisdiction, numerical quotations and passage names are in each file.

| Decision | Basis |
| --- | --- |
| Keep the storage history, type of appliance and food category separate. | The [CDC emergency guide](https://www.cdc.gov/food-safety/foods/keep-food-safe-after-emergency.html) gives a four-hour limit for an unopened fridge with no additional cooling. Apply the discard rule at the limit. A new cold reading cannot prove safe storage during the outage. |
| Check refrigerated infant formula separately. | The [CDC emergency checklist](https://www.cdc.gov/infant-feeding-emergencies-toolkit/media/pdfs/emergency-preparation-checklist-IYCF-E-508.pdf) limits the use of powder. The [CDC emergency guidance](https://www.cdc.gov/infant-feeding-emergencies-toolkit/php/special-considerations.html) gives a separate discard rule for opened or prepared formula. Extra cooling does not extend that limit. |
| Treat 4 °C as a cold target. Check the cooler separately from the freezer. | The [FoodSafety.gov chart](https://www.foodsafety.gov/food-safety-charts/food-safety-during-power-outage) uses an inclusive warm boundary in its heading and an inclusive cold boundary in its text. Use the cold target consistently. Follow the CDC for thawed food in an ice cooler. Check the freezer for spoilage, contamination and previous warming before allowing refreezing. Ice cream has its own rule. The six-hour exception is for plain frozen vegetables and vegetable juice. |
| Use separate limits for food left out, stored leftovers and rice. | The [FDA outage guide](https://www.fda.gov/food/buy-store-serve-safe-food/food-and-water-safety-during-power-outages-and-floods) gives limits for food at room temperature. The [UK rice advice](https://www.gov.uk/government/publications/home-food-fact-checker/home-food-fact-checker) gives a separate cooling target and storage limit. Independent value keys prevent a change to one source from changing a different rule. |
| Keep the surface disinfectant separate from the sealed pack procedure. | Use the [CDC table for flooded food surfaces](https://www.cdc.gov/natural-disasters/safety/how-to-safely-clean-and-sanitize-with-bleach.html) only for approved products and surfaces. Follow the label. The FDA immersion and boiling procedure applies only to eligible intact commercial packs after washing. Discard damaged packs. Clean the work area and opener before opening. Do not use flood procedures for toxic chemicals. |
| Use a conservative rule for outdoor cooking. | The [Scottish fire service](https://www.firescotland.gov.uk/at-home/power-cuts/) advises against barbecues in an outage. The [FEMA power outage sheet](https://www.ready.gov/sites/default/files/2025-02/fema_full-suite-hazard-info-sheets.pdf#page=23) gives a clearance for camping stoves. Use the minimum in feet. The metric figure is approximate. Observe any stricter local restriction. |
| Keep the emergency response separate from home preservation. | [CDC symptoms](https://www.cdc.gov/botulism/signs-symptoms/index.html) and [prevention](https://www.cdc.gov/botulism/prevention/home-canned-foods.html) support different actions. Do not offer a fixed timer for home preserves. If a person is ill, do not delay care to obtain samples. |
| Keep local context with the claim. | The [National Food Agency of Georgia](https://nfa.gov.ge/Ge/News/Details/221) supports separate boards, clean produce and separation of raw and cooked food. Its advice for cold dishes does not establish all the emergency thresholds above. The app gets the emergency call from the selected region. See [112 Georgia](https://112.gov.ge/?lang=en&page_id=1715). UK label semantics and stock targets are identified as examples. |

## Checks

- Run `python3 scripts/verify-guides.py`, `python3 scripts/verify-regions.py` and `python3 -B -m unittest discover -s scripts/tests`.
- Run `FoodGuideTests`, `GuideTopicsTests`, `GuideSearchTests` and `AnswerFinderTests`. Test the full catalog, unavailable guides and a withdrawal. Test Georgia and Worldwide separately.
- Run `SearchFlowTests/testFoodSearchAndRelatedEmergencyGuide` on a simulator. Check the first instruction at the largest text size, the related guide and Back.
- Recheck the review record whenever the content code changes. Resolve findings before merge. A model check is not a professional review.
