# Human movement studies

The [coverage register](../../ROADMAP.md#phase-4-guide-coverage) assigns 145 steps in 58 guides to these groups. Each step has a storyboard. Debug has 61 interactive studies. The other 84 steps have no model yet. No study has approval for use in a guide.

| Storyboards | Steps | Movement studies | First aid studies | Working together |
| --- | ---: | ---: | ---: | ---: |
| [Hands and objects](hand.json) | 37 | [4](../../../Luchina/Features/Visualizations/HandStudies.swift) | 4 | 0 |
| [Body position and movement](body.json) | 62 | [4](../../../Luchina/Features/Visualizations/BodyStudies.swift) | 3 | 0 |
| [People together](pair.json) | 46 | [4](../../../Luchina/Features/Visualizations/PairStudies.swift) | 11 | 31 |

## Read a storyboard

From the repository root, run `python3 scripts/verify-guide-scenes.py earthquake`. Use any guide ID in place of `earthquake`. Compare the guide text and the viewer test with the proposed motion. Each key gives the guide ID and the step number, starting at 1.

- **view** specifies the camera position and the landmarks that must stay visible.
- **start** identifies the person, initial position, contact surfaces and conditions.
- **motion** gives the sequence of changes. Separate alternatives must stay separate.
- **check** says what to inspect and which result the model must leave open.
- **content** identifies the source. Review the whole sequence when it changes.
- **scene** identifies the Debug model or is `null` if only the storyboard exists.

## Inspect a model

Launch a Debug build with `-showHiddenGuides`. Open **Now → Tools → 3D examples**. Select **Working together**, **Movement studies** or **First aid studies**. This review mode also exposes unapproved guide text. Keep it off during normal use. Each study shows part of one step. Playback time has no relation to the duration of an emergency action.

### Movement studies

| Guide and step | Study | What to inspect |
| --- | --- | --- |
| stuck-in-lift/1 | Alarm button | The finger meets the cap before it moves. The cap returns. There is no reply. |
| trapped-under-rubble/5 | Tap on a pipe | The bands start at the knuckle after contact. They show the signal path only. |
| food-supply/3 | Manual can opener | The fingers turn the crank around a fixed pin. The tray moves to the cans after release. The model does not cut a lid. |
| go-bag/4 | Waterproof pouch | Both items clear the opening before the slider joins the two edges. The model cannot test the seal. |
| earthquake/6 | On a chair | Rotate behind the shoulders. Check both hands at the neck, the seat and both feet. |
| earthquake/4 | In bed | Follow the turn and the two hands at the pillow seams. Check the head and neck from above. |
| stuck-in-lift/5 | Inside the lift | Compare the jacket seam with the wall through one breath. The vents stay open. The model gives no air reading. |
| older-fall/6 | Within reach | The hand reaches the alarm from the floor. There is no reply. Other branches need separate examples. |
| assisted-evacuation/1 | Exit rehearsal | Check each foot at the threshold and count the people on the far side. |
| assisted-evacuation/8 | Quiet corner | The two people keep pace. Follow the blanket on the forearms from the opening to the mat. |
| pets/1 | Leaving with pets | Follow the lead from hand to collar. Locate both animals after the crossing. |
| no-running-water/11 | A neighbour’s offer | The question comes first. The speaker then gestures towards the container. The water stays in place. |

### First aid studies

These models are for design review only. They do not show a complete procedure. Do not infer force, depth, frequency or success from the motion. The numbers below refer to guide steps. Consecutive rows can have different starting conditions.

| Guide and step | Model | What to inspect |
| --- | --- | --- |
| cpr-adult/1 | [Adult](../../../Luchina/Features/Visualizations/AdultAidStudies.swift) | The helper looks around before leaning towards the adult. The model gives no reply. |
| cpr-adult/4 | Two hands | The hands meet over the marker on the training torso. Check the fingers from above. |
| cpr-adult/5 | Chest return | Follow the hands and the chest insert through one movement. Compare the final height with the fixed line. |
| recovery-position/5 | [Two adults](../../../Luchina/Features/Visualizations/RecoveryStudies.swift) | The near elbow bends. Check the direction of the palm. The helper stays on both knees. |
| recovery-position/6 | Cheek and knee | Follow the far hand across the body. Check the contact at the cheek while the far knee rises. |
| recovery-position/7 | Turn | Both people start in the last pose of step 6. Check the hand at the cheek, the bent leg and the clearance between the two bodies. |
| cpr-child/1 | [School-age child](../../../Luchina/Features/Visualizations/ChildStudies.swift) | The helper speaks before the hand reaches the shoulder. Check that the body stays still. |
| cpr-child/3 | Forehead and chin | The back of the head stays on the support. Check both hand contacts through the change in head angle. This pose is specific to the child. |
| cpr-child/7 | One hand | This is one option. Check the heel of the hand on the training torso. The chest does not move. |
| cpr-child/11 | Front and back | Compare the two sides of the same model. The marks apply only to the lower weight group in the guide. They do not show how to use a device. |
| choking-infant/2 | [Infant](../../../Luchina/Features/Visualizations/InfantStudies.swift) | Follow the support from the head to the hand and from the forearm to the thigh. |
| choking-infant/3 | Back contact | Check the location of the hand before and after contact. There is no impact or count. |
| choking-infant/4 | Change of support | Check the head and trunk through the turn, then both thumbs. The model shows no thrust. This branch assumes the infant is still conscious and the earlier action did not help. |
| recovery-position/4 | In the arms | This is a separate example. The infant has no response and breathes normally. Compare the direction of the adult's gaze with the movement of the chest. |
| severe-bleeding/1 | [Forearm](../../../Luchina/Features/Visualizations/LimbAidStudies.swift) | The hand covers the marker. The example gives no result. |
| broken-bone/3 | Dressing | The dressing reaches the marker before the palm meets the dressing. The arm stays on the support. |
| broken-bone/4 | Watch and ring | Check the open strap and the clearance at the finger. The model assumes both items come off freely. |
| broken-bone/6 | Leg supports | The rolls move in from each side. The knee and ankle stay fixed. |

The three stages of the adult turn form one sequence for an adult with no response, normal breathing and no injury. The infant model has a larger head in relation to its trunk and shorter limbs than the child. Its head and trunk turn together. The child model uses head and shoulder ratios from [FC 4-740-14N, table B-1, age six](https://s3.amazonaws.com/elib-prod/files/pubs/UFC%20CDC%202014.pdf#page=94). These models cannot establish age, weight or the correct technique for a person.

### Source checks for medical review

Comparison on 2026-12-27 for the UK only. These checks do not give medical approval for any region.

- Compare the adult models with the Resuscitation Council UK (RCUK) guidance for [adult life support](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-basic-life-support-guidelines) and [first aid](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/first-aid-guidelines). See also the St John Ambulance examples for [an adult](https://www.sja.org.uk/first-aid-advice/recovery-position/) and [a baby](https://www.sja.org.uk/first-aid-advice/baby-recovery-position/). Check limb supports and loose items against NHS guidance for [a leg](https://www.nhs.uk/conditions/broken-leg/) and [an arm or wrist](https://www.nhs.uk/conditions/broken-arm-or-wrist/).
- The child and infant contacts follow the bundled guides and [RCUK paediatric guidance](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/paediatric-basic-life-support-guidelines). Two details need a decision before release. For `cpr-child/7`, RCUK uses the lower half of the sternum. The [NHS child CPR page](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-resuscitate-a-child/) uses the lower third. For `choking-infant/4`, RCUK shows two thumbs with the hands around the chest. The [NHS choking page](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-stop-a-child-from-choking/) shows two fingers. Keep both studies out of guides until a medical reviewer checks the source, audience, region and model together.

### Working together

Each of the 31 models below shows one part of the step. Together with the 15 earlier studies, these cover the 46 entries in [pair.json](pair.json). Select **Working together** in the review gallery. For eight models, a switch changes the situation and pauses the current pose. Drag the slider back to compare what came before. With Reduce Motion, select a still position before changing the switch. A turn or a hand movement shows a change of support. The models do not calculate forces, detect symptoms or show that a person has recovered.

| Guide and step | Support and movement to inspect | Scope or comparison |
| --- | --- | --- |
| choking/1 | Both adults keep their feet in place. The helper turns as the speaker bends. | The adult can cough. The helper does not touch them. |
| choking/3 | The front hand reaches the chest before the torso tilts. The second hand approaches the back and leaves. | Ineffective cough. One contact on a trainer. No impact. |
| choking/4 | Follow the grip from the sides to the abdomen, then inward and up. The hands stay together. | Back blows did not help. Excludes pregnancy and obesity. |
| choking/5 | The fist moves back from a higher point. Check the height against the chest. | Separate pregnancy or obesity example after unsuccessful back blows. |
| cpr-child/5 | Each model has a separate head support and seal outline. Check the chest movement after contact. | Child and infant in profile. The outlines represent the contact areas. No air volume or count. |
| recovery-position/3 | One pair of hands follows the head while the other supports the trunk. Check the alignment marks through the roll. | Serious injury, only if the airway cannot stay open. This is a training torso. |
| seizure/1 | The helper moves the hazard before the pad reaches the head. Check the fingers along the near seam and the collar opening. | Floor support, no transfer to a different location. |
| seizure/3 | The helper stays on the knee pads. Check the clearance from the moving arms and mouth. | Limited movement for a clearance check only. |
| seizure/6 | The helper stays in position during speech. The cup and food remain on the tray. | Full alertness is unknown. |
| head-injury/8 | The cloth on the underside of the pack stays against the forehead until withdrawal. | Minor injury. No interval is shown. |
| older-fall/3 | Follow the fingertips to the fold, then check release after the fabric settles. The floor still supports the person. | No lifting or decision about standing. |
| asthma-attack/1 | The pelvis stays on the seat. The shoulders move above the hips. Both palms rest on the thighs. | The helper does not pull on the arms. |
| heart-attack/5 | Watch the helper look from face to chest and back. Compare the moving chest with the fixed chair. | Switch to no response and no visible chest movement. No diagnosis. |
| poisoning/2 | Compare the pauses in speech and the independent chest movement. The container stays aside. | Switch to no response with continued chest movement. |
| sudden-confusion/5 | Watch the hand indicate the speaker and then the place. The other hand stays on the thigh. | Two short phrases. The house represents the location. |
| heatstroke/8 | The fingers surround the handle as the fan turns. Keep the seated person in view. | Cooling and observation only. No time limit or outcome. |
| eye-injury/2 | The wrists rest at the basin. The water continues while the helper raises a phone. | Switch to a phone on the counter with no helper. No call is made. |
| hygiene-without-water/6 | Trace the adult's gaze to the child's sliding palms. Check both feet on the raised support. | Bottle away from the mouth. No quantity or duration. |
| extreme-cold/4 | The forearms carry the infant towards the adult. The head and trunk move together. | Last resort in severe cold. The adult remains awake. |
| infant-feeding/1 | Check the head and trunk on the forearms during a pause. The chair supports the adult. | Between feeds only. No feeding technique. |
| hypothermia/6 | Inspect the two figures under the cover. A cutaway keeps an inner layer in place. | Delayed help. The separate diagram marks the areas of interest. |
| hypothermia/9 | The helper turns to speak, pauses and stays near the covered person. | Both seats and all four feet stay fixed. No automatic reply. |
| car-in-snow/8 | The wraps rise over the passengers. Both lean towards the centre with pelvis and feet fixed. | Compare the clearance of the shins at the seat edge. |
| gas-smell/6 | Follow the feet through the doorway. The signal appears only after both people cross the threshold. | Both can walk. No call or delivery. |
| hypothermia/4 | Track both walkers and the shelter relative to the wind marks. | Switch from an indoor route to a barrier when the room is unavailable. |
| after-earthquake/5 | The person checks their own body with both feet planted before reaching towards the neighbour. | Switch to a person who cannot help. |
| evacuation/6 | The person slows and turns towards the neighbour at the door. | Switch to departure with no time to stop. |
| contact-plan/7 | Each line joins a relative and a contact as the portraits turn on their bases. | A plan, with no call or message. |
| evacuation-plan/8 | Follow the helpers to the child, the older person and the person with a walking aid. | The model shows assigned positions. No lifting. |
| cook-without-power/4 | The child stays beyond the boundary while the adult watches the pan on the grate. | Switch to a pan fire. The model stops before any response. |
| pets/3 | The helper turns towards the dog. Check the lead at the hand and the collar. | Compare care in place and departure. |

The [airway](../../../Luchina/Features/Visualizations/AirwayPairStudies.swift), [floor and infant](../../../Luchina/Features/Visualizations/SupportPairStudies.swift), [observer](../../../Luchina/Features/Visualizations/ObserverPairStudies.swift), [supervision](../../../Luchina/Features/Visualizations/SupervisionStudies.swift) and [route](../../../Luchina/Features/Visualizations/RoutePairStudies.swift) models use the conditions in the matching bundled steps. For each step, see the source and passage in its `support` entries. The review compares geometry with those conditions. It does not add a new instruction or change any approval.

For the UK, compare the trunk position with [NHS guidance on asthma](https://www.nhs.uk/conditions/asthma/). Check the pauses in the two conversations against the separate conditions for [poisoning](https://www.nhs.uk/conditions/poisoning/) and [sudden confusion](https://www.nhs.uk/symptoms/confusion/). Check the fan motion against the [heatstroke guidance](https://www.nhs.uk/conditions/heat-exhaustion-heatstroke/). For the US, compare the position of the adult and the child with the [CDC guidance on hand sanitizer](https://www.cdc.gov/clean-hands/about/hand-sanitizer.html). These checks do not apply to all regions.

### Verification

[StudySources.json](../../../Luchina/Resources/StudySources.json) ties each model to one bundled version, content code and step. A replacement from a package cannot activate a model. A withdrawal, missing source or content change hides it. The public gallery and the guide player use a separate list of active examples.

The geometry tests cover [adult and limb contacts](../../../LuchinaTests/AdultAidStudyTests.swift), [pose continuity during the turn](../../../LuchinaTests/RecoveryStudyTests.swift), [child supports](../../../LuchinaTests/ChildStudyTests.swift) and [infant supports and finger motion](../../../LuchinaTests/InfantStudyTests.swift). They check model geometry only.

For two people, check [hand contact before the tilt](../../../LuchinaTests/AirwayPairStudyTests.swift), [the support under the head and the release of the cover](../../../LuchinaTests/SupportPairStudyTests.swift), [the seats, breathing and hand positions](../../../LuchinaTests/ObserverPairStudyTests.swift) and [foot contact during each step](../../../LuchinaTests/RoutePairStudyTests.swift). The [player test](../../../LuchinaUITests/VisualizationFlowTests.swift) checks that the comparison keeps the same position on the timeline.

Run `python3 scripts/verify-guide-scenes.py` to check coverage and source links. [StudyTests](../../../LuchinaTests/StudyTests.swift) checks geometry at contact and between poses. Inspect each contact from two angles, including still positions with Reduce Motion. Check the age group, support, direction, timing and alternatives against the source. Record the [guide decision](../../GUIDES.md#approval-gate) and a separate decision for the model. Apply the [medical review](../../SPECIFICATION.md#medical-content-review) where required.
