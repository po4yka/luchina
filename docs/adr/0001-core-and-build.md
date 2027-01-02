# ADR 0001. Keep offline decisions reproducible across the core and build tools

**Accepted.** This record preserves the reasons for the current rules. The linked specifications
and tests contain the limits and examples. A change to a limit needs new evidence.

## Context

The app can have incomplete readings, stale packages, hostile input and no connection.
Swift knows about the device and the current session. The Rust core must be testable
without either. Package builders run on another machine and must produce files that the
same version of the app can read.

## Decisions

### Search and answers

- Keep the [index](../SEARCH.md) in memory. A search can include the private plan.
  Use common Latin keys across scripts, but keep spelling, accent, position and language
  where folding loses meaning. For example, German “Vater” and English “water” share a key.
  A stop word in another language can be a subject in the selected language. Order spelling
  replacements from long to short. Retain internal punctuation and invisible separators
  only as the language rules require. Exact digits must survive.
- A partial last word is useful during typing. A complete report needs stronger evidence.
  Require more letters for a changed ending plus an error, limit work on long words and
  give a compound suffix less weight than the complete word. Join split titles before
  matching their parts. A person or a common object can narrow a subject. Alone it can
  select a wrong guide. Prefer exact subjects, then the general emergency card when
  several emergencies remain possible. Keep infant and child guides distinct.
- Keep the state columns in the same order in each language. Use the original word
  distances for paired signs and negation. Preparations, prices and fiction can cancel
  weak matches. They must not erase a strong danger signal. Use exact exceptions for
  collisions such as donations and blood pressure. A false positive can also stop translation.
- Describe a danger as parts that can stand in any order, not as complete sentences. One word
  must not fill two parts. Compare written letters, because the Latin keys make «съел» and «сел»,
  or "lie" and "lye", equal. Use the keys only for Russian in Latin letters. Permit one free word
  inside a term, but not a negation. Put an injured person before an animal and the nearest danger
  first. Leave absent breathing to the resuscitation rules. Keep the texts of
  [the tests](../../Core/src/danger.rs) different from the question sets. Otherwise a rule can
  know only one sentence. An empty term would match every text.
  A short prefix can match an unrelated word. For example, the Russian prefix for a forest also
  matches the word for stairs. Write the forms of a short word instead. A word that blocks a rule
  must name the harmless situation: "phone" alone also blocks a call for help without a signal.
- Combine ordinary search with weighted groups of three to five letters and the nearest
  example phrases. Normalize sums in a stable order because map iteration varies.
  Keep ordinary questions as negative examples outside the guide profiles. Otherwise
  every unrelated question has a nearest guide. Weight close neighbors together.
  Calibrate semantic similarity separately. It can add a danger signal but cannot remove one.
  [Answers](../ANSWERS.md) records the question sets and the limits of these checks.
- Treat a book as untrusted. Exclude hidden elements and scripts, respect optional end tags,
  bound reference scans and preserve superscripts, signs and fractions. Keep headings,
  introductory clauses, list ancestry, negation and following conditions with the text.
  If the condition is too long, omit dependent passages. An abbreviation must not split
  a sentence. An incomplete list must not lose its warning.
- Evidence must include the requested names and numbers. Missing words get high weight.
  A title alone or a single rare match can name a subject without answering the question.
  A generated statement must select complete original sentences with their limitations.
  Use the source and interface languages for denials, or all languages for an unknown
  source. Check instructions to models across languages. The health filter also checks
  spelling variants and adjacent quantities and units. The initial false-positive list
  came from comparisons with 19,000 words in nine languages.

### Estimates and observations

- Use exact thousandths for supplies and keep fractions until all lots are applied.
  Each lot fills only demand up to its expiry. Only the household supplies medicine coverage.
  A missing quantity is unknown. Keep a measured zero. Round usable days down, recharge
  days up and range endpoints outwards. Remove binary rounding error at conversion boundaries.
- [Water](../WATER.md) records the treatment tables. Keep the separate metric and US rows,
  do not interpolate unsupported concentrations and use the longest applicable time when
  altitude is uncertain. Keep hygiene and toilet stocks separate. Only the latter can use
  non-clean water. The hygiene inputs follow WHO Technical Note 9 and Sphere 2018.
- For [collection and containers](../CALCULATORS.md), use projected roof area and distinguish
  the lossless bound from typical efficiency. A tank on its side has a nonlinear fill curve.
  Use inside dimensions and actual water depth. Evaluate both errors for a tapered bucket.
  Approximate a bath between an ellipse and a rectangle with a one-centimeter allowance.
  Keep the single-person consumption comparison separate from the household estimate.
- Pack loads use integer micrograms to include pounds exactly. Round loads up and limits down.
  Keep fixed items in place. Never move weight to an incomplete load or unknown limit.
  Move the smallest sufficient item or the largest one that fits, at most once per item.
  Each move reduces total excess. The child limit follows the AAP and the adult limit uses
  the low end of the Scouting America range.
- [Fuel and power](../POWER.md) estimates use the same canister for both weights. Ten scale
  steps bound the difference error from two readings. Wind, cold and snow affect the upper
  estimate. Heating uses the US degree-day base of 65 °F. Warmer weather cannot increase
  the promised days. For driving, keep the reserve, include idling and use loss of distance
  per gallon in slow traffic. The conversion uses the NIST SP 811 factor.
- The iPhone rounds charge in five-point steps. End a sample at a charge, a restart,
  a clock discontinuity or a long gap. A day estimate needs a longer measurement.
  A battery label refers to cell voltage. Allow for delivery losses. For a power station
  reserve a fraction of full capacity and allow simultaneous starts. Average hours cannot
  predict a shutdown time. The [fridge review](../fridge-review.json)
  covers the closed-door limits. A deadline in seconds cannot establish food safety.
  Treat less than half full as unknown and use the shorter freezer limit for an
  unknown fill. A future start time cannot produce an estimate.
- Solar estimates use FAO 56 equations 21–25 and 35 for the middle of the month, with
  limited validity above 55 degrees. Use a flat unshaded panel, PVWatts losses and a
  separate local margin. A zero overcast yield has no finite slow recharge time.
  For temperature, keep the Canadian and US scales and their published rounding.
  Retain the local hot-air cutoff and the lower regional band limits. Pressure compares
  observed endpoints only. Two elevation angles cancel eye height, but near-vertical
  angles amplify errors. Signal timing uses ITU-R M.1677-1 and a final word gap.
- [Connectivity](../CONNECTIVITY.md) reports observations. An absent timing stage is
  inconclusive. A redirect is itself a response. One site cannot diagnose a connection.
  Discard future reports when computing age and keep calls and SMS as manual observations.

### Time and the native boundary

- Use UTC seconds with local day bounds supplied by Swift. Allow 23- and 25-hour days,
  repeated events, polar periods and daylight past midnight. Use the slow walking
  estimate and round departure down to five minutes. The faster ascent rule comes
  from Mountaineering Scotland. The slower ascent and descent rules come from the
  New Zealand Mountain Safety Council. The reduced level pace is a project margin.
  Split breaks on the return path and keep missing elevation distinct from a flat path.
- In the [Astronomy Engine binding](../../Core/src/sky/engine.rs), match the size, field
  offsets and enum values of the arm64 C header at 2.1.19. The safe declarations take
  values or an exclusive reference to time. No pointer escapes. Validate the observer
  in Rust. Keep global mutations and process termination outside this interface.
  Exclude Pluto, star bodies, DefineStar, Constellation, SetDeltaTFunction, Reset and
  VectorObserver. Recheck these conditions and the ABI on every update.
- The catalog uses Wikidata J2000 coordinates and Hipparcos proper motion.
  Apply motion along the local east and north axes before rotation. This avoids
  division by the cosine of declination near a pole. Use true north and refracted altitude.
  Avoid objects too high for a stable bearing or too low for visibility. Polaris needs
  less twilight than brighter stars. Exclude thin crescents in daylight. Limit dates
  to 1900–2100. For the verification data, keep the US Naval Observatory API 4.0.1
  results from 26 December 2026 and the JPL Horizons planet samples independent.
  Allow for minute rounding, parallax and refraction. Compare angular distance near
  the zenith. See [sources and selection](../DEPENDENCIES.md).

### Exchange, local models and packages

- [Exchange](../SHARING.md) uses consecutive counters per ordered device pair. Preserve
  withdrawn positions and bound gaps and logical clocks. Sign canonical bytes. Store a
  new event and its receipt state together. Merge receipts monotonically. Neither a
  successful send nor carrier storage proves receipt. Ask the user to resolve ancestry
  beyond the retained history. UniFFI generates Codable types for persisted receipt state.
- Check peer trust before answering. Bind the purpose to the handshake because file
  transfer and exchange share peer keys. Keep payloads out of handshakes and end a failed
  connection. Bound QR frame counts before allocation. Upper case keeps frames compact.
  Reset the decoder on a new transfer because a complete decoder ignores subsequent frames.
- Allow one carrier only. Protect the visible header with the seal. Pad content to powers
  of two from 1 to 64 KiB, round expiry to hours and allow clock skew. Keep delivered IDs
  for replay handling. Only the recipient can return opening proof.
- [Speech](../SPEECH.md) uses a mono 16 kHz recording and a bounded thread count. Open
  the model for one blocking call off the main thread. Convert decoder panics on damaged
  packages to errors. Respect word spacing and normalize Georgian sentence capitals.
- [Local models](../MODELS.md) and [routes](../MAPS.md) use pinned binaries to avoid
  large upstream histories. Omit ModelSync. In the local LiteRT-LM patch, finish a failed
  stream but retain its context until the last callback, including a final parse failure.
  Keep MLX separate for Mac tests because it cannot run on the simulator. Bound caches,
  handle library errors, suppress reasoning output and use deterministic selection.
  Read only the text configuration of multimodal weights. Use explicit registration
  to avoid macro approval on each build. Give Valhalla no network client. Free the
  returned JSON buffer, including an error result.
- [Package builders](../PACKAGES.md) must match reader limits, schema IDs and the
  left-traffic list. Check tile compatibility against Valhalla 3.9.2 before changing
  the builder. Keep model licenses and minimum app versions with each package.
  Preserve stable names for resumable downloads. Create keys exclusively and ignore
  Apple metadata sidecars. A partial catalog check needs only the selected files.
- For [books](../BOOKS.md), accept only the known validation faults of the exact file.
  Keep source availability and redistribution rights with the package. Keep only libzim
  headers to avoid hiding system headers. Synthetic book fixtures include misleading
  model instructions and a title-only manual. Build the manual and answer fixtures
  against the arm64 simulator archive with CoreFoundation. The original book fixture
  uses the macOS archive. The optional manual argument `text` adds a text index.

### Builders and verification

- Group nearby street names on a fixed-width grid. Latitude-dependent widths can shift
  cells sideways. Weight town distance by settlement size, reuse translated names and
  store positions together for distance calculations. A building center is approximate.
  A hospital point without a name can be a first-aid post. Bound packed tiles and process
  country data in chunks. Use the app's metadata rules for each archive format.
- For satellite mosaics, use medians to reject clouds, field boundaries and ships.
  The seam threshold separates the observed 1.46 and 1.51 bounds in 135 mosaics.
  Account for crossing lines and one-pixel resampling. Prefer matching edges over a
  uniform correction. Use a separate dataset per thread, and keep only 16 mosaics open in
  each thread. All 278 mosaics in 16 threads used more than 25 GB of memory. Do not check
  a complete mosaic on the server again; one check takes 10 seconds. Initialize files before SQLite
  opens them on exFAT. Budget disk for the PMTiles copy and expose only verified files.
  Reuse relay connections and abort an incomplete response if the source version changes.
- The [body builder](../../scripts/build-bodies.py) shares a skeleton per figure.
  Scale the infant's head and trunk separately. Preserve contact landmarks when changing
  the face or cloth. Keep breastbone and shoulder cloth close to the body. Remove skin
  below permanent clothing and keep it below removable shirts. Avoid interpolating
  across incompatible four-bone sets. Keep normals flat across texture islands, mirror
  hand textures, smooth the toe surface and vary folds with the pose. Keep the app's
  skin and hair tint ratios. Use restrained expressions and soften shadows near the eyes.
- Check guide file hashes separately from interface text. Keep the original language set
  stable and review additional translations independently. Match vendors and exemptions
  to the app. A withdrawn link may remove a button but cannot leave an instruction that
  depends on it. A replacement scene must cover the same step and model or a reviewed
  mapping. Check every study when steps merge. Keep country choice independent of
  geocoding, translated text and satellite service eligibility.
- Keep [CI](../TESTING.md) pinned by commit. At adoption checkout was v7.0.1, cache
  v6.1.0 and upload-artifact v7.0.2. Use the first merge parent for pull requests and
  the previous tip for pushes. Keep the required result independent of matrix names
  and draft skips. Isolate Cargo output per checkout. Build for a generic arm64 destination
  while the runtime downloads. Verify registration after a lost image status. Install
  Metal for MLX. Boot a simulator by ID after the build to avoid CPU contention.
  Serialize Swift Testing because all suites share one app process. Select remaining
  tests by target so a new test cannot disappear between jobs.

## Consequences

Keep the app and script checks in agreement when a contract changes. Offline results
can be unknown or incomplete. The app must keep that distinction visible. Use the
[app and storage](0002-app-and-data.md), [feature](0003-feature-decisions.md)
and [test](0004-test-decisions.md) records for the other sides of these contracts.
