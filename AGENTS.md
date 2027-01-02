# Working on Luchina

Luchina is an offline preparedness app for iPhone. Use the language that the user
selects for the interface. Keep the region independent of the language. Apply
language and regional content checks in the project skills to all supported
languages and applicable regions. Use Simplified Technical English for documentation.
Reply in Russian unless the user requests another language. See [README.md](README.md) for setup and current feature limits.

## Scope and ownership

- For a review, diagnosis, or plan, report findings without editing files unless the user requests changes.
- Before editing, check `pwd`, `git status --short --branch`, and the relevant diff.
  Other sessions may have work in this checkout. Preserve staged, unstaged, and untracked changes.
- For an implementation request, identify how to verify the result. Make the smallest
  complete change and test it. Reuse nearby code and keep unrelated cleanup out of the diff.
- Ask before adding a production dependency that [Dependencies](docs/DEPENDENCIES.md) does not select, or changing the requested outcome.
- For an implementation request, you have standing authorization to commit, push,
  publish branches, open pull requests, and merge them after the checks pass.
  Open pull requests as ready for review. Use a draft only if the user asks for it or
  if it is clearly necessary, and tell the user the reason. Checks that still run or a base
  branch that is not merged are conditions for the merge, so write them in the description.
  Force-push only task branches, with `--force-with-lease`. Never force-push `main`.
  When you commit, stage only the intended changes and inspect the staged diff.
  Keep `codex` out of Git metadata and pull request titles and descriptions.

## Where to make changes

- Keep supply calculations and network diagnosis rules in [Core/src/lib.rs](Core/src/lib.rs).
  Rust must remain testable without Xcode. Swift collects device observations and passes them through UniFFI.
- Put navigation and session wiring in `Luchina/App/`, screens in `Luchina/Features/`,
  and household data and storage in `Luchina/Data/`. Follow the existing SwiftUI and Observation patterns.
- Edit [project.yml](project.yml) for Xcode settings. After changing settings or adding,
  moving, or removing source files, run `xcodegen generate` and review the tracked project diff.
  Check for unrelated project edits before regenerating.
- On a fresh checkout or after Rust changes, run `./scripts/build-core.sh` before
  you generate or build the Xcode project. It creates the Swift bindings and the
  static XCFramework in `.build/`. Keep generated bindings and binaries out of Git.
- Keep new code free of comments. Put non-obvious decisions in [ADRs](docs/adr/0001-core-and-build.md).
  See the [comment check](docs/TESTING.md#code-comments) for scope and required directives.

## Project skills

Use the most specific skill for the task. If its description is missing from the
client's list, read `.agents/skills/<name>/SKILL.md` directly. Open references only
as needed. Claude Code uses relative links to the same files in `.claude/skills/`.
See [the catalog](docs/skills.md) for versions, sources and update steps.
Run `./scripts/verify-skills.py` after a skill change. Keep project constraints
in effect when an upstream example uses different settings.

| Task | Skills |
| --- | --- |
| Write SwiftUI screens or review existing ones | `swiftui-expert-skill` for implementation, `swiftui-pro` for review |
| Build, test, or operate a dedicated simulator | `ios-build-test`, `axe` |
| Check assistive technologies or reproduce layout and lifecycle failures | `ios-accessibility`, `ios-ui-stress-test` |
| Review SwiftData, key access and recovery, or visible data exposure | `swiftdata-pro`, `secure-local-storage`, `ios-privacy` |
| Check offline behavior, manual probes and supply estimates | `offline-first`, `readiness-domain` |
| Review urgent navigation and verify card content | `emergency-ux`, `safety-critical-content` |
| Audit or remove comments and record decisions | `delete-comment` |
| Turn an architecture rule into a regression test | `fitness-functions` |

### 3D scenes

| Task | Skills |
| --- | --- |
| Build a scene and match the app's materials, light and camera | `luchina-scene-authoring`, `luchina-visual-style` |
| Animate a hand, a person or contact between two people | `luchina-human-animation` |
| Model equipment, moving parts, buildings or terrain | `luchina-mechanisms`, `luchina-environments` |
| Control playback, seek or show a sequence with Reduce Motion | `luchina-motion` |
| Review a scene against its instruction or measure its cost | `luchina-visual-review`, `luchina-asset-optimization` |

### Rust skills

| Task | Skills |
| --- | --- |
| UniFFI exports, binding versions, errors and cancellation | `uniffi-boundary`, `uniffi-packaging-versioning`, `ffi-error-progress-cancel` |
| iPhone and simulator slices, XCFramework, linker failures | `rust-ios-build`, `rust-native-linking` |
| Handwritten Swift and C ABI only | `rust-swift-ffi` |
| Cargo features and lockfiles, dependency safety, serialization | `cargo-workflows`, `rust-security`, `rust-serde` |
| Regression tests, test tools, review | `rust-tdd`, `rust-test-tools`, `rust-review` |
| Panics, unsafe code, Miri and sanitizers | `rust-panic-safety`, `rust-unsafe`, `rust-sanitizers-miri` |
| Compiler diagnostics, borrowing, pattern matching | `rust-compiler-errors`, `rust-borrow-semantics`, `rust-pattern-semantics` |
| Variance, callbacks, iterators, type erasure, macros | `rust-variance`, `rust-callback-bounds`, `rust-iterator-impl`, `rust-type-erasure`, `rust-macros` |
| API design, crate layout, errors, style and lints | `rust-discipline`, `rust-crate-architecture`, `rust-error-handling`, `rust-code-style`, `rust-lints` |
| Thread safety, async tasks, pinning and event loops | `rust-send-sync`, `rust-async-internals`, `rust-pin-projection`, `rust-event-loop-state` |
| Atomic ordering and allocation | `memory-model`, `rust-allocators` |

The skills come from [po4yka/rust-skills v0.7.0](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0)
under the [BSD-3-Clause license](.agents/rust-skills.LICENSE).
Keep the selected skills and their references on the same revision.

## Product constraints

- Make each finished feature, guide, scene and tool available and visible in the release build as soon as it merges.
  Do not add a Debug-only screen, a trial tier, a launch argument that reveals content, an approval flag or an empty
  release list. If something is not good enough for users, finish it before the merge or do not merge it. Tell the
  user about a known limit in the interface. Use `#if DEBUG` only for test helpers, such as stand-ins and isolated
  storage. The withdrawal list and the check that the iPhone has the hardware stay, because they protect the user.
  `scripts/tests/test_release_visibility.py` and `test_guide_scenes.py` check this in CI.
- Keep startup, action cards, and local calculations available offline. A locked
  session must still allow access to emergency cards and the manual network check.
- The project has no external specialists, such as a doctor, lawyer, instructor or native speaker.
  Do not make a feature wait for one. Do the check from primary sources with models from two
  vendors, and let the owner decide. Never describe a model check as a professional or human review.
- Keep missing supplies distinct from zero. Only show the overall minimum when all
  five categories have valid estimates. Use the household's estimate for medicines.
  Never calculate doses. Complete the [medical content review](docs/SPECIFICATION.md#medical-content-review)
  before adding medical instructions.
- Run network probes only on user request. Updates from public sources are a separate
  type of request: they can run automatically, but only after the user turns them on.
  Follow the [rules for public sources](docs/SPECIFICATION.md#public-sources).
- Distinguish an inconclusive check from a failed connection. Two site checks
  cannot establish why connectivity is limited.
- A saved check-in is local. Let the user choose the SMS recipient and confirm sending.
  Never imply delivery. Do not call emergency services or send real messages in tests.
- Preserve the protections in [Vault.swift](Luchina/Data/Vault.swift). Keep the encrypted
  snapshot local and out of backups. Require user presence for key access and lock
  the session in the background. A read failure must never overwrite the existing plan.
  Use synthetic household data and temporary keys in tests. Keep real personal data
  and keys out of logs, screenshots, and fixtures.

## Verification

Use the smallest check that covers the change. Run one heavy job at a time.
When `build-gate` is available, prefix the top-level build or test command with
`build-gate --` once. Reuse the checkout's build cache.

- **Documentation** — Check paths, links, and commands against the repository.
  Run `git diff --check` and inspect new files separately. No app build is needed.
- **Rust** — Add regression tests next to the affected logic. Run
  `cargo fmt --manifest-path Core/Cargo.toml --check`, then
  `cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast`.
- **Swift or UniFFI** — Cover behavior in `LuchinaTests/` with Swift Testing.
  On macOS, `./scripts/check.sh` runs the Rust checks, builds the core, regenerates
  the project, and runs the app tests. Set `DESTINATION` to select another simulator.
  This script already includes the build and generation steps above.
- **Interface** — Inspect the changed flow in the simulator with each supported language
  and large Dynamic Type. Test a language with several regions. Check applicable
  empty, locked, offline, and error states.
  Shut down only simulators you started.

Review the final diff. Report what changed, which checks passed or failed, and any
remaining gaps. Distinguish simulator results from physical iPhone verification.
