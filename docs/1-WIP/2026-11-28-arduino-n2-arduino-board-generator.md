# Changeset: Arduino board generator — a `bazel run` Go tool that writes a core's BUILD file from `boards.txt`/`platform.txt`

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new Go tool and two new public `bazel_dep`s (rules_go, gazelle), parsing two Arduino core layouts (1.x, 2.x) with menu options

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `411be63` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes (now incl. the Go stubs, go_deps resolved with `go.sum`)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 6 go_tests failing on the boardgen stubs (`not implemented`) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ⛔ `/green #glm` Green — implement until every red test passes · **Result: 7/7 own tests green @ `4199db8`; halted on the example acceptance — the golden format cannot build a real core (ld-script declaration + SDK link group; `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md`), wiring deferred in `docs/todo/2026-11-28-arduino-n2-generated-core-example-wiring.md`**
  - [x] Milestone 1: rules_go + gazelle + go_deps in MODULE.bazel; `go.mod` — already landed with the red step (commit 2)
  - [x] Milestone 2: `board_gen` parsing (1.x, 2.x, menus, board list)
  - [x] Milestone 3: BUILD + `cc.target` snippet output; `arduino_library`
  - [ ] Milestone 4: regenerated arduino_esp32 core builds — blocked on the format decision (`docs/todo/2026-11-28-arduino-n2-generated-core-example-wiring.md`); the output is checked in (`esp32_core.generated.BUILD`) with its up-to-date test passing
  - [x] Acceptance: `//arduino:board_gen_1x_test`
  - [x] Acceptance: `//arduino:board_gen_2x_test`
  - [x] Acceptance: `//arduino:board_gen_3x_test`
  - [x] Acceptance: `//arduino:board_gen_menu_test`
  - [x] Acceptance: `//arduino:board_gen_shared_variant_test`
  - [x] Acceptance: `//arduino:board_gen_list_test`
  - [ ] Acceptance: `//:generated_core_elf_test` (examples/arduino_esp32) — blocked on the format decision (see Milestone 4)
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — create: the generator, its flags, `arduino_library`
  - [ ] `docs/changesets/2026-11-28-arduino-n2-arduino-board-generator.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n2-arduino-board-generator-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **2 of 5** · [#15](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/15)
**Branch**: `pr-2-arduino` · **Base**: `pr-1-arduino`
**Successor**: `pr-3-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Generation is a tool the developer runs, not a repository rule: its output is reviewed and checked in, so builds never parse Arduino files.

### Owned API surface

- `arduino/` package: Go tool `board_gen` (`bazel run @bazel_cc_hermetic//arduino:board_gen -- --core <dir> --board <id> [--menu <menu>=<option> …] [--list-boards] --out <file>`), parsing with `github.com/arduino/go-properties-orderedmap` and `go-paths-helper`
- its output: a BUILD file for the core repo with `:core` (cores/<core> + `variants/<build.variant>`, SDK includes, defines incl. `F_CPU`, `ARDUINO`, `ARDUINO_<board>`, `ARDUINO_ARCH_*`, `build.extra_flags`, prebuilt libs), `:ld_scripts`, one `cc_library` per bundled `libraries/<name>`, the chosen menu options recorded, and the `cc.target(copts/cxxopts/linkopts)` snippet printed for MODULE.bazel
- 1.x layout; **2.x: inline chip keys** in platform.txt (`compiler.*.flags.<chip>`, `build.memory_type = {build.boot}_qspi`, SDK under `tools/sdk/<chip>/{include,lib,ld}`); **3.x: `flags/*` response files** (`@{compiler.sdk.path}/flags/*`)
- `arduino/boardgen` (Go package: `Options`, `Result`, `Board`, `Generate`, `ListBoards`), `arduino/cmd/board_gen` (the binary), `arduino/testdata/**` (1.x/2.x/3.x fixture cores, golden outputs + format README, `arduino_library` fixtures)
- `//arduino:defs.bzl`: `arduino_library(name, …)` macro for third-party libraries (Arduino layout: `src/` recursive, or flat root + `utility/`)
- `MODULE.bazel`: `bazel_dep(rules_go)`, `bazel_dep(gazelle)`, `go_deps` for the two Arduino Go modules; `go.mod`/`go.sum`

### Green wave

**Wave:** 1 of 3
**Node:** n2 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n1
**Blocks:** n4, n5 (their core BUILD files are generated by it)

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**yes** — it owns everything its tests drive.

### Trunk-merge safety

**When this PR merges alone:** Adds a package and two `bazel_dep`s; root `bazel build //...` builds the tool; existing examples unchanged.

## Affected Files and Docs

| File | Change |
|---|---|
| `MODULE.bazel`, `go.mod`, `go.sum` | rules_go, gazelle, go_deps |
| `arduino/**` | new — tool, defs.bzl, tests, fixtures |
| `examples/arduino_esp32/` | a test that regenerates its core BUILD |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n2-arduino-board-generator.md](./PRD-2026-11-28-arduino-n2-arduino-board-generator.md)

## Deferred Answers

- `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` — the generated core BUILD's format cannot build a real core (ld-script declaration, SDK link group); written by `[wf 3]`'s green, Status: Awaiting supervisor

## Summary

Add `board_gen`, a Go tool run with `bazel run`, that reads an Arduino core's `boards.txt` and `platform.txt` exactly as arduino-cli does and writes the core's BUILD file and the matching `cc.target` flags, for any board id and any menu options, in the 1.x, 2.x and 3.x core layouts; plus `arduino_library` for third-party libraries.

## Background

Issue #13 requirement 1–2 and 5; woodstalk's generators take boards from `variants/` folder names and always the first menu option — both fixed here.

## Scope

In: the tool, its tests, `arduino_library`, the two `bazel_dep`s. Out: firmware/upload (n3), the ESP32 2.x / ESP8266 examples (n4, n5), `.ino`.

## Technical Changes

### State A (Current)

- `examples/arduino_esp32/esp32_core.BUILD` is hand-written (~300 lines from `platform.txt`).
- No Go in the module; no generator.

### State B (Target)

- `bazel run @bazel_cc_hermetic//arduino:board_gen -- …` writes a core BUILD file for any `boards.txt` board id with selectable menu options; `--list-boards` lists them.
- `arduino_library` wraps a third-party Arduino library as a `cc_library`.

### Delta (What's Changing)

#### `arduino/`
- **API**: `board_gen` tool, `arduino_library` macro.

#### `MODULE.bazel`
- **Deps**: rules_go, gazelle, go_deps.

## Verification

**Method:** V1-fail→pass
**Command:** `bazel test //arduino/...` and `tests/run_examples.sh arduino_esp32`
**Before:** recorded 2026-11-28 (commit 2): `bazel --nohome_rc test //arduino/...` — 6/6 FAILED, every one on the stubs, e.g. `boardgen_menu_test.go:10: Generate({CoreDir:testdata/core_1x Board:esp32 Menu:map[PartitionScheme:min_spiffs]}): not implemented`; `bazel run //arduino:board_gen -- --list-boards` prints `board_gen: not implemented` and exits 1.
**After:** all `go_test`s pass against the fixtures and golden files; the generator's output for arduino-esp32 1.0.6 / `esp32` builds the same sketch ELF as the hand-written BUILD.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `go_test`s with fixture cores under `arduino/testdata/` (1.x, 2.x inline-key and 3.x response-file layouts, a board whose wanted menu option is the third, two boards sharing a variant) and golden outputs; an example-level test that regenerates `examples/arduino_esp32`'s core BUILD.

## Acceptance Tests

- **go_test**: 1.x fixture, board `esp32`: generated BUILD equals the golden file (`//arduino:board_gen_1x_test`)
- **go_test**: 2.x (2.0.14) fixture: inline chip keys and `dio_qspi` resolved into `:core` (`//arduino:board_gen_2x_test`)
- **go_test**: 3.x fixture: `flags/*` response files expanded into `:core` (`//arduino:board_gen_3x_test`)
- **go_test**: `--menu PartitionScheme=min_spiffs` (the third option) is applied and recorded; an unset menu records its default (the first option, as in Arduino); an unknown option fails naming it (`//arduino:board_gen_menu_test`)
- **go_test**: two boards sharing one `variants/` folder generate different defines (`//arduino:board_gen_shared_variant_test`)
- **go_test**: `--list-boards` lists `boards.txt` board ids, not variant folders (`//arduino:board_gen_list_test`)
- **sh_test**: the generated core BUILD for arduino-esp32 1.0.6 builds the `examples/arduino_esp32` sketch into an Xtensa ELF (`examples/arduino_esp32` `//:generated_core_elf_test`)

## Technical Debt & Production Readiness

- The generated BUILD is checked in; a core version bump means re-running the tool.

## Decisions & Trade-offs

- **Core layouts corrected at red** (verified against the real archives): 2.0.14 keeps its flags inline as chip keys; the `flags/*` response files issue #13 attributes to 2.x are the 3.x layout. Both are covered.
- **Menu default = the first listed option** (Arduino/arduino-cli semantics; `boards.txt` has no default key). The improvement over woodstalk is that any option is selectable and the chosen ones are recorded in the output.
- **`ARDUINO=10607`** (arduino-cli's `runtime.ide.version`); **`ARDUINO_ARCH_*`** from upper-cased `build.mcu`.
- **Link flags**: `-L` dropped; `-T`/`-l` resolved at generation time to repo-relative inputs (`cc_import`, `$(execpath …)` with `:ld_scripts` as linker inputs), so no `external/…` path.
- **`-O*`/`-g*`** left to Bazel's compilation mode; C-only flags only in a comment (no C-only `cc.target` attribute).
- **`alwayslink = True`** on `:core` (start-up code reached only through the linker scripts).
- **gazelle 0.54.0** (newest non-beta), Go SDK 1.26.11; `go.sum` committed with the red step so go_deps resolves.
- **Go** (developer's choice) with `go-properties-orderedmap` (the arduino-cli parser).
- **`bazel run`, output checked in** (developer's direction): no fetch-time or build-time parsing.
- **gazelle `go_deps`** pulls the Go modules; both rules_go and gazelle become public `bazel_dep`s of `bazel_cc_hermetic` (accepted in the interview).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
