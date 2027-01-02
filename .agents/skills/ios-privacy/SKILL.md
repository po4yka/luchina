---
name: ios-privacy
description: Use when reviewing what Luchina exposes in the app switcher, logs, permissions, network requests, speech, messages or screenshots. Use secure-local-storage for persistence and keys.
license: GPL-3.0-or-later
---

# Review data that leaves the screen

Trace each changed field from input to its destinations. Include hidden labels,
navigation state, previews, errors, diagnostics, clipboard, speech and system sheets.
Use distinct synthetic values so that an unintended disclosure is easy to identify.

1. Inspect the scene phase handling in `Luchina/App/LuchinaApp.swift`. Try an
   open editor, a sheet and a pending unlock. Check the inactive cover, background
   lock and return to the app. Check that a stale task cannot show the old plan.
2. Check each outbound path. The network check requires a user action and advance
   disclosure of the hosts. Updates from public sources require prior consent for each host.
   Keep household data out of the URL, headers and body.
   A saved check-in is local. Check the SMS draft, recipient choice and cancellation.
   Stop before transmission. Never use a real number in tests.
3. Check purpose strings, entitlements and any privacy manifest affected by the change.
   Compare generated settings with `project.yml`. Do not request unrelated access.
4. Report the field, destination, user action, reproduction and smallest correction.
   Redact the evidence. Separate code inspection from observed app switcher behavior.
