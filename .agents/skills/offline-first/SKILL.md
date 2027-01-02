---
name: offline-first
description: Use when changing startup, offline cards, meeting points, manual connectivity checks or network diagnosis. Use readiness-domain for supply estimates.
license: GPL-3.0-or-later
---

# Verify offline behavior

Trace the feature from a cold start with no connection and no cached response.
Check both locked and unlocked states. Keep card text and local calculations
available without authentication services, web content or a download.
Treat meeting points as a local diagram. Do not imply live routing.

For network changes, read `Luchina/Features/NetworkView.swift` and
`Core/src/lib.rs` together.

1. Record which user action starts the check. Opening the screen must send no probe.
   Verify the disclosure, the two HTTPS HEAD requests, time limits and redirect refusal.
   Use controlled responses in tests. Do not contact production hosts to reproduce failure.
2. Keep observations separate. Path status is not proof of site reachability.
   Preserve unknown results through UniFFI. Call availability comes from the user.
3. Test both sites reachable, either site alone, and both sites unavailable with
   calls reported available, unavailable and unknown. Include a missing observation,
   cancellation and a second run. No result should claim a cause for a failed probe.
4. Verify that leaving the screen cancels work and a late response cannot replace
   a newer result. Check that the local plan remains usable during a timeout.

These steps cover the network check. For updates from public sources, apply the rules in
`docs/SPECIFICATION.md#public-sources`. Verify that no request starts before consent or
after the user turns updates off, and that saved data opens offline with its time.

Report the paths exercised offline, how traffic was observed, and which results
came from controlled responses. A passing diagnosis test alone cannot show zero traffic.
