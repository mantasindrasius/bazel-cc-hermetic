# Changeset: `examples/arduino_esp8266` — esp8266 3.0.2 on xtensa-lx106 with a generated core, WiFi and PubSubClient, flashable image

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new gcc toolchain (lx106) on two hosts, linker-script prelink generation, a generated core, firmware via `elf2bin`

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `4e10ed5` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes (n1–n4 stubs inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 5 tests in `examples/arduino_esp8266`, red on the placeholder `core.BUILD` (no prelink rules) and the inherited n2/n3 stubs — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 5/5 green @ `04a8b81` — rebase first (`ea1c6e8`, `--onto origin/pr-4-arduino`), then `666855d` (board_gen prelink + prelink rule) and `04a8b81` (sketch, firmware, real-API call sites)
  - [x] Milestone 1: archives (core 3.0.2, lx106 toolchain, both hosts) — pinned in the red MODULE.bazel, verified on download (sha256 match); the real-API call sites fixed (`arduino_library(deps = …)`, `arduino_project(deps = …)`)
  - [x] Milestone 2: prelink support in `board_gen`; generated core BUILD checked in — `boardgen.go`/`render.go` (hook parsing, INCLUDE + `#include` scanning, object-name rule replacements, `--cc-target`), `arduino/prelink.bzl` + the Go `prelink` tool, fixture `arduino/testdata/core_prelink` + golden `core_prelink_boardA.BUILD`, `core.BUILD` generated with the tool
  - [x] Milestone 3: sketch via `arduino_project` — chip `esp8266`, `eboot` pass-through added to `arduino_project` (default None, no esp32 change), flash params dio/40m/4MB; three latent `_elf2image`/`_firmware_esp8266` bugs fixed (arguments=[args], run_shell $-args, esptool v5.7 offset suffixes)
  - [x] Milestone 4: green — `tests/run_examples.sh arduino_esp8266` exits 0 (both modes: `test //...`, `test -c opt //...`); `//arduino/...` 11/11; the shared-code re-runs (arduino_esp32, arduino_esp32_2x, root `build //...`) left to CI (developer, 2026-11-28)
  - [x] Acceptance: `//:sketch_elf_machine_test`
  - [x] Acceptance: `//:sketch_elf_test`
  - [x] Acceptance: `//:firmware_image_test`
  - [x] Acceptance: `//:prelink_ld_test`
  - [x] Acceptance: `//:generated_core_up_to_date_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — ESP8266 recipe
  - [ ] `docs/changesets/2026-11-28-arduino-n5-arduino-esp8266.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n5-arduino-esp8266-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **5 of 5** · [#19](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/19)
**Branch**: `pr-5-arduino` · **Base**: `pr-4-arduino`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The issue's second acceptance example: ESP8266, whose core needs a prelink step (`.ld.h` → `.ld`) the generator must express.

### Owned API surface

- `examples/arduino_esp8266/`: esp8266 3.0.2 core, `xtensa-lx106-elf` 3.0.4-gcc10.3 (both hosts), the generated core BUILD incl. the prelink linker-script generation, a WiFi + PubSubClient sketch via `arduino_project` (ESP8266 `elf2bin` path)
- any `board_gen` extension the prelink recipe needs (a `genrule` in the generated BUILD)

### Green wave

**Wave:** 3 of 3
**Node:** n5 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n4
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**no — blocked by n2 and n3** (generator, `arduino_project`).

### Trunk-merge safety

**When this PR merges alone:** A new example only; CI gains `example (arduino_esp8266)`.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `board_gen`, `arduino_library` | n2 | finished when this node starts green | uses / extends for prelink |
| `arduino_project` (ESP8266 `elf2bin`) | n3 | finished | uses it |

**Greenable independently?** **no — blocked by n2 and n3** (generator, `arduino_project`).

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_esp8266/**` | new |
| `arduino/board_gen` | prelink recipe support, if needed |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)


## Deferred Answers

| Record | Kind | Decision made |
|---|---|---|
| `docs/deferred-answers/2026-11-28-esp8266-sketch-symbols-unmangled.md` | Product | `//:sketch_elf_test` asserts `setup`/`loop` (the ESP8266 core declares them `extern "C"` — the mangled `_Z5setupv`/`_Z4loopv` no build of this core defines); awaiting supervisor review |

## Summary

Build an ESP8266 sketch with WiFi and PubSubClient on esp8266 3.0.2 / lx106 into a flashable image, with a generated core BUILD that includes the linker-script prelink step.

## Background

Issue #13 requirement 3 and acceptance (woodstalk's mqtt_touch_relay).

## Scope

In: the example, both hosts, prelink support in the generator. Out: OTA in CI.

## Technical Changes

### State A (Current)

- No ESP8266 support.

### State B (Target)

- `examples/arduino_esp8266` produces a `.bin` from a generated core.

### Delta (What's Changing)

#### `examples/arduino_esp8266`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh arduino_esp8266`
**Before:** recorded 2026-11-28 (commit 2): `bazel --nohome_rc test //...` in `examples/arduino_esp8266` fails at loading — today on the inherited `arduino_project` stub (`Error in fail: not implemented`, `TODO(pr-3)`); with n2/n3 green it fails on this node's own gaps: `core.BUILD` is a placeholder (no `:core`, no prelink rules).
**After:** exits 0.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_esp8266`.

## Acceptance Tests

- **sh_test**: the sketch ELF is Xtensa (`//:sketch_elf_machine_test`)
- **sh_test**: the ELF's symbol table defines `_Z5setupv`, `_Z4loopv`, `_ZN12PubSubClient7publishEPKcS1_` and the SDK's `wifi_station_set_config` (`//:sketch_elf_test`)
- **sh_test**: the `.bin` has a valid ESP8266 image header (magic `0xE9`) (`//:firmware_image_test`)
- **sh_test**: `@esp8266_core//:local.eagle.app.v6.common.ld` and `:local.eagle.flash.ld` are produced from the core's `.ld.h` files by the lx106 preprocessor (`//:prelink_ld_test`)
- **sh_test**: re-running `board_gen` reproduces the checked-in core BUILD (`//:generated_core_up_to_date_test`)

## Technical Debt & Production Readiness

- Only `esp8266_nodemcu`-style boards tested.

## Decisions & Trade-offs

- **Pins** (esp8266 3.0.2 index, taken from the GitHub release because arduino.esp8266.com resets TLS from the developer machine): core `esp8266-3.0.2.zip` `653add97…eb9c` (verified by download); `xtensa-lx106-elf` 3.0.4-gcc10.3-1757bed for linux-x86_64 `0a8819d7…5fa6` and macos-x86_64 `5a0b00ca…116a`; PubSubClient v2.8 `f94bdfdc…3b3d`. Tool prefix `xtensa-lx106-elf-`.
- **No macOS arm64 lx106 build exists**: macOS arm64 hosts use the x86_64 build (Rosetta); the archive is declared for both macOS hosts.
- **Board `nodemcuv2`** (issue #13's `esp8266_nodemcu` is not a board id; `nodemcu`/`nodemcuv2` share a variant), menu `eesz=4M2M`.
- **Prelink** (`recipe.hooks.linking.prelink.1–4`): the core preprocesses `tools/sdk/ld/eagle.flash.4m2m.ld` and `eagle.app.v6.common.ld.h` with the lx106 `gcc -CC -E -P -DVTABLES_IN_FLASH` into `local.eagle.flash.ld` / `local.eagle.app.v6.common.ld`; `board_gen` emits two rules that run that preprocessor in the xtensa configuration and pass the results as link inputs.
- **Image**: n3 assembles elf2bin.py's layout from esptool's `elf2image --chip esp8266` outputs (no Python).
- **Green additions decided without review** (2026-11-28): `arduino_project` gains the `eboot` pass-through (default None — the esp8266 image needs the core's `bootloaders/eboot/eboot.elf`; n3's macro never threaded it); three latent esp8266 bugs in `_elf2image`/`_firmware_esp8266` fixed (`arguments=[args]`; the `run_shell` `$`-arguments start at the esptool path; the output case matches esptool v5.7's offset suffixes `0x00000.bin`/`0x01010.bin`); the boardgen shared-variant test's assertion moved from the hdrs glob (now whole-core) to the `srcs` glob.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
