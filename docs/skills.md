# Project skills

Use [AGENTS.md](../AGENTS.md) to select a skill. Open the task link below to read
the instructions. Codex reads `.agents/skills/`. Claude Code uses one relative
link per skill in `.claude/skills/`. Keep both clients on the same files.
Start a new session after an update if the client has cached the old list.

The version column identifies the copy in Luchina. Each imported skill has a
separate upstream commit in [skills-lock.json](../skills-lock.json). The first
version follows the upstream release when known. The other skills start at 1.0.0.
A local change can increase this version without changing the upstream commit.
These files support development. They do not belong in the application target.

## iOS tools and review

| Skill | Version | Source | Task |
| --- | --- | --- | --- |
| `swiftui-expert-skill` | 5.2.1 | [SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill/tree/9897311e3e42cc77e87603226e74bea711092fbd/skills/swiftui-expert-skill) | [Build and refactor SwiftUI screens](../.agents/skills/swiftui-expert-skill/SKILL.md) |
| `swiftui-pro` | 2.0.0 | [SwiftUI-Agent-Skill](https://github.com/twostraws/SwiftUI-Agent-Skill/tree/f9800713b24580bc444931949aad4519128605e8/swiftui-pro) | [Review SwiftUI changes](../.agents/skills/swiftui-pro/SKILL.md) |
| `swiftdata-pro` | 1.0.0 | [SwiftData-Agent-Skill](https://github.com/twostraws/SwiftData-Agent-Skill/tree/922d989473a9914210b41529a1ac5636aff4b8c1/swiftdata-pro) | [Review SwiftData changes](../.agents/skills/swiftdata-pro/SKILL.md) |
| `fitness-functions` | 1.0.0 | [claude-code-apple-skills](https://github.com/rshankras/claude-code-apple-skills/tree/9ffb83138209057875698dd11c1720c657c47a92/skills/testing/fitness-functions) | [Test architecture rules](../.agents/skills/fitness-functions/SKILL.md) |
| `axe` | 2.2.1 | [AXe](https://github.com/cameroncooke/AXe/tree/581c5b78960cd3f088f4f99a4e9fe12d4fb960fb/agent-plugin/skills/axe) | [Inspect a simulator and type Cyrillic text](../.agents/skills/axe/SKILL.md) |

## Luchina workflows

| Skill | Version | Source | Task |
| --- | --- | --- | --- |
| `delete-comment` | 1.0.0 | Luchina | [Remove comments and record decisions](../.agents/skills/delete-comment/SKILL.md) |
| `ios-build-test` | 1.0.1 | Luchina | [Build the app and run selected tests](../.agents/skills/ios-build-test/SKILL.md) |
| `ios-accessibility` | 1.0.1 | Luchina | [Check VoiceOver and accessible controls](../.agents/skills/ios-accessibility/SKILL.md) |
| `ios-privacy` | 1.0.1 | Luchina | [Check what leaves the screen or device](../.agents/skills/ios-privacy/SKILL.md) |
| `ios-ui-stress-test` | 1.0.1 | Luchina | [Stress layout, inputs and state transitions](../.agents/skills/ios-ui-stress-test/SKILL.md) |
| `offline-first` | 1.0.1 | Luchina | [Check offline access and manual network probes](../.agents/skills/offline-first/SKILL.md) |
| `emergency-ux` | 1.0.1 | Luchina | [Exercise the urgent path while locked](../.agents/skills/emergency-ux/SKILL.md) |
| `safety-critical-content` | 1.1.3 | Luchina | [Verify the sources and wording of safety instructions](../.agents/skills/safety-critical-content/SKILL.md) |
| `secure-local-storage` | 1.0.1 | Luchina | [Review encrypted storage and recovery](../.agents/skills/secure-local-storage/SKILL.md) |
| `readiness-domain` | 1.0.1 | Luchina | [Check units, expiry and coverage calculations](../.agents/skills/readiness-domain/SKILL.md) |

## 3D scenes

| Skill | Version | Source | Task |
| --- | --- | --- | --- |
| `luchina-visual-style` | 1.0.0 | Luchina | [Set the materials, lighting and camera](../.agents/skills/luchina-visual-style/SKILL.md) |
| `luchina-scene-authoring` | 1.0.1 | Luchina | [Build a scene for a guide or tool](../.agents/skills/luchina-scene-authoring/SKILL.md) |
| `luchina-human-animation` | 1.1.0 | Luchina | [Check joints, poses and contact](../.agents/skills/luchina-human-animation/SKILL.md) |
| `luchina-mechanisms` | 1.0.0 | Luchina | [Model equipment and moving parts](../.agents/skills/luchina-mechanisms/SKILL.md) |
| `luchina-environments` | 1.0.0 | Luchina | [Build rooms, terrain and meeting points](../.agents/skills/luchina-environments/SKILL.md) |
| `luchina-motion` | 1.0.1 | Luchina | [Control playback and test key positions](../.agents/skills/luchina-motion/SKILL.md) |
| `luchina-visual-review` | 1.0.1 | Luchina | [Review scenes against their sources](../.agents/skills/luchina-visual-review/SKILL.md) |
| `luchina-asset-optimization` | 1.0.0 | Luchina | [Measure rendering cost and reduce resource use](../.agents/skills/luchina-asset-optimization/SKILL.md) |

## Rust, Cargo and UniFFI

| Skill | Version | Source | Task |
| --- | --- | --- | --- |
| `cargo-workflows` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/cargo-workflows) | [Cargo builds and lockfiles](../.agents/skills/cargo-workflows/SKILL.md) |
| `ffi-error-progress-cancel` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/ffi-error-progress-cancel) | [Errors, progress and cancellation across FFI](../.agents/skills/ffi-error-progress-cancel/SKILL.md) |
| `memory-model` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/memory-model) | [Atomic ordering](../.agents/skills/memory-model/SKILL.md) |
| `rust-allocators` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-allocators) | [Allocation and memory use](../.agents/skills/rust-allocators/SKILL.md) |
| `rust-async-internals` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-async-internals) | [Futures and async execution](../.agents/skills/rust-async-internals/SKILL.md) |
| `rust-borrow-semantics` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-borrow-semantics) | [Borrowing and lifetimes](../.agents/skills/rust-borrow-semantics/SKILL.md) |
| `rust-callback-bounds` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-callback-bounds) | [Callback bounds](../.agents/skills/rust-callback-bounds/SKILL.md) |
| `rust-code-style` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-code-style) | [Formatting and code conventions](../.agents/skills/rust-code-style/SKILL.md) |
| `rust-compiler-errors` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-compiler-errors) | [Compiler diagnostics](../.agents/skills/rust-compiler-errors/SKILL.md) |
| `rust-crate-architecture` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-crate-architecture) | [Crate boundaries](../.agents/skills/rust-crate-architecture/SKILL.md) |
| `rust-discipline` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-discipline) | [Public APIs and traits](../.agents/skills/rust-discipline/SKILL.md) |
| `rust-error-handling` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-error-handling) | [Error types and propagation](../.agents/skills/rust-error-handling/SKILL.md) |
| `rust-event-loop-state` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-event-loop-state) | [Event loops and state](../.agents/skills/rust-event-loop-state/SKILL.md) |
| `rust-ios-build` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-ios-build) | [iOS device and simulator builds](../.agents/skills/rust-ios-build/SKILL.md) |
| `rust-iterator-impl` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-iterator-impl) | [Iterator implementations](../.agents/skills/rust-iterator-impl/SKILL.md) |
| `rust-lints` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-lints) | [Lint diagnostics](../.agents/skills/rust-lints/SKILL.md) |
| `rust-macros` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-macros) | [Macro design](../.agents/skills/rust-macros/SKILL.md) |
| `rust-native-linking` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-native-linking) | [Linker and native library issues](../.agents/skills/rust-native-linking/SKILL.md) |
| `rust-panic-safety` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-panic-safety) | [Panic safety](../.agents/skills/rust-panic-safety/SKILL.md) |
| `rust-pattern-semantics` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-pattern-semantics) | [Patterns and matching](../.agents/skills/rust-pattern-semantics/SKILL.md) |
| `rust-pin-projection` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-pin-projection) | [Pinning and projection](../.agents/skills/rust-pin-projection/SKILL.md) |
| `rust-review` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-review) | [Rust change review](../.agents/skills/rust-review/SKILL.md) |
| `rust-sanitizers-miri` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-sanitizers-miri) | [Sanitizers and Miri](../.agents/skills/rust-sanitizers-miri/SKILL.md) |
| `rust-security` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-security) | [Dependency and code security](../.agents/skills/rust-security/SKILL.md) |
| `rust-send-sync` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-send-sync) | [Send and Sync bounds](../.agents/skills/rust-send-sync/SKILL.md) |
| `rust-serde` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-serde) | [Serialization](../.agents/skills/rust-serde/SKILL.md) |
| `rust-swift-ffi` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-swift-ffi) | [Handwritten Swift and C bindings](../.agents/skills/rust-swift-ffi/SKILL.md) |
| `rust-tdd` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-tdd) | [Test-driven changes](../.agents/skills/rust-tdd/SKILL.md) |
| `rust-test-tools` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-test-tools) | [Test tooling](../.agents/skills/rust-test-tools/SKILL.md) |
| `rust-type-erasure` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-type-erasure) | [Type erasure](../.agents/skills/rust-type-erasure/SKILL.md) |
| `rust-unsafe` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-unsafe) | [Unsafe code contracts](../.agents/skills/rust-unsafe/SKILL.md) |
| `rust-variance` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/rust-variance) | [Variance](../.agents/skills/rust-variance/SKILL.md) |
| `uniffi-boundary` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/uniffi-boundary) | [UniFFI exports](../.agents/skills/uniffi-boundary/SKILL.md) |
| `uniffi-packaging-versioning` | 0.7.0 | [rust-skills](https://github.com/po4yka/rust-skills/tree/3c5d19079456a3ef89098bb4ba8cc4a0cb6e67e0/skills/uniffi-packaging-versioning) | [UniFFI packaging and version alignment](../.agents/skills/uniffi-packaging-versioning/SKILL.md) |

## Sources and local changes

The local Luchina skills use the [project license](DEPENDENCIES.md#project-license), GPL-3.0-or-later.
The Rust selection uses the [BSD-3-Clause license](../.agents/rust-skills.LICENSE).
Keep the Rust selection on one upstream revision.

The five iOS imports include their license files. The SwiftUI, SwiftData and
fitness test skills use MIT. The [AXe skill](../.agents/skills/axe/LICENSE) uses
GPL-3.0. The skill version is independent of the AXe CLI version.
[mise.toml](../mise.toml) pins the CLI to 2.2.0. To install it, run
`mise install github:cameroncooke/AXe` from the repository root.
Check the result with `mise exec -- axe --version`.

The imports have shorter descriptions and project instructions. We normalized
whitespace, removed the nested plugin copy and manifest from `swiftui-pro`,
and removed plugin tool permissions and review dates from `fitness-functions`.
The AXe workflow uses a dedicated simulator. Use synthetic data for screenshots,
traces and tests. Run optional trace scripts with `python3 -B` to keep bytecode
out of the catalog. Check examples against the selected SDK and project settings.

## Integrity checks

Run these commands from the repository root with Python 3.9 or later.

```sh
./scripts/verify-skills.py
python3 -B -m unittest discover -s scripts/tests
```

Both checks run before the build in [check.sh](../scripts/check.sh). The verifier
reads local files only. It checks names, single-line descriptions, resource paths,
source links, licenses, versions, routing and relative links. Descriptions have
1 to 1024 characters. The body has at most 500 lines. Use one `SKILL.md` per
directory and start a local description with "Use when".

The lock records the SHA-256 digest of each regular file, including assets,
scripts and licenses. To compute a tree digest, sort the relative paths and
concatenate the UTF-8 records `path + NUL + lowercase file digest + LF`.
Take the SHA-256 digest of the result. The two shared licenses have separate
digests. The lock detects differences from the reviewed copy. It does not
authenticate the upstream author or verify the advice in a skill.

## Update a skill

1. Check the diff first. For an import, review the upstream changes, license,
   scripts and assets at a full Git commit. Apply the project changes above.
   Update the repository, path and revision in the lock and the source link here.
   Review shared license changes separately and update their digests explicitly.
2. Increase the catalog version in the lock and in this table. Use a patch
   for a correction, a minor version for added behavior, and a major version
   for incompatible changes. For a new skill, add its source, license and version
   to the lock, its row here, its route in [AGENTS.md](../AGENTS.md) and its
   relative link under `.claude/skills/`.
3. Refresh only the skills you reviewed. For example, after editing `offline-first`,
   run `./scripts/verify-skills.py --refresh offline-first`. List multiple names
   after `--refresh` for a related update. The command uses `HEAD` as the base
   and refuses to write on validation errors or changes to unselected skills.
4. Run both checks above. Use `./scripts/verify-skills.py --base HEAD` before
   a commit or specify the earlier commit after a change. The base must contain
   a lock. Each changed entry must have a higher version than its base entry.
   Review the resulting diff and commit the files, links and lock together.
