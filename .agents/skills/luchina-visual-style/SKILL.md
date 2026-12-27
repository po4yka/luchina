---
name: luchina-visual-style
description: Use when choosing geometry, materials, light, focus or camera framing for Luchina 3D illustrations. Use luchina-motion for playback.
license: GPL-3.0-or-later
---

# Show the action in one frame

Read `DESIGN.md` and compare a similar scene in `Luchina/Features/Visualizations/`.
Identify the part the reader must see before moving the camera.

1. Place the model in a three-quarter view. Give it a clear silhouette and a
   visible support surface. For alignment, add a side or top view that shows
   the relation between the parts without perspective distortion.
2. Use the shared neutral colors in `SceneTint`. A small bevel and soft light should make
   adjacent faces distinct. Keep the brightest amber detail on the current
   action. Pair it with an outline, a position change or a label. Preserve the
   app's status colors and keep Liquid Glass on system controls.
3. Frame the full range of movement, including the open or separated state.
   Check the initial view, the largest extent and the closest permitted zoom.
   Rotate past the contact point and check for hidden parts and surface flicker.
4. Compare the same frames in light and dark appearances on a narrow iPhone.
   Check increased contrast and reduced transparency. Keep labels in SwiftUI
   so text can grow without moving the target off the screen.

Report the frame, view and appearance for any lost detail. Include the same
view before and after a visual correction.
