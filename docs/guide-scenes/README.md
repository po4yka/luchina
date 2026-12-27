# Safety examples

All 45 guides have an entry for each step in the [register](../ROADMAP.md#phase-4-guide-coverage). The order is the same as the order in the guide. Run `python3 scripts/verify-guide-scenes.py rip-current` from the repository root to see the source text, proposed action, viewer test and model name. Substitute any ID below. Step numbers start at 1.

Use a Debug build with `-showHiddenGuides`. Open **Now → Tools → 3D examples → Safety examples**. The gallery has 15 studies. Check the part of the step in the table. Always read the full guide before review. A model can omit a condition or a second part of a step. No model here has approval for use in a guide. The sources below support design review only.

## At home and at camp

The 11 guides are `camp-site`, `campfire-out`, `campfire`, `camping-carbon-monoxide`, `mercury-spill`, `radiation-emergency`, `strong-wind`, `wildfire-near-home`, `wood-stove`, `road-crash` and `unexploded-device`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/CampHazardStudies.swift) | Reference |
| --- | --- | --- |
| campfire-out/3 | Follow the stream from the lip of the bucket to the dark and glowing coals. Appearance cannot establish their temperature. | [Smokey Bear](https://smokeybear.com/how-to-build-a-campfire) |
| mercury-spill/4 | Follow the edge of the card. Lower the camera to find the reflection in a floor joint. A clear floor in the model cannot confirm safe cleanup. | [US EPA](https://www.epa.gov/mercury/what-do-if-mercury-thermometer-breaks) |
| radiation-emergency/4 | Compare the open window, door, flue and outside air intake. Pause as each closes or stops. The model cannot measure exposure. | [CDC](https://www.cdc.gov/radiation-emergencies/response/stay-inside.html) |
| strong-wind/6 | Compare the path up the stairs with the water level. Identify the top floor and the separate enclosed attic. | [FEMA, page 2](https://www.ready.gov/sites/default/files/2024-03/ready.gov_hurricane_hazard-info-sheet.pdf#page=2) |

## Snow and water

The 13 outdoor guides are `altitude-sickness`, `avalanche`, `cold-water`, `distress-signals`, `emergency-shelter`, `fell-through-ice`, `landslide`, `lightning`, `lost-outdoors`, `person-in-water`, `rip-current`, `river-crossing` and `tsunami`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/OutdoorHazardStudies.swift) | Reference |
| --- | --- | --- |
| avalanche/3 | In the section view, compare the last sighting marker, the receiver and the depth of a pack. One example of probe contact cannot teach a search pattern. | [Avalanche.org](https://avalanche.org/avalanche-encyclopedia/human/companion-rescue/) |
| rip-current/3 | Trace the offshore flow. Identify the point where the route changes from parallel to the shore to an angle towards it. The example assumes the person cannot stand. | [US National Weather Service](https://www.weather.gov/safety/ripcurrent-surviving) |
| emergency-shelter/6 | Switch between branches and leaves. Locate the layer between the jacket and the snow in both views. The model gives no required thickness. | [AdventureSmart](https://www.adventuresmart.ca/winter-shelter/) |
| tsunami/7 | Wait through the gap between waves. Check the barrier at the end with and without permission to return. Wave height and time are examples only. | [US National Weather Service](https://www.weather.gov/safety/tsunami-after) |

## Care and home safety

The 10 guides are `armed-attack`, `intruder-at-home`, `kidnapped`, `missing-child`, `nosebleed`, `ransom-demand`, `robbery`, `snake-bite`, `tick-bite` and `under-attack`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/ResponseHazardStudies.swift) | Reference |
| --- | --- | --- |
| tick-bite/3 | Pause when the tips meet near the skin. The body keeps its width during the upward movement. This cannot confirm complete removal. | [NHS](https://www.nhs.uk/conditions/lyme-disease/) |
| nosebleed/2 | Inspect the [seated figure](../../Luchina/Features/Visualizations/RestBodyStudies.swift) from the side. The head follows the trunk forward. The mouth opens. Both feet remain on the floor. | [NHS](https://www.nhs.uk/conditions/nosebleed/) |
| missing-child/5 | After the call, follow the lines under the bed and inside the cupboard. These are two examples. The model gives no search result. | [NCMEC](https://www.missingkids.org/gethelpnow/isyourchildmissing) |
| intruder-at-home/6 | Inspect the room during preparation. Find four supplies inside. The bolt enters the keeper only after the door closes. | [Indiana DHS](https://secure.in.gov/dhs/get-prepared/general-safety/home-protection) |

## Personal safety

The 11 guides are `abuse-warning-signs`, `after-assault`, `after-sexual-assault`, `after-strangulation`, `being-followed`, `danger-at-home`, `help-someone-abused`, `intimate-image-threats`, `safer-meeting`, `spiked-drink` and `violence-at-home-now`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/PersonalSafetyStudies.swift) | Reference |
| --- | --- | --- |
| being-followed/3 | Compare the paths to a shop and to a passerby. Neither path ends in the confined booth. | [Toronto Police](https://www.tps.ca/crime-prevention/street-robbery-safety/) |
| safer-meeting/8 | Compare the shapes on the booking and the car before entry. Switch to different details. The comparison cannot verify a licence. | [Avon and Somerset Police](https://www.avonandsomerset.police.uk/crime-prevention-advice/protect-yourself-and-others/stay-safe-in-public-places/) |
| after-assault/4 | Watch a separate garment enter the paper bag from above. The section view shows the garment at rest. Other items stay in place. | [Swedish Police](https://polisen.se/utsatt-for-brott/polisanmalan/hat-hot-och-vald/vald-i-nara-relationer/om-jag-anmaler-vald-i-nara-relation/) |

## Check a new model

1. Read the step and its conditions. Write a test that a viewer can do without coaching. Keep **Text first** if motion could imply consent, diagnosis, contact with a service or a safe outcome.
2. For a [human movement](people/README.md), set the scene field on its storyboard. For other models, add the guide ID, step number and scene name to [studies.json](studies.json). Match the [source record](../../Luchina/Resources/StudySources.json) to the exact guide version and content code. For a discreet guide, the code covers the extra privacy controls in the DiscreetGuides catalog as well as the common interface.
3. Check the pose at the start, middle and end, then seek in reverse. Test contact, clearance and the order of events. Compare alternate conditions without a change of time or camera. With Reduce Motion, each still must show a meaningful state.
4. Check the [approval gate](../GUIDES.md#approval-gate) and [medical review](../SPECIFICATION.md#medical-content-review) before any change to public access.
