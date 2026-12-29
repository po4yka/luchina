---
name: luchina-scene-authoring
description: Use when adding a Luchina RealityKit scene or connecting a scene to an offline tool, tip or guide step. Use luchina-visual-review to check release eligibility.
license: GPL-3.0-or-later
---

# Build a scene from an action

1. Read the source step in `Luchina/Resources/Guides/` or the tool in
   `Luchina/Features/Tools/`. Write down what moves, what stays fixed and
   how the reader can tell that the action is complete. Separate teaching
   examples from live observations and calculations in `Core/src/`.
2. Find the closest `VisualScene` in `Luchina/Features/Visualizations/`.
   Reuse the tools in `SceneDrawing` and the palette in `SceneTint`.
   Give the scene a stable identifier. Use the shared playback controls.
   Model the start, contact or change, and end as reproducible positions.
   Make the same positions available after a seek or replay.
3. Use a virtual camera and local resources. Opening the example must not
   start a sensor, request access, contact a server or read the household plan.
   Load the scene only when needed. Keep the original text available if it fails.
4. Use the language rules in `docs/LOCALIZATION.md`. Separate control labels
   from guide text. Keep text out of textures. Check all interface languages,
   explicit guide languages and a change of region with the same language.
5. Extend `VisualizationTests` for scene lookup, key positions and access.
   For a guide, match its exact version and content before linking a step.
   Never use the step index alone. The scene is visible in the release
   as soon as it merges, so finish its review before the merge.

Follow `AGENTS.md` for project generation and testing. Identify the source,
entry point and verified interactions in the handoff.
