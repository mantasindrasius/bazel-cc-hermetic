# Changeset: STM32duino 3.1.0 on the Nucleo-F411RE: a board_gen-generated core, a sketch, and UART runs in QEMU and Renode

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a second Arduino platform family for board_gen (STM32duino's platform.txt/boards.txt, menus), four archives, emulator tests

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
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 6/6 green @ 86a8c3a
  - [x] Milestone 1: board_gen generates the STM32duino core (`Nucleo_64`, `pnum=NUCLEO_F411RE`); goldens added for it; n2 goldens unchanged — commit `77212f9` (`//arduino/...` 12/12, the n2 goldens byte-identical, `board_gen_2x_recipe_test` wired in)
  - [x] Milestone 2: the sketch links with the xPack gcc — the generated core + SrcWrapper + `@arduino_api` compile and link (`:sketch_elf`, commit of this row)
  - [x] Milestone 3: Renode and QEMU UART runs green — the sketch stays on the reset clock via the board's weak `SystemClock_Config` override (see Decisions); both emulators print the line
  - [x] Acceptance: `//:generated_core_up_to_date_test`
  - [x] Acceptance: `//:sketch_renode_uart_test`
  - [x] Acceptance: `//:sketch_qemu_uart_test`
  - [x] Acceptance: ELF tests (machine 40, vectors 0x08000000, symbols — `setup`/`loop` with C linkage, see Deferred Answers)
- [wf 4] ⏳ 2026-11-28 `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [x] Rebased onto `origin/pr-6-arduino` (13dbf78), leak-free (this PR's commits only), pushed (`/pr-stack-rebase` single mode)
  - [x] Verification executed — result recorded: `//arduino/...` 13/13, arduino_stm32 6/6, arduino_esp32 8/8, arduino_esp32_2x 4/4, arduino_esp8266 5/5, arduino_lora 5/5 (each example's output base expunged after its run); buildifier not installed on this machine — skipped, stated
  - [ ] `docs/features/arduino.md` — STM32duino
  - [ ] `docs/changesets/2026-11-28-arduino-n7-arduino-stm32duino.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n7-arduino-stm32duino-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **7 of 8** · #28
**Branch**: `pr-7-arduino` · **Base**: `pr-6-arduino`
**Successor**: `pr-8-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A new Arduino platform family proves board_gen is generic: STM32duino's recipes, its `Nucleo_64` board with the `pnum` menu, and an ARM toolchain.

### Owned API surface

- `examples/arduino_stm32/**` — MODULE (STM32duino 3.1.0, CMSIS 6.3.0, CMSIS-DSP 1.17.0, CMSIS-NN 7.0.0, xPack gcc 15.2.1 ×3 hosts, xPack QEMU 9.2.4 ×3, Renode 1.17.0 ×2), the generated `core.BUILD` + up-to-date test, `src/main.cpp` sketch, ELF and UART tests
- `arduino/boardgen` changes STM32duino needs (owned here, if any: `{build.system.path}`, `{build.variant.path}`, `-Wl,--default-script`, the `pnum` menu)

### Green wave

**Wave:** 3 of 4
**Node:** n7 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n4 (#18), n5 (#19), n8
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 (#14) → n3 (#17)      n2 (#15) → n4 (#18), n5 (#19), n7, n8      n3 (#17) → n4 (#18), n5 (#19), n6 (#23), n7, n8      n4 (#18) → n6 (#23)

### Greenable independently?

**no — blocked by n3 (#17)**: the sketch uses `arduino_project`. n2 (#15) is green.

### Trunk-merge safety

**When this PR merges alone:** A new example (and generator changes kept backward-compatible: the n2 goldens must still pass).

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
| `docs/todo/2026-11-28-{clang-static-cxx-runtime-untested,macos-x86-64-hosts-untested,wasi-sysroot-cxx-include-anchor}.md` | not related — `cc/` (#bzlmod n11–n13) | ➖ **Unchanged** — nothing here touches those areas |
| `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` (on `pr-2-arduino`) | **relevant, settled**: generated cores declare their ld scripts directly and wrap the archive libraries in the recipe's link group — this node's `core.BUILD` is `board_gen` output and inherits that shape; the STM32duino and Adafruit recipes also use `-Wl,--start-group … --end-group` | ✅ **Resolved for this PR** — the STM32duino core.BUILD (commit `77212f9`, regenerated this row) keeps that shape; the record itself is not this PR's to close |
| `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` | **relevant, settled**: a relocated gcc 15 takes `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` | ✅ **Resolved for this PR** — the example's `cc.compiler(env = …)` (red commit) built and linked the core and sketch with xPack gcc 15.2.1 |
| `docs/deferred-answers/2026-11-28-which-compiler-fixture-opt.md` (on `pr-1-arduino`) | not related — the multi_toolchain fixture | ➖ **Unchanged** |
| other `docs/deferred-answers/*` | not related | ➖ **Unchanged** |
| `docs/deferred-answers/2026-11-28-arduino-n7-elf-symbol-mangling.md` (written by this row) | — | ⚠ **New** — the red `sketch_elf_test` expected the ESP mangling (`_Z5setupv`); this family's sketches define `setup`/`loop` with C linkage (ArduinoCore-API's `Common.h` declares them in `extern "C"`). Test args corrected, awaiting supervisor |
| `docs/todo/2026-11-28-arduino-project-esp-image-only.md` (written by this row) | — | ⚠ **New** — `arduino_project` cannot express an imageless board (its `arduino_firmware` assembles esptool images only); the example uses the imageless wiring the macro itself expands to. Future enhancement |

The Cortex-M toolchain and emulator pattern are planned in the `#cortexm` stack (#24–#26): this node copies the xPack gcc / QEMU / Renode pins and the UART runner from `examples/stm32_cube` (#24) rather than depending on it. No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_stm32/**` | new |
| `arduino/boardgen/*` | only what STM32duino needs; new golden fixtures for it |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n7-arduino-stm32duino.md](./PRD-2026-11-28-arduino-n7-arduino-stm32duino.md)

## Summary

Generate the STM32duino 3.1.0 core for the Nucleo-F411RE (`Nucleo_64`, menu `pnum=NUCLEO_F411RE`) with `board_gen`, build a sketch that prints on `Serial` (USART2), and run it in QEMU (`netduinoplus2`) and Renode (`stm32f412`).

## Background

The developer asked for STM32 Arduino examples (2026-11-28) on the same F411 as the native `#cortexm` n1.

## Scope

In: the core, the generator changes, the sketch, ELF and emulator tests. Out: upload (STM32CubeProgrammer), USB CDC, other boards.

## Technical Changes

### State A (Current)

- board_gen handles ESP-style cores only; no STM32 Arduino example.

### State B (Target)

- `examples/arduino_stm32`: `core.BUILD` generated and up to date; `:sketch_elf` is ARM with vectors at 0x08000000 and defines `setup`/`loop`; it prints `arduino_stm32: hello from Nucleo-F411RE` on USART2 in Renode (Linux) and in QEMU (the sketch stays on the reset clock — see Decisions).

### Delta (What's Changing)

#### `examples/arduino_stm32`
- New example.

#### `arduino/boardgen`
- STM32duino platform support where needed.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh arduino_stm32`
**Before:** red commit: loading fails on n3's `arduino_project` stub; `core.BUILD` is a placeholder.
**After:** all tests pass on Linux; macOS runs all but Renode.

### Red evidence (2026-11-28, pass 2)

`bazel --nohome_rc test //...` in `examples/arduino_stm32` on linux-x86_64: the package fails at loading with `Error in fail: not implemented` from n3's `arduino_project` stub (`TODO(pr-3)`), the right reason on this base; `core.BUILD` is a placeholder that exports only `boards.txt` and `platform.txt`, so nothing links until board_gen writes it. Every archive's sha256 was taken by streaming and its top directory checked (`Arduino_Core_STM32-3.1.0/`, `CMSIS_6-6.3.0/`, `CMSIS-DSP-1.17.0/`, `CMSIS-NN-7.0.0/`); the xPack gcc, QEMU and Renode pins are the ones `examples/stm32_cube` (#24) runs green-path in its red (ELF built, both emulators boot the image).

Findings for green, from `#cortexm` n1's red: the target is **not** `freestanding` (that renders `-nostdlib`; newlib then misses `_init`); Renode's console needs its stdin held open (the runner does it); the runner takes `netduinoplus2:1` to put the UART file on QEMU's second serial (USART2).

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_stm32`, plus `bazel test //arduino/...` for the generator changes.

## Acceptance Tests

- **sh_test**: `//:generated_core_up_to_date_test` — board_gen reproduces `core.BUILD`
- **sh_test**: `//:sketch_elf_machine_test` (40), `//:sketch_vectors_test` (0x08000000)
- **sh_test**: `//:sketch_elf_test` — `setup`, `loop` (C linkage — see Deferred Answers), `main`, `Reset_Handler`
- **sh_test**: `//:sketch_renode_uart_test` (Linux) — Renode `stm32f412` prints the line on `usart2`
- **sh_test**: `//:sketch_qemu_uart_test` — QEMU `netduinoplus2` prints the line (serial index 1 = USART2)

## Deferred Answers

| Record | Question |
|---|---|
| `docs/deferred-answers/2026-11-28-arduino-n7-elf-symbol-mangling.md` | `sketch_elf_test`'s expected spelling of the sketch's entry points: the red test carried the ESP cores' C++ mangling (`_Z5setupv`, `_Z4loopv`); STM32duino sketches define them with C linkage. Corrected to `setup`/`loop`, awaiting supervisor |

## Technical Debt & Production Readiness

- Renode is Linux-only.

## Decisions & Trade-offs

- **Same chip as `#cortexm` n1** (F411), so the native and Arduino examples compare directly.
- **QEMU:** resolved during green, without weakening the test. The board's weak `SystemClock_Config` (the variant's HSE-BYPASS + PLL config waits on RCC ready flags QEMU's F405 machine has no model for) is overridden with a no-op **in the QEMU test's binary only** (`sketch_qemu_sketch`/`sketch_qemu_elf`, `src/qemu_clock_override.cpp`): the QEMU firmware stays on the reset clock (HSI 16 MHz), the same approach `examples/stm32_cube` (#24) takes. The shipped sketch (`src/main.cpp`) and the Renode test — whose stm32f412 machine models the STM32F4 RCC — build without the override and run the board's real clock config (Renode re-verified after the split: the sketch's UART line comes up on the PLL'd clock). On both emulators and on hardware the USART prescalers read RCC's state and `Serial.begin` computes its divider from it, so the line is the same everywhere. The ELF/vector/symbol tests run on the shipped `:sketch_elf`.
- **The sketch is wired imagelessly** (a `cc_binary` + `cc_target_binary`, the expansion `arduino_project` itself makes for `_elf`) instead of through the macro: the macro's `arduino_firmware` assembles esptool images only (`chip` esp32/esp8266, image assembly needing the ESP bootloader/partition inputs at analysis), and `bazel test //...` analyzes every target of the package. Upload is out of this PR's scope. Recorded as `docs/todo/2026-11-28-arduino-project-esp-image-only.md` (Future enhancement) — the example goes back to a single `arduino_project` call when `arduino/firmware.bzl` grows a non-ESP chip mode.
- **The ArduinoCore-API is pinned** (`@arduino_api`, commit `bce6000` — the submodule commit STM32duino 3.1.0 points at): the release tarball ships `cores/arduino/api` as an empty submodule dir, and the core's sources include the API headers (`api/Common.h`). board_gen maps its include directories to that label (`--tool cores/arduino/api=@arduino_api//:api`), like the CMSIS tool packages (`--tool CMSIS-6.3.0=…`, `--tool CMSIS_DSP-1.17.0=…`).
- **The xPack gcc 15.2.1**, not the 14.2.1 the STM32duino index names: one compiler for the whole repo; the core and sketch build and link with it (if a future core does not build with 15, pin the index's xPack 14.2.1 — consented as part of the request).
- **Cross-example check (orchestrator requirement):** the ESP families keep their own tokenizing — plain-quoted interior macro values stay dropped, the behaviour the n2/n4/n5 goldens and the ESP examples pin — while the recipe-driven family keeps and re-escapes them for Bazel. Re-validated after the change: `arduino_esp32` 8/8, `arduino_esp32_2x` 4/4, `arduino_stm32` 6/6 (each output base expunged after its run). `arduino_esp8266` fails at package loading (`no such attribute 'libraries' in 'cc_binary'`, from n5's example calling `arduino_project(libraries = …)`) on this branch's base `c343803` with none of this PR's changes — reproduced on a throwaway worktree of `c343803`; the moved base (`13dbf78`, n6's wrap) already fixes it, and the orchestrator's cascade brings it here.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
