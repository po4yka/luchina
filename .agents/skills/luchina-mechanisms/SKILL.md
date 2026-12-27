---
name: luchina-mechanisms
description: Use when modeling a Luchina device, a cutaway, a part that moves or separates, or items that enter and leave a container.
license: GPL-3.0-or-later
---

# Show how parts fit

Inspect the matching example in `Luchina/Features/Visualizations/`. Identify
the fixed housing, each moving part and the visible result of its motion.

1. Define the axis, pivot and travel limits of each part relative to its
   parent. Move attached parts together. For a flashlight, keep the lens
   centered on the housing as the parts separate.
2. Separate a view of internal parts from an operating sequence. If an
   action depends on the equipment model, verify that model and its manual
   before showing a procedure. Avoid implying a safe way to dismantle it.
3. For a container, trace each item's path through the opening. For a
   cutaway, keep the outer contour visible and show which part was hidden.
   For flowing material, check inlet, direction and outlet. An illustration
   of a filter cannot establish water quality.
4. Compare the assembled and separated positions from two directions.
   Check alignment, clearance and selection of the exposed details. Seek
   backward and replay. Verify the original fit at the start.

Keep operations on the model independent of real hardware. A virtual light
switch must never turn on the iPhone torch.
