# Changeset: LoRa example — RadioLib 8.0.0 as an external dependency, linked into an ESP32 sketch and tested on the host from the same archive

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new example with two toolchains (xtensa gcc 8.4 and zig) over one external archive, a generated core, firmware and an emulated-radio host test

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — the base's own red is its predecessors' stubs (n2–n5 red commits), expected; the root module builds
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · `examples/arduino_lora` (commit 2)
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 5/5 green @ 505600d (row closed by the following commit)
  - [x] Milestone 1: `radiolib.BUILD` host build (`srcs = glob(["src/**/*.cpp"])`) — `//:radiolib_host_test` passes
  - [x] Milestone 2: `core.BUILD` generated with board_gen (n4's arguments) and checked in
  - [x] Milestone 3: the sketch links RadioLib through `arduino_library` and `arduino_project`; firmware image produced
  - [x] Milestone 4: `tests/run_examples.sh arduino_lora` exits 0
  - [x] Acceptance: `//:sketch_elf_machine_test`
  - [x] Acceptance: `//:sketch_elf_test`
  - [x] Acceptance: `//:firmware_image_test`
  - [x] Acceptance: `//:radiolib_host_test`
  - [x] Acceptance: `//:generated_core_up_to_date_test`
- [wf 4] ⛔ 2026-11-28 `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready · halted: verification red — 4/5 acceptance tests pass but `//:generated_core_up_to_date_test` fails because the BASE's board_gen cannot generate the real arduino-esp32 2.0.14 core: n5's green commit (`1b8a581`, since merged into `origin/pr-5-arduino`) added `recipeDefines("recipe.c.o.pattern")` to `arduino/boardgen/boardgen.go`, whose `flagTokens` now treats the compile recipe's `@{build.path}/build_opt.h` (from `{build.opt.path}`) as a readable response file and dies (`board_gen: reading response file {build.path}/build_opt.h: … no such file or directory` — reproducible with a bare `bazel run @bazel_cc_hermetic//arduino:board_gen` on the core); n5's boardgen also changed the 2.x hdrs glob shape (`arduino/testdata/golden/core_2x_esp32.BUILD` moved to a broad `**/*.h` glob), so the checked-in `core.BUILD` is stale under the new generator even once the crash is fixed. This red is the base's, not this branch's: n6's green ran on the pre-`1b8a581` boardgen (genuine 5/5 then), and PR #19's own CI is failing exactly this way (`example (arduino_esp32)`, `example (arduino_esp32_2x)` linux+macos, `example (arduino_esp8266, macos-latest)`). The fix belongs to n5's stage F (`/fix-pr` on #19 owns `arduino/boardgen/`); solving it here would collide with n5's in-flight fix. Options: (a) let #19's `/fix-pr` fix board_gen and regenerate the affected examples' `core.BUILD` (including `examples/arduino_lora`), then a single-mode `/pr-stack-rebase` here picks it up and `/pr-wrap` re-runs from step 1 — the rebased branch and this halt are already pushed, or (b) solve the boardgen fix in this PR (touches predecessor-owned `arduino/boardgen/` and n4's example `core.BUILD` — discouraged, collision risk with n5's fix). Rebase note: the single-mode `/pr-stack-rebase` onto `origin/pr-5-arduino` completed clean — the six n6-only commits replayed (`--onto origin/pr-5-arduino cf9652d^`, the old n5/n4 ancestor commits dropped), leak check passed, force-pushed with lease.
  - [x] Verification executed — result recorded: `tests/run_examples.sh arduino_lora` → 4/5 pass, `//:generated_core_up_to_date_test` FAIL (base board_gen regression above; log in `tmp/wrap-arduino_lora.log`)
  - [ ] `docs/features/arduino.md` — external libraries: pin, `arduino_library`, and the same archive for the host
  - [ ] `docs/changesets/2026-11-28-arduino-n6-arduino-lora-radiolib.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n6-arduino-lora-radiolib-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **6 of 6** · [#23](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/23)
**Branch**: `pr-6-arduino` · **Base**: `pr-5-arduino`
**Successor**: `none — top of stack`. This PR: https://github.com/mantasindrasius/bazel-cc-hermetic/pull/23.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: An external Arduino library is a consumer recipe, not new rule API: it needs every Arduino piece below it (library macro, project wrapper, a 2.x core), so it sits on top as a new example.

### Owned API surface

- `examples/arduino_lora/**` — RadioLib 8.0.0 `http_archive` with `radiolib.BUILD` (`:radiolib` via `arduino_library`, `:radiolib_host` as a plain `cc_library`), the TTGO LoRa32 SX1276 sketch via `arduino_project`, the emulated-SX127x host test, the generated `core.BUILD` for arduino-esp32 2.0.14
- `docs/features/arduino.md` § external libraries (at wrap)

### Green wave

**Wave:** 4 of 4
**Node:** n6 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 (#14) → n3 (#17)      n2 (#15) → n4 (#18), n5 (#19)      n3 (#17) → n4 (#18), n5 (#19), n6      n4 (#18) → n6

### Greenable independently?

**no — blocked by n2 (#15), n3 (#17) and n4 (#18)**: the RadioLib build uses n2's `arduino_library`, the sketch uses n3's `arduino_project`, and the ESP32 2.0.14 core, toolchain archives and `core.BUILD` recipe are n4's.

### Trunk-merge safety

**When this PR merges alone:** A new example only. Linux CI gains `example (arduino_lora)`; macOS CI picks it up as well (its archives cover linux-x86_64, macos-aarch64 and macos-x86_64, as n4's do).

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `arduino_library` (signature `name, deps, copts, defines`) | n2 (#15) | finished when this node starts green | calls it in `radiolib.BUILD`; the core goes in `deps` |
| `board_gen` | n2 (#15) | finished | generates `core.BUILD` with n4's arguments |
| `arduino_project`, `arduino_firmware`, `tests/checks/esp_image.sh` | n3 (#17) | finished | uses them |
| ESP32 2.0.14 core + esp-2021r2-patch5 toolchain archives and the `core.BUILD` recipe | n4 (#18) | finished | copies the pins and the board_gen arguments |
| `cc_target_binary` (toolchain by target name) | n1 (#14) | finished | used through `arduino_project` |

**Greenable independently?** **no — blocked by n2 (#15), n3 (#17) and n4 (#18)**: the RadioLib build uses n2's `arduino_library`, the sketch uses n3's `arduino_project`, and the ESP32 2.0.14 core, toolchain archives and `core.BUILD` recipe are n4's.

## Prerequisites

Cross-check (`/add-to-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `pr-5-arduino`, plus the records the lower #arduino nodes added on their branches:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md`, `…-wasi-sysroot-cxx-include-anchor.md` | not related — `cc/` clang/wasi (#bzlmod n11/n13) | ➖ **Unchanged** — this change touched no `cc/` file; the records stay as they are |
| `docs/deferred-answers/*` (5 records) | not related — none touches `arduino/` or an Arduino example | ➖ **Unchanged** — none of the five concerns this node's surface; all five stay as they are |
| `docs/todo/2026-11-28-arduino-n2-generated-core-example-wiring.md` (on `pr-2-arduino`, being closed by n2's green) | not related — the 1.0.6 example; this node generates its core the n4 way | ➖ **Unchanged** — this node's `core.BUILD` is board_gen output (n4's recipe), the n2 record's 1.0.6 wiring is not this node's work |
| `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` (on `pr-2-arduino`) | **relevant, settled**: the generated core uses the recipe's link group and declares its ld scripts directly — this node's `core.BUILD` is board_gen output, so it inherits that shape | ✅ **Resolved by inheritance** — the checked-in `core.BUILD` is board_gen output (byte-identical to `examples/arduino_esp32_2x`'s), so the recipe's link group and direct `ld_scripts` declaration hold here without any work; `//:generated_core_up_to_date_test` pins it |

One new record opened during green: `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` (⚠ during — the opt-mode failure of `//:radiolib_host_test` exposed that the zig family carries no date redaction; the consumer-side redaction in `radiolib.BUILD` is the workaround, the `cc/` fix stays with `cc/`'s owner).

No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_lora/MODULE.bazel` | new: xtensa gcc 8.4 + zig archives, `esp32` + host targets, core and RadioLib archives |
| `examples/arduino_lora/radiolib.BUILD` | new: one archive, two builds |
| `examples/arduino_lora/BUILD.bazel` | new: sketch + tests |
| `examples/arduino_lora/src/main.cpp` | new: SX1276 beacon sketch |
| `examples/arduino_lora/host/*` | new: emulated SX127x HAL + host test |
| `examples/arduino_lora/core.BUILD` | new: generated by board_gen at green |
| `examples/arduino_lora/tests/*.sh` | new: copies of n4's checks |
| `docs/features/arduino.md` | wrap: external libraries |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n6-arduino-lora-radiolib.md](./PRD-2026-11-28-arduino-n6-arduino-lora-radiolib.md)

## Summary

Show how a consumer uses an external Arduino library: RadioLib 8.0.0 (LoRa) is pinned once, wrapped with `arduino_library` and linked into an ESP32 + SX1276 sketch, and the **same archive** is built as a plain `cc_library` for the host toolchain, where a `cc_test` runs it against an emulated SX1276.

## Background

The developer asked (2026-11-28, during the #arduino run): "for Arduino, let's also add examples of i.e. how to use an external dependency. For instance, RadioLib for LoRa". Earlier they asked for one library used by the main toolchain and by Arduino in a single workspace, with a test that runs it. n4 covers a small library (PubSubClient) on ESP32 only; nothing shows a library that is also built and executed for the host.

## Scope

In: `examples/arduino_lora`, the feature-doc section. Out: new rule API, real radio hardware or over-the-air tests, LoRaWAN, other boards.

## Technical Changes

### State A (Current)

- `arduino_library` (n2) and `arduino_project` (n3) exist; n4 links PubSubClient into an ESP32 2.0.14 sketch.
- No example builds an external library for two toolchains from one archive, and no example runs an Arduino library's code.

### State B (Target)

- `examples/arduino_lora` links RadioLib's SX1276 driver into an ESP32 firmware image (`.bin`).
- `//:radiolib_host_test` builds RadioLib's generic platform with zig and runs it against `FakeSx127xHal`: `begin()` finds the chip, `getTimeOnAir(10)` is 168960 µs (datasheet formula), `transmit()` writes exactly the payload bytes to the FIFO.

### Delta (What's Changing)

#### `examples/arduino_lora`
- New example; `radiolib.BUILD` gets the host `srcs`, `core.BUILD` is generated with board_gen.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh arduino_lora`
**Before** (pass 2, 2026-11-28, on `pr-6-arduino` over the stubbed `pr-5-arduino`):
- `bazel test //...` in `examples/arduino_lora` → exit 1 at loading: `Error in fail: not implemented  # TODO(pr-3): expand into the six targets above` (n3's `arduino_project` stub; n2's `arduino_library` stub would fail next, at `@radiolib` loading).
- The host test alone (probe copy without the Arduino targets) → exit 1 at link, the right reason: `ld.lld: error: undefined symbol: SX1276::begin(ConfigLoRa_t const&)`, `SX127x::getTimeOnAir(unsigned long)`, `SX127x::transmit(…)`, `RadioLibHal::RadioLibHal(…)` — `:radiolib_host` has headers only.
- Probe of the green route: the same copy with `srcs = glob(["src/**/*.cpp"])` → `//:radiolib_host_test PASSED` (begin OK, 168960 µs, payload in FIFO). The test is right; the work left is the build.
**After:** exits 0.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_lora` (both modes in `run_examples.modes`). No hardware; the radio is emulated at the SPI register level.

## Acceptance Tests

- **sh_test**: the sketch ELF is Xtensa (e_machine 94) (`//:sketch_elf_machine_test`)
- **sh_test**: the sketch ELF defines `app_main`, `_Z5setupv`, `_Z4loopv`, `SX1276::begin(ConfigLoRa_t const&)` and `SX127x::transmit` (`//:sketch_elf_test`)
- **sh_test**: the `.bin` has a valid ESP image header (`//:firmware_image_test`)
- **cc_test**: RadioLib built for the host from the same archive runs against an emulated SX1276: begin OK, time on air 168960 µs, payload bytes in the FIFO (`//:radiolib_host_test`)
- **sh_test**: re-running `board_gen` with the recorded arguments reproduces the checked-in `core.BUILD` (`//:generated_core_up_to_date_test`)

## Technical Debt & Production Readiness

- The radio is emulated (register file + FIFO capture); real RF behaviour is not tested.
- RadioLib's ESP-IDF/RPi HALs under `src/hal/` compile to nothing on both builds (guarded by platform macros); they are not exercised.

## Decisions & Trade-offs

- **New external dependency: RadioLib 8.0.0** (`jgromes/RadioLib`, tag archive, sha256 `82e3c968…60df`). The developer asked for it on 2026-11-28 (their words are the consent, `AGENTS.md` § ASK); it is the newest release (2026-11-07), older than two weeks.
- **One archive, two builds** in one `radiolib.BUILD`: the developer asked for one library used by the main toolchain and by Arduino in a single workspace. RadioLib's `BuildOpt.h` selects its "Generic" platform when `ARDUINO` is not defined, so the host build needs no patch.
- **Host toolchain: zig** (linux-x86_64, macos-aarch64, macos-x86_64 archives, the pins of `examples/zig`), so the example runs on every CI host n4 runs on.
- **The emulated SX127x** follows the datasheet's SPI framing (address byte, bit 7 = write, auto-increment except the FIFO) and RegVersion 0x12; the expected time on air is computed from the datasheet formula in the test, not taken from RadioLib. Validated before commit: with the sources compiled the test passes under the example's zig toolchain.
- **`arduino_library(deps = [core])`**, n2's delivered signature (n4's red uses a `core =` keyword; whichever n4 ends with, this node follows n2's macro).

### Decisions taken during green (2026-11-28, #yolo)

- **The red commit guessed two API details against the stubs; both were fixed to the delivered signatures** (`977e1a6`): `arduino_project(libraries = …)` — no such attribute — became `deps = ["@radiolib"]` (n3's delivered `deps`); `firmware_image_test` passed no `chip` argument to `esp_image.sh` (which requires one) and got the n4 shape (`esp32 0x10000`, the app image inside the merged flash image); `generated_core_up_to_date_test` gained the `@esp32_core//:core_dir` data n4's twin passes (board_gen needs the whole core directory). No acceptance assertion was weakened — each fix makes the test run as it was meant to.
- **`flash_mode = "qio"`, `flash_freq = "80m"` and `bootloader_qio_80m.elf`** on the sketch: the esp32 board's defaults the generated core was built for (menus FlashMode=qio, FlashFreq=80), matching `examples/arduino_esp32_2x` exactly.
- **`:radiolib` also deps on `@esp32_core//:SPI`**: RadioLib's `Module.h` includes `SPI.h`, the core's bundled SPI library (RadioLib's declared Arduino dependency).
- **The host build redacts the date macros** (`radiolib.BUILD` `copts`): the zig family carries no date redaction and zig's driver rejects `__DATE__` expansion in opt; the toolchain-level fix is recorded in `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` and stays with `cc/`'s owner.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
