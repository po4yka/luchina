# Human movement studies

The [coverage register](../../ROADMAP.md#phase-4-guide-coverage) assigns 145 steps in 58 guides to these groups. Each step has a storyboard. Twelve have an interactive study in Debug. The other 133 have no model yet. No study has approval for use in a guide.

| Storyboards | Steps | Debug models |
| --- | ---: | --- |
| [Hands and objects](hand.json) | 37 | [HandStudies.swift](../../../Luchina/Features/Visualizations/HandStudies.swift) |
| [Body position and movement](body.json) | 62 | [BodyStudies.swift](../../../Luchina/Features/Visualizations/BodyStudies.swift) |
| [People together](pair.json) | 46 | [PairStudies.swift](../../../Luchina/Features/Visualizations/PairStudies.swift) |

## Read a storyboard

From the repository root, run `python3 scripts/verify-guide-scenes.py earthquake`. Use any guide ID in place of `earthquake`. Compare the guide text and the viewer test with the proposed motion. Each key gives the guide ID and the step number, starting at 1.

- **view** specifies the camera position and the landmarks that must stay visible.
- **start** identifies the person, initial position, contact surfaces and conditions.
- **motion** gives the sequence of changes. Separate alternatives must stay separate.
- **check** says what to inspect and which result the model must leave open.
- **content** identifies the source. Review the whole sequence when it changes.
- **scene** identifies the Debug model or is `null` if only the storyboard exists.

## Inspect a model

Launch a Debug build with `-showHiddenGuides`. Open **Now → Tools → 3D examples → Movement studies**. This review mode also exposes unapproved guide text. Keep it off during normal use. Each study shows part of one step. Playback time has no relation to the duration of an emergency action.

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

[StudySources.json](../../../Luchina/Resources/StudySources.json) ties each model to one bundled version, content code and step. A replacement from a package cannot activate a model. A withdrawal, missing source or content change hides it. The public gallery and the guide player use a separate list of active examples.

Run `python3 scripts/verify-guide-scenes.py` to check coverage and source links. [StudyTests](../../../LuchinaTests/StudyTests.swift) checks geometry at contact and between poses. Inspect each contact from two angles, including still positions with Reduce Motion. Check the age group, support, direction, timing and alternatives against the source. Record the [guide decision](../../GUIDES.md#approval-gate) and a separate decision for the model. Apply the [medical review](../../SPECIFICATION.md#medical-content-review) where required.
