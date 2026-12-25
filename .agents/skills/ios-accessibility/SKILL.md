---
name: ios-accessibility
description: Use when checking VoiceOver, Dynamic Type, contrast, motion or accessible controls in a Luchina screen. Use ios-ui-stress-test for rapid interactions and state changes.
license: GPL-3.0-or-later
---

# Check accessible use

Pick a task and a success condition, such as opening an emergency card while locked.
Use synthetic data. Record the initial simulator settings and restore changes after the check.

- Navigate in Russian from the first focus target to completion. Verify the order,
  control traits, names and values. After a sheet closes, check where focus returns.
  A tree from axe shows exposed elements. Verify speech and gestures separately with VoiceOver.
- Compare the largest accessibility text size with the default size on a narrow iPhone.
  Check multiline buttons, units, dates, list rows, sheet actions and scrolling above the keyboard.
  Keep actions reachable and give icon buttons an accessible name and a sufficient hit area.
- Check increased contrast, reduced transparency and reduced motion. Make status clear
  without color, motion or an icon alone. Distinguish zero days from unknown coverage.
- With the session locked, inspect labels and values for private data. Verify that
  emergency actions remain reachable without authentication.

For each issue, give the screen, setting, steps, expected result and observed result.
State which checks used the accessibility tree, VoiceOver or visual inspection.
