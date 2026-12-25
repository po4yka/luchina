---
name: emergency-ux
description: Use when changing the urgent action, locked emergency flow, card navigation, speech controls or family check-in flow. Use safety-critical-content for factual instructions.
license: GPL-3.0-or-later
---

# Check the urgent path

Start at a cold launch with the family plan locked. Cancel authentication.
Find the urgent action in `Luchina/App/LuchinaApp.swift` and follow it through
the affected screen in `Luchina/Features/`. Repeat offline and with a plan open.

- Count actions until the first useful instruction. Keep urgent cards and the
  manual network check available without entering household information.
- Put the immediate action before background detail. Keep text usable if speech
  is unavailable. Check stop, dismissal and background behavior during speech.
- Distinguish saving a local status from drafting a message. Check the draft,
  cancellation and the unavailable composer state. Do not claim delivery.
- Inspect the emergency call target in source. Stop before invoking the system
  call or sending a message. Never test with emergency services or real recipients.
- Recheck with large Russian text and VoiceOver. Keep the return path visible.
  Verify that the locked flow reveals no household fields.

Report any step that delays access, exposes private data or implies an action
that did not occur. Include the starting state and the observed path.
