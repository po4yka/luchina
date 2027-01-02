# Public sources

Luchina can get official messages and observations from public sources. The [specification](SPECIFICATION.md#public-sources) has the rules, and [ADR 0005](adr/0005-public-sources.md) has the reasons. This page is the source register and the contract for a new source.

## Source register

| Source | Owner | Request | Terms | Limits | Stored on the iPhone |
| --- | --- | --- | --- | --- | --- |
| `fmi-alerts`: weather warnings for Finland | Finnish Meteorological Institute | `https://alerts.fmi.fi/cap/feed/atom_en-GB.xml`, no key | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), named in the feed and in the [open data license](https://en.ilmatieteenlaitos.fi/open-data-licence) | The feed names no request limit. The app sends one request for each tap. The server answers 304 to an unchanged list. | Text, areas, times, identifiers and links. No map shapes. |

The samples were recorded on 2 January 2027. One list had about 1 MB, or 350 KB compressed. Each message has Finnish, Swedish and English text. The messages have no signature, so the secure connection to the host is the only evidence of the publisher.

The app has no source for Georgia, because no public feed of the Common Alerting Protocol (CAP) is confirmed there. The screen says that other countries have no source.

## Official warnings

Open Now → Tools → Official warnings. The screen also opens when the plan is locked.

- Before the first request, the screen names the publisher, the country and the host, and says what they can see. **Allow and update** gives consent and sends the first request. Each later request needs a tap on **Update now**.
- **Turn off requests** stops a request that runs and blocks all later ones. The saved warnings stay until the user deletes them.
- The list shows the last successful update, the time of the published list, and the warnings in effect, later, and ended or cancelled.
- A warning shows the text of the publisher, the severity, the area, the period of validity, the time of publication, links to the publisher and the original, and a matching guide.
- The text is in the interface language if the publisher has it. Otherwise it is in English.
- The screen always says that no warning does not mean that there is no danger.

There are no automatic updates, notifications or maps.

### Rules for messages

[The core](../Core/src/alerts.rs) reads the feed and applies these rules:

- It reads only an Atom feed with embedded CAP 1.2 messages. The limits are 24 MB, 1,000 messages and 32 levels. It refuses document type declarations, so there are no external or custom entities.
- It counts a message without a valid status, time, period, severity or event as damaged, and it keeps the others. The screen shows the number. It ignores tests, exercises and messages that are not public.
- An `Update` hides the messages that it refers to. A `Cancel` marks them as cancelled. Both work only for the same sender and only if they are not older than the message. The order of arrival has no effect. A `Cancel` also works if its details or the time in its reference are damaged.
- A message with a known identifier replaces the saved one only if it is not older.
- An older list does not replace the state of a newer one. A saved time more than one hour in the future does not count, so a wrong date cannot block later lists.
- A saved warning that is missing from the newest list stays until its end, with a note. The publisher can have removed it, but the list does not say why.
- `expires` ends a warning. The screen checks the time every 30 seconds. A message with several periods is in effect only during one of them.
- The app removes a message 7 days after its end, but not while the newest list has it. It keeps an `Update` or a `Cancel` at least as long as each saved message that it refers to, so a cancelled or replaced warning cannot look current again.

No real `Cancel` message was seen. The file `synthetic-cancel.xml` in the test fixtures is synthetic. The file `fmi-alerts.xml` is a recorded list with shortened map shapes.

## Contract for a new source

[PublicSources.swift](../Luchina/Data/PublicSources.swift) does not depend on a publisher or a format. It is the only way to send a request to a public source.

| Type | Task |
| --- | --- |
| `PublicSource` | Identifier, publisher, region, one request address, page, license, domains that links can open, and the size limit. |
| `SourceConsents` | Saves one consent for each source with the publisher and the host. If one of them changes, the consent is not valid and the app must ask again. |
| `SourceClient` | Sends one GET request and returns a new `SourceCopy`. |
| `SourceStore` | Keeps the saved copy, the state of an update and the last error for one source. It gives consent, updates, stops and deletes. A source supplies only its `PublicSource` and its `read` function. |
| `SourceCopy` | The value, the validators (`ETag` and `Last-Modified`) and the time of the last successful update. |

`SourceClient.update` does these checks for each source:

- It throws `noConsent` before it opens a connection, and it checks the consent again before it returns the data.
- It sends no cookies, credentials, app name or interface language, and it uses no system cache.
- It follows a redirect only to the same scheme, host and port.
- It sends the saved validators. An answer with code 304 keeps the value and changes only the update time.
- It stops at the size limit, also when the server does not send a length.
- The `read` closure gets the data and the old value, off the main thread. An error there keeps the old copy.

`SourceStore` writes the complete `SourceCopy` in one atomic step to a folder with the identifier of the source. In this way, the validators can never be newer than the data, and a failed update changes nothing. The files have complete file protection, are outside the private plan and are not in backups. See [OfficialAlerts](../Luchina/Data/OfficialAlerts.swift) for an example.

A source has one request address. A feed that only links to separate messages needs an extension of `SourceClient`.

To add a source:

1. Check the owner, the terms, the limits and the permitted storage. Add a row to the register.
2. Use one `PublicSource` for each host. A second host needs its own consent.
3. Put the parser and the rules in Rust, with size limits and recorded samples. Make a `SourceStore` with a function that reads the data. CAP in an Atom feed can use `OfficialAlerts.read`.
4. Show the consent with the publisher and the host before the first request. Show the attribution.
5. Update [Security and privacy](SECURITY.md#what-can-leave-the-phone).
