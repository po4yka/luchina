---
name: luchina-motion
description: Use when implementing or testing playback, scrubbing, replay, camera transitions and Reduce Motion in Luchina 3D scenes.
license: GPL-3.0-or-later
---

# Keep the user in control of motion

Trace time and state from the controls to the scene in
`Luchina/Features/Visualizations/`. Identify what should stay fixed when
the user pauses, changes the view or switches to another step.

1. Start at a useful still frame. Use elapsed time for playback. Compute
   each pose from absolute progress so a delayed frame or a backward seek
   reaches the same position as normal playback.
   Movement during a pause, such as the breath of a helper, takes a separate
   clock as an input. Do not change the playback position for it.
2. Test play, pause, seek in both directions, replay and the final frame.
   Change the view during playback. Verify that a camera change preserves
   progress and that resuming does not count the time spent on pause.
3. With Reduce Motion, offer the key positions directly. Switch the setting
   during playback and check that motion stops, also the movement in a pause. Give each gesture a control
   that VoiceOver can use. Announce meaningful states without reading each frame.
4. Stop updates when the scene closes, the app becomes inactive, or the
   source step changes or is withdrawn. Reopen it and check for duplicate
   updates, stale selections and automatic playback.
5. Keep the guide's clock, rhythm, speech and Next action independent of
   the animation. Seeking must never change a real deadline, advance a
   guide or count as completion of a rehearsal.

Test boundary positions and interruptions in Swift Testing. Inspect the same
sequence on a simulator and report any untested physical device behavior.
