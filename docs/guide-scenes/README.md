# Safety examples

The [register](../ROADMAP.md#phase-4-guide-coverage) covers the additional guides. The tables below describe the designs. See the [current viewer checks](revisions.json) for the revised models. The gallery hides a study if its source changes. Check the current step and scope before each comparison. See also the [56 checks across all groups](step-comparisons.md). Run `python3 scripts/verify-guide-scenes.py rip-current` from the repository root to see the source text, proposed action, viewer test and model name. Substitute any ID below. Step numbers start at 1.

Open **Now → Tools → 3D examples → Safety examples**. This group has 15 studies. Check the part of the step in the table. Always read the full guide before review. A model can omit a condition or a second part of a step. The gallery is available in each build. The sources below support design review only.

## At home and at camp

The 10 guides are `camp-site`, `campfire-out`, `campfire`, `camping-carbon-monoxide`, `mercury-spill`, `radiation-emergency`, `strong-wind`, `wood-stove`, `road-crash` and `unexploded-device`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/CampHazardStudies.swift) | Reference |
| --- | --- | --- |
| campfire-out/3 | Follow the stream from the lip of the bucket to the dark and glowing coals. Appearance cannot establish their temperature. | [Smokey Bear](https://smokeybear.com/how-to-build-a-campfire) |
| mercury-spill/4 | Follow the edge of the card. Lower the camera to find the reflection in a floor joint. A clear floor in the model cannot confirm safe cleanup. | [US EPA](https://www.epa.gov/mercury/what-do-if-mercury-thermometer-breaks) |
| radiation-emergency/4 | Compare the open window, door, flue and outside air intake. Pause as each closes or stops. Read in the caption that the damper stays open while there is a fire or warm embers. The model cannot measure exposure. | [CDC](https://www.cdc.gov/radiation-emergencies/response/stay-inside.html) |
| strong-wind/6 | Compare the path up the stairs with the water level. Identify the top floor and the separate enclosed attic. | [FEMA, page 2](https://www.ready.gov/sites/default/files/2024-03/ready.gov_hurricane_hazard-info-sheet.pdf#page=2) |

## Home, camp and roadside

Open **Now → Tools → 3D examples → Home, camp and roadside** in the same way. The [register](studies.json) lists the object and environment models. The [movement storyboards](people/README.md) list the models of people. The group has 145 entries, including 12 heating studies and five [water and sanitation studies](../../Luchina/Features/Visualizations/WaterStudies.swift). Only studies that match the loaded guide and step are visible. The four earlier studies above stay in **Safety examples**. Step 1 of `road-crash` shows approaching traffic in `crashPerimeter`. In `crashWarningLights`, the switch is in the driver's own stopped car and within safe reach. Compare the front and rear views. Check that the cap returns and the left and right lights flash together. Other drivers might not stop. Read the full step about calling from safety. See [The Highway Code, Annex 7, section 1](https://www.gov.uk/guidance/the-highway-code/annex-7-first-aid-on-the-road).

Use the same camera position and time when you change a condition. The comparison switches show states without a real call, message or sensor reading. Use a second view to inspect a joint, a gap or a contact point. Read the scope and the full step below the player. Match each example to its source with `python3 scripts/verify-guide-scenes.py road-crash`. Replace `road-crash` with any guide ID in the table. Use the references below to check what each study shows and what it omits.

| Guide and new steps | What to inspect | Source for review |
| --- | --- | --- |
| [camp-site](../../Luchina/Features/Visualizations/CampsiteStudies.swift) 1–8 | Compare flood marks, the ground below dead wood, fall paths, wind, slope, the cooking area and the sleeping area. Check the ground before the tent rises. | [National Park Service](https://www.nps.gov/subjects/camping/finding-and-setting-up-a-campsite.htm), [Mountain Safety Council](https://www.mountainsafety.org.nz/learn/skills/camping) |
| campfire 1–9 | Check that a restriction keeps the match unused. Compare side and overhead space. Follow the tools, tinder and fuel in order. Check that the clear strip starts at the edge of the pit. Locate the first ember outside the ring and wait until the people are away before the call symbol. | [Smokey Bear](https://smokeybear.com/how-to-build-a-campfire), [Alberta](https://www.alberta.ca/campfire-safety) |
| campfire-out 1, 2, 4–7 | Check below the surface. Follow the blade along the wood. Check the gap below the hand. When the fire spreads, the people move away before the call symbol. A fixed number of passes cannot establish that the ash is cold. | [Smokey Bear](https://smokeybear.com/campfire-safety) |
| [camping-carbon-monoxide](../../Luchina/Features/Visualizations/HeatSourceStudies.swift) 1, 3–8 | Locate both people after exit and the driver. Follow the flap, grill, cylinder valve and alarm button. An open flap cannot make indoor use safe. | [NHS](https://www.nhs.uk/conditions/carbon-monoxide-poisoning/), [Cheshire Fire](https://www.cheshirefire.gov.uk/your-safety/outdoor-safety/camping-safety/) |
| wood-stove 1–8 | Compare the alarm with symptoms alone: both lead outside and to the call. Separate the exit from stove maintenance. Check the exit when smoke enters the room, detector, gap from the stove wall, fuel, door hinge and metal lid. | [EPA installation](https://www.epa.gov/burnwise/wood-burning-installation-and-maintenance), [EPA operation](https://www.epa.gov/burnwise/best-wood-burning-practices) |
| [Fire and smoke](#fire-and-smoke) | Compare immediate departure with a blocked exit. Switch the order to leave. Check that a return notice does not remove heat below debris. | [Ready.gov](https://www.ready.gov/sites/default/files/2024-08/ready-gov_wildfire_info-sheet.pdf#page=2) |
| [mercury-spill](../../Luchina/Features/Visualizations/HouseholdStudies.swift) 1–3, 5–8 | Trace the exit around the beads. Check the paper folds, tape contact, carpet patch, second bag and open window. | [EPA](https://www.epa.gov/mercury/what-do-if-mercury-thermometer-breaks) |
| radiation-emergency 1, 2, 5–9 | Follow the indoor route, coat, wash and wipe. Compare a clock with an official notice. Departure and return require separate checks. | [CDC shelter](https://www.cdc.gov/radiation-emergencies/response/get-inside.html), [CDC washing](https://www.cdc.gov/radiation-emergencies/prevention/self-decontaminate.html) |
| strong-wind 1–5, 7, 8 | Change the flood condition. Compare the shelter, vehicle and road views. Locate the stopping point before a fallen wire and the gap from wet equipment. | [NWS during wind](https://www.weather.gov/safety/wind-during), [NWS after wind](https://www.weather.gov/safety/wind-after) |
| [road-crash](../../Luchina/Features/Visualizations/RoadsideStudies.swift) 1–6 | Check the approaching traffic, report and helmet. Inspect [both people](../../Luchina/Features/Visualizations/SupportPairStudies.swift) and the [gap between pads](../../Luchina/Features/Visualizations/WoundHandStudies.swift). | [Highway Code](https://www.gov.uk/guidance/the-highway-code/annex-7-first-aid-on-the-road) |
| unexploded-device 1–4, 6–8 | Keep both feet still during a warning. Compare a confirmed path with uncertain ground. A sight line gives no route. Check the car against the sign and road edge. | [UNMAS](https://unmas.org/sites/default/files/handbook_english.pdf#page=81), [3Rs](https://www.denix.osd.mil/uxo/) |

### Gas, carbon monoxide and heating

Open the examples from the guide or the gallery. The 15 guides have 29 studies in the release build. Check the full step in both guide languages. The scene can show only one part of the instruction.

| Studies | Check against the guide |
| --- | --- |
| Gas smell, carbon monoxide, cylinder leak, hot cylinder, stairwell, unknown alarm | Both people leave before the phone appears. No one operates a switch or handles the cylinder. The [gas service](https://www.coned.com/en/safety/energy-safety/gas-safety/gas-leak-faq) gives the exit and call sequence. |
| Chimney fire, smoke from the stove | Compare sparks above the flue with smoke in the room. Neither example shows a person who stops to adjust a damper. Check [the fire service guidance](https://www.northantsfire.gov.uk/winter-safety-chimneys/). |
| Alarm test, portable generator, boiler, cylinder storage, seasonal inspection | The test button is for routine checks. The arrow gives the exhaust direction only. In both generator studies, the gap is at least two widths of the house, so that a place near the wall does not look permitted. Read the [building clearance](https://www.canada.ca/en/health-canada/services/air-quality/pollutants/carbon-monoxide/preventing-exposure.html) and the [opening clearance](https://www.cdc.gov/carbon-monoxide/about/index.html) in the guide. The soot mark calls for inspection. Secure an intact cylinder upright. The brush represents professional service. |
| Wood stove and camping | Check the eight stove and seven camp studies in the table above. Smoke and an alarm both lead to exit. A barbecue can give off carbon monoxide as it cools. |

### Fire and smoke

The 18 fire guides have 91 steps. The release gallery shows 24 models for 21 steps in 13 of these guides. The other 70 steps keep the text first. Open **Show in 3D** on a matching guide step. The player starts paused. Changing the step or model stops playback. The two regional steps for Georgia in `wildfire-near-home` show the local instructions without the base models. Three detail views share the first step of the complete clothing fire sequence. Two more models refer to cooking without power. To compare the full instruction, run `python3 scripts/verify-guide-scenes.py clothes-on-fire` or use another guide ID from the table. The source record of each [guide](../../Luchina/Resources/Guides) lists the references for each step.

Open **Home, camp and roadside → Fire and smoke** for the [new models](../../Luchina/Features/Visualizations/FireStudies.swift) and [continuous movement](../../Luchina/Features/Visualizations/GroundBodyStudies.swift). The eight [wildfire models](../../Luchina/Features/Visualizations/HeatSourceStudies.swift) stay under **Wildfire near home**. The gallery uses the base text of the source step in the selected language. Check regional instructions in the guide. For close views of individual movements, see [Human movement studies](people/README.md).

| Guide and step | What to check |
| --- | --- |
| `home-fire/2–3` | In **Hands and objects**, check the back of the hand on the door, then on the handle. Smoke around the closed door keeps the latch still. Smoke behind the door reverses the opening. In **Body movements**, inspect the face below the smoke layer. The model cannot identify a safe route. |
| `trapped-by-fire/2–3` | The door shuts before the towel covers the gap. Look at the window from outside. The light moves behind the glass. There is no climb or jump. |
| `clothes-on-fire/1, 3` | Follow the last stride, descent and both turns in one playback. Pause on each side and check both hands. Cooling appears in a separate study after the flames go out. |
| `battery-warning/3` | Compare the gap under the screen with the [power outage model](#power-outage). No hand presses the cell. |
| `cooking-fire/1`, `oven-fire/1`, `battery-fire/1` | Follow the person through the opening. The crossed-out drop stays away from the pan. The oven stays shut. The battery stays in place. |
| `vehicle-fire/2` | Start after the occupants get out. The model does not show the exit with a fallen power line in step 1. Both move away from traffic and the stationary car. Read the distance in the guide. The diagram has no scale. |
| `wildfire-near-home/1–2` | Compare departure with and without the bag. Remove the shelter opening notice and check that the marks disappear. The example cannot confirm a real opening. Check both Georgian regional instructions separately. The models cover only the base steps. |
| `wildfire-trapped/2` | Match the house on the phone to the windows that light up. Neither the phone nor the lights confirm rescue. |
| `wildfire-smoke/2–4` | Compare the room with the purifier and the order to leave. The exit stays clear. Trace the pain marker in **Body movements**. Inspect the closed outside intake and the indoor air path in **Fire and smoke**. |
| `wildfire-preparation/1–2` | Check two routes to one destination with the pet. Count ten intervals from the house wall. Check the inner strip, the plants farther out and the reach of the hose. The distances are a Canadian example. |
| `after-fire/1, 3` | Lift the barrier. Heat remains below ground. In the separate cleanup study, check the equipment before the damp cloth wipes the thin layer of cold ash. The example cannot establish safe entry or identify hazardous debris. |
| `cook-without-power/5, 7` | Check the child’s position at the stove and the opening of the can before heating. The pan fire response is in `cooking-fire/1`. |

The wildfire guide split moved six models to new guides. Run `python3 scripts/verify-guide-scenes.py --compare origin/main` to check that each model remains available. The report checks both guide IDs, both step numbers and the same model ID for each transfer.

After a text change, compare the motion, description and conditions with the revised step in every language. Update the version and content code in the design, the movement storyboard if present and [StudySources.json](../../Luchina/Resources/StudySources.json) only after that comparison. If only the [markup](../TEXT_FORMAT.md) changed, `python3 scripts/guide-format.py refresh` updates these codes. Run `python3 -B -m unittest discover -s scripts/tests -p test_guide_scenes.py`. The fire tests reject a stale source, a missing design, duplicate use of a model and a detail assigned to a different step.

## Outdoor survival studies

Open **Guides → Outdoor survival**. Select a topic, then a guide. On a step with a matching example, open the 3D view. It starts paused. Rotate the scene. Close the view to return to the same step. You can also use **Now → Tools → 3D examples**. Compare the poses at the start, middle and end with the scope and the whole step. A withdrawn guide or a new edition cannot use a study of another edition.

Each of the 24 outdoor scenarios has a dedicated study. [The register](studies.json) and [the test](../../LuchinaTests/BackcountryStudyTests.swift) specify the steps.

| Models | What to check |
| --- | --- |
| [Trail navigation](../../Luchina/Features/Visualizations/TrailNavigationStudies.swift) | Distinguish last sighting, planned destination and present location. Compare phone reception with no connection. Distinguish the orienting mark from the magnetic needle. The example uses a fictional magnetic correction. |
| [Snow, rivers and rockfall](../../Luchina/Features/Visualizations/BackcountryStudies.swift) | Compare the direction of the slide with the escape attempt. Check that both witnesses stay on the bank and that the feet of the person in the current point downstream. A group stays clear of an unsafe approach. |
| [Camp and wildlife](../../Luchina/Features/Visualizations/WildCampStudies.swift) and [handwashing](../../Luchina/Features/Visualizations/WashHandStudies.swift) | Look under the rain cover. Compare shade, the pack and the ground. Follow the open animal corridor and the stop before contact. Separate the water supply from untreated water. Check that food stays covered during washing. |

The models do not establish distances, time limits or slope angles. Read the current values in the step. Check safety before waiting for rescue. For `iceWait` and `bankWait`, the helper stays out of the water. For `signalDraft`, `signalCadence` and `signalPosition`, the example cannot confirm delivery or apply a local signal worldwide. Compare the harbour and offshore cases in `coastVessel`. Check `snowSearchTeam` for the separate roles of the caller and the searcher. In `slideDeparture`, distinguish a safe route before impact from a building already in the flow.

## Snow and water

The four examples below stay in the safety gallery. The next section lists the other outdoor examples and explains how to check them.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/OutdoorHazardStudies.swift) | Reference |
| --- | --- | --- |
| avalanche/3 | In the section view, compare the last sighting marker, the receiver and the depth of a pack. One example of probe contact cannot teach a search pattern. | [Avalanche.org](https://avalanche.org/avalanche-encyclopedia/human/companion-rescue/) |
| rip-current/3 | Trace the offshore flow. Identify the point where the route changes from parallel to the shore to an angle towards it. The example assumes the person cannot stand. | [US National Weather Service](https://www.weather.gov/safety/ripcurrent-surviving) |
| emergency-shelter/6 | Switch between branches and leaves. Locate the layer between the jacket and the snow in both views. The model gives no required thickness. | [AdventureSmart](https://www.adventuresmart.ca/winter-shelter/) |
| tsunami/7 | Wait through the gap between waves. Check the barrier at the end with and without permission to return. Wave height and time are examples only. | [US National Weather Service](https://www.weather.gov/safety/tsunami-after) |

## Snow, water and natural hazards

Open **Now → Tools → 3D examples → Snow, water and natural hazards**. The group has 123 studies, including 54 comparisons. In `fell-through-ice/2`, the helper calls from land. Compare the exit over the edge with floating on the back if the exit fails. The four studies above stay in **Safety examples**. Use the [object and terrain register](studies.json) and [movement storyboards](people/README.md) to find the model for a step. For the original plan and viewer test, run `python3 scripts/verify-guide-scenes.py river-crossing` with the applicable guide ID.

Read the scope and full step below the player. Pause at a contact and turn the model. Switch conditions without changing the time or the camera. With Reduce Motion, compare the start, middle and end positions. The models show selected conditions only. Water levels, flow speed, slope, travel time and distances have no measurement scale. Check the source and conditions in the full guide before you use a model.

| Guide and new steps | What to inspect | Reference for review |
| --- | --- | --- |
| [emergency-shelter](../../Luchina/Features/Visualizations/WildernessStudies.swift) 1–5, 7, 8 | Trace rain from the fly to the ground. Compare the trench at the trunk with a space under a fixed branch. Look for tracks, the outside marker and a change of grip. | [AdventureSmart](https://www.adventuresmart.ca/winter-shelter/), [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/outdoor-safety/camping-safety/) |
| [avalanche](../../Luchina/Features/Visualizations/MountainHazardStudies.swift) 1, 2, 4–8 | Compare snow movement with the last visible position. Follow the receiver, the excavation from below, access to the face and the layer below the body. Inspect the terrain and each pack. | [Avalanche.org](https://avalanche.org/avalanche-encyclopedia/human/companion-rescue/strategic-shoveling/) |
| landslide 1–5, 7, 8 | Compare the direction of the debris with the route up the bank. Check the bridge approach, the changes in the stream and the location of the witness. | [USGS](https://www.usgs.gov/programs/landslide-hazards/what-are-signs-landslide-development-what-do-i-do-if-a-landslide-occurs) |
| lightning 1, 3–6 | Check the available shelter, the high ground, the people near water and metal, the anchor on the open boat and the connections inside a building. | [National Weather Service, outdoors](https://www.weather.gov/safety/lightning-outdoors) and [indoors](https://www.weather.gov/safety/lightning-indoors) |
| altitude-sickness 2–6 | Compare the vertical interval with the route. Keep the arrival clock separate from the altitude of the next sleep location. The example cannot assess symptoms. | [NHS](https://www.nhs.uk/conditions/altitude-sickness/) |
| [cold-water](../../Luchina/Features/Visualizations/IceRescueStudies.swift) 1–7 | Check the initial breath, head position, buoyancy, the reach to shore, the life jackets and the supported posture in the water. Check that the head tilts back during the initial gasp. Compare a reachable exit with one that is out of reach. | [National Weather Service](https://www.weather.gov/safety/coldwater) |
| fell-through-ice 1–6, ice-self-rescue 1–4 | In the shore view, check that both feet of the caller stay on land when the ice breaks. In the self-rescue view, inspect the forearms, kick, trunk contact and roll. Check flotation if the exit fails. | [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/water-safety/ice-safety/), [Minnesota DNR](https://files.dnr.state.mn.us/education_safety/safety/ice/dangerthinice.pdf) |
| [person-in-water](../../Luchina/Features/Visualizations/IceRescueRig.swift) 1–5, after-drowning 2 | Follow the sight line, free end of the rope and grip before tension. The float supports the shoulders while the face stays clear. The dry cover applies to a person who responds and breathes normally. | [Cheshire Fire and Rescue Service](https://www.cheshirefire.gov.uk/your-safety/water-safety/what-to-do-in-a-water-emergency/) |
| [river-crossing](../../Luchina/Features/Visualizations/CurrentStudies.swift) 1, 3–9 | Check the downstream obstruction, pack straps, practice on land and low foot travel. Locate the pole, hands and feet at each change of support. Compare drift with a step on the bed. | [New Zealand Department of Conservation](https://www.doc.govt.nz/parks-and-recreation/know-before-you-go/river-crossing-safety/), [Mountain Safety Council](https://www.mountainsafety.org.nz/learn/skills/river-safety) |
| [rip-current](../../Luchina/Features/Visualizations/RiverRig.swift) 1, 2, 4–6 | Compare the offshore flow with the breakers. Look for contact with the bottom, a raised hand and the witness on land. The drawing cannot identify a safe place to swim. | [National Weather Service](https://www.weather.gov/safety/ripcurrent-surviving), [HM Coastguard](https://hmcoastguard.uk/on-the-beach) |
| tsunami 1–6, 8 | Compare independent warnings and starting points. Check support during shaking, the inland route, the obstacle, hand contact on floating wood and hazards below water. | [National Weather Service, during](https://www.weather.gov/safety/tsunami-during) and [after](https://www.weather.gov/safety/tsunami-after) |
| [lost-outdoors](../../Luchina/Features/Visualizations/SignalStudies.swift) 1–6, 8 | Compare the trail distance with the walker at rest. Interrupt the call after the return number. Rotate the map relative to the compass, inspect the drop and compare the reply ranges and return times. | [AdventureSmart](https://www.adventuresmart.ca/the-three-ts/), [Mountaineering Scotland](https://www.mountaineering.scot/safety-and-skills/essential-skills/mountain-rescue/calling-for-help) |
| distress-signals 1–7 | Check the report order, the unsent draft and the registration condition. Compare the silent signal sets with the pause. Look at the length of the whole signal, the reported location and the condition for beacon use. | [Mountain Rescue England and Wales](https://www.mountain.rescue.org.uk/safety/) |

### Water and ice safety

The 34 water and ice guides have 129 steps. Open any of the 50 studies from the gallery or from the corresponding guide step. The other 79 steps keep the text first. Read the conditions for calling for help, medical care and local hazards in the guide. A model cannot determine symptoms or decide when entry is safe.

The [water models](../../Luchina/Features/Visualizations/WaterSafetyStudies.swift), [flotation studies](../../Luchina/Features/Visualizations/IceRescueStudies.swift) and [river studies](../../Luchina/Features/Visualizations/CurrentStudies.swift) add these checks. Each linked step contains the source and passage for review.

| Step | What to inspect |
| --- | --- |
| [self-rescue-water/1](../../Luchina/Resources/Guides/self-rescue-water.json) and [spot-drowning/1](../../Luchina/Resources/Guides/spot-drowning.json) | Compare the face above the water during a back float with the low mouth and downward hand movements of a person in trouble. These are two examples only. |
| [submerged-person/2](../../Luchina/Resources/Guides/submerged-person.json) and [man-overboard/1](../../Luchina/Resources/Guides/man-overboard.json) | Distinguish the fixed line to the last sighting from a witness pointing at a person who is still visible and moving. |
| [swept-downstream/1](../../Luchina/Resources/Guides/swept-downstream.json) | Look across the bed. The feet stay high and downstream. Compare this view without a pack with the pack in river-crossing/8. |
| [river-rescue/1](../../Luchina/Resources/Guides/river-rescue.json) | Compare the [two witnesses](../../Luchina/Features/Visualizations/BackcountryStudies.swift). One calls while the other follows the swimmer with their eyes. Both stay on the bank. |
| [capsized-boat/2](../../Luchina/Resources/Guides/capsized-boat.json) and [life-jacket/2](../../Luchina/Resources/Guides/life-jacket.json) | Check the hands against the rail as the hull rises. On land, check that the jacket stays below the chin when the helper lifts it. |
| [sinking-car/1](../../Luchina/Resources/Guides/sinking-car.json) | Pause at the belt buckle. Trace the side glass into the door. The example shows a working window. Read the full first step for the order of exit and help for children. |
| [ice-safety/1](../../Luchina/Resources/Guides/ice-safety.json) and [drifting-ice/3](../../Luchina/Resources/Guides/drifting-ice.json) | Inspect the thinner section below the snow. Follow the person who signals from the centre of the moving floe. |
| [pet-in-water/2](../../Luchina/Resources/Guides/pet-in-water.json) and [cut-off-by-tide/2](../../Luchina/Resources/Guides/cut-off-by-tide.json) | The caller stays on shore while the dog is in the water. The person on high ground stays there as the path floods. |

When a guide splits, compare the model, old and new step, scope and conditions. The [coverage check](../../scripts/verify-guide-scenes.py) lists the five transfers to `ice-self-rescue` and `after-drowning` separately. A different model, changed destination step or stale source still fails the comparison.

When a detailed scene takes the place of a schematic one, compare both with the same step of the guide. Then add the exact record to `STUDY_REPLACEMENTS` in the coverage check. The report lists each replacement. A scene that goes away without a record is still a loss.

The app does not start a call, send a message, operate a beacon or use the light or speaker in these studies.

## Care and home safety

The 10 guides are `armed-attack`, `intruder-at-home`, `kidnapped`, `missing-child`, `nosebleed`, `ransom-demand`, `robbery`, `snake-bite`, `tick-bite` and `under-attack`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/ResponseHazardStudies.swift) | Reference |
| --- | --- | --- |
| tick-bite/3 | Pause when the tips meet near the skin. The body keeps its width during the upward movement. This cannot confirm complete removal. | [NHS](https://www.nhs.uk/conditions/lyme-disease/) |
| nosebleed/1 | Inspect the [seated figure](../../Luchina/Features/Visualizations/RestBodyStudies.swift) from the side. The head follows the trunk forward. The mouth opens. Both feet remain on the floor. | [NHS](https://www.nhs.uk/conditions/nosebleed/) |
| missing-child/5 | After the call, follow the lines under the bed and inside the cupboard. These are two examples. The model gives no search result. | [NCMEC](https://www.missingkids.org/gethelpnow/isyourchildmissing) |
| intruder-at-home/6 | Inspect the room during preparation. Find four supplies inside. The bolt enters the keeper only after the door closes. | [Indiana DHS](https://secure.in.gov/dhs/get-prepared/general-safety/home-protection) |

## Personal safety

The 10 guides with studies are `abuse-warning-signs`, `after-assault`, `after-strangulation`, `being-followed`, `danger-at-home`, `help-someone-abused`, `intimate-image-threats`, `safer-meeting`, `spiked-drink` and `violence-at-home-now`.

| Step | What to inspect in the [models](../../Luchina/Features/Visualizations/PersonalSafetyStudies.swift) | Reference |
| --- | --- | --- |
| being-followed/3 | Compare the paths to a shop and to a passerby. Neither path ends in the confined booth. | [Toronto Police](https://www.tps.ca/crime-prevention/street-robbery-safety/) |
| safer-meeting/8 | Compare the shapes on the booking and the car before entry. Switch to different details. The comparison cannot verify a licence. | [Avon and Somerset Police](https://www.avonandsomerset.police.uk/crime-prevention-advice/protect-yourself-and-others/stay-safe-in-public-places/) |
| after-assault/4 | The garment is already off. Check the condition for changing clothes. Follow the garment through the rim to the bottom of the bag. The other items stay in place. Read the safety condition and the question to the police in the source. | [Swedish Police](https://polisen.se/utsatt-for-brott/polisanmalan/hat-hot-och-vald/vald-i-nara-relationer/om-jag-anmaler-vald-i-nara-relation/) |

## Care, search and personal safety

Open **Now → Tools → 3D examples → Care, search and personal safety**. This group adds 55 studies for care, search and protection and 28 for personal safety. The two tables above list the seven earlier examples. Together these 90 studies refer to 20 guides. A separate guide, `after-sexual-assault`, uses text for all steps.

A model can show one part of a step. Read the scope and the full source below it. Compare the 52 pairs at the same playback position. For the other 31, rotate the model and inspect the same contact or path from another angle. The start, middle and end positions remain available with Reduce Motion. The markings show sequence or attention. They do not give a duration, a distance, a dose or a prediction. A source change or withdrawal disables a study until review.

For a list with discreet examples, check **Quick close** on the list and in the example. Both must return to the locked start screen. Check the same return when the app goes to the background. Keep the specialist review notice visible above the player.

The references below support the design checks of 2026-12-28. Use the sources and conditions for the selected region in each guide. A service, address, contact or signal in a model is fictional. No study uses the microphone, opens private content, records a location, sends a message or calls for help.

| Guide and new steps | Viewer check | Reference for review |
| --- | --- | --- |
| [nosebleed](../../Luchina/Features/Visualizations/CareSearchStudies.swift) 2–5 | Compare the passenger position with the ambulance. Look below the bridge of the nose for opposed fingertips. Check the interval against the end of bleeding. Keep the reasons for review separate. | [NHS, UK](https://www.nhs.uk/conditions/nosebleed/) |
| snake-bite 1–4, 7 | Compare the retreat with a stationary snake. The call option does not depend on symptoms. The ambulance leaves the hospital only after the call. Check the support under the leg and the opening in the bracelet before it rises. No observer approaches for a photo. | [NHS, UK](https://www.nhs.uk/conditions/snake-bites/) |
| tick-bite 1, 2, 4, 6–8 | Compare two independent signs with the same emergency option. Inspect the tips, the cleaning options and the history without a known bite. Follow the inspection of clothing, skin and pets. Look at the trouser cuff inside the sock. | [NHS, UK, anaphylaxis](https://www.nhs.uk/conditions/anaphylaxis/) and [Lyme disease](https://www.nhs.uk/conditions/lyme-disease/) |
| missing-child 1–4, 6–8 | Check that the police call starts immediately. A helper can check the first places during the call. Compare the two times, urgent details, room boundary, route report and separate folder. No example finds a child. | [NCMEC, US](https://www.missingkids.org/gethelpnow/isyourchildmissing) |
| [armed-attack](../../Luchina/Features/Visualizations/RefugeStudies.swift) 1–8 | Follow the exit independently of a second person. Check the line of sight and the door. Compare listening and speaking, the report and the warning outside. The open hands stay still. Keep first aid conditional on safety. | [ProtectUK, UK](https://www.protectuk.police.uk/advice-and-guidance/response/run-hide-tell) |
| intruder-at-home 1–5 | Check the outside call point and the separate paths. Silence does not unlock the room. The house address comes first in the call. The place of the caller can differ. Only the inspection marks move on the floor. Read in the source that the police first say when it is safe to go in. | [Nashville Police, US](https://www.nashville.gov/departments/police/safety-information/burglary-victim-information) |
| robbery 2–6 | Check the stop instead of pursuit. In both conditions, the call starts at the safe place and not before. Medical care does not wait for police. Keep the direction separate from unknown details. Trace the card to the bank. Trace the document to its issuer and to the bank. | [Toronto Police, Canada](https://www.tps.ca/crime-prevention/street-robbery-safety/) |
| under-attack 1, 2, 6, 7 | Close the shop. Check the other destination, the voice cue, the witnesses and the two separate guide options. No one confronts an attacker. | [Avon and Somerset Police, UK](https://www.avonandsomerset.police.uk/crime-prevention-advice/protect-yourself-and-others/stay-safe-in-public-places/) |
| [kidnapped](../../Luchina/Features/Visualizations/SupportStudies.swift) 3, 7, 8, 10, 11, 12 | Stop at the request. Check the repeated routine and the private recall cues. During release only the marks beside the hands move. The destination path starts after release. The case moves only after both items land. | [Fairfax County Sheriff, US](https://www.fairfaxcounty.gov/sheriff/sites/sheriff/files/assets/documents/sop%20106%20att.%202%2C%20hostage%20survival.pdf#page=3) and [FCDO, UK](https://www.gov.uk/guidance/kidnappings-or-hostages-abroad). The sources differ on hand position. See the [open review](../../Luchina/Resources/Guides/Reviews/kidnapped.json). |
| ransom-demand 1, 2, 7, 8, 9 | Compare the two lines with the later check. Police contact does not depend on a reply. The message and the copy remain separate. Where the phone feature is available, both ends get the notice. No path reaches the wider list. | [FBI IC3, US](https://www.ic3.gov/PSA/2025/PSA251205) and [Apple, feature availability varies by region](https://support.apple.com/guide/iphone/record-and-transcribe-a-call-iph57c6590e9/ios) |
| [being-followed](../../Luchina/Features/Visualizations/MeetingSafetyStudies.swift) 1, 2, 4, 5 | Compare two routes. The route with the crossings takes longer. Compare the shout condition. Remove the alarm. Check four windows and five locks as the car moves. The phone stays in its holder during the call. Read the condition for the station in the source. | [PSNI, Northern Ireland](https://www.psni.police.uk/safety-and-support/keeping-safe/protecting-yourself/out-and-about/protect-yourself-outdoors) |
| danger-at-home 2, 5, 6 | Clear the history and hide one phone. Find the history entry, the messages and the contact options that remain. The second phone is one that the other person does not know about. Check the separate supplies. A different device cannot guarantee privacy. Keep the immediate danger exception in the full step. | [Office on Women’s Health, US](https://womenshealth.gov/relationships-and-safety/domestic-violence/leaving-abusive-relationship) |
| safer-meeting 1–6 | Check which details remain private, the public meeting point, the two times, the independent return route, the view of the pour and access to the exit. | [Avon and Somerset Police, UK](https://www.avonandsomerset.police.uk/crime-prevention-advice/protect-yourself-and-others/stay-safe-in-public-places/) |
| spiked-drink 2, 4, 5, 7 | Follow the person away from the glass. Check the position of the companion, the separate journey and the cover over the vessel. Appearance cannot establish what a drink contains. | [Home Office, UK](https://www.gov.uk/guidance/spiking-advice-and-support) |
| violence-at-home-now 1, 2, 5 | Compare the exit with and without belongings. Inspect the openings and the paths for children. The plan represents no real address. | [Oregon Judicial Department, US](https://www.courts.oregon.gov/programs/family/domestic-violence/Documents/DVSafetyPlan.pdf) |
| abuse-warning-signs 3 | Compare pressure and direct exclusion on the same link. The number of other links cannot establish isolation. | [NHS, UK](https://www.nhs.uk/live-well/getting-help-for-domestic-violence/) |
| after-assault 7 | Compare personal contacts and early professional help as independent options. No report is a prerequisite. | [Swedish Police](https://polisen.se/utsatt-for-brott/polisanmalan/hat-hot-och-vald/misshandel/) |
| after-strangulation 6 | Move the symptom marker across later intervals. Check that the immediate care sign follows it even after an earlier visit. No interval indicates safety. | [MEDSAC, New Zealand](https://www.medsac.org.nz/support-for-individuals/understanding-strangulation-and-suffocation) |
| help-someone-abused 3, 5, 8 | The helper nods once. Silence does not change the distance between the chairs. The question precedes the offers. Support remains possible after a return. | [Office on Women’s Health, US](https://womenshealth.gov/relationships-and-safety/get-help/how-help-friend) |
| intimate-image-threats 2, 7 | For people over 18 now and at least 18 at capture, trace the symbolic fingerprint to the participating site. The opaque image stays on the device. Compare the phone someone can inspect with a different phone. No file or PIN is requested. | [StopNCII, participating platforms](https://stopncii.org/how-it-works/) |

All steps of `after-sexual-assault` keep the text first. The movement storyboard for step 9 describes the limit on a future illustration. No model interprets consent. Read the exact viewer check for any step with `python3 scripts/verify-guide-scenes.py GUIDE_ID`.

### Abduction and ransom steps in version 2

The [register](../../Luchina/Resources/StudySources.json) uses the new content codes. The table compares the old and new instructions. The examples show only the part in the last column. They cannot place a call, check a location or record sound.

| Guide | Old step → new step | Check in the viewer |
| --- | --- | --- |
| kidnapped | 3 → 3, 6 → 8, 7 → 7 | Request permission before movement. The daily routine and recall of safe observations do not require a device. |
| kidnapped | 9 → 10 | Both hands are visible. Follow officers’ commands. The position on the floor is one example. |
| kidnapped | 11 → 11, 12 → 12 | Contact police as soon as safe, even before the destination in the example. Urgent care takes priority over belongings. |
| missing-child | 2 → 1, 1 → 2 | Call police immediately. Ask another adult to check hazards in parallel. The pool is a hazard, not an instruction to enter water. |
| missing-child | 3–8 → 3–8 | Report both times and urgent needs. Check hiding places, protect the room, share the search route and prepare information for police. |
| ransom-demand | 3 → 1, 2 → 2 | Alert police without waiting for a reply. A second phone is optional. Coordinate the independent check with police. |
| ransom-demand | 6 → 7, 7 → 8, 9 → 9 | Keep notes. The notification shows the risk of a recording. Limit disclosure. |

## Check a new model

1. Read the step and its conditions. Write a test that a viewer can do without coaching. Keep **Text first** if motion could imply consent, diagnosis, contact with a service or a safe outcome.
2. For a [human movement](people/README.md), set the scene field on its storyboard. For other models, add the guide ID, step number and scene name to [studies.json](studies.json). Match the [source record](../../Luchina/Resources/StudySources.json) to the exact guide version and content code. For a discreet guide, the code covers the extra privacy controls in the DiscreetGuides catalog as well as the common interface. After a guide changes, the script lists the studies that stay hidden until somebody compares them with the new text. Do not change a code without that comparison.
   Record the viewer check and current guide and step in [revisions.json](revisions.json). If a model moved and the design still refers to an earlier revision, put its old step in `designStep`. Remove that field when the full design matches the guide. If the separate design row no longer exists, use `companion` to name the primary study on the same step. Each model still needs its own source record.
3. Check the pose at the start, middle and end, then seek in reverse. Test contact, clearance and the order of events. Compare alternate conditions without a change of time or camera. With Reduce Motion, each still must show a meaningful state.
4. Complete the [medical review](../SPECIFICATION.md#medical-content-review) before the merge. The study is visible to users as soon as it merges.


## Home hazards and routes

These studies compare two objects at the same time or show one change in a room, on a road or on terrain. They have no scale for distance, force or time. A fixed cupboard, a latch or a barrier in a model is not a promise of a safe result. Read the full step for the conditions.

| Step | Scene | Viewer check |
| --- | --- | --- |
| `earthquake/7` | `quakeHazards` | Look from above and from the side. Find each place that falling glass or furniture can reach. |
| `earthquake-prepare/4` | `wallFixing` | Look behind the cupboard. Compare the fixed cupboard with the free one during the same movement. |
| `earthquake-prepare/5` | `shelfLatch` | Compare the two cupboards during the same movement. Find the latch at the edge of the door. |
| `earthquake-prepare/6` | `bedClear` | Look from above. Compare the fall path of the frame and the glass with the place of the bed. |
| `extreme-cold/11` | `sinkDrip` | Look into the cupboard. Trace the pipe from the wall to the tap and check that no flame is near it. |
| `extreme-cold/14` | `snowVent` | Raise the snow. Find the moment when it covers the vent and read when to turn the unit off. |
| `chemical-release/10` | `sealedRoom` | Inspect each edge from inside. Find the gap under the door and the cover on the vent. |
| `hot-weather/10` | `pramCover` | Compare the covered and the open pram at the same time. Read the rule for a thin damp cloth in the text. |
| `fall-prevention/2` | `clearPath` | Follow the full path from above. Then lower the view and look for an edge above the floor. |
| `infant-sleep/3` | `emptyCot` | Look at all four sides. Find any soft object that stays in the cot. |
| `car-in-snow/3` | `snowTailpipe` | Look at the back of the car. Compare the covered pipe with the clear pipe before any start. |
| `flood-warning/7` | `closedBridge` | Look along the road and from above. Check that no path goes round the barrier or onto the bridge. |
| `flash-flood/2` | `hiddenWashout` | Lower the water. Find the hole that the surface hid and read the other hidden danger in the text. |
| `road-breakdown/2` | `behindBarrier` | Find the side away from traffic, the barrier and the space between the car and approaching vehicles. |
| `volcanic-eruption/2` | `mudflowValley` | Rotate the terrain to compare the valley floor in the mudflow path with higher ground. |
| `evacuation-plan/3` | `threeRoutes` | Block the main route. Follow the two other routes from the start to the destination. |

## Food, care and communication

These studies show a contact, a barrier, a level or a view that the text cannot show. They do not identify safe food, and they do not show a diagnosis or a result. The screen does not judge a radio or satellite link. Read the full step for the conditions, the times and the temperatures.

| Step | Scene | Viewer check |
| --- | --- | --- |
| `unsafe-cans/3` | `canDamage` | Turn each can. Find the damage on the side that the front view hides. |
| `cooking-temperatures/1` | `probeCenter` | Look at the cut face. Compare the tip at the bone with the tip in the thickest part. |
| `food-hygiene/2` | `rawBelow` | Compare the two shelf orders. Follow a drop from the raw meat to the food below it. |
| `leftovers/1` | `shallowBoxes` | Compare the depth of the food in the pot with its depth in each container. |
| `cup-feeding/2` | `cupLevel` | Turn the cup to the side. Compare the level of the milk with the free space above it. |
| `expressed-milk/3` | `coolerPacks` | Look through the open side. Find the packs around the containers and the closed lid. |
| `water-containers/7` | `wetInside` | Follow the liquid along the walls, the shoulder and the cap. Find the last dry part. |
| `pet-evacuate/3` | `beltedCarrier` | Follow the belt round the carrier to the buckle. Compare the carrier with and without the belt. |
| `radio-mesh/5` | `upperWindow` | Rotate the scene and find the walls and hills between the radios, without judging the link. |
| `satellite-communication/5` | `openSky` | Rotate the scene and find which objects block the sky view down to the horizon. |
| `tooth-injury/2` | `toothCrown` | Rotate the tooth. Check that no pad touches the root from any side. |
| `amputation/4` | `sealedPart` | Look through the bag. Find the wall between the wrapped part and the ice. |
| `sprain/4` | `coldCloth` | Look at the edge from the side. Check that the pack does not touch the skin. |
| `pet-heat/2` | `dogTowels` | Look from the side and from below. Find all three places and check that the nose is free. |

On 1 January 2027, Claude Opus 5.6 and OpenAI gpt-6.3-astra compared the six care scenes with the steps and with the NHS, MedlinePlus, CDC and AVMA pages. The check found two defects. The milk stream started below the bottle. The towels looked like hard blocks across the legs of the dog. The stream now starts at the bottle, and the towels lie on the neck, in the armpits and in the groin. The second check of the two scenes found no defects. This is a model check, not a professional review.

## Open model plans

Each step in the register has a model or a recorded **Text first** decision. No plans remain. A step gets a plan only if the reader must see a contact, a barrier, a flow or two physical states. Lists, calls, menus, symptoms and local decisions use the text. If a check fails during construction, change the record to **Text first** and give the reason.

The gas and heating update aligns `after-earthquake`, `gas-cylinder` and `gas-smell` with their guide steps. The two movements in `after-earthquake` remain on steps 4 and 5. The instructions about a possible leak stay in the text. Of the 24 steps in the three guides, four have a model. The other 20 steps depend on conditions, calls, limits or official clearance, and a model adds nothing to that text. Do not draw a layer of gas for step 4 of `gas-cylinder`. A clear cellar in the same view can look safe.

## Power outage

In the home gallery, compare the [power models](../../Luchina/Features/Visualizations/PowerStudies.swift) with the full [instructions](../POWER.md). The distance, heat and charge displays are schematic. The emergency instructions take priority.

| Step | Model | Check |
| --- | --- | --- |
| `generator-safety/3` | `exhaustPath` | Trace the markers away from the windows. Check the clearance in the text. The view has no scale. |
| `fridge-without-power/1` | `coolerSeal` | Rotate to the hinge side and check the door seals against the cabinet without passing through it. |
| `power-line-down/1` | `groundGradient` | Compare the two column heights at equal and unequal radii. The contours have no distance scale. |
| `electricity-water/3` | `wetPanel` | Raise the water across the approach. All controls must remain still. |
| `battery-warning/3` | `swollenCell` | View the widening gap from the side. Check that no hand approaches the device. |
| `backfeed/2` | `reverseSupply` | Follow the markers from the building to the pole. No connector or wiring procedure appears. |
| `extension-cords/2` | `cableHeating` | Watch the markers grow above the windings. The display gives no thermal limit. |
| `power-budget/4` | `usableCharge` | Follow both columns to the same point in time. The reserve stays fixed and the heavier load leaves less charge. |
| `solar-outage/1` | `daylightArray` | Follow the light across the array. No part of the animation indicates a safe touch point. |
