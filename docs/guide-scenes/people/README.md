# Human movement studies

The [coverage register](../../ROADMAP.md#phase-4-guide-coverage) includes 211 movement storyboards in 85 guides. The original 145 models and the additional groups below describe the design history. All 220 linked models match their bundled sources. See the [revised checks](../revisions.json). See the [step comparisons](../step-comparisons.md) and the [guide coverage report](../../ROADMAP.md#phase-4-guide-coverage). Open a study in the gallery or select **Show in 3D** in its guide step.

| Storyboards | First steps | Movement studies | First aid studies | Working together | Body movements | Hand studies |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Hands and objects](hand.json) | 37 | [4](../../../Luchina/Features/Visualizations/HandStudies.swift) | 4 | 0 | 0 | [29](#hands-and-objects) |
| [Body position and movement](body.json) | 62 | [4](../../../Luchina/Features/Visualizations/BodyStudies.swift) | 3 | 0 | [55](#body-movements) | 0 |
| [People together](pair.json) | 46 | [4](../../../Luchina/Features/Visualizations/PairStudies.swift) | 11 | 31 | 0 | 0 |
| Total | 145 | 12 | 18 | 31 | 55 | 29 |

### Current coverage

| Family | New steps | All steps | Linked models | Available in the gallery |
| --- | ---: | ---: | ---: | ---: |
| Hands and objects | 6 | 42 | 42 | 42 |
| Body position and movement | 24 | 85 | 89 | 89 |
| People together | 37 | 85 | 89 | 89 |
| Total | 67 | 212 | 220 | 220 |

One storyboard has no model link. The step on consent in `after-sexual-assault/9` keeps the text first. For `fell-through-ice/2`, check the position of the caller on land and compare both paths in the water. In [Fire and smoke](../README.md#fire-and-smoke), the complete clothing fire sequence and three detail views refer to the same step.

The [water and ice studies](../README.md#water-and-ice-safety) add three body positions and two interactions. The new comparison for `fell-through-ice/2` also restores the call from the bank. The rescuer stays on dry land in both conditions. The four self-rescue movements now have their own source in `ice-self-rescue`.

The first additional hand models show the gap above ash, paper around broken glass and separate pads around an object. The three body models show a change of posture after a wave, the path of a coat and a warning with both feet fixed. For the two models with a helper, check the knee supports, the response before the breathing check and the release of the cover.

The outdoor group adds one hand study, 15 body studies and nine interactions. Check the fingers on the floating log and both hands on the river pole. At the ice edge, look for support at the forearms before the trunk clears the water. In the shore view, check the helper’s feet against the raised bank as the other person moves. When a companion drops the cup, check the open hand and the landing beside the boot. Each example isolates part of the step. Read the full step below it.

The last eight motion models include two hand actions, four body positions and two interactions. Stop at the soft part of the nose and at the open bracelet. Inspect the support under the limb and the position of the clothing at the ankle. Check which parts of the body stay still while the inspection marks move. In the conversation, check the chair spacing and the pause after the first nod. Switch to silence. Neither person moves closer.

In `nosebleed/1`, compare the side view with the front view. Check the direction of the head and the support under both feet. In `after-sexual-assault/9`, keep the choice with the person. The storyboard describes the limits of any future visual aid. It does not activate a model.

## Read a storyboard

From the repository root, run `python3 scripts/verify-guide-scenes.py earthquake`. Use any guide ID in place of `earthquake`. Compare the guide text and the viewer test with the proposed motion. Each key gives the guide ID and the step number, starting at 1.

- **view** specifies the camera position and the landmarks that must stay visible.
- **start** identifies the person, initial position, contact surfaces and conditions.
- **motion** gives the sequence of changes. Separate alternatives must stay separate.
- **check** says what to inspect and which result the model must leave open.
- **content** identifies the source. Review the whole sequence when it changes.
- **scene** identifies the model for that step. A null value means that the step has no model.
- **details** optionally lists additional views of a movement. Each view must match the same guide and step as the primary study.

## Inspect a model

Open **Now → Tools → 3D examples**. Select **Care, search and personal safety**, **Snow, water and natural hazards**, **Home, camp and roadside**, **Safety examples**, **Hands and objects**, **Body movements**, **Working together**, **Movement studies** or **First aid studies**. Each study shows part of one step. Playback time has no relation to the duration of an emergency action.

### Movement studies

| Guide and step | Study | What to inspect |
| --- | --- | --- |
| stuck-in-lift/1 | Alarm button | The finger meets the cap before it moves. The cap returns. There is no reply. |
| trapped-under-rubble/5 | Tap on a pipe | The bands start at the knuckle after contact. They show the signal path only. |
| food-supply/3 | Manual can opener | The fingers turn the crank around a fixed pin. The tray moves to the cans after release. The model does not cut a lid. |
| go-bag/4 | Waterproof pouch | Both items clear the opening before the slider joins the two edges. The model cannot test the seal. |
| earthquake/6 | On a chair | Rotate behind the shoulders. Check both hands at the neck, the seat and both feet. |
| earthquake/4 | In bed | Follow the turn and the two hands at the pillow seams. Check the head and neck from above. |
| stuck-in-lift/6 | Inside the lift | Compare the jacket seam with the wall through one breath. The vents stay open. The model gives no air reading. |
| older-fall/6 | Within reach | The hand reaches the alarm from the floor. There is no reply. Other branches need separate examples. |
| assisted-evacuation/1 | Exit rehearsal | Check each foot at the threshold and count the people on the far side. |
| assisted-evacuation/8 | Quiet corner | The two people keep pace. Follow the blanket on the forearms from the opening to the mat. |
| pets/2 | Leaving with pets | Follow the lead from hand to collar. Locate both animals after the crossing. |
| no-running-water/11 | A neighbour’s offer | The question comes first. The speaker then gestures towards the container. The water stays in place. |

### First aid studies

Each model shows only part of a procedure. Do not infer force, depth, frequency or success from the motion. The numbers below refer to guide steps. Consecutive rows can have different starting conditions.

| Guide and step | Model | What to inspect |
| --- | --- | --- |
| cpr-adult | [Adult CPR](../../../Luchina/Features/Visualizations/CPRPoses.swift) | Twelve scenes with complete people. Check each contact from the front, from the side and from above, also between two steps. The patient gives no reply. |
| recovery-position | [Recovery position](../../../Luchina/Features/Visualizations/RecoveryStories.swift) | Eight scenes with complete people for steps 1 and 4 to 10. Check the back of the far hand at the near cheek, the free mouth and nose, the grip on the far knee, and the turn as one movement. In step 9, check that the hands of the first helper stay on the head. |
| cpr-child | [Child and infant CPR](../../../Luchina/Features/Visualizations/ChildCPRStories.swift) | Eighteen scenes with complete people. Steps 3, 5, 7 and 8 have one scene for a child and one for an infant. Check the size of each patient, the contacts of the mouth, the hands and the thumbs, and the movement between two steps. |
| cpr-child/12 | [Front and back](../../../Luchina/Features/Visualizations/ChildStudies.swift) | Compare the two sides of the same training torso. The torso stays schematic, because the app shows no undressed child. The marks show adult-size pads only for the lower weight group in the guide. Check that the front mark stays on the child’s left and the rear mark stays on the midline. They do not show how to use a device. |
| choking-infant/3 | [Infant](../../../Luchina/Features/Visualizations/InfantStudies.swift) | Follow the support from the head to the hand and from the forearm to the thigh. |
| choking-infant/3 | Back contact | Check the location of the hand before and after contact. There is no impact or count. |
| choking-infant/4 | Change of support | Check the head and trunk through the turn, then both thumbs. The model shows no thrust. This branch assumes the infant is still conscious and the earlier action did not help. |
| recovery-position/4 | In the arms | This is a separate example. The infant has no response and breathes normally. Check the hand under the head and that the head is a little lower than the body. |
| severe-bleeding/1 | [Forearm](../../../Luchina/Features/Visualizations/LimbAidStudies.swift) | The hand covers the marker directly. The example shows no dressing or result. |
| broken-bone/6 | Dressing | No bone is exposed and no fracture is suspected under this wound. The dressing reaches the marker before the palm meets the dressing. The arm stays on the support. |
| broken-bone/7 | Watch and ring | Check the open strap and the clearance at the finger. The model assumes both items come off freely. |
| broken-bone/9 | Leg supports | The rolls move in from each side. The knee and ankle stay fixed. |

The three stages of the adult turn form one sequence for an adult with no response, normal breathing and no injury. The infant model has a larger head in relation to its trunk and shorter limbs than the child. Its head and trunk turn together. The child model uses head and shoulder ratios from [FC 4-740-14N, table B-1, age six](https://s3.amazonaws.com/elib-prod/files/pubs/UFC%20CDC%202014.pdf#page=94). These models cannot establish age, weight or the correct technique for a person.

### Source checks for medical review

Comparison on 2026-12-27 for the UK only. These checks do not give medical approval for any region.

On 2026-12-29, we checked 16 studies against the English and Russian steps for adult CPR (3), child CPR (7), the recovery position (5) and severe bleeding (1). The pad locations moved to `cpr-child/12`. The supported turn after a serious injury moved to `recovery-position/9`. Keep these examples separate from the device selection and the usual turn without injury. The release gallery includes these studies with the medical review notice.

- Compare the adult models with the Resuscitation Council UK (RCUK) guidance for [adult life support](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-basic-life-support-guidelines) and [first aid](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/first-aid-guidelines). See also the St John Ambulance examples for [an adult](https://www.sja.org.uk/first-aid-advice/recovery-position/) and [a baby](https://www.sja.org.uk/first-aid-advice/baby-recovery-position/). Check limb supports and loose items against NHS guidance for [a leg](https://www.nhs.uk/conditions/broken-leg/) and [an arm or wrist](https://www.nhs.uk/conditions/broken-arm-or-wrist/).
- The child and infant contacts follow the bundled guides and [RCUK paediatric guidance](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/paediatric-basic-life-support-guidelines). Two details differ between official sources, and the cards keep RCUK. For `cpr-child/7`, RCUK uses the lower half of the sternum. The [NHS child CPR page](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-resuscitate-a-child/) uses the lower third. For `choking-infant/4`, RCUK shows two thumbs with the hands around the chest. The [NHS choking page](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-stop-a-child-from-choking/) shows two fingers.

#### Adult CPR, 12 scenes

Comparison on 2026-12-29 of the captions, the pictures and the movement with the sources below. The region is the UK. This is a check by two models. It is not a medical review.

| Source | Date of the source | Used for |
| --- | --- | --- |
| [RCUK adult basic life support](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-basic-life-support-guidelines) | 2025-10-27 | Safety, call, breathing, hands, depth, rate, breaths, AED |
| [RCUK first aid](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/first-aid-guidelines), sections "Cardiac arrest", "Choking in an adult" and "Recovery position" | 2025-10-27 | When to stop, no blind finger sweep |
| [RCUK adult advanced life support](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-advanced-life-support-guidelines) | 2025-10-27 | Place of the left pad only |
| [St John Ambulance, CPR](https://www.sja.org.uk/first-aid-advice/cpr/) | 2026-09-18 | Shake and question, call for help, head tilt, nose and mouth contact |
| [St John Ambulance, defibrillator](https://www.sja.org.uk/first-aid-advice/how-to-use-a-defibrillator/) | 2026-09-18 | Clothes, wet chest, backing, warning before the shock, after a stop |

The models were `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). Each read the same passages, captions and 58 pictures. Neither saw the answer of the other. After the corrections, both models did a second check of the new pictures and of the captions in all nine languages, again separately. Both also read version 1 of the card, which had the content code `dea0d6b0d60e7ab1`. Version 2 of the card, from 2026-12-30, adds the facts that only the scenes had. Its checks are in the [review record](../../../Luchina/Resources/Guides/Reviews/cpr-adult.json).

| Step | Finding | Result from the source |
| --- | --- | --- |
| 1 | The helper only touched the shoulders. The caption said that the place is safe. | Corrected. The helper shakes the shoulders gently, asks loudly and shouts for help. The caption tells the reader to check the place. |
| 2, 6, 7 | One hand covered the eyes and the nose. | Corrected. The palm is on the forehead. The captions say "gently". |
| 2 | "Feel" and "normal breathing" were missing. | Corrected. |
| 3 | Laboured breathing and panting were missing. | Corrected. |
| 4, 5 | The hands looked too low. | Corrected. The contact moved 17 mm toward the head, onto the lower half of the breastbone. The caption names the heel of the second hand and the ribs. The depth of 5 to 6 cm comes from the guide. |
| 6, 7 | The mouths did not make a seal. The end of the second breath was missing. | Corrected. The lips of the helper go around the mouth. The chest falls after each breath. |
| 7 | A pause came before the compressions. The possible cause was missing. | Corrected. The hands go back at once. The caption about an object comes during the compressions. |
| 8 | The hand covered both buttons. | Corrected. One finger is on the power button. |
| 9 | The clothes, a wet chest and the backing of the pads were missing. The pads were not flat and the left pad was too far forward. | Corrected. The pads follow the skin. The left pad is below the armpit in the mid-axillary line. The captions name the side of the person. |
| 10 | The device without a button came after the shock and looked like a second shock. The reason not to touch was missing. | Corrected. The device without a button comes first. |
| 10 | A helper possibly touches the person. | Not confirmed. The smallest measured distance between a helper and the person is 10 cm, when the second helper reaches for the button. |
| 11 | The caption did not say how long to continue. | Corrected. |
| 1 | Second check: the caption shouted for help before it looked for a reply. | Corrected. |
| 1 | Check of the card, 2026-12-30: any movement looked like a response. | Corrected. The caption asks for a movement on purpose. |
| 10 to 12 | Check of the card, 2026-12-30: the captions gave a different signal to pause than the card, and the last caption did not say to watch the response. | Corrected in all nine languages. |
| 8 | Check of the card, 2026-12-30: the first caption asked for a defibrillator also when it was already here. | Corrected in all nine languages. The caption has a condition. |
| 3 | Check of the card, 2026-12-30: the caption could name slow breathing alone as a sign. | Corrected in eight languages. It names slow, laboured breathing together, as the Russian caption already did. |
| 4, 5 | Second check: the fingers were not interlocked. | Corrected. |
| 6 | Second check: St John Ambulance pinches the nose before the helper takes a breath. | Corrected. |
| 9 to 11 | Second check: the pads had no cable. | Corrected. A cable goes from each pad to the device. |
| 9 | Second check: "the left side" did not say whose side. | Corrected. |
| 10 | Second check: the camera made the helpers look as if they touch the person. "The button" was not clear on a device with two buttons. | Corrected. The camera is higher and shows the space. The captions say "shock button". |
| All | Second check: 34 translations were not exact or not natural, for example the Italian caption about when to stop. | Corrected. |
| 12 | One sign of life must not be enough to stop. | Not changed. St John Ambulance asks for signs of life and normal breathing. RCUK names each sign as sufficient. The card uses RCUK. |
| 12 | Exhaustion and the action after a stop were missing. | Corrected. |
| 4 | St John Ambulance moves the person from a bed to the floor. | Not changed. RCUK advises against it and the card uses RCUK. |
| 2, 6 | Add the limits of 10 seconds for the check and one second for a breath. | The card has both limits since version 2. The captions do not repeat them, because the text of the step is beside the scene. |
| 1, 8 to 12 | The first caption stays for less than one second. | Not confirmed. The scene opens at rest and waits for the reader. |

Known limits: the picture does not show the removal of the clothes and of the backing, the second helper already holds the device at the start of step 8, the phone is not in the later scenes, and the head of the helper hides the lips from the first camera position. The movement does not show the real force, depth or duration of a breath.

The card has a change of helpers every one to two minutes in step 5, but the scene of step 5 has one helper. The approval of the owner is for version 1. Version 2 needs a new approval.

Movement check on 2027-01-02. Corrected: hands that went through the chest or the head between two steps, elbows that jumped, heels of the patient that were too low, two helpers with their heads too near, and a folded arm with the second pad. The hand positions, the sides and the order did not change. The second model also found that the head of the helper hides the lips and the chin from the first camera position. This is the known limit above. The check used `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). The second model saw still pictures from before the last corrections. This is a check by two models. It is not a medical review.

#### Child and infant CPR, 19 scenes

Comparison on 2026-12-30 and 2026-12-31 of 18 scenes with the text of the [card](../../../Luchina/Resources/Guides/cpr-child.json). The region is the UK. The sources of the card are the RCUK guidelines of 2025-10-27 for paediatric life support, adult basic life support and first aid, and the NHS page of 2026-05-21 on the resuscitation of a child. The [review record](../../../Luchina/Resources/Guides/Reviews/cpr-child.json) has the checks of the card with these sources. The scenes add no facts to the card. This is a check by two models. It is not a medical review.

The models were `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). Each read the card, all captions and one picture for each caption. Neither saw the answer of the other. They did four rounds. The third and fourth rounds also covered the translations of all captions, titles and descriptions into the eight other languages.

| Step | Finding | Result from the card |
| --- | --- | --- |
| 1 | The hand stayed above the shoulder. "Call for help" looked like a shout. | Corrected. The hand touches the near shoulder. The caption names the emergency number and the speaker. |
| 2 | The advice to stay with the child had no condition. | Corrected. The caption says "and the call connects". |
| 3 | The usual tilt came before the case of a neck injury. The fingertips went past the bone of the chin. | Corrected. The case of an injury comes first. The two fingertips are on the bone. |
| 4 | The check took longer than 10 seconds. The start of CPR had no condition. | Corrected. The check takes less than 10 seconds. The caption says "if the child does not respond". |
| 5 | The mouth stayed on the face for a long time. The second way to breathe for an infant was missing. | Corrected. The scenes say that they are slow. The caption gives both ways. |
| 6 | The caption had no limit of attempts. | Corrected. The caption says "fewer than 5 attempts". |
| 7 | The scene of the infant did not show the heel of the hand. The start of compressions had no condition. | Corrected. |
| 7 to 9, 14, 15 | The hand looked too low on the chest. | Confirmed by a measurement on the model and corrected. The place was 11 mm below the line of the nipples of the child and 22 mm below that of the infant. It is now 12 mm above this line in the child, as in the adult, and 5 mm below it in the infant. |
| 7 to 9, 14, 15 | The fingers of the upper hand look near the ribs. | Corrected. The fingers are straighter and higher than in the adult scenes. |
| 8 | The chest stayed down during a pause. | Corrected. The pause comes after the release. |
| 10 | The second helper is in the picture when the caption speaks of a person who is alone. | Corrected. The caption first says who goes for the device. |
| 11 | "You" changed from one helper to the other. | Corrected. The caption names one person and the other person. |
| 13 | The hands looked near the child. The device without a button looked like a second shock. | Corrected. The camera shows the space. The device without a button is in the caption before the button. |
| 14 | The child had open eyes and a raised arm in the caption about the card "Unconscious but breathing". | Corrected. The child lies still with closed eyes and breathes. |
| 15 | Any movement looked like a sign of life. | Corrected. The caption says "on purpose". |
| 1 | The hands of the helper stay on their own thighs in the caption about severe bleeding. | Not changed. The scene shows no wound. The card gives this instruction in text. |
| 2 | The picture of the speaker was almost the same as the picture of the call. | Corrected. The camera goes closer to the phone. |
| 3 | The fingertip on the chin of the infant was too small to see. | Corrected. The close view starts when the fingers touch the bone. |
| 4 | The hands stayed at the head for 6 seconds after the check. | Corrected. The scene ends when the helper lifts the head. |
| 5 | The advice for a person who cannot give breaths came after all breaths. The face hid the lips. | Corrected. The advice comes before the first breath. The camera shows the contact from the side. |
| 9 | The two numbers of compressions looked like two stages. | Corrected. One caption gives both. |
| 11 | A finger on the display looked like the way to select the child mode. | Corrected. The helper does not touch the display. |
| 13 | The compressions started again 2.4 seconds after the button. | Corrected. The helper starts to move 0.3 seconds after the button. |
| 14 | Normal breathing looked like the loss of signs of life. | Corrected. The caption says that the child breathes normally but does not respond. |
| All | Translations were not exact or not natural. For example, the tilt of the head had no direction in four languages. | Corrected, 157 corrections in the two passes of the third round. |

The fourth round checked the scenes after these corrections. The model of OpenAI then checked the changed scenes once more:

| Step | Finding | Result from the card |
| --- | --- | --- |
| 3 | The fingers on the chin of the infant went through the clothes. | Corrected. The hand comes from above. |
| 3 | The two cases, with and without a possible neck injury, looked like one movement. | Corrected. The head goes back to rest before the second case. |
| 3 | The head of the infant turned too far for "only slightly". | Not changed. The head goes from a bent neck to a line with the body. |
| 4, 15 | The caption stays for 1.4 seconds after the last movement. | Not changed. The last caption stays on the screen after the end. |
| 5 | The pause for the reader came after the breath and looked like a long breath. | Corrected. The pause comes before the breath. |
| 6 | The object is between closed lips. | Not changed. The caption and the card say that you remove only an object that you see. |
| 7, 8 | The infant was too small to see the place of the heel of the hand and of the thumbs. | Corrected. The close view stays. |
| 5 | "5 attempts" did not say of what. | Corrected. The caption names the rescue breaths. |
| 11 | The two modes of the device look the same. | Not changed. The way to select a mode is different for each device. |
| 5 | The hand and the face of the helper hid the nose and the mouth. | Corrected. The reader sees the pinched nose and the free mouth before the seal. |
| 7 | The fingers of the single hand lay on the small chest of the infant. | Corrected. Only the heel of the hand touches the chest. |
| 14 | The helper did not hold the head of the child who breathes. The caption had no condition. | Corrected. |
| All | The description of the head tilt lost the fingertips in the translations. | Corrected in eight languages. |

Known limits: the children always wear clothes, so the pads are under the shirt and only the cables are visible. The scene of step 12 keeps the training torso. The mouth of the models does not open, so the object in step 6 lies at the lips. A row of compressions in a scene is a part of a series and not a count. The movement does not show the real force. The approval of the owner for this card is open.

Movement check on 2027-01-02 of 18 scenes. The training torso of step 12 was not in this check. Corrected: hands that went through the body of the child or the infant between two steps, an elbow that jumped, and heels that were too low. The place of the thumbs and of the hands on the breastbone did not change. The check used `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). The second model saw still pictures from before the last corrections. This is a check by two models. It is not a medical review.

#### Recovery position, 8 scenes

Comparison on 2026-12-31 of the scenes with the text of the [card](../../../Luchina/Resources/Guides/recovery-position.json). The region is the UK. The [review record](../../../Luchina/Resources/Guides/Reviews/recovery-position.json) has the checks of the card with its sources. The scenes add no facts to the card. This is a check by two models. It is not a medical review.

The models were `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). Each read the card, all captions and one picture for each caption. Neither saw the answer of the other. They did five rounds. The fifth round also covered the translations of all captions into the eight other languages. The corrections of these translations did not have a new check.

| Step | Finding | Result from the card |
| --- | --- | --- |
| 1 | "Open the airway first" could delay the call. | Corrected. The first caption names the call and the speaker. The check of breathing starts with "While you call". |
| 1 | The case "chest moving without airflow" was missing. Then it looked the same as the first opening of the airway. | Corrected. The head sinks a little and the hands open the airway again. |
| 1 | The rule for the head of an infant was missing. | Corrected. The caption gives it. |
| 1, 2 | The last caption sent the reader to the next steps without the case of abnormal breathing. | Corrected. Normal breathing and breathing that is not normal have separate captions. The second one says not to turn the person, to follow the operator and to start CPR if there is no response. |
| 4 | The infant lay too flat. | Corrected. The head is about 5 cm lower than the hips. |
| 4, 10 | The caption about CPR was shown over calm breathing. After it, "keep checking the breathing" looked like the next action after the start of CPR. | Corrected. The order is the order of the card. The caption about CPR is the last one, and the picture is still. |
| 5 | The object from the pocket lay where the knee comes down. | Corrected. It lies farther from the person. |
| 6, 7 | The fingers of the far hand went to the eye. The wrist touched the corner of the mouth in the last position. | Corrected. The knuckles touch the cheek in front of the ear. The wrist is below the jaw. |
| 7 | The chin lift on the side was not clear. The hand hid the eyes. | Partly corrected. Two fingertips are at the chin and the other hand is on the forehead. The camera shows only one of the fingertips well, and the wrist stays sharply bent. |
| 7, 10 | The head was above the mat, and the helper hid the bent top leg. | Corrected. The head rests lower and the camera moved. One model still saw a small gap. |
| 7, 9 | The camera changes its side after the turn. | Not changed. The face and the open airway are visible only from the front. The movement of the camera is slow. In step 9, the camera goes around the feet. The check on an iPhone 17 Pro Max showed that the back of a helper hid the head on the other way. |
| 7, 9 | The helper hides the hand at the cheek during the turn. | Not changed. The pictures before and after the turn show the contact. |
| 8 | "Do not let go" had no condition for a person who is alone. | Corrected. The caption says "while the airway stays open". |
| 9 | "No helper?" was shown together with two helpers. | Corrected. The caption is removed. The text of the step has this case. |
| 9 | The hands of the first helper went up when the other helper moved. | Corrected in the player. A test measures the contact. |
| 10 | "Again and again" could mean separate checks. | Corrected. The caption says "keep checking". |
| All | Some translations lost a part of the meaning. For example, the French word for the far leg could mean the opposite leg, and the Polish text did not name the emergency number. | Corrected, 26 corrections in the eight languages. |

Known limits: there is no picture for steps 2 and 3, for the turn from the face onto the back in step 8, for a person who is alone in step 9, and for the change of side after 30 minutes and the unstable position of a child in step 10. The text covers them. The movement does not show the real force or time. The approval of the owner for this card is open.

Movement check on 2027-01-02. Corrected: hands that went through the patient, a gap between the hand and the raised knee, and an infant whose feet went into the arms of the helper. The sides of the body and the order did not change. The check used `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). The second model saw still pictures from before the last corrections. This is a check by two models. It is not a medical review.

#### Choking, 7 scenes

Comparison on 2027-01-01 of the scenes with the text of the [card](../../../Luchina/Resources/Guides/choking.json) and with the sources below. The region is the UK. The [review record](../../../Luchina/Resources/Guides/Reviews/choking.json) has the checks of the card with its sources. The text of the card did not change. This is a check by two models. It is not a medical review.

The models were `claude-opus-5-6` (Anthropic) and `gpt-6.3-astra` (OpenAI). Each read all captions, the key poses and three views of each contact, and opened the sources. Neither saw the answer of the other. They did three rounds.

Sources: the RCUK guidelines 2025 for [first aid](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/first-aid-guidelines) and [children](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/paediatric-basic-life-support-guidelines), the [NHS page for children](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-stop-a-child-from-choking/), MedlinePlus for [choking](https://medlineplus.gov/ency/article/000049.htm) and [abdominal thrusts](https://medlineplus.gov/ency/article/000047.htm), and the ERC guidelines 2025.

| Step | Finding | Result |
| --- | --- | --- |
| 3 | The striking hand was at the collar, and the fingers of the hand on the child reached the neck. | Corrected. The heel of the hand is lower, between the shoulder blades, and the fingers point to the side. |
| 3 | The caption said "behind", but the helper stands a little to the side. | Corrected in the caption. |
| 3, 4 | The child scenes had no age limit. | Corrected. The first caption names 1 year. An infant has a separate card. |
| 4 | The person was almost upright during the abdominal thrusts. | Corrected. The lean is about 30 degrees, and the helper bends with the person. |
| 4, 5 | The captions did not ask for a check after each thrust. | Corrected. |
| 4, 5 | The captions did not ask for a medical examination after thrusts. | Corrected. It is the last caption. |
| 4, 5 | The fist was not closed, and the fingers of the two hands seemed interlaced. | Corrected. The fingers close, the thumb lies on them, and the other hand covers the knuckles. |
| 5 | The scene could start chest thrusts before the back blows. | Corrected. The first caption says that the blows did not help. |
| 5 | The FAQ of RCUK names the lower part of the breastbone. MedlinePlus and the card name the middle. | Not changed. The scene shows the place in the card. |
| 6 | The scene shows only abdominal thrusts. | Corrected in the caption. It names abdominal thrusts, and chest thrusts for a pregnant or obese person. |
| 6 | The caption about CPR was shown over a person who stands, and it stopped only the blows. | Corrected. The caption tells the reader to stop the blows and the thrusts and sends the reader to the CPR step. The pose did not change. |
| 3, 6 | After a blow, the head of the helper turned to the face of the person, but the eyes stayed on the back. | Corrected. The eyes go to the face too, and a test checks this. |
| 3, 4 | Noisy breathing can also be a danger sign, so "breathes loudly" is not clear. | Corrected in the captions of the child scenes: "breathes normally". The card still has both, and ERC and RCUK name loud breathing as a sign of relief. |
| 3, 4 | For a tall child, the helper can stand. | Not changed. The card tells the helper to kneel, and the scene shows a child of about 7 years. |
| 1 | "Let the person cough" is weaker than "encourage". | Not changed. These are the words of the card. |

The model of the other vendor compared 49 captions, titles and descriptions in 27 languages with the English text, and then the corrected lines once more. It found a wrong age limit ("older than 1") in seven languages and nine smaller errors. They are corrected. This is not a check by a native speaker.

Known limits: there is no picture for a small child on the lap, for the change to CPR, for the call and for pregnancy or obesity. The text covers them. The child model cannot show effort in the face. The movement does not show the real force. The approval of the owner for this card is open.

### Working together

Each of the 33 models below shows one part of the step. Together with the earlier studies, these cover the entries of two people in [pair.json](pair.json). Select **Working together** in the gallery. For eight models, a switch changes the situation and pauses the current pose. Drag the slider back to compare what came before. With Reduce Motion, select a still position before changing the switch. A turn or a hand movement shows a change of support. The models do not calculate forces, detect symptoms or show that a person has recovered.

| Guide and step | Support and movement to inspect | Scope or comparison |
| --- | --- | --- |
| choking/1 | The person holds the throat, and then coughs six times. Compare the strength of the first and the last cough. | The helper asks and watches, but does not touch the person. |
| choking/3 | One hand supports the chest before the trunk leans. The heel of the other hand strikes between the shoulder blades. | Separate scenes for an adult and for a child. The helper kneels for the child. Five blows. |
| choking/4 | Follow the hands from the sides to the abdomen, then inward and up. The hands stay together. | Separate scenes for an adult and for a child. Excludes pregnancy and obesity. Five thrusts. |
| choking/5 | The fist is on the middle of the breastbone and moves straight back. Check the height against the abdominal thrust. | For a pregnant or obese person. The model does not show pregnancy or obesity. |
| choking/6 | The helper gives the blows at the side and the thrusts from behind. Check the place of the helper after each change. | One adult. Up to five blows and up to five thrusts. |
| recovery-position/9 | One helper holds the head and neck. The other one prepares the arms and the far leg and turns the body. Check the line of the head, neck and body through the turn. | Injury, only if the airway does not stay open. |
| seizure/1 | The helper moves the hazard before the pad reaches the head. Check the fingers along the near seam and the collar opening. | Floor support, no transfer to a different location. |
| seizure/3 | The helper stays on the knee pads. Check the clearance from the moving arms and mouth. | Limited movement for a clearance check only. |
| seizure/10 | The helper stays in position during speech. The cup and food remain on the tray. | Full alertness is unknown. |
| head-injury/10 | The cloth on the underside of the pack stays against the forehead until withdrawal. | Minor injury. No interval is shown. |
| older-fall/7 | Follow the fingertips to the fold, then check release after the fabric settles. The floor still supports the person. | No lifting or decision about standing. |
| asthma-attack/1 | The pelvis stays on the seat. The shoulders move above the hips. Both palms rest on the thighs. | The helper does not pull on the arms. |
| heart-attack/3 | Watch the helper look from face to chest and back. Compare the moving chest with the fixed chair. | Switch to no response and no visible chest movement. No diagnosis. |
| poisoning/2 | Compare the pauses in speech and the independent chest movement. The container stays aside. | Switch to no response with continued chest movement. |
| sudden-confusion/6 | Watch the hand indicate the speaker and then the place. The other hand stays on the thigh. | Two short phrases. The house represents the location. |
| heatstroke/8 | The fingers surround the handle as the fan turns. Keep the seated person in view. | Cooling and observation only. No time limit or outcome. |
| eye-injury/2 | The wrists rest at the basin. The water continues while the helper raises a phone. | Switch to a phone on the counter with no helper. No call is made. |
| hygiene-without-water/6 | Trace the adult's gaze to the child's sliding palms. Check both feet on the raised support. | Bottle away from the mouth. No quantity or duration. |
| extreme-cold/4 | The forearms carry the infant towards the adult. The head and trunk move together. | Last resort in severe cold. The adult remains awake. |
| infant-feeding/4 | Check the head and trunk on the forearms during a pause. The chair supports the adult. | Between feeds only. No feeding technique. |
| hypothermia/8 | Inspect the two figures under the cover. A cutaway keeps an inner layer in place. | Delayed help. The separate diagram marks the areas of interest. |
| hypothermia/11 | The helper turns to speak, pauses and stays near the covered person. | Both seats and all four feet stay fixed. No automatic reply. |
| car-in-snow/8 | The wraps rise over the passengers. Both lean towards the centre with pelvis and feet fixed. | Compare the clearance of the shins at the seat edge. |
| gas-smell/6 | Follow the feet through the doorway. The signal appears only after both people cross the threshold. | Both can walk. No call or delivery. |
| hypothermia/6 | Track both walkers and the shelter relative to the wind marks. | Switch from an indoor route to a barrier when the room is unavailable. |
| after-earthquake/5 | The person checks their own body with both feet planted before reaching towards the neighbour. | Switch to a person who cannot help. |
| evacuation/6 | The person slows and turns towards the neighbour at the door. | Switch to departure with no time to stop. |
| contact-plan/7 | Each line joins a relative and a contact as the portraits turn on their bases. | A plan, with no call or message. |
| evacuation-plan/8 | Follow the helpers to the child, the older person and the person with a walking aid. | The model shows assigned positions. No lifting. |
| cook-without-power/5 | The child stays beyond the boundary while the adult watches the pan on the grate. | Switch to smoke. Check that the knob turns and the flame goes out. |
| pets/3 | The helper turns towards the dog. Check the lead at the hand and the collar. | Compare care in place and departure. |

The [choking](../../../Luchina/Features/Visualizations/ChokingStories.swift), [floor and infant](../../../Luchina/Features/Visualizations/SupportPairStudies.swift), [observer](../../../Luchina/Features/Visualizations/ObserverPairStudies.swift), [supervision](../../../Luchina/Features/Visualizations/SupervisionStudies.swift) and [route](../../../Luchina/Features/Visualizations/RoutePairStudies.swift) models use the conditions in the matching bundled steps. For each step, see the source and passage in its `support` entries. The review compares geometry with those conditions. It does not add a new instruction or change any approval.

For the UK, compare the trunk position with [NHS guidance on asthma](https://www.nhs.uk/conditions/asthma/). Check the pauses in the two conversations against the separate conditions for [poisoning](https://www.nhs.uk/conditions/poisoning/) and [sudden confusion](https://www.nhs.uk/symptoms/confusion/). Check the fan motion against the [heatstroke guidance](https://www.nhs.uk/conditions/heat-exhaustion-heatstroke/). For the US, compare the position of the adult and the child with the [CDC guidance on hand sanitizer](https://www.cdc.gov/clean-hands/about/hand-sanitizer.html). These checks do not apply to all regions.

### Body movements

Select **Body movements** for the 55 studies below. The other seven original studies in [body.json](body.json) are in **Movement studies** and **First aid studies**. The sections and the titles below follow the English gallery. A model can show only part of a step. Check its conditions and limits against the complete guide and its `support` entries.

Inspect the support before, during and after each change. Look from the side to check clearance. Look from above to check which hand or foot carries the body. An outline or a moving mark can show a location while the person stays still. The model cannot measure force, balance, temperature, breathing rate or pain. It cannot diagnose an illness or decide whether a person can stand.

In **Rest with support** and **Water level**, change the switch at a fixed point on the timeline. The first switch compares two positions. The second changes how much the level drops with each sip. Neither switch adds a step. With Reduce Motion, use the three position controls.

#### Taking cover

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| earthquake/1 | Hands and knees | From standing, follow the transfer to the knees and palms. The person stays in place. |
| earthquake/3 | Moving with the table | Check the hand against the table leg as the trunk shifts over the knees. |
| after-earthquake/4 | A second tremor | Follow the grip through both shifts. The other arm covers the neck. |
| earthquake-prepare/3 | Rehearsal in pairs | Compare the timing of two adults. Each holds a separate table leg. |
| home-fire/3 | Below the smoke | Compare head height with the smoke boundary. The model cannot identify safe air. |
| clothes-on-fire/1 | The last step | Follow the last foot to the ground and check the bend at the knee. |
| clothes-on-fire/1 | Hands over the face | Follow the load from the feet to the pelvis and then to the back. The hands cover the face. |
| clothes-on-fire/1 | Rolling from side to side | Track contact from the back to each side. The flame goes out. The example gives no fixed count. |
| trapped-under-rubble/1 | A cloth in a small space | Check the cloth against the palm, mouth and nose under the slab. This view omits eye protection. |
| trapped-under-rubble/3 | Within sight | Follow the marks over the visible arm and trunk. The model gives no result for hidden limbs. |
| trapped-under-rubble/8 | Space above the head | Check elbow clearance under the slab. Both hands stay over the head during the last tremor. |

#### Footing and balance

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| power-line-down/2 | Sliding feet | Check each short slide against the ground. The model shows only part of the distance. |
| power-line-down/9 | Clear of the car | Only when exit is necessary. The door is open. Check the position of the hands against the chest. Check that the body clears the car before both feet land together. |
| power-line-down/10 | After landing | Follow the slides after landing. Both soles stay down. Only part of the route is shown. |
| older-fall/3 | A pause after a fall | Only the mark moves. The model does not test for injury or show a decision to stand. |
| older-fall/8 | From the floor to a support | Only for a person without injury who can get up. Follow the roll, then the transfer to palms, knees and fixed furniture. |
| older-fall/9 | From one knee to the seat | Under the same conditions, check hand support, the planted foot and the final contact with the seat. |
| broken-bone/4 | Hip and groin | Check the hip and groin separately. The person does not stand or put weight on the injured leg. |
| heart-attack/5 | Rest with support | Compare the back and foot supports on the floor and on the chair. No transfer is shown. |
| car-in-snow/9 | Movement in the seat | Check knee clearance and the bend at the elbows. The feet rise in turn. The hips stay on the seat. |
| dehydration/4 | Water level | Compare each drop in the water level and the pauses. The model has no scale for time or volume. |

#### Face, breathing and posture

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| allergic-reaction/1 | Lip contour | Compare the lips with their fixed outline. The face stays still. |
| chemical-release/2 | Eyes, nose and throat | The marks identify possible irritation sites. Do not wait for symptoms before calling after exposure. |
| stroke/1 | Holding both arms up | Compare both wrists with the same level. The trunk does not lean to compensate. |
| stroke/4 | One side of the body | Follow the marks down one side of a seated figure. No walking test. |
| sudden-confusion/4 | Corners of the mouth | Compare both mouth corners with the fixed line. The eyes stay level. |
| unsafe-cans/1 | Drooping eyelids | Compare the eyelids with the brows and the two images in a separate panel. |
| heart-attack/1 | From chest to jaw | Compare the chest outline with the paths towards the arms and jaw. The torso stays at rest. |
| wildfire-smoke/3 | From chest to back | Follow the path around the ribs to the back. The body does not twist. |
| head-injury/1 | Head and shoulder | Compare the ear and shoulder with the fixed marks. Nobody adjusts the neck. |
| head-injury/5 | Eyes closing | Compare both eyelids with the fixed brow. No attempt to stand or walk. |
| head-injury/6 | Around the ear | Follow the locations on one stationary head. The marks do not represent wounds. |
| animal-bite/8 | Four sites on the body | Follow the marker to the hand, foot, face and head. The map cannot show the cause of a bite. |

#### Children and infants

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| head-injury/7 | Infant scalp | For an infant under one year, compare the swelling with the scalp outline. No one touches the head. |
| hypothermia/5 | Infant posture | Follow the forearms towards the support. The head and back stay in place. |
| child-dehydration/7 | A child’s eye sockets | Compare both eye contours on the child model. No contact with the face. |
| child-fever/1 | A child’s breathing | Compare the chest with the fixed back. The movement gives no breathing rate. |
| child-fever/11 | Clothes stay on | Check the head support and the gap between the clothed child and the supplies on the shelf. |
| tap-water-notice/5 | Sponge on the hand | For a boil water notice only. Check head support and sponge contact on the infant’s hand, away from the mouth. |

#### Water and skin

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| chemical-release/3 | Glasses beside the basin | Glasses stay on a separate tray as the hands turn under the tap. This detail sets no order for eye care. Start eye rinsing immediately. |
| poisoning/6 | First water contact | The stream reaches the eye before the guide symbol appears. The symbol has no effect on the water. |
| eye-injury/1 | The open eye | Follow the stream between the lids. No pressure, duration or result is shown. |
| eye-injury/5 | No rubbing | For dust only. Check that the hand stays clear of the eye. The example excludes chemicals. |
| clothes-on-fire/3 | Water on the forearm | After the fire is out, check where water first reaches the forearm. The mark stays visible. |
| burns/2 | The loose cuff | Compare the loose cuff with the fixed patch. The forearm stays in the stream. No interval is shown. |
| heatstroke/1 | Dry and damp skin | Compare the same area on both foreheads. Droplets appear in only one example. |
| hot-weather/4 | A damp sleeve | Check the gap at the sleeve end. The water follows the cloth as the forearm turns. |

#### Clothing and warmth

| Guide and step | Study | Contact or change to inspect |
| --- | --- | --- |
| evacuation/4 | Sleeves and shoes | Follow the sleeve as the elbow bends. Check the hat, trousers and both feet. |
| extreme-cold/7 | Winter layers | Compare the scarf with the mouth and check the space between layers. Both boots stay on the ground. |
| extreme-cold/8 | Across the threshold | Track the supporting leg through the doorway. Shoulder motion continues on both sides of the threshold. |
| hypothermia/1 | Shivering while seated | Compare the small shoulder movements with the fixed seat, pelvis and feet. |
| frostbite/6 | Hands under the arms | Follow each hand to the opposite underarm. The pelvis and feet stay in place. |
| frostbite/8 | The raised hand | The towel lifts without sliding. Check that the dressing stays on as the forearm turns about the supported elbow. |
| frostbite/10 | Both feet at rest | Compare both soles with their floor marks as the trunk settles back. The model shows no walking. |

#### Sources and limits for the body studies

Checks on 27 December 2026 apply to the regions below. They do not give medical approval. The [earlier source differences](#source-checks-for-medical-review) are still open.

- **US and Canada.** Compare the support under the table with the [US CDC earthquake guidance](https://www.cdc.gov/earthquakes/safety/stay-safe-during-an-earthquake.html). For the separate case in which a person must leave a vehicle, check the order of contacts against [BC Hydro guidance for British Columbia](https://www.bchydro.com/safety-outages/electrical-safety/motor-vehicle-accidents.html).
- **UK.** Compare the conditions for getting up with [NHS guidance on falls](https://www.nhs.uk/conditions/falls/). Check the stationary neck against [RCUK first aid guidance](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/first-aid-guidelines). Compare visible changes with NHS examples for [head injury](https://www.nhs.uk/conditions/head-injury-and-concussion/), [stroke](https://www.nhs.uk/conditions/stroke/symptoms/), [dehydration](https://www.nhs.uk/conditions/dehydration/) and [fever in children](https://www.nhs.uk/symptoms/fever-in-children/). Check the water contact and the fixed fabric against NHS guidance on [eye injuries](https://www.nhs.uk/conditions/eye-injuries/) and [burns](https://www.nhs.uk/conditions/burns-and-scalds/).
- **US.** The [National Weather Service](https://www.weather.gov/safety/heat-illness) includes both dry and damp skin. The [UK NHS example](https://www.nhs.uk/conditions/heat-exhaustion-heatstroke/) describes hot skin without sweating. The model cannot establish the presence or absence of heatstroke.
- **US and UK, checked on 29 December 2026.** For `chemical-release/2`, compare the irritation sites with the [City of Raleigh guidance](https://raleighnc.gov/fire/services/ready-raleigh-guide-emergency-preparedness/chemical-biological-radiological-and). For `chemical-release/3`, compare the hand wash with the [CDC cleanup instructions](https://www.cdc.gov/chemical-emergencies/response/get-chemical-off-body.html). The [NHS eye guidance](https://www.nhs.uk/conditions/eye-injuries/) requires continued rinsing for strong chemicals while waiting for help.

### Hands and objects

Select **Hands and objects** for these 29 studies. The other eight original [hand steps](hand.json) are in **Movement studies** and **First aid studies**. Pause before contact and move the timeline past the first change in the object. Use the side view to check a gap and the top view to check the two sides of a grip. For the 16 rows with a switch, change the condition at the same position. With Reduce Motion, use the three still positions.

The [hand model](../../../Luchina/Features/Visualizations/WorkingHand.swift) uses three segments for each finger. The thumb has a metacarpal and two phalanges. Each nail follows its last segment. A pinch uses two opposite surfaces. A handle sets the radius around which the fingers close. A change in the thickness of the cloth, the position of a cover or the angle of a handle shows how the load moves. The examples use fixed dimensions and prescribed motion. They do not calculate force, injury, temperature or time.

#### Grips and objects

| Guide and step | Study | Switch | Contact or change to inspect |
| --- | --- | --- | --- |
| assisted-evacuation/2 | A key in the palm | — | The key settles on the trusted helper’s palm before release. The owner points to supplies and an inactive device. |
| home-fire/2 | Back of the hand | Smoke only after opening | Check contact with the door, then the handle. The door stays closed with smoke outside. Compare this with a brief opening and closure when smoke appears behind it. |
| toilet-without-water/7 | Changing the liner | Partly full at day’s end | The tie closes before the inner bag clears the rim. A new liner seats inside the same support in both cases. |
| food-after-flood/7 | Record before peeling | — | For an intact all-metal factory can, both entries precede label removal. Cleaning alone does not complete the guide. |
| cook-without-power/7 | Before heating | — | Clean the lid before opening. The heat control stays off. |
| water-containers/10 | Taking water | Clean ladle if needed | Compare the stream from the rim with the clean ladle. Keep the fingers above the water in both examples. |
| infant-feeding/16 | Drops on the wrist | Reported too hot | Keep the nipple above the wrist. Both examples use the same drops. A reported hot result sets the bottle aside. |

#### Skin and dressings

| Guide and step | Study | Switch | Contact or change to inspect |
| --- | --- | --- | --- |
| allergic-reaction/5 | Sting at the surface | Cause out of reach | Compare the tip and the skin as the finger moves sideways. The other case has no removal path. No change in the reaction is shown. |
| animal-bite/1 | Cloth under the palm | — | Heavy bleeding only. Check the layer of clean cloth between the palm and the bite. The model does not show the bleeding stop. |
| animal-bite/4 | Bite or scratch | Small scratch | Without heavy bleeding, compare water and soap over the bite and a small scratch. The guide sets the wash time. |
| animal-bite/5 | Two separate pads | — | After washing, watch the drying pad lift before a separate clean dressing settles. No rubbing or final assessment is shown. |
| burns/6 | Free edges of the film | No film available | After a thermal burn has cooled, follow both free edges of the loose film. No loop forms below the arm. The other example has no film. |
| hygiene-without-water/10 | Wash and cover | — | Check that the wash with soap and clean water precedes the waterproof plaster. There is no exposure test or claim of healing. |
| poisoning/7 | Dry particles | — | The gloved hand clears the loose garment and the dry particles before the stream starts. Only the skin is shown. |
| burns/3 | Chemical burn | Eye exposure | Dry particles leave the skin before the flow starts. The eye example starts with water already flowing. |

#### Contact and clearance

| Guide and step | Study | Switch | Contact or change to inspect |
| --- | --- | --- | --- |
| eye-injury/3 | Clear of the eye | — | Check the gap to the eye and the fixed object at the closest position. The phone is a symbol only. |
| frostbite/5 | A loose ring | Remove a mitten | In a warm setting compare a loose ring with a mitten. Check that the supported hand stays still as each item clears the fingertips. |
| frostbite/7 | Two hands in turn | Water too hot | Check the first contact with the water. The hand with the amber cuff waits and stays out on the hot branch. Distant help and no risk of refreezing. |

#### Washing and drying

| Guide and step | Study | Switch | Contact or change to inspect |
| --- | --- | --- | --- |
| hygiene-without-water/1 | Before and after care | Before a meal | Scrub before and after care. In the food example the hands wash before the meal. The drinking supply stays sealed. |
| hygiene-without-water/2 | Between the fingers | — | Watch the back of each hand, finger gaps and nail edges before water runs. The guide timer is independent. |
| hygiene-without-water/4 | Gel on both hands | — | With no water, track the gel from one palm to the backs and tips. Watch the wet highlights fade on both hands. |
| hygiene-without-water/5 | Past the dispenser | Chemical contact | The hands pass the unused dispenser. Visible dirt and reported chemical contact both lead to soap and water. |
| tap-water-notice/6 | Permission to use the tap | All use prohibited | The tap stays closed until there is specific permission to wash. The prohibition keeps hands away for the entire sequence. |
| toilet-without-water/8 | After using the toilet | Without water | Compare the soap rinse with the waterless sequence. The wipe moves away before gel reaches the palm. |

#### Cleaning and laundry

| Guide and step | Study | Switch | Contact or change to inspect |
| --- | --- | --- | --- |
| flood-at-home/9 | After contact with floodwater | — | Follow the soap from the exposed wrist to both hands. The floodwater stays behind a partition. |
| after-flood/12 | After cleanup | Swelling near a wound | Check the gap between the used tools and the wash. The separate skin example stays marked. |
| child-dehydration/13 | Clothes and bedding | — | Track the stained sheet and shirt to their own wash. The clean stack does not move. |
| sewage-spill/13 | Work clothes | — | Follow the marked work shirt into the hot wash. The heat marks belong only to the laundry tub. |

#### Source checks for the hand studies

Check the complete step, its sources and the applicable region before the merge. The models show parts of actions. The video has a common playback time for comparison.

- **Objects.** Check the door contact against [Fire Kills](https://firekills.campaign.gov.uk/escape/). Check the closed can and the label against [FDA guidance for floods](https://www.fda.gov/food/buy-store-serve-safe-food/food-and-water-safety-during-power-outages-and-floods). Compare the drops with the [CDC example for infant formula](https://www.cdc.gov/infant-toddler-nutrition/formula-feeding/preparation-and-storage.html). The model cannot tell if a bottle is safe.
- **Skin and dressings.** Compare the examples with NHS guidance on [stings](https://www.nhs.uk/conditions/insect-bites-and-stings/), [bites](https://www.nhs.uk/conditions/animal-and-human-bites/), [burns](https://www.nhs.uk/conditions/burns-and-scalds/) and [chemical exposure](https://www.nhs.uk/conditions/acid-and-chemical-burns/). Review the complete response to a bite against [WHO guidance on rabies](https://www.who.int/news-room/fact-sheets/detail/rabies).
- **Clearance.** Compare the exposed object and the absence of a search with the [NHS child example](https://www.nhs.uk/baby/first-aid-and-safety/first-aid/how-to-resuscitate-a-child/). Check the fixed object against [NHS eye injury guidance](https://www.nhs.uk/conditions/eye-injuries/). Review the loose ring and the water check with the [NHS](https://www.nhs.uk/conditions/frostbite/) and [CDC](https://www.cdc.gov/winter-weather/prevention/preventing-frostbite.html) guidance on frostbite.
- **Washing.** Check the surfaces against CDC guidance on [soap](https://www.cdc.gov/clean-hands/about/index.html) and [gel](https://www.cdc.gov/clean-hands/about/hand-sanitizer.html). Check [water restrictions](https://www.cdc.gov/water-emergency/about/drinking-water-advisories-an-overview.html), [floodwater](https://www.cdc.gov/floods/safety/floodwater-after-a-disaster-or-emergency-safety.html) and [toilet use without water](https://doh.wa.gov/community-and-environment/wastewater-management/toilet-use-during-emergencies) separately.

### Verification

[StudySources.json](../../../Luchina/Resources/StudySources.json) ties each model to one bundled version, content code and step. A replacement from a package cannot activate a model. A withdrawal, missing source or content change hides it. The gallery and the guide use the same study sources. A regional replacement of a step omits its base model in the guide.

The geometry tests cover [adult and limb contacts](../../../LuchinaTests/AdultAidStudyTests.swift), [pose continuity during the turn](../../../LuchinaTests/RecoveryStudyTests.swift), [child supports](../../../LuchinaTests/ChildStudyTests.swift) and [infant supports and finger motion](../../../LuchinaTests/InfantStudyTests.swift). They check model geometry only.

For two people, check [the blows, the thrusts and the gaze of the helper](../../../LuchinaTests/ChokingStoryTests.swift), [the support under the head and the release of the cover](../../../LuchinaTests/SupportPairStudyTests.swift), [the seats, breathing and hand positions](../../../LuchinaTests/ObserverPairStudyTests.swift) and [foot contact during each step](../../../LuchinaTests/RoutePairStudyTests.swift). The [player test](../../../LuchinaUITests/VisualizationFlowTests.swift) checks that the comparison keeps the same position on the timeline.

For the 55 body studies, use these checks with the corresponding models.

| Models | Geometry tests |
| --- | --- |
| [Floor, shelter and movement](../../../Luchina/Features/Visualizations/GroundBodyStudies.swift) | [Limb lengths, support changes and clearance](../../../LuchinaTests/GroundBodyStudyTests.swift) |
| [Rest, chest sections and limited space](../../../Luchina/Features/Visualizations/RestBodyStudies.swift) | [Position of the pelvis, supports, rails and tray](../../../LuchinaTests/RestBodyStudyTests.swift) |
| [Observation](../../../Luchina/Features/Visualizations/ObservationBodyStudies.swift), [child](../../../Luchina/Features/Visualizations/ChildStudies.swift) and [infant](../../../Luchina/Features/Visualizations/InfantStudies.swift) | [Fixed head, arm heights and contact with the mat](../../../LuchinaTests/ObservationBodyStudyTests.swift) |
| [Clothing and care](../../../Luchina/Features/Visualizations/CareBodyStudies.swift) and [water contact](../../../Luchina/Features/Visualizations/RinseBodyStudies.swift) | [Feet, wrists, clothing and flow](../../../LuchinaTests/CareBodyStudyTests.swift) |

For the 29 hand studies, start with the [bone lengths, nail orientation, pinch gap and handle radius](../../../LuchinaTests/WorkingHandTests.swift). Then check each group.

| Models | Geometry tests |
| --- | --- |
| [Grips and objects](../../../Luchina/Features/Visualizations/ObjectHandStudies.swift) | [Transfer, release, rotation and liquid clearance](../../../LuchinaTests/ObjectHandStudyTests.swift) |
| [Skin and dressings](../../../Luchina/Features/Visualizations/WoundHandStudies.swift) | [Pressure, water contact, film and dressing edges](../../../LuchinaTests/WoundHandStudyTests.swift) |
| [Contact and clearance](../../../Luchina/Features/Visualizations/ProtectionHandStudies.swift) | [Lip, eye, ring and the second hand](../../../LuchinaTests/WorkingHandTests.swift) |
| [Washing, drying and laundry](../../../Luchina/Features/Visualizations/WashHandStudies.swift) | [Opposite palms, wrist, water, gel and separate loads](../../../LuchinaTests/WashHandStudyTests.swift) |

Run `python3 scripts/verify-guide-scenes.py` to check coverage and source links. [StudyTests](../../../LuchinaTests/StudyTests.swift) checks geometry at contact and between poses. Inspect each contact from two angles, including still positions with Reduce Motion. Check the age group, support, direction, timing and alternatives against the source. Record the [guide review](../../GUIDES.md#publication-check) and the review of the model. Apply the [medical review](../../SPECIFICATION.md#medical-content-review) where required.
