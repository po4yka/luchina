---
name: luchina-human-animation
description: Use when creating or testing a Luchina hand, articulated body or two-person animation. Use safety-critical-content for medical instructions.
license: GPL-3.0-or-later
---

# Check an articulated model

Locate the related scene in `Luchina/Features/Visualizations/`. Identify the
person, side of the body, supporting surface, fixed points and moving joints.
Keep a pose study separate from advice on first aid.

1. Define each joint in its parent's frame. Rotate the limb about the joint.
   Keep segment lengths fixed as the pose changes. Check the thumb side and
   finger order on both hands. Do not mirror an action that specifies a side.
2. For two people, give each a separate root. Define the contact point in
   one shared coordinate system. Compare both surfaces at approach, contact
   and release, including intermediate frames reached by seeking backward.
3. Check front, side and overhead views for gaps, penetration, sliding feet,
   inverted joints and contact hidden by the camera. Test the relevant
   distances and segment lengths with a tolerance in the scene's units.
4. Use a distinct, verified model for each required age group. Scaling an
   adult does not establish a child's proportions. Describe schematic body
   parts as such. Do not infer force, treatment, rate or depth from motion.

## Draw a person with the people kit

Use `ScenePerson` for each person in a scene, and not balls and tubes. The kit is in `PeopleKit.swift`. Examples: `riseToSeat` (older adult), `exitRehearsal` (walk), `iceLip` (water and crawl), `warmConversation` (seats and warm clothes), `bleedContact` (arms only) and `trailReply` (small figures).

```swift
var person = ScenePerson(.second, .sit(0.44, lean: 0.1), at: [0, 0.09, 0], yaw: 0.5, shirt: .teal, gear: [.jacket: .sage])
person.touch(.right, cup, fingers: [0, 0, 1], palm: [-1, 0, 0])
self.person(person, floor: 0.09)
```

- **Units.** Poses are in metres of a 1.70 m adult. Goals of `touch` and `grip` and the result are in scene units. `roomScale` (1.37) fits the furniture of the old figures. For a figure that `trailWalker` drew with height `h`, use `0.6 * h`. The `_L` side is on +x when the person faces +z.
- **Looks.** `.second`, `.helper` and `.older` are adults for everyday scenes. `.child` and `.infant` have their own proportions and no gear. Give their look to the pose, for example `.stand(for: .child)`, `.sit(0.3, for: .child)`, `hang(for:)` and `restHands(for:)`. The other poses and `PersonWalk` fit adults only. The life vest keeps its own colors: `gear: [.lifeVest: nil]`. Separate people by look, shirt and place. Keep the light skin.
- **Poses.** Start with `.stand`, `.sit`, `.kneel`, `.allFours` or `.stretched` (lie, float, swim). Then set `head`, `gaze`, `expression`, `tuck` and the hands. `cup` puts a hand beside the mouth.
- **Movement.** `PersonMove` joins key poses. A hand or foot with an equal goal in two frames stays in place, and a moving foot stays above the floor. Use the same place and yaw for planted feet, or copy the foot from the other frame. Add a frame if a hand or foot passes through the body. `PersonWalk` gives steps with planted feet.
- **Arms only.** Use `.arms` for the hurt person and `.helperArms` for the helper. Set `sides` to one side, place the hand with `touch`, and then call `forearm(side, from:)`. An arm without `shirt` is bare. Use one person for each arm. Scale 2.3 fits the old close views.
- **Constant people.** Draw the same people in the same order at all times. Hide a person with `group(visible:)`. `placed` and `rotated` move parts only, so calculate the place of a person yourself.
- **Props in a hand.** Calculate the place from `pose.right.wrist`, `fingers` and `palm`, as `trailReply` does.

Check the scene with `scripts/render-scenes/` from the overview, the side and the top at the start, the middle, the end and between key poses. Run its `skin` command and `test.sh`. See [Scenes on a Mac](../../../docs/TESTING.md#scenes-on-a-mac). Add the scene to `pilots` in `PeopleKitTests.swift` for joint limits. Remove the scene from tests of the old tubes. Remove an old helper when no scene uses it.

Keep medical demonstrations internal until the review in `docs/SPECIFICATION.md`
and the scene review are complete. Record which poses and contacts were
inspected and which anatomical details remain unverified.
