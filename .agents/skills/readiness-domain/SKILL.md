---
name: readiness-domain
description: Use when changing supply units, people or pet consumption, expiry dates, medicine estimates, missing categories or the household minimum in Luchina.
license: GPL-3.0-or-later
---

# Check days of supply

Trace `Household.report(at:)` and `Stock.input` in `Luchina/Data/Household.swift`
through UniFFI to `readiness` in `Core/src/lib.rs`. Keep date and input mapping in
Swift and coverage arithmetic in Rust.

- Check water, food, medicine, cash and power. Require exactly one valid estimate
  per category for an overall minimum. Keep known rows when another row is missing.
  A duplicate is unknown. Zero stock with positive daily use is known zero.
- For ordinary supplies, divide the amount by total daily use for all people and
  pets and round down to whole days. Preserve integer thousandths and checked operations.
  With pets, a missing pet rate differs from an explicit zero.
- Use the household's whole days for medicine. Do not infer doses or consumption.
  Cap coverage by inclusive local calendar days. With enough stock, expiry today
  means one day and yesterday means zero. No expiry means no cap.

Test 0.3 units at 0.1 per day for one person (three days), then two people (one day).
Include zero people, zero total use, nonfinite values, excess precision, overflow,
a fractional medicine estimate and one missing category. Use fixed dates across midnight.
Add Rust cases beside the calculation and Swift mapping cases in `LuchinaTests/`.
Check the Russian display for zero, unknown, the minimum and its limiting category.
