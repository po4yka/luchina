# ADR 0004. Test the limits of each source of evidence

Accepted for the Swift tests, interface tests and test support.

## Context

A test can pass when its input has disappeared, when a fallback supplies a
different result or when the simulator cannot exercise a device function.
The tests use independent reference values, positive controls and explicit
checks of the state before and after each action. Keep the distinction between
a regression test, an evaluation and a device check in [Verification](../TESTING.md).

## Guides, search and answers

- Derive the expected guide codes independently with
  [the verifier](../../scripts/verify-guides.py). Compare them with the app
  codes. Keep source limits separate from the data under test. Check the
  current review for a card that is always visible. Test a changed edition,
  an unreadable withdrawal list and a withdrawn guide. An older translation
  or scene must never describe a changed step. Check the promised gallery
  entries before filtering. Otherwise a withdrawal can erase both sides of
  a comparison. See [GuideTests](../../LuchinaTests/GuideTests.swift) and
  [ScenePlaybackTests](../../LuchinaTests/ScenePlaybackTests.swift).
- Build one search index per region and visible guide set. Reuse that index
  across questions. Compare the visible set with all guides to detect lost
  subjects. Keep the hidden text out of both the answer and the model.
  A region without a verified number can still have an urgent question.
  A similar guide for another age, hazard or situation can give the wrong
  instruction. Accept an empty result in that case.
- Exercise the list and the answer screen separately. Their phrase indexes
  differ. Include spelling errors, transliteration, grammatical forms and
  collisions between languages. A term that identifies a person in a plan
  can identify the recipient of help in a question. Keep the interface
  language, guide language, system language and region independent.
  See [SearchTests](../../LuchinaTests/SearchTests.swift).
- Count a useful answer only if the app accepts the answer and the requested
  source occurs in the first three results. Separate nearby links, refusals
  and urgent results. The project used its own questions to tune the search.
  Use unseen questions from an independent author for evaluation. Prepare
  vectors before a comparison so the app time limit cannot change the sample.
  Record cold and warm starts separately. See [measurements](../ANSWERS.md).
- Exercise health terms in every possible language for an unmarked book.
  A false match can block generation while the original passage stays
  readable. Check the input and the output separately. An instruction in a
  book can make a model repeat an exact source sentence. A refusal alone
  cannot establish that the output check works. For translation, check the
  entire original for explicit danger, including the part beyond the length
  limit. A loose phrase match alone could block an ordinary conversation.

## Device capabilities and test inputs

Use isolated stores, temporary keys, synthetic household records, photos,
positions and labels. Use a local server for network observations. Read call
controls without activating them. Never send a real message. Simulated sensors,
speech, translation, camera input and peers exercise the interface. A simulator
with no supported translation pair cannot establish language coverage. Check
the device limits against [Translation](../TRANSLATION.md) and
[Notices](../NOTICES.md) when the OS changes.

[AnswerTests](../../LuchinaTests/AnswerTests.swift) separates opening a model
from measuring its answers. MLX needs memory for all weights. Exercise the
memory boundary with the reported byte count and serialize model use across
screens. A memory warning can come from another app. Cancellation can race
with completion or leave a library call running. Check that a subsequent
request succeeds and a damaged file leaves the signed folder intact. Use a
Mac for MLX model tests and check the refusal in the simulator.

The following inputs select additional checks when supplied to `xcodebuild`.
Keep large models and books outside the test bundle.

| Input | Purpose |
| --- | --- |
| `TEST_RUNNER_SEARCH_MODEL` | Folder with `model.litertlm` and `vectors.bin`. A relative path starts in the app documents folder. |
| `TEST_RUNNER_ANSWER_SET` | Path prefix for the independent `-en.json` and `-ru.json` files. |
| `TEST_RUNNER_ANSWER_BOOK` | Large Russian ZIM file. Read the printed passages to assess the matches. |
| `TEST_RUNNER_LANGUAGE_MODEL` | Local model file for load, cancellation and reuse checks. |
| `TEST_RUNNER_SYSTEM_MODEL=1` | Separate system model evaluation on a Mac with Apple Intelligence. |
| `TEST_RUNNER_MEASURE_RHYTHM=1` | Two minutes with audio output to compare the live rate with the expected beat. |
| `TEST_RUNNER_LARGE_FILE_MB=5000` | Two local sessions for a 5 GB transfer. Allow 10 GB of free space. |

## Files, local transport and recovery

- Exercise the [book reader](../../LuchinaTests/BookTests.swift) in a window.
  Scrolling and appearance changes depend on it. Include late style sheets,
  transparent drawings, wide code, nested tables and books without a text
  index. Use a normal web view as a control for the local request counter.
  Include damaged indexes and a closed shadow tree. Keep external test
  archives out of Git and follow [Books](../BOOKS.md) for package inputs.
- Run [the test server](../../TestSupport/PackageServer.swift) outside the
  app process. A background transfer can continue while the app is closed.
  Distinguish a connection, a range probe for the last byte and a completed
  transfer. Hold the connection open to test silence. Resume with the new
  session policy and test loss of the partial file. Use distinct file blocks
  so that an incorrect offset changes the result. Check file contents and
  tile types even when signatures and hashes are valid.
- Exercise short Bluetooth fragments, a full queue, simultaneous sessions,
  repeated camera frames and duplicate receipts. Showing codes proves no
  receipt. Measure CPU work on the thread when scheduler delays would
  dominate wall time. Check that a common link-local gateway address cannot
  hide a change of network when other addresses differ.
- Test a [relay](../../LuchinaTests/RelayTests.swift) with three devices.
  The endpoints never meet. Check that the carrier sees only sealed data,
  cannot extend expiry and retains the pending item until its replacement
  arrives. Compare a changed signature with the valid one on the same
  payload. Preserve room for the local user's data under storage pressure.
- Test [recovery](../../LuchinaTests/RecoveryTests.swift) with a helper that
  has its local keys and a copy but lacks the recovery code. A future or
  invalid copy must not displace the usable one. Resume only missing parts.
  Require all file pairs before replacement and preserve copies held for
  others. An older format must never receive fields that it cannot represent.

## Time, measurements and maps

- Separate clock changes, uptime and boot identity. A future timestamp
  cannot establish freshness. A restart can produce a higher uptime than
  the previous sample. Check a missing boot identifier and a clock rollback
  together. For contact windows include different local days, a half-hour
  shift, a skipped hour and a new member. A lost-contact event cannot count
  as contact. Use receipt order to test late reports and sender clock errors.
- Use the same Berlin reference for [daylight](../../LuchinaTests/SkyTests.swift)
  and [departure](../../LuchinaTests/DepartureTests.swift). The US Naval
  Observatory reference for 29 March 2026 gives 05:48 and 18:35 at UTC+1.
  The local summer clock shows one hour later. Include Kiritimati at UTC+14
  and western China to test large offsets from solar time.
- Preserve unknown quantities separately from zero. Check the conservative
  end of a range, hidden form values, units and both date orders. A frequent
  reading must never turn an old package into a fresh one. Compare the
  calculator and guide limits against the same independent reference.
- Validate archive bounds before the map library reads them. Test interrupted
  cache reads, late labels and a request counter with a positive control.
  Use the same address sample as the Python builder. Serialize road tests
  because the app shares one engine. Use Andorra and Alderney to distinguish
  driving sides, one-way streets and paths closed to cars. Prefer image
  coverage of the visible area before recency. Check country boundaries.
- A noisy position can jump to another leg of a turn or a return journey.
  Test repeated fixes and gaps in recorded tracks. Distinguish a screen lock
  during voice guidance from an explicit lock of the plan. Clear private
  endpoints and the revealing map position even if another tab initiated
  the lock. See [NavigationTests](../../LuchinaTests/NavigationTests.swift).

## Rendering, privacy and interaction

- Compare meshes by position across seams and poles. Measure contact in
  metres in the story frame before mirroring. Use tighter tolerances at key
  poses than in transit. Check reach, support, limb angles, gaze, clearance,
  contact shadows and occlusion throughout the movement. Compare the initial
  projection as well as depth. Preserve joint and material names across
  body sizes. Check captions against the source, still poses with Reduce
  Motion and the cost of the whole scene. See [scene tests](../../LuchinaTests/SceneModelTests.swift)
  and [body tests](../../LuchinaTests/CPRStoryTests.swift).
- Draw exported pages to detect empty symbols. Compare actual pixels for
  contrast. Read the app switcher image with OCR because the accessibility
  tree can still contain covered text. Require a positive reading of the
  private text first. Check covers above sheets and tabs separately.
  Keep discreet guides out of system suggestions and saved shortcuts.
- At large text sizes and in landscape, measure the visible instruction and
  call control before scrolling. XCTest can report covered rows as hittable.
  Check the centre of the visible portion between fixed controls. Use short
  drags above the keyboard to avoid skipping lazy rows. Wait for the final
  orientation and restore portrait during teardown. Check the actual switch
  and its eventual value. Exercise keyboard dismissal with animations on.
- Test public requests before setup, over private forms, during a rhythm and
  after a background transition. The plan can lock while the urgent guide
  stays open. A public request must preserve an unsaved draft. Check the
  saved state after a relaunch, including timers that outlive the app.
  See [AccessTests](../../LuchinaUITests/AccessTests.swift) and
  [ExperienceFlowTests](../../LuchinaUITests/ExperienceFlowTests.swift).
