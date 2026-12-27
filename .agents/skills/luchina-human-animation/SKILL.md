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

Keep medical demonstrations internal until the review in `docs/SPECIFICATION.md`
and the scene review are complete. Record which poses and contacts were
inspected and which anatomical details remain unverified.
