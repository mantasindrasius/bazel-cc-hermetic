# Changeset: Adafruit nRF52 1.7.0 on the Feather nRF52840: a board_gen-generated core, a sketch, and a Renode run

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — Adafruit's platform (SoftDevice linker scripts, TinyUSB and nRFCrypto submodules) through board_gen, emulator test with the SoftDevice image

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · red commit
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 5/5 green @ 66650b0
  - [x] Milestone 1: board_gen generates the Adafruit core (`feather52840`); submodules wired; n2 goldens unchanged — commit `74acc8b` (`--submodule` mapping, `:core_headers`, the legacy bundled libraries, the tool-resolved `-l`, the `:ld_dir` INCLUDE resolution; `//arduino/...` 13/13, the n2/n4/n5/n7 goldens byte-identical; nRFCrypto stays pinned-only, see `docs/deferred-answers/2026-11-28-arduino-n8-nrfcrypto-pinned-only.md`)
  - [x] Milestone 2: the sketch links (SoftDevice S140 linker script) — `-Ofast` carried in the target's copts (see Green facts); the INCLUDE'd `nrf52_common.ld` resolves
  - [x] Milestone 3: Renode run green with the SoftDevice image — the S140 6.1.1 hex loads before the app ELF and `uart0` prints the line (no Renode blocker: no deferred answer needed)
  - [x] Acceptance: `//:generated_core_up_to_date_test`
  - [x] Acceptance: `//:sketch_renode_uart_test`
  - [x] Acceptance: ELF tests (machine 40, vectors 0x00026000, symbols — `setup`/`loop` with C linkage, see `docs/deferred-answers/2026-11-28-arduino-n8-sketch-symbols-unmangled.md`)
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — Adafruit nRF52
  - [ ] `docs/changesets/2026-11-28-arduino-n8-arduino-nrf52.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n8-arduino-nrf52-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **8 of 8** · #29
**Branch**: `pr-8-arduino` · **Base**: `pr-7-arduino`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The third Arduino platform family (Nordic via Adafruit) — its own recipe quirks, submodules and SoftDevice.

### Owned API surface

- `examples/arduino_nrf52/**` — MODULE (Adafruit_nRF52_Arduino 1.7.0 + its submodules Adafruit_TinyUSB_Arduino and Adafruit_nRFCrypto at the 1.7.0 commits, CMSIS 6.3.0, xPack gcc ×3 hosts, Renode ×2), the generated `core.BUILD` + up-to-date test, `src/main.cpp`, ELF and Renode tests
- `arduino/boardgen` changes Adafruit's platform needs (owned here, if any)

### Green wave

**Wave:** 3 of 4
**Node:** n8 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n4 (#18), n5 (#19), n7
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 (#14) → n3 (#17)      n2 (#15) → n4 (#18), n5 (#19), n7, n8      n3 (#17) → n4 (#18), n5 (#19), n6 (#23), n7, n8      n4 (#18) → n6 (#23)

### Greenable independently?

**no — blocked by n3 (#17)**: the sketch uses `arduino_project`. n2 (#15) is green.

### Trunk-merge safety

**When this PR merges alone:** A new example; generator changes keep the n2 goldens passing.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `board_gen` | n2 (#15) | finished (green ✅) | generates `core.BUILD`; owns the generator changes this core needs |
| `arduino_project`, `arduino_firmware` | n3 (#17) | stubs until n3's green | uses them; the red fails on n3's stub |

**Greenable independently?** **no — blocked by n3 (#17)**: the sketch uses `arduino_project`. n2 (#15) is green.

## Prerequisites

Cross-check (`/add-to-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `pr-6-arduino`, plus the records the lower #arduino nodes added on their branches:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-{clang-static-cxx-runtime-untested,macos-x86-64-hosts-untested,wasi-sysroot-cxx-include-anchor}.md` | not related — `cc/` (#bzlmod n11–n13) | ➖ **Unchanged** — the change touches no `cc/` surface; records untouched |
| `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` (on `pr-2-arduino`) | **relevant, settled**: generated cores declare their ld scripts directly and wrap the archive libraries in the recipe's link group — this node's `core.BUILD` is `board_gen` output and inherits that shape; the STM32duino and Adafruit recipes also use `-Wl,--start-group … --end-group` | ➖ **Unchanged** — the settled shape applied: the generated `core.BUILD` (Green row) declares the ld scripts directly and wraps the group; the record stays (it is history) |
| `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` | **relevant, settled**: a relocated gcc 15 takes `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` | ➖ **Unchanged** — applied in this example's MODULE (the `arm_gcc` compiler's env, red commit); record stays |
| `docs/deferred-answers/2026-11-28-which-compiler-fixture-opt.md` (on `pr-1-arduino`) | not related — the multi_toolchain fixture | ➖ **Unchanged** — record untouched |
| other `docs/deferred-answers/*` | not related | ➖ **Unchanged** — records untouched; two new ones opened by this Green row: `2026-11-28-arduino-n8-sketch-symbols-unmangled.md`, `2026-11-28-arduino-n8-nrfcrypto-pinned-only.md` |

The Cortex-M toolchain and emulator pattern are planned in the `#cortexm` stack (#24–#26): this node copies the xPack gcc / QEMU / Renode pins and the UART runner from `examples/stm32_cube` (#24) rather than depending on it. No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_nrf52/**` | new |
| `arduino/boardgen/*` | only what Adafruit's platform needs |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n8-arduino-nrf52.md](./PRD-2026-11-28-arduino-n8-arduino-nrf52.md)

## Summary

Generate the Adafruit nRF52 1.7.0 core for the Feather nRF52840 Express with `board_gen`, build a sketch that prints on `Serial1` (UARTE0), and run it in Renode (`nrf52840`) with the core's SoftDevice image loaded first.

## Background

The developer asked for nRF52 Arduino examples (2026-11-28).

## Scope

In: the core and its two submodules, the generator changes, the sketch, ELF and Renode tests. Out: USB CDC `Serial` (TinyUSB needs a USB device model), BLE, DFU upload.

## Technical Changes

### State A (Current)

- No nRF52 Arduino example.

### State B (Target)

- `examples/arduino_nrf52`: `core.BUILD` generated and up to date; `:sketch_elf` is ARM with its vectors at the SoftDevice application start (0x26000 for S140 6.1.1) and defines `setup`/`loop`; it prints `arduino_nrf52: hello from Feather nRF52840` on `uart0` in Renode with the bootloader+SoftDevice hex loaded first.

### Delta (What's Changing)

#### `examples/arduino_nrf52`
- New example.

#### `arduino/boardgen`
- Adafruit platform support where needed.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh arduino_nrf52`
**Before:** red commit: loading fails on n3's `arduino_project` stub; `core.BUILD` is a placeholder.
**After:** all tests pass on Linux; macOS runs the ELF tests.

### Red evidence (2026-11-28, pass 2)

`bazel --nohome_rc test //...` in `examples/arduino_nrf52` on linux-x86_64: the package fails at loading with `Error in fail: not implemented` from n3's `arduino_project` stub (`TODO(pr-3)`), the right reason on this base; `core.BUILD` is a placeholder (exports `boards.txt`, `platform.txt` and the bootloader + SoftDevice hex). Archive sha256 taken by streaming and top directories checked (`Adafruit_nRF52_Arduino-1.7.0/`, `Adafruit_TinyUSB_Arduino-9806375c…/`, `Adafruit_nRFCrypto-2be11062…/`, `CMSIS_6-6.3.0/`).

### Red evidence (2026-11-28, pass 2)

`bazel --nohome_rc test //...` in `examples/arduino_nrf52` on linux-x86_64: the package fails at loading with `Error in fail: not implemented` from n3's `arduino_project` stub (`TODO(pr-3)`), the right reason on this base; `core.BUILD` is a placeholder (exports `boards.txt`, `platform.txt` and the bootloader + SoftDevice hex). Archive sha256 taken by streaming and top directories checked (`Adafruit_nRF52_Arduino-1.7.0/`, `Adafruit_TinyUSB_Arduino-9806375c…/`, `Adafruit_nRFCrypto-2be11062…/`, `CMSIS_6-6.3.0/`).

Planning facts for green: the Feather's app region starts at **0x26000** (`cores/nRF5/linker/nrf52840_s140_v6.ld`: FLASH 0x26000, RAM 0x20006000); `Serial1` is UARTE0 on pins 0/1; the Renode runner takes a sixth argument, a hex loaded before the ELF (`sysbus LoadHEX`), for the SoftDevice. From `#cortexm` n1/n2: not `freestanding`; Renode's `nrf52840.repl` boots an nRF52840 ELF (n2 red: PC 0x2C5, SP 0x20040000).

Green facts as they landed (2026-11-28): the generated core is recipe-driven like STM32duino's (`build.flags.nrf` carries the defines/includes; the combine recipe wraps the link group); the `{compiler.arm.cmsis.*}` tool is the platform's `CMSIS-5.7.0` name mapped onto the CMSIS_6 pin; the TinyUSB submodule maps with a new `--submodule <dir>=<label>` whose mapped library compiles against the generated `:core_headers` (the core's sources call into it), the legacy bundled libraries (SPI, Wire, …) are emitted for it, and the `-larm_cortexM4lf_math` the recipe carries but the core never references is provided by the mapped tool's label instead of a broken `-l`; the -T linker script's `INCLUDE "nrf52_common.ld"` resolves through the generated `:ld_dir` tree artifact (ld searches INCLUDE files in the CWD and the -L directories only). The board's recipe always compiles at `-Ofast`, and the target's copts carry it: at -O0 the out-of-line base constructor of `HardwareSerial` (whose virtuals are declared but defined nowhere in the core) survives and references its never-emitted vtable, which the -Ofast build inlines away. The sketch's `setup`/`loop` have C linkage (`Arduino.h:23-44` wraps the declarations in `extern "C"`), recorded in `docs/deferred-answers/2026-11-28-arduino-n8-sketch-symbols-unmangled.md` like n7's.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_nrf52`, plus `bazel test //arduino/...` for the generator changes.

## Acceptance Tests

- **sh_test**: `//:generated_core_up_to_date_test`
- **sh_test**: `//:sketch_elf_machine_test` (40), `//:sketch_vectors_test` (0x00026000)
- **sh_test**: `//:sketch_elf_test` — `setup`, `loop` (C-linkage names; deferred answer `docs/deferred-answers/2026-11-28-arduino-n8-sketch-symbols-unmangled.md`)
- **sh_test**: `//:sketch_renode_uart_test` (Linux) — Renode prints the line on `uart0` (SoftDevice hex loaded first)

## Technical Debt & Production Readiness

- Renode is Linux-only.
- `Serial` (USB CDC) is not exercised; the sketch prints on `Serial1`.

## Decisions & Trade-offs

- **Submodules as separate pinned archives** at the commits the 1.7.0 tag records (`Adafruit_TinyUSB_Arduino` `9806375c`, `Adafruit_nRFCrypto` `2be11062`): GitHub tag tarballs omit submodules.
- **SoftDevice in Renode:** the app calls `sd_*` SVCs, so the Renode script loads the core's `bootloader/feather_nrf52840_express/*_s140_6.1.1.hex` before the app ELF. If Renode cannot run the SoftDevice, green records a deferred answer with options (e.g. a sketch built without SoftDevice calls) — never a silent skip.
- **Compiler:** the xPack gcc 15.2.1; Adafruit names gcc 9-2019q4 — if the core does not build with 15, green pins the index's toolchain (consented as part of the request).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
