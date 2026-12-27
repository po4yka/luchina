---
name: luchina-environments
description: Use when constructing Luchina 3D rooms, buildings, terrain, landmarks or schematic meeting points. Use offline-first for live map and location behavior.
license: GPL-3.0-or-later
---

# Make spatial relations clear

Start with the source action and the nearest environment in
`Luchina/Features/Visualizations/`. Choose a fixed origin, ground plane,
vertical axis and scale. Record any deliberate change of scale in the example.

1. Keep landmarks and ground positions fixed when changing the camera.
   For height measurement, compare the two lines of sight with the long
   edge of the phone in `Luchina/Features/Tools/MeasureView.swift`.
2. In a building, group the roof, walls and floors by what the reader needs
   to see. Reveal the interior without moving the furniture or people.
   Make the boundary of a removed wall distinguishable from a real opening.
3. Use fictional places and positions for public examples. Identify the main
   and alternate points by shape or label as well as color. Do not read
   saved family coordinates, imply a safe route or forecast how hazards move.
4. Check overhead and oblique views at the start, during the transition and
   at the end. Confirm that paths stay on the intended surface and that
   a change of floor or view keeps the selected landmark identifiable.

Test the example offline with a locked plan and without location permission.
Record which distances are illustrative and which come from the app's calculations.
