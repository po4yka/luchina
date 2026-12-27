---
name: luchina-visual-review
description: Use when checking a Luchina 3D scene for visual errors, agreement with a guide or tool, accessibility, withdrawal or release eligibility.
license: GPL-3.0-or-later
---

# Review what the reader can infer

Identify the scene, source step or tool, build configuration and entry point.
Read `docs/GUIDES.md` and `Luchina/App/GuideLibrary.swift` for guide access.

1. Compare the text, spoken form and scene at the start, each contact and
   the end. Include intermediate frames and other camera angles. Check
   direction, side, order, conditions, units, warnings and apparent timing.
   List any claim that only the picture makes.
2. Apply `safety-critical-content` to consequential claims. Include geometry,
   motion, controls and translated labels in the review. A guide decision
   alone does not approve new movement. Keep unreviewed safety scenes in
   Debug only. Test that Beta, RC and Release cannot open them through
   lists, search, direct links or a launch argument.
3. Test missing, changed and withdrawn content. Verify that a stale scene
   cannot open and that an active withdrawn scene stops. A failed illustration
   must leave the approved text readable. A withdrawn guide stays hidden.
4. Check the locked and offline path with `emergency-ux`. Keep the call,
   timer, rhythm and step controls reachable. Do not make a call. Check
   all supported languages, region changes, large text, static positions
   and VoiceOver with `ios-accessibility`.

Report defects by severity with a frame, camera position, expected result,
observed result and source. Separate simulator evidence, physical device
checks, content review and the owner's decision.
