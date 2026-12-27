# Human movement studies

The [coverage register](../../ROADMAP.md#phase-4-guide-coverage) assigns 145 steps in 58 guides to these groups. Each step has a storyboard. Debug has 30 interactive studies. The other 115 steps have no model yet. No study has approval for use in a guide.

| Storyboards | Steps | Movement studies | First aid studies |
| --- | ---: | ---: | ---: |
| [Hands and objects](hand.json) | 37 | [4](../../../Luchina/Features/Visualizations/HandStudies.swift) | 4 |
| [Body position and movement](body.json) | 62 | [4](../../../Luchina/Features/Visualizations/BodyStudies.swift) | 3 |
| [People together](pair.json) | 46 | [4](../../../Luchina/Features/Visualizations/PairStudies.swift) | 11 |

## Read a storyboard

From the repository root, run `python3 scripts/verify-guide-scenes.py earthquake`. Use any guide ID in place of `earthquake`. Compare the guide text and the viewer test with the proposed motion. Each key gives the guide ID and the step number, starting at 1.

- **view** specifies the camera position and the landmarks that must stay visible.
- **start** identifies the person, initial position, contact surfaces and conditions.
- **motion** gives the sequence of changes. Separate alternatives must stay separate.
- **check** says what to inspect and which result the model must leave open.
- **content** identifies the source. Review the whole sequence when it changes.
- **scene** identifies the Debug model or is `null` if only the storyboard exists.

## Inspect a model

Launch a Debug build with `-showHiddenGuides`. Open **Now → Tools → 3D examples**. Select **Movement studies** or **First aid studies**. This review mode also exposes unapproved guide text. Keep it off during normal use. Each study shows part of one step. Playback time has no relation to the duration of an emergency action.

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

### Verification

[StudySources.json](../../../Luchina/Resources/StudySources.json) ties each model to one bundled version, content code and step. A replacement from a package cannot activate a model. A withdrawal, missing source or content change hides it. The public gallery and the guide player use a separate list of active examples.

The geometry tests cover [adult and limb contacts](../../../LuchinaTests/AdultAidStudyTests.swift), [pose continuity during the turn](../../../LuchinaTests/RecoveryStudyTests.swift), [child supports](../../../LuchinaTests/ChildStudyTests.swift) and [infant supports and finger motion](../../../LuchinaTests/InfantStudyTests.swift). They check model geometry only.

Run `python3 scripts/verify-guide-scenes.py` to check coverage and source links. [StudyTests](../../../LuchinaTests/StudyTests.swift) checks geometry at contact and between poses. Inspect each contact from two angles, including still positions with Reduce Motion. Check the age group, support, direction, timing and alternatives against the source. Record the [guide decision](../../GUIDES.md#approval-gate) and a separate decision for the model. Apply the [medical review](../../SPECIFICATION.md#medical-content-review) where required.
