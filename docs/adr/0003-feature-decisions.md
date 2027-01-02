# ADR 0003. Keep public help available across feature boundaries

Accepted.

## Context

The same guide can open from setup, a search, a private record, a system shortcut or an urgent session.
A call can put the app in the background. A package can change while a result is visible.
A feature must keep the right help available through these changes without exposing a household record,
losing a condition of an instruction or reporting an outcome that the iPhone cannot verify.

## Decisions

### Navigation, the lock and system surfaces

- Keep [Now and setup](../EXPERIENCE.md) usable without a plan. Only the user changes the mode.
  A manual connectivity check can suggest a mode. It cannot take priority over an outage or evacuation.
  Show a started departure in every mode, including the simple view. Show urgent steps before preparations.
  Let the user start location recording and select whether to send a saved status.
- Distinguish a missing observation from a negative result. A date in the future gives no reliable age.
  Opening the app, marking an item or saving a status does not prove a periodic review.
  Count a rehearsal only after all steps and a system report of no connection. This check sends no probe.
  A list of satellite services by country cannot establish device readiness.
- Route private actions through a stack that can cover every screen above it. Remove private search
  results, form drafts, attachments and presented system panels on lock. A view hidden under an urgent
  sheet can still hold its data. A public shortcut during setup uses a locked session with no plan.
  Only the owner can edit a public medical card. Expose only the text the owner selected.
- Make an open private preview check the lock itself. A screen below a pushed screen can miss the change,
  so it must not be the only owner of the reset.
- [System requests](../../Luchina/Features/Experience/SystemFunctions.swift) can arrive on either side
  of activation. Wait for an active scene and for the previous sheet to close. Protect current input,
  exchange and rhythm sessions before replacing them. Preserve the reader's position across a call.
  Close a discreet session without animation and stop pending speech. Keep discreet guides out of
  system history and suggestions. Give system search public names and IDs only. Replace the local
  index on a withdrawal and retry an incomplete update.
- Resolve [guide links](../GUIDES.md) against the current library in the language of the step.
  An edition can reorder steps. Use stable IDs where available and restrict older position mappings
  to their edition. Preserve the selected branch, its warnings and the return path through related
  guides. Keep the emergency action visible at large text sizes. Distinguish support lines from calls.
  Reject ambiguous phone links, including text that could contain a second number or a network code.

### Search, books and local models

- Separate the index of visible results from the check for unsafe subjects. The latter must still
  recognize withdrawn subjects. When a hidden emergency is the closest match, use the verified call
  if available. A nearby guide can describe a conflicting action. Keep human, animal and role-specific
  matches separate. For example, a venue alone cannot identify a fire, and a pronoun can change
  who needs help in a water rescue.
- [Search](../SEARCH.md) uses the interface language, guide language and English where applicable.
  Normalize case and punctuation for each writing system. Preserve distinctions that change a word.
  Use complete translated phrases to resolve specific situations. Only the English and Russian
  similarity indexes have calibrated limits. Use ordinary questions as negative examples because
  even an unrelated query has a nearest guide. Keep title matches ahead of partial text matches.
- Show emergency help before book results and announce it for each question. A semantic model can
  add a danger signal for the current question. It cannot clear one. Keep links to nearby subjects
  separate from [answers](../ANSWERS.md). A later step can match even when its first step has no
  answer. Show the required starting conditions and discard the evidence of the replaced step.
  Use the wider safety check before generation and the narrower word check where a false match
  would block translation.
- Search private records only in memory while the plan is visible. A generator receives only the
  question and eligible public passages. Keep medical content and matches based on meaning alone
  out of its evidence. Check book titles, context, language, names and numbers. Bound the input
  and output, isolate quoted text and retain only statements supported by their references.
  Repeat a search when its sources change and ignore results from an earlier request.
- Limit simultaneous books, pages and passages. An index call can block inside the library even
  after the screen stops waiting. Give each book its own wait limit and distinguish a slow response
  from damage. Search progressively shorter queries because the index requires every word.
  Keep pages readable during a stalled search.
- Treat [book pages](../BOOKS.md) as untrusted. WebKit can start a connection before a navigation
  callback. Restrict sources to the book, block page scripts, intercept link actions, disable previews
  and use nonpersistent storage. Reject unsupported formats and redirect loops. Resolve relative
  links from the final page. Ignore stopped requests. Wrap addresses, scroll wide tables independently
  and preserve image contrast when adjusting a manual for dark appearance.
- Serialize [model use](../MODELS.md) across screens to control peak memory. Check available memory
  before loading weights, use the CPU for LiteRT-LM generation and close models off the main actor.
  Allow a pending file operation to finish on cancellation. Keep caches beside the signed version,
  outside its files. Exclude user text from logs. Keep lexical search available during model startup,
  cache repair and model failure.

### Household records, export and contact

- Require confirmation before a scan changes an existing value. Retain the distinction between an
  absent field and invalid text. Keep new photos in memory until save, wait for imports and apply
  limits across the whole record. Preserve the origin of dates and measurements. Use batch history
  for remaining quantities. Keep the currency code because symbols are ambiguous.
- Export only selected data. Receipts can include addresses and card details. Exact positions and
  print job names can disclose a plan. Stop a report if a selected photo cannot be read. Decode one
  page or photo at a time, preserve JPEG compression, paginate long notes and keep headings with
  their content. Restrict a wallet QR code to readable, complete lines. Preview the PDF before sharing.
  Remove temporary open copies after sharing and on lock.
- In the [home plan](../HOME_PLAN.md), keep one origin per continuous camera session. Request the
  camera only when a scan is possible. Stop it under urgent help. Preserve finished rooms and offer
  manual entry. Use measured geometry without camera images. Freeze the drawing area during drags,
  move marks with their room and provide equivalent buttons and text. Preserve separate checklist
  changes when saving a draft. A [room check](../EARTHQUAKE_CHECK.md) can identify omissions.
  It cannot certify a room.
- Schedule exact contact instants in the agreed zone because a weekly system alarm follows the
  iPhone's zone. Renew a bounded set when the plan opens. Use stable IDs and serialize refreshes.
  Keep lock-screen labels generic. Preserve the time, accuracy and age of a shared position.
  Discard cached fixes that are too old and omit direction when uncertainty exceeds distance.
  Check consent again when saving a report.

### Transfer and recovery

- Radio names and system pairing cannot establish trust. Use fresh service names and require
  evidence from the trusted peer. Bound silent connections, packet queues and time to connect.
  Serialize Bluetooth fragments and preserve every encrypted packet in order. Apply backpressure
  where possible and close an overloaded connection where the radio cannot wait.
  Ignore late events from a previous connection.
- [Public sharing](../SHARING.md) ends on a network change, a change to an offered item or a move
  to the background. A router's link-local address alone cannot identify the network.
  Check the actual interface and subnet together. Exclude point-to-point interfaces and empty masks.
  Darwin can omit trailing zero bytes of a mask. Wi-Fi Aware uses system pairing and separate app
  authentication for private files. Keep public books on the selected local network.
- Wait for explicit acceptance of a private file. Resume from saved bytes, check the complete hash
  and keep a name change separate from file identity. Reject links outside an exported folder.
  Local transmission, a relay receipt and receipt by the destination are different states.
  Keep a saved status separate from a user-confirmed SMS.
- Save changes before sending receipts. Reserve plan capacity for local changes. Withhold receipts
  for unsupported events and continue processing others. Send each sealed envelope at most once
  per connection. An empty offer clears old envelopes. Keep one encrypted QR sequence stable
  across repeated frames and consume an answered invitation only once.
- Retain [recovery](../RECOVERY.md) fragments across a dropped connection and clear them on lock.
  Recheck trust and permission during transfer. A new trust relationship needs a new choice.
  Replace a plan and its documents together so a failed restore leaves the original usable.

### Maps and navigation

- Configure [offline maps](../MAPS.md) before the library copies its session settings. Supply a
  local style, block network requests, display attribution directly and draw labels from system
  fonts. Cache glyphs by version in blocks of 256. Provide empty blocks for unsupported ranges so
  missing files do not stall a tile. Load places by tile. A damaged image package or missing font
  data must leave the base map usable.
- Prefer imagery of the same country, then coverage and date. A bounding box can include a neighbor
  with no images. Keep roads, buildings and labels legible above imagery. Release old route files
  on area changes. Only the latest search can move the map. A manual pan stops automatic following.
- A viewport or route origin can reveal a private location even after its pin disappears.
  Clear private marks, routes and revealing camera state on lock, including on a hidden map.
  Quick close also clears public selections. Check the lock generation before applying a track read.
  A public route can retain its independent start.
- Use a fresh device position for live guidance. A selected point can belong to another person.
  Keep recorded segments separate across gaps and end recording before starting the return path.
  Background recording can continue without displaying the line. Of the private directions, only
  the return path and eligible meeting-point guidance can continue in the background. Keep location
  failures visible even after a write failure. Use one voice at a time and avoid blocking position
  updates while audio starts.

### Tools, timing and language

- Keep [calculations](../CALCULATORS.md) independent of the plan until the user chooses to save.
  Use regional units and interface-language symbols. Clear affected digits on a unit change.
  Missing input, a known zero and a positive value below display precision have different meanings.
  Round supply estimates down and time requirements up. Keep ranges at least as wide as the
  calculation. For [water](../WATER.md), require the fill level, use vertical height, reject
  ambiguous altitude separators and count only drinking water toward that supply.
- Use the local day and zone of the place for sky and departure times. Preserve entered clock
  values when changing the zone. Do not assume a hemisphere. Reject stale positions, invalid
  sensor readings and measurements across a camera interruption. Keep pressure history free of
  location and battery samples separate across runs.
- Use elapsed time including sleep while the boot is known. If a restart makes elapsed time
  uncertain, favor the longer outage for [cold storage](../POWER.md) and the shorter elapsed
  time for shelter. Surface uncertainty. Serialize timer changes and reminders so a late request
  cannot reinstate a stopped timer. Only the user starts a lock-screen timer.
- Lock the plan before a tool disables Auto-Lock. Stop hardware on exit. Ignore late starts and
  stops from older requests. Keep the visible rhythm independent of audio, rejoin its phase after
  interruption and rebuild audio objects after a service reset. Keep light pulses bounded and
  sound and light failures independent. Keep loud alerts off headphones and require a new start
  after interruption. Restore the silent-mode behavior of guide speech.
- Keep unsaved [notices](../NOTICES.md) and [conversation](../TRANSLATION.md) in memory.
  Save a [recording](../SPEECH.md) outside the plan. Keep a saved reading with its protected PDF.
  Use a separate App Group per configuration for the share extension. Give it no plan keys.
  Match places against the source, because even a fluent translator can change the destination.
  Require a choice of match and show the original line, page or sound interval. Cancel work on a change of input, language or screen. Keep this state at screen level
  because scrolling can remove a row. Show original and incomplete text clearly. Require an explicit
  download and verify the selected language pair again after it finishes. Avoid recording playback.
  Check the actual language of a voice and leave text usable during a slow lookup. Show the
  [phrasebook](../PHRASEBOOK.md) warning and the meaning in the owner's language.

- **The link check explains and never approves.** No signs does not mean that a link is safe, so each result repeats this limit. The app shows all links of a message, because a hidden second link would mislead. It has no button that opens the link.
- **The address parser follows the browser rules, not the written form.** An attacker uses the difference between what a person reads and what a browser opens. The `url` crate is not approved, so the core has a small parser for the host and uses `idna` for the name.
- **The registration date comes from a one-shot request.** It is not an [update from a public source](../SPECIFICATION.md#public-sources): it has no schedule, no switch and no stored data. The user sees the domain and the server before each tap. Swift decodes the answer, because Rust has no JSON library and the app shows only two dates and one name from it.
- **Official hosts come only from regional data.** A match is a fact about the domain. It does not remove the other signs.

### Interactive examples

- Bind each [example](../guide-scenes/README.md) to its bundled content and check both the open
  step and the current library. Keep the complete step, scope, timer and discreet exit available.
  A model can isolate one movement. Use fictional objects, people, routes and clocks. Show no
  implicit call, delivery, diagnosis, safe boundary or permission. A schematic sequence conveys
  order. Its playback time and dimensions cannot supply real measurements.
  When a step requires a clearance, keep a wide gap in the layout too. The generator studies keep
  at least two widths of the house, because a place near the wall would look permitted.
- Use one timeline for poses, captions and pauses. Give translations time to be read. Keep the same
  times, camera frame and mesh slots across comparisons. Fit the swept extents of each part across
  both variants. Reserve caption space, allow continuous seeking and provide accessible step and
  camera controls. Let the list handle vertical drags. Stop offscreen work and use still poses
  with Reduce Motion.
- [People](../guide-scenes/people/README.md) share the joint order of the generated skeleton.
  The rest pose faces positive Z with Y up. Solve planted contacts first, then knees and elbows
  at fixed bone lengths. Transfer weight before moving a support. Rotate the entire hand to avoid
  a flip between opposite directions. Solve finger angles around a grip and keep the thumb clear.
  Use the same joint solution for held objects, contact and detail views. Mirror people while
  preserving the handedness of equipment. Keep child and infant proportions separate.
- Preserve the sequence and the limits of each [comparison](../guide-scenes/step-comparisons.md).
  Keep contact visible through turns and in reverse seeks. Move a carried object with its supports
  until release. Keep hinges, pivots and terrain fixed. Start a stream at its outlet and a ripple
  at impact. A sight line cannot double as a route. Separate alternative actions in time or view
  so the reader cannot mistake them for consecutive steps.
- Share immutable meshes and clone repeated people. Set detail from maximum size over the motion.
  Split texture seams, preserve sharp edges and separate coplanar faces by a subpixel amount.
  Remove hidden geometry that would still cast a shadow. Keep contact patches outside framing
  and selection. Use a fixed light environment, one shadow extent and softer fill so contact
  remains visible. Increase contrast without changing the order of the colors.
- Give each material of an object a base color texture and a roughness texture. Use the white
  texture where the surface has no pattern: it does not change the look. The first frame of a
  scene prepares the materials, and a mix of filled and empty slots makes this frame longer.

## Consequences

A new entry point must preserve the source feature's lock, cancellation and withdrawal rules.
Check a changed flow during a lock, a return from the background and a late callback.
For a scene, compare both paths at the same pose against the source step and the linked storyboard.
