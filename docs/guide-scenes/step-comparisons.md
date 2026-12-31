# Guide step comparisons

## First aid review

The review of 35 guides includes frostbite and the allergy guide. Compare the [50 study references](../../Luchina/Resources/StudySources.json) with the revised steps. The comparison with `ff5882bd` keeps all six public scenes and 417 studies. The four plans for dislocation, insect stings, marine stings and spider or scorpion injuries move to [immediate care](immediate.json).

- Keep the grip and lift together in step 3 of the tick guide. The `tickTips` and `tickLift` examples apply to the US and UK only. Do not apply the straight lift to the Moscow or Australian instructions.
- Keep chemical eye irrigation separate from rinsing loose debris. Do not move a person with possible spinal injury for a positioning example. Do not apply pressure on a fracture, an embedded object or an open abdominal wound.

This comparison checks the step references. It does not test the renderer or give medical approval.

## Earlier injury review

The earlier injury review covered 13 existing guides, including the related allergy guide. It retained the frostbite text from the weather update. The [study register](../../Luchina/Resources/StudySources.json) maps 50 existing studies to the new steps. The comparison with `42bac4b7` keeps all six public scenes and 416 available studies. Three studies move to new steps. The eye rinse moves to step 2. The floor reach and the return to a seat in the older fall guide move to steps 9 and 8. The comparison checks the mapping only. It does not approve the medical text.

- Check pressure on an unobstructed forearm only. Exclude an eye injury, a fracture, an embedded object and an open chest or abdominal wound. Keep the two tourniquet positions and the time record separate.
- Check the eye rinse without penetration or glued lids. The loose fabric example applies to a heat burn only. Keep the fallen cable exclusion area separate from the household example.
- Check the supported limb in the UK snake bite example. Keep the Australian pressure procedure separate. The tweezers example does not apply to an Australian live tick.
- Check the step numbers after the new initial assessment in older falls, fractures and head injuries. Do not infer that someone can safely stand from a movement study.

Ten new entries are plans only. The [immediate plans](immediate.json) cover `amputation/3`, `amputation/4`, `tourniquet/2`, `tourniquet/3`, `open-chest/2`, `embedded-object/2` and `abdominal-injury/2`. The [other plans](soon.json) cover `tooth-injury/2`, `sprain/4` and `finger-injury/2`.

## Review of 56 scenes with unchanged steps

At `939fb7f`, the [study register](../../Luchina/Resources/StudySources.json) still pointed to earlier copies of 28 [guides](../../Luchina/Resources/Guides). Each full guide had a different content code. The app hid these scenes even though the step numbers still matched. The old codes match the guide files at `c84ffc3` for 52 scenes and at `183fcb6` for the four scenes in `being-followed`.

The comparison used each complete step, including the English and Russian text and its source references. All 56 steps and all seven values they use match. Four guides have a change in scope. The rows below identify each change. Step numbers start at 1.

We checked `tap-water-notice` again at `1a8649e`. Step 2 changed for an unknown warning. Steps 5 and 8, their conditions and the scope did not change. The two models use the new guide code.

The last column describes the part of the step that the [scene code](../../Luchina/Features/Visualizations/VisualScene.swift) represents. This review covers source and code only. It does not establish device behavior, medical accuracy or approval for use in a guide. The full guide retains its conditions and decisions. The models cannot make calls or send messages.

The later revisions of `chemical-release` and `missing-child` changed the instructions and step numbers. The four rows for those guides below describe their current steps. The earlier finding about unchanged text does not apply to these revisions.

## First aid and exposure

| Guide and step | Scene | What to check |
| --- | --- | --- |
| `asthma-attack/1` | `uprightSeat` | The shoulders rise above the hips. The seat and feet keep contact. **Scope change in both languages.** The guide adds a warning about danger to life. The scene shows posture only. |
| `cpr-adult/5` | `adultRecoil` | The adult chest returns to the fixed rails after one movement. The hands stay in contact. **Scope change in both languages.** The guide now defines CPR and mentions training for rescue breaths. This scene shows recoil only. Playback does not set a rate or depth. |
| `heatstroke/1` | `heatSkin` | Compare the two marked areas of skin. Droplets appear on one side only. The model cannot detect illness. |
| `heatstroke/8` | `coolingWatch` | The helper stays beside the person and moves the fan with its handle in the hand. The scene shows no elapsed treatment time or recovery. |
| `chemical-release/2` | `irritationSites` | Separate marks at the eyes, nose and throat identify locations only. Exposure is enough to call from safety without waiting for symptoms. |
| `chemical-release/3` | `eyewearAside` | The glasses stay on the tray while both hands turn under the tap. This detail must not imply a delay or interruption in eye rinsing. |
| `frostbite/6` | `underArms` | The forearms cross inside the wrap. Each hand reaches the opposite armpit. |
| `frostbite/8` | `dressedHand` | The towel lifts clear before the forearm rises. The dressing moves with the hand. |
| `extreme-cold/4` | `infantWarmth` | The awake adult supports the infant against the body. The scene covers the emergency case only. |
| `extreme-cold/7` | `winterLayers` | The scarf moves over the mouth. The cutaway keeps a gap visible between the layers. |
| `extreme-cold/8` | `coldDoorway` | The person crosses the threshold into shelter. The shoulders still tremble after the crossing. |
| `car-in-snow/8` | `sharedSeat` | The two occupants move closer under the covers. The seat continues to support both. |
| `car-in-snow/9` | `cabinMobility` | The arms bend and the legs move in turn. The pelvis stays on the seat. |

## Earthquakes, evacuation and help from others

| Guide and step | Scene | What to check |
| --- | --- | --- |
| `earthquake/1` | `quakeDrop` | The standing figure lowers onto hands and knees in place. The bed case has a separate scene. |
| `earthquake/3` | `tableGrip` | One hand follows the moving table leg. The other arm stays over the head and neck. |
| `earthquake/4` | `pillowCover` | The mattress supports the turn. The pillow moves over the head and neck as the person faces down. |
| `trapped-under-rubble/1` | `dustCloth` | The hand moves the cloth around the chin to the nose and mouth. The eyes remain visible. The scene omits eye protection. |
| `trapped-under-rubble/3` | `stillSurvey` | The body stays still as markers identify visible areas. Hidden areas remain unknown. |
| `trapped-under-rubble/5` | `pipeTap` | The knuckles touch the pipe before the signal moves away from the contact point in both directions. |
| `trapped-under-rubble/8` | `shelteredHead` | As the slab starts to shake again, the forearms cover the head and neck. The hips stay in place. |
| `assisted-evacuation/1` | `exitRehearsal` | Two helpers and the person between them practise the same route through the exit. |
| `assisted-evacuation/8` | `quietCorner` | Both people stay together with the familiar blanket. The resting place is away from the exit. |
| `evacuation/6` | `neighbourOffer` | When time permits, the person turns to ask the neighbour about help. Compare the route without a stop. |
| `contact-plan/7` | `contactMatch` | A line connects each relative to the agreed contact. The badges distinguish the three needs. |
| `no-running-water/11` | `waterOffer` | A question comes before the offer. The water stays with the person who offers it. |

## Water and hygiene

| Guide and step | Scene | What to check |
| --- | --- | --- |
| `flood-at-home/9` | `floodSkin` | Soap reaches the wrist and hands. The tap and the flood water have separate paths. |
| `hygiene-without-water/1` | `careWash` | Compare the washes before and after care with the single wash before a meal. The drinking water stays separate. |
| `hygiene-without-water/2` | `soapBetweenFingers` | The backs of the hands, finger gaps and nail edges come into view before the rinse. Playback does not measure wash time. |
| `hygiene-without-water/5` | `soapInstead` | Compare dirt with chemical contact. Both paths lead to soap and water. The sanitizer dispenser stays still. |
| `hygiene-without-water/6` | `handSupervision` | The adult follows the child's hands with their gaze. The bottle stays away from the mouth. |
| `sewage-spill/10` | `workClothes` | The hands turn in the lather. Work clothes go to a separate hot wash. |
| `tap-water-notice/5` | `spongeWash` | In the boil notice example, a damp sponge touches the infant's hand away from the mouth. |
| `tap-water-notice/8` | `tapDecision` | The tap stays closed until the permission signal appears. It stays closed throughout the ban on all use. |
| `toilet-without-water/7` | `linerChange` | Compare a full bag with a partly full bag at day's end. In each case the tie closes before the lift and replacement. |
| `toilet-without-water/8` | `wipeAndGel` | Compare the soap rinse with the sequence without water. The wet wipe comes before the sanitizer. |

## Public places and personal safety

| Guide and step | Scene | What to check |
| --- | --- | --- |
| `being-followed/1` | `litStore` | Both walking routes end at a lit shop with people. Two optional crossings make one route longer. |
| `being-followed/2` | `streetVoice` | The call symbol stays visible. The shout appears only in the example with immediate danger and people nearby. |
| `being-followed/3` | `shopOrPasserby` | Compare the route to the open shop with the route to a passerby. Both avoid the enclosed phone box. |
| `being-followed/4` | `onFootAlarm` | The pedestrian moves away from the vehicle. The call and shout remain visible with or without a personal alarm. |
| `under-attack/1` | `refugeShop` | When escape is possible, the route ends at the open shop or at other people if the shop is closed. |
| `under-attack/2` | `refugeShout` | Repeated sound marks point to witnesses. The handset represents a request for a police call. |
| `under-attack/6` | `refugeWitnesses` | The call from a safe place remains visible in both cases. Only the case with witnesses adds a request to stay. |
| `missing-child/1` | `searchNoWait` | The police call starts immediately. The search marker moves independently. A helper may search during the call. |
| `missing-child/2` | `searchPriority` | The marker passes the pool, vehicle and appliance. In the shop view the phone signal starts with the staff alert. |
| `safer-meeting/1` | `privateDetails` | The trust setting changes the home and work drawers. The bank drawer stays locked. |
| `safer-meeting/2` | `publicSquare` | The route stays among people in the square and avoids both homes. |
| `safer-meeting/3` | `twoMeetingTimes` | The place and person appear with two distinct clocks for the call and the expected return. |
| `spiked-drink/2` | `leaveGlass` | The glass stays untouched as the person approaches staff or a trusted person and speaks. |
| `spiked-drink/7` | `vesselCover` | The cover aligns with the rim of the original glass or bottle. The liquid stays inside. |

## Safety at home, support and privacy

| Guide and step | Scene | What to check |
| --- | --- | --- |
| `violence-at-home-now/1` | `leaveTogether` | If departure is safe, the adult and two children cross the doorway together. The bag stays behind. **Russian scope change.** The wording now covers harm more broadly than hitting. The immediate threat condition remains. |
| `abuse-warning-signs/3` | `restrictedLink` | Pressure or a barrier interrupts the connection to friends. Other connections can remain. |
| `help-someone-abused/3` | `listeningPause` | The listener nods once. With no reply, the listener keeps the same distance and asks no further question. |
| `help-someone-abused/5` | `offerChoices` | A question precedes the links to childcare, a lift or company. The scene assumes no acceptance. |
| `help-someone-abused/8` | `supportRemains` | The support link remains when the person stays and when the person returns. It shows no delivery result. |
| `intimate-image-threats/9` | `otherDevice` | When someone can check the first phone, the help prompt appears only on the second phone. |
| `kidnapped/6` | `dailyRhythm` | A marker repeats a cycle past food, water, a book and a bed. The clock sets no schedule. **Russian scope change.** The guide now names hostage-taking alongside kidnapping. The English scope already covered both. |

## Weather guides

The following comparison uses the [source steps](../../Luchina/Resources/Guides) in English and Russian and the existing scene code at `50741d3`. The full guides changed. Each row records which part of the new step still matches the existing scene. No scene supplies the complete instruction. The check does not approve a scene for a guide or establish how it renders on a device.

| Guide and step | Scene | What the scene shows and where it applies |
| --- | --- | --- |
| `lightning/1` | `thunderShelter` | A substantial building offers shelter. The tent does not. |
| `lightning/3` | `thunderRidge` | The route leaves high ground. Low trees on the way do not make a safe shelter. |
| `lightning/4` | `thunderSeparation` | People move away from the shore and fence. |
| `lightning/5` | `thunderBoat` | The person anchors and gets low in an open boat when return is impossible. |
| `lightning/6` | `thunderRoom` | The person avoids windows, plumbing and electrical connections. |
| `strong-wind/1` | `dryRefuge` | An interior refuge avoids windows. A basement requires no flood risk. |
| `strong-wind/2` | `leaveTrailer` | A person leaves a mobile home before the strong wind arrives. |
| `strong-wind/3` | `roadCover` | The vehicle provides cover from wind only. Tornadoes and floods require separate decisions. |
| `strong-wind/4` | `wheelGap` | The driver keeps both hands on the wheel, reduces speed and allows more space. |
| `strong-wind/5` | `reportWire` | A person stays away from a fallen line and reports it. The text gives the minimum distance. |
| `strong-wind/6` | `floodFloors` | Higher floors give a way out of rising water. An enclosed attic can trap a person. |
| `strong-wind/7` | `stormKit` | A loose chair moves inside before high winds. |
| `strong-wind/8` | `wetEquipment` | A person avoids contact with wet electrical equipment. |
| `heatstroke/1` | `heatSkin` | Skin can be wet or dry. The text gives other emergency signs. |
| `heatstroke/8` | `coolingWatch` | A helper fans wet skin by hand during cooling. The scene gives no delay or sign of recovery. |
| `hot-weather/4` | `coolCloth` | A wet sleeve helps cool the skin. |
| `extreme-cold/4` | `infantWarmth` | An awake adult supports the head of a baby. The scene gives no sleep instruction. |
| `extreme-cold/7` | `winterLayers` | Layers protect against cold. |
| `extreme-cold/8` | `coldDoorway` | The person still shivers on entry. Getting indoors does not establish recovery. |
| `hypothermia/1` | `seatedShiver` | Shivering is one possible sign. |
| `hypothermia/5` | `infantTone` | The baby has low muscle tone. |
| `hypothermia/6` | `shelteredRoute` | The helper moves the person gently to shelter. |
| `hypothermia/8` | `sharedWarmth` | A helper shares warmth under dry covers when help is far away. |
| `hypothermia/11` | `warmConversation` | The helper stays and talks to the person. |
| `frostbite/6` | `underArms` | Body warmth applies only after the risk of refreezing has passed. |
| `frostbite/8` | `dressedHand` | A loose dry dressing protects the raised hand. |
| `car-in-snow/8` | `sharedSeat` | Occupants stay close for warmth while the car is safe. |
| `car-in-snow/9` | `cabinMobility` | Occupants move their limbs only while safe inside. Suspected carbon monoxide requires immediate exit. |
| `flood-at-home/9` | `floodSkin` | Soap and clean water remove contamination from the skin. |

## Revised family guides

On 30 December 2026 we checked these 14 studies again against the revised instructions. The earlier step is the step in `2de5d890`. The register uses the current guide codes. The two infant feeding studies follow their actions to new steps. All six public scenes stay available. This comparison checks the sources and step assignments. It does not test playback on an iPhone.

| Guide | Earlier step | Current step | Study |
| --- | ---: | ---: | --- |
| `child-dehydration` | 4 | 7 | `childEyeContour` |
| `child-dehydration` | 10 | 13 | `separateBedding` |
| `child-fever` | 2 | 1 | `childBreathing` |
| `child-fever` | 8 | 11 | `feverLayers` |
| `food-supply` | 3 | 3 | `canOpener` |
| `infant-feeding` | 1 | 4 | `feedingPause` |
| `infant-feeding` | 9 | 16 | `wristDrops` |
| `older-fall` | 6 | 7 | `coverAtRest` |
| `older-fall` | 9 | 6 | `floorReach` |
| `older-fall` | 5 | 3 | `restAfterFall` |
| `older-fall` | 8 | 9 | `riseToSeat` |
| `older-fall` | 7 | 8 | `rollToSupport` |
| `sudden-confusion` | 6 | 6 | `introduction` |
| `sudden-confusion` | 4 | 3 | `mouthCorner` |
