---
name: luchina-asset-optimization
description: Use when measuring or reducing the storage, memory, rendering time or energy cost of Luchina RealityKit scenes and their resources.
license: GPL-3.0-or-later
---

# Measure the cost of a scene

Select a scene and repeatable camera and playback sequence. Record build,
device, OS, power mode and appearance. Use the same conditions before and
after the change. Check the targets in `docs/ROADMAP.md` and the total
installation budget in `docs/SPECIFICATION.md`.

1. Measure first open and repeat open separately. Distinguish time to
   readable text, first frame and first usable interaction. Check startup
   with the scene closed and with no network.
2. Count entities, distinct meshes, materials and draw calls. For generated
   geometry, check allocations while dragging or seeking. Reuse unchanged
   resources. Update the transforms of moving parts without rebuilding the
   full scene each frame.
3. On an iPhone, use Instruments to compare frame time, peak memory, energy
   and heat during playback, pause and dismissal. Repeat open and close
   to detect retained resources. Check that idle scenes stop updating.
4. Compare the installed size and resource sizes separately. Keep shared
   geometry in one place. If detail is reduced, inspect silhouettes,
   selected parts and contact points at the closest supported view.
5. For new external assets, confirm provenance, license and redistribution
   terms. Keep authoring files outside the app target. Repeat the visual
   review if a change affects what the reader sees.

Report the measured difference and any loss of detail. Identify simulator
results separately. Leave device costs unknown until measured.
