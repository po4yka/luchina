---
name: ios-ui-stress-test
description: Use when reproducing clipped Russian text, stale sheets, duplicate actions, keyboard problems or rapid lifecycle changes in Luchina. Use ios-accessibility for assistive technologies.
license: GPL-3.0-or-later
---

# Exercise an iPhone flow under stress

Start with one reproducible path on a dedicated simulator. Record its runtime,
screen size, text size and initial state. Use synthetic data. Choose the relevant rows.

| Change | Exercise | Expected result |
| --- | --- | --- |
| Layout | Use long Russian labels, a long meeting point name and large text on a narrow screen | Values wrap and the primary action stays reachable |
| Input | Edit a decimal with a comma, clear it, then dismiss the keyboard | No silent conversion of missing input to zero |
| Reentry | Tap save twice or close and reopen an editor | No duplicate record or stale draft after cancellation |
| Lifecycle | Background during unlock, editing or a pending check | The locked screen contains no plan data and late results do not restore it |
| Failure | Cancel authentication or simulate a failed save | The previous plan survives and retry remains possible |

For a timing failure, record the shortest sequence and compare the stored and visible
state after reopening. Wait for a visible condition, not a fixed delay.
Use axe only on the selected simulator. Keep redacted evidence outside Git.
Restore settings, then repeat the failing sequence after the fix.
