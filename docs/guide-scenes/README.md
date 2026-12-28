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

## Home, camp and roadside

Open **Now → Tools → 3D examples → Home, camp and roadside** in the same review session. There are 81 new studies. The four earlier studies above stay in **Safety examples**. The other four steps keep the text first. The 11 guides have 89 steps in total. The [register](studies.json) lists the object and environment models. The [movement storyboards](people/README.md) list the eight other models.

Use the same camera position and time when you change a condition. The 36 switches compare states without a real call, message or sensor reading. Use a second view to inspect a joint, a gap or a contact point. Read the scope and the full step below the player. Match each example to its source with `python3 scripts/verify-guide-scenes.py road-crash`. Replace `road-crash` with any guide ID in the table. The sources are for review. The studies still need approval.

| Guide and new steps | What to inspect | Source for review |
| --- | --- | --- |
| [camp-site](../../Luchina/Features/Visualizations/CampsiteStudies.swift) 1–8 | Compare flood marks, the ground below dead wood, fall paths, wind, slope, the cooking area and the sleeping area. Check the ground before the tent rises. | [National Park Service](https://www.nps.gov/subjects/camping/finding-and-setting-up-a-campsite.htm), [Mountain Safety Council](https://www.mountainsafety.org.nz/learn/skills/camping) |
| campfire 1–9 | Check that a restriction keeps the match unused. Compare side and overhead space. Follow the tools, tinder and fuel in order. Locate the first ember outside the ring. | [Smokey Bear](https://smokeybear.com/how-to-build-a-campfire), [Alberta](https://www.alberta.ca/campfire-safety) |
| campfire-out 1, 2, 4–7 | Check below the surface. Follow the blade along the wood. Check the gap below the hand. A fixed number of passes cannot establish that the ash is cold. | [Smokey Bear](https://smokeybear.com/campfire-safety) |
| [camping-carbon-monoxide](../../Luchina/Features/Visualizations/HeatSourceStudies.swift) 1, 2, 4–8 | Locate both people after exit and the driver. Follow the flap, grill, cylinder valve and alarm button. An open flap cannot make indoor use safe. | [NHS](https://www.nhs.uk/conditions/carbon-monoxide-poisoning/), [Cheshire Fire](https://www.cheshirefire.gov.uk/your-safety/outdoor-safety/camping-safety/) |
| wood-stove 1–8 | Separate the exit from stove maintenance. Check the flue, detector, gap from the stove wall, fuel, door hinge and metal lid. | [EPA installation](https://www.epa.gov/burnwise/wood-burning-installation-and-maintenance), [EPA operation](https://www.epa.gov/burnwise/best-wood-burning-practices) |
| wildfire-near-home 1–8 | Compare immediate departure with a blocked exit. Switch the order to leave. Check that a return notice does not remove heat below debris. | [Ready.gov](https://www.ready.gov/sites/default/files/2024-08/ready-gov_wildfire_info-sheet.pdf#page=2) |
| [mercury-spill](../../Luchina/Features/Visualizations/HouseholdStudies.swift) 1–3, 5–8 | Trace the exit around the beads. Check the paper folds, tape contact, carpet patch, second bag and open window. | [EPA](https://www.epa.gov/mercury/what-do-if-mercury-thermometer-breaks) |
| radiation-emergency 1, 2, 5–9 | Follow the indoor route, coat, wash and wipe. Compare a clock with an official notice. Departure and return require separate checks. | [CDC shelter](https://www.cdc.gov/radiation-emergencies/response/get-inside.html), [CDC washing](https://www.cdc.gov/radiation-emergencies/prevention/self-decontaminate.html) |
| strong-wind 1–5, 7, 8 | Change the flood condition. Compare the shelter, vehicle and road views. Locate the stopping point before a fallen wire and the gap from wet equipment. | [NWS during wind](https://www.weather.gov/safety/wind-during), [NWS after wind](https://www.weather.gov/safety/wind-after) |
| [road-crash](../../Luchina/Features/Visualizations/RoadsideStudies.swift) 1–7 | Check the approaching traffic, engine stops, report and helmet. Inspect [both people](../../Luchina/Features/Visualizations/SupportPairStudies.swift) and the [gap between pads](../../Luchina/Features/Visualizations/WoundHandStudies.swift). | [Highway Code](https://www.gov.uk/guidance/the-highway-code/annex-7-first-aid-on-the-road) |
| unexploded-device 1–4, 6–8 | Keep both feet still during a warning. Compare a confirmed path with uncertain ground. A sight line gives no route. Check the car against the sign and road edge. | [UNMAS](https://unmas.org/sites/default/files/handbook_english.pdf#page=81), [3Rs](https://www.denix.osd.mil/uxo/) |

## Snow and water

The 13 outdoor guides are `altitude-sickness`, `avalanche`, `cold-water`, `distress-signals`, `emergency-shelter`, `fell-through-ice`, `landslide`, `lightning`, `lost-outdoors`, `person-in-water`, `rip-current`, `river-crossing` and `tsunami`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/OutdoorHazardStudies.swift) | Reference |
| --- | --- | --- |
| avalanche/3 | In the section view, compare the last sighting marker, the receiver and the depth of a pack. One example of probe contact cannot teach a search pattern. | [Avalanche.org](https://avalanche.org/avalanche-encyclopedia/human/companion-rescue/) |
| rip-current/3 | Trace the offshore flow. Identify the point where the route changes from parallel to the shore to an angle towards it. The example assumes the person cannot stand. | [US National Weather Service](https://www.weather.gov/safety/ripcurrent-surviving) |
| emergency-shelter/6 | Switch between branches and leaves. Locate the layer between the jacket and the snow in both views. The model gives no required thickness. | [AdventureSmart](https://www.adventuresmart.ca/winter-shelter/) |
| tsunami/7 | Wait through the gap between waves. Check the barrier at the end with and without permission to return. Wave height and time are examples only. | [US National Weather Service](https://www.weather.gov/safety/tsunami-after) |

## Snow, water and natural hazards

Open **Now → Tools → 3D examples → Snow, water and natural hazards** in a Debug session with `-showHiddenGuides`. The 13 guides have 99 steps. This group has 88 studies, including 52 comparisons. The four studies above stay in **Safety examples**. Use the [object and terrain register](studies.json) and [movement storyboards](people/README.md) to find the model for a step. For the original plan and viewer test, run `python3 scripts/verify-guide-scenes.py river-crossing` with the applicable guide ID.

Read the scope and full step below the player. Pause at a contact and turn the model. Switch conditions without changing the time or the camera. With Reduce Motion, compare the start, middle and end positions. The models show selected conditions only. Water levels, flow speed, slope, travel time and distances have no measurement scale. The references below are for review. No study has approval for public use.

| Guide and new steps | What to inspect | Reference for review |
| --- | --- | --- |
| [emergency-shelter](../../Luchina/Features/Visualizations/WildernessStudies.swift) 1–5, 7, 8 | Trace rain from the fly to the ground. Compare the trench at the trunk with a space under a fixed branch. Look for tracks, the outside marker and a change of grip. | [AdventureSmart](https://www.adventuresmart.ca/winter-shelter/), [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/outdoor-safety/camping-safety/) |
| [avalanche](../../Luchina/Features/Visualizations/MountainHazardStudies.swift) 1, 2, 4–8 | Compare snow movement with the last visible position. Follow the receiver, the excavation from below, access to the face and the layer below the body. Inspect the terrain and each pack. | [Avalanche.org](https://avalanche.org/avalanche-encyclopedia/human/companion-rescue/strategic-shoveling/) |
| landslide 1–5, 7, 8 | Compare the direction of the debris with the route up the bank. Check the bridge approach, the changes in the stream and the location of the witness. | [USGS](https://www.usgs.gov/programs/landslide-hazards/what-are-signs-landslide-development-what-do-i-do-if-a-landslide-occurs) |
| lightning 1, 3–6 | Check the available shelter, the high ground, the people near water and metal, the boat and the connections inside a building. | [National Weather Service, outdoors](https://www.weather.gov/safety/lightning-outdoors) and [indoors](https://www.weather.gov/safety/lightning-indoors) |
| altitude-sickness 2–6 | Compare the vertical interval with the route. Keep the arrival clock separate from the altitude of the next sleep location. The example cannot assess symptoms. | [NHS](https://www.nhs.uk/conditions/altitude-sickness/) |
| [cold-water](../../Luchina/Features/Visualizations/IceRescueStudies.swift) 1–7 | Check the initial breath, head position, buoyancy, the reach to shore and the supported posture in the water. Compare the two water levels with the same far bank. | [National Weather Service](https://www.weather.gov/safety/coldwater) |
| fell-through-ice 1–10 | Check the helper’s position and the release of the pole under load. Inspect the forearms at the edge, kick, contact of the trunk and roll. Compare a failed exit. | [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/water-safety/ice-safety/), [Minnesota DNR](https://files.dnr.state.mn.us/education_safety/safety/ice/dangerthinice.pdf) |
| [person-in-water](../../Luchina/Features/Visualizations/IceRescueRig.swift) 1–5, 7 | Follow the sight line from shore, the free end of the rope, the grip before tension, the approach of another helper and the dry cover. | [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/water-safety/what-to-do-in-a-water-emergency/) |
| [river-crossing](../../Luchina/Features/Visualizations/CurrentStudies.swift) 1, 3–9 | Check the downstream obstruction, pack straps, practice on land and low foot travel. Locate the pole, hands and feet at each change of support. Compare drift with a step on the bed. | [New Zealand Department of Conservation](https://www.doc.govt.nz/parks-and-recreation/know-before-you-go/river-crossing-safety/), [Mountain Safety Council](https://www.mountainsafety.org.nz/learn/skills/river-safety) |
| [rip-current](../../Luchina/Features/Visualizations/RiverRig.swift) 1, 2, 4–6 | Compare the offshore flow with the breakers. Look for contact with the bottom, a raised hand and the witness on land. The drawing cannot identify a safe place to swim. | [National Weather Service](https://www.weather.gov/safety/ripcurrent-surviving), [HM Coastguard](https://hmcoastguard.uk/on-the-beach) |
| tsunami 1–6, 8 | Compare independent warnings and starting points. Check support during shaking, the inland route, the obstacle, hand contact on floating wood and hazards below water. | [National Weather Service, during](https://www.weather.gov/safety/tsunami-during) and [after](https://www.weather.gov/safety/tsunami-after) |
| [lost-outdoors](../../Luchina/Features/Visualizations/SignalStudies.swift) 1–6, 8 | Compare the trail distance with the walker at rest. Interrupt the call after the return number. Rotate the map relative to the compass, inspect the drop and compare the reply ranges and return times. | [AdventureSmart](https://www.adventuresmart.ca/the-three-ts/), [Mountaineering Scotland](https://www.mountaineering.scot/safety-and-skills/essential-skills/mountain-rescue/calling-for-help) |
| distress-signals 1–7 | Check the report order, the unsent draft and the registration condition. Compare the silent signal sets with the pause. Look at the size of one letter, the reported location and the condition for beacon use. | [Mountain Rescue England and Wales](https://www.mountain.rescue.org.uk/safety/) |

Keep these seven steps as text. They cover symptom assessment (altitude-sickness/1), night warnings (landslide/6), a lightning casualty and the wait after thunder (lightning/2, 7), conservation of energy (lost-outdoors/7), the breathing check (person-in-water/6) and alternatives to crossing (river-crossing/2). The app does not start a call, send a message, operate a beacon or use the light or speaker in these studies.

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
| after-assault/4 | The garment is already off. Check the condition for changing clothes. Follow the garment through the rim to the bottom of the bag. The other items stay in place. | [Swedish Police](https://polisen.se/utsatt-for-brott/polisanmalan/hat-hot-och-vald/vald-i-nara-relationer/om-jag-anmaler-vald-i-nara-relation/) |

## Check a new model

1. Read the step and its conditions. Write a test that a viewer can do without coaching. Keep **Text first** if motion could imply consent, diagnosis, contact with a service or a safe outcome.
2. For a [human movement](people/README.md), set the scene field on its storyboard. For other models, add the guide ID, step number and scene name to [studies.json](studies.json). Match the [source record](../../Luchina/Resources/StudySources.json) to the exact guide version and content code. For a discreet guide, the code covers the extra privacy controls in the DiscreetGuides catalog as well as the common interface.
3. Check the pose at the start, middle and end, then seek in reverse. Test contact, clearance and the order of events. Compare alternate conditions without a change of time or camera. With Reduce Motion, each still must show a meaningful state.
4. Check the [approval gate](../GUIDES.md#approval-gate) and [medical review](../SPECIFICATION.md#medical-content-review) before any change to public access.
