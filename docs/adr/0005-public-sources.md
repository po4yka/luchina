# ADR 0005. Separate updates from public sources from the network check

**Accepted.** This record covers the rules for external alerts, news, measurements and observations. The first feature is [official warnings](../PUBLIC_SOURCES.md).

## Context

Until now, the app sent a request only after a tap. This rule came from the network check. That check contacts sites that can show an interest in a country, so a request without a tap can put a person at risk.

The planned Situation Monitor has a different purpose. During an outage, a connection can return for a few minutes. An update that waits for a tap can miss that time. But an automatic request also shows the IP address, the time and the selected source to the host and the network.

## Decisions

- Keep the network check manual. Its hosts, results and rules do not change.
- Treat updates from public sources as a separate type of request. Permit automatic updates only after the user turns them on, and use a separate switch for the background. The [specification](../SPECIFICATION.md#public-sources) has the rules.
- Ask for consent per host. A later app version or source list cannot add a host without a new question.
- Get data for a complete country or region and filter it on the iPhone. A request for the exact area would show the position of the user.
- Start without a Luchina server. The app contacts the sources directly. An aggregator could reduce traffic and send push messages, but it would also see its users and would need operation. It needs a new decision of the owner and can never be a condition for the app to work.
- Keep the parser, the removal of duplicates and the alert rules in Rust. Keep transport and background tasks in Swift.
- Keep external messages separate from signed [bulletins](../SHARING.md#bulletins). The Luchina signature shows the Luchina publisher. It cannot confirm a message of another organization.
- Keep the limits on generated text. An invented statement about an emergency can cause more harm than a missing summary.

- Read Atom and CAP with a small parser in [Rust](../../Core/src/alerts/xml.rs) and add no dependency. It reads only elements, attributes, text, comments and the standard entities, and it refuses document type declarations. Property tests give it damaged input. Foundation's `XMLParser` would put the parser of untrusted data outside the Rust core and its tests.
- Save a message after its end for 7 days, and save an `Update` or `Cancel` at least as long as the messages that it refers to. Without it, the original would look current again.
- Keep a warning that is missing from a newer list until its end, and say that it is missing. A feed without a message is not a cancellation.
- Count damaged messages and show the number. To refuse the complete list would hide the valid warnings, and to say nothing would look like no danger.

## Rejected alternatives

- **Only manual updates.** They are the simplest and most private choice, and they stay the default. But they can miss a short connection.
- **Automatic updates on by default.** The app would contact hosts that the user did not see.
- **Automatic network checks.** They would send requests to sensitive hosts, and their result cannot show the cause of an outage.

## Consequences

Tests must show that no request starts before consent, after the user turns updates off or to a host without consent. Tests must also show that startup, Urgent and the plan work while an update waits or fails. Test a damaged, late, repeated, changed, expired and cancelled message.

iOS does not guarantee the time of background work, so the interface must show the age of the data. Update [Security and privacy](../SECURITY.md#what-can-leave-the-phone) in the same pull request as the first source.
