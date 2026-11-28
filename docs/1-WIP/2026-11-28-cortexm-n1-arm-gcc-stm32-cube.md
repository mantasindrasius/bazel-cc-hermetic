# Changeset: Cortex-M with the xPack arm-none-eabi gcc: STM32CubeF4 firmware for the STM32F411, run in QEMU and Renode

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new compiler archive for three hosts, three vendor archives, a firmware with startup and linker script, and two emulators wired as hermetic test tools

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
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 5/5 green @ 2de523a
  - [x] Milestone 1: compiler archives, target and vendor BUILD files; `//:firmware` links
  - [x] Milestone 2: `main.c` prints the line on USART1 (HSI, LL drivers)
  - [x] Milestone 3: QEMU and Renode runners green; CI green on Linux and macOS (the runners green locally; the CI part only the PR's `example (stm32_cube, …)` checks can prove — pending when green closed)
  - [x] Acceptance: `//:firmware_qemu_uart_test`
  - [x] Acceptance: `//:firmware_renode_uart_test`
  - [x] Acceptance: ELF tests
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — Cortex-M targets and emulator tests
  - [ ] `docs/changesets/2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-cortexm-n1-arm-gcc-stm32-cube-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Cortex-M examples: STM32 and nRF52 native stacks with emulator runs · slug **`#cortexm`** — this PR is **1 of 3** · #24
**Branch**: `pr-1-cortexm` · **Base**: `origin/main`
**Successor**: `pr-2-cortexm`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (added to the `/yolo-pr-stack #glm` run on 2026-11-28) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The first Cortex-M toolchain and the emulator test pattern; the nRF node repeats the pattern with its own copy of the pins, so the two can green in parallel.

### Owned API surface

- `examples/stm32_cube/**` — MODULE (xPack gcc ×3 hosts, CMSIS 6, `cmsis_device_f4`, `stm32f4xx_hal_driver`, xPack QEMU ×3 hosts, Renode ×2), `cmsis.BUILD`, `device_f4.BUILD`, `hal_f4.BUILD`, `stm32f411xe.ld`, `src/main.c`, the UART runner scripts and their tests
- `tests/checks/elf_cortexm_vectors.sh` (shared: vector table at a given base, initial SP in RAM, Thumb reset vector)

### Green wave

**Wave:** 1 of 2
**Node:** n1 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n2
**Blocks:** n3 only through the shared pins (no code)

Real dependency edges, as opposed to the branch line:

    n1 (wave 1)      n2 (wave 1)      n2 → n3

### Greenable independently?

**yes** — it builds on `main` only.

### Trunk-merge safety

**When this PR merges alone:** A new example only (plus one shared check script). Linux CI gains `example (stm32_cube)`; macOS CI runs it too (gcc and QEMU have macOS builds; the Renode test is `target_compatible_with` Linux and is skipped there).

## Prerequisites

Cross-check (`/plan-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` (`e156f0e`):

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-{clang-static-cxx-runtime-untested,macos-x86-64-hosts-untested,wasi-sysroot-cxx-include-anchor}.md` | not related — `cc/` clang, macOS x86_64 and wasi; being closed by `#bzlmod` n11–n13 (#20–#22) | ➖ **Unchanged** — this change stayed inside `examples/stm32_cube` and `tests/checks`; records untouched |
| `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` | **relevant, settled** — a relocated gcc may resolve its install prefix absolutely; the `{archive_root}` placeholder in `cc.compiler(env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"})` is the decided fix, and the xPack gcc 15 starts with the same `env` as `examples/esp_idf` | ✅ **Applied** — `examples/stm32_cube/MODULE.bazel` (the `arm_gcc` `cc.compiler` tag) sets `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` exactly as the settled answer decides; the record itself stays as written |
| `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` | machine note — run Bazel as `bazel --nohome_rc` here | ➖ **Followed** — every local Bazel run in this green phase used `--nohome_rc` (`BAZEL_STARTUP_OPTS=--nohome_rc` for the example script) |
| other `docs/deferred-answers/*` | not related — clang, zig, the x86_64 gcc source, ESP-IDF generation, query wildcard, static C++ runtime | ➖ **Unchanged** — none touched |
| `docs/code-issues/` | empty |

No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/stm32_cube/**` | new |
| `tests/checks/elf_cortexm_vectors.sh` | new |

## Related Feature Documentation

- PRD: [PRD-2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md](./PRD-2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md)
- Feature doc: [Toolchains](../features/toolchains.md)

## Summary

Add a Cortex-M toolchain (xPack arm-none-eabi gcc 15.2.1) and an STM32CubeF4 firmware for the STM32F411 built from ST's CMSIS and LL drivers, and prove it runs: it prints a line on USART1 in QEMU (`netduinoplus2`) and in Renode (`stm32f412`), both pinned as hermetic test tools.

## Background

The developer asked for nRF52 and STM32 examples, Arduino and native (2026-11-28). The repo has ESP32 (Xtensa) firmware but no ARM microcontroller, and no firmware is executed anywhere — only header and symbol checks.

## Scope

In: the compiler, the STM32 vendor archives, the firmware, QEMU and Renode test runners. Out: the HAL clock tree (the firmware stays on HSI — QEMU has no RCC), flashing, debug probes, the nRF52 (n2), Zephyr (n3), Arduino (the #arduino stack).

## Technical Changes

### State A (Current)

- No ARM microcontroller toolchain or example; no emulator; no executed firmware.

### State B (Target)

- `examples/stm32_cube`: `//:firmware` (an F411 ELF) — `bazel test //...` checks it is ARM (e_machine 40), has its vector table at `0x08000000` with the initial SP in RAM and a Thumb reset vector, defines `main`/`Reset_Handler`/`SystemInit`/`LL_USART_Init`, and prints `stm32_cube: hello from STM32F411 (CMSIS + LL)` on USART1 in QEMU and (Linux) Renode.

### Delta (What's Changing)

#### `examples/stm32_cube`
- New example, archives, firmware, tests.

#### `tests/checks/elf_cortexm_vectors.sh`
- New shared check.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh stm32_cube`
**Before:** red commit: `//:firmware_qemu_uart_test` and `//:firmware_renode_uart_test` fail (stub `main` prints nothing); the ELF tests are characterization of the linker script.
**After:** all tests pass on Linux; on `macos-latest` the Renode test is skipped as incompatible.

### Red evidence (2026-11-28, pass 2)

`tests/run_examples.sh stm32_cube` equivalent, `bazel --nohome_rc test //...` in `examples/stm32_cube` on linux-x86_64:

| Test | Red result | Why |
|---|---|---|
| `//:firmware_elf_machine_test` | PASSED | characterization: the xPack gcc links an ARM ELF (e_machine 40) |
| `//:firmware_vectors_test` | PASSED | characterization of `stm32f411xe.ld`: vectors at 0x08000000, SP 0x20020000, Thumb reset 0x080001E5 |
| `//:firmware_symbols_test` | FAILED — `not defined: LL_USART_Init` | the stub `main` does not use the LL USART driver yet |
| `//:firmware_qemu_uart_test` | FAILED — no line in 20 s | stub `main` prints nothing (QEMU `netduinoplus2` boots it) |
| `//:firmware_renode_uart_test` | FAILED — no line in 20 s | stub `main` prints nothing (Renode loads the ELF: PC 0x080001E5, SP 0x20020000) |

Planning findings for green: the target is **not** `freestanding` (that renders `-nostdlib`, and newlib's `__libc_init_array` then misses `_init` from crti); the ST tag archives unpack as `stm32f4xx-hal-driver-1.8.6` / `cmsis-device-f4-2.6.11` (dashes); Renode's console needs its stdin held open (`sleep 30 |`).

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh stm32_cube` (Linux: all tests; macOS CI: all but Renode).

## Acceptance Tests

- **sh_test**: `//:firmware_elf_machine_test` — e_machine 40
- **sh_test**: `//:firmware_vectors_test` — vector table at 0x08000000, SP in 0x20000000–0x20020000, odd reset vector
- **sh_test**: `//:firmware_symbols_test` — `main`, `Reset_Handler`, `SystemInit`, `LL_USART_Init`
- **sh_test**: `//:firmware_qemu_uart_test` — QEMU `netduinoplus2` prints the line on USART1 within 10 s
- **sh_test**: `//:firmware_renode_uart_test` (Linux) — Renode `stm32f412` prints the line on `usart1`

## Technical Debt & Production Readiness

- Renode runs on Linux hosts only (no portable macOS build); macOS CI runs the ELF and QEMU tests.
- QEMU runs the F411 image on an F405 machine model (no F411 model exists).

## Decisions & Trade-offs

- **xPack instead of developer.arm.com**: the Arm site is unreachable here; xPack is a rebuild of the same Arm GNU toolchain sources, hosted on GitHub with digests, for all three hosts.
- **One F411 image, two emulator boards**: QEMU `netduinoplus2` (F405) and Renode `stm32f412` both have USART1 at `0x40011000`; the firmware stays on the reset HSI clock because QEMU has no RCC model.
- **Split ST repos** (`cmsis_device_f4` + `stm32f4xx_hal_driver`, ~10 MB) instead of STM32CubeF4 (~1 GB with projects and middleware).
- **CMSIS 6 Core** from ARM-software (the version STM32duino 3.1.0 also uses).
- **Emulators as tool archives selected by host constraints** (a `select` in the test's own configuration — the host), never a host install.

## References

- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
