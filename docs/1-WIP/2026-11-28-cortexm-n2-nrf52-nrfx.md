# Changeset: nRF52840 firmware with nrfx and the Nordic MDK, run in Renode

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — one example on n1's toolchain pins, one vendor archive with its MDK, one emulator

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
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 4/4 green @ c9668df
  - [x] Milestone 1: `nrfx.BUILD` (MDK + UARTE driver) and `//:firmware` links
  - [x] Milestone 2: `main.c` prints over UARTE0 with `nrfx_uarte`
  - [x] Milestone 3: Renode runner green; CI green
  - [x] Acceptance: `//:firmware_renode_uart_test`
  - [x] Acceptance: ELF tests
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — the nRF52 example
  - [ ] `docs/changesets/2026-11-28-cortexm-n2-nrf52-nrfx.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-cortexm-n2-nrf52-nrfx-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Cortex-M examples: STM32 and nRF52 native stacks with emulator runs · slug **`#cortexm`** — this PR is **2 of 3** · #25
**Branch**: `pr-2-cortexm` · **Base**: `origin/main` (repointed after n1 #24 merged; rebased `--onto origin/main origin/pr-1-cortexm` 2026-11-28)
**Successor**: `pr-3-cortexm`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (added to the `/yolo-pr-stack #glm` run on 2026-11-28) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A second vendor stack (Nordic) over the same compiler, kept apart from n1 so both green in parallel.

### Owned API surface

- `examples/nrf52_nrfx/**` — MODULE (xPack gcc ×3 hosts, CMSIS 6, nrfx v4.7.1, Renode ×2), `nrfx.BUILD`, `src/main.c`, `src/nrfx_config.h`/glue, Renode runner and tests

### Green wave

**Wave:** 1 of 2
**Node:** n2 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n1
**Blocks:** n3

Real dependency edges, as opposed to the branch line:

    n1 (wave 1)      n2 (wave 1)      n2 → n3

### Greenable independently?

**yes** — the example declares its own copy of the xPack gcc and Renode pins; it needs nothing from n1's files.

### Trunk-merge safety

**When this PR merges alone:** A new example only. It uses `tests/checks/elf_cortexm_vectors.sh` from n1's red commit, which is below it in the stack and merges first.

## Prerequisites

Cross-check (`/plan-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` (`e156f0e`):

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-{clang-static-cxx-runtime-untested,macos-x86-64-hosts-untested,wasi-sysroot-cxx-include-anchor}.md` | not related — `cc/` clang, macOS x86_64 and wasi; being closed by `#bzlmod` n11–n13 (#20–#22) | ➖ **Unchanged** — this PR touched only `examples/nrf52_nrfx/**` |
| `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` | **relevant, settled** — a relocated gcc may resolve its install prefix absolutely; the `{archive_root}` placeholder in `cc.compiler(env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"})` is the decided fix, and the xPack gcc 15 starts with the same `env` as `examples/esp_idf` | ✅ **Applied** — the same `env` is set on this example's `arm_gcc` compiler (`MODULE.bazel`); the firmware builds hermetically with it |
| `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` | machine note — run Bazel as `bazel --nohome_rc` here | ➖ **Unchanged** — honoured throughout: every Bazel call ran with `--nohome_rc` |
| other `docs/deferred-answers/*` | not related — clang, zig, the x86_64 gcc source, ESP-IDF generation, query wildcard, static C++ runtime | ➖ **Unchanged** |
| `docs/code-issues/` | empty | ➖ **Unchanged** — still empty |

No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/nrf52_nrfx/**` | new |

## Related Feature Documentation

- PRD: [PRD-2026-11-28-cortexm-n2-nrf52-nrfx.md](./PRD-2026-11-28-cortexm-n2-nrf52-nrfx.md)

## Summary

Build an nRF52840 firmware from nrfx v4.7.1 and its MDK (startup, system file, linker script) with the xPack gcc, and run it in Renode, where it prints a line on UARTE0.

## Background

The developer chose nrfx + CMSIS as the native nRF52 stack now, and Zephyr as a later node (2026-11-28).

## Scope

In: nrfx, the MDK, the firmware, the Renode test. Out: QEMU (no nRF52 machine model exists), the SoftDevice, Zephyr (n3).

## Technical Changes

### State A (Current)

- No Nordic example.

### State B (Target)

- `examples/nrf52_nrfx`: `//:firmware` — ARM ELF, vector table at `0x00000000`, symbols `main`/`Reset_Handler`/`SystemInit`/`nrfx_uarte_init`, prints `nrf52_nrfx: hello from nRF52840 (nrfx + MDK)` on `uart0` in Renode (Linux).

### Delta (What's Changing)

#### `examples/nrf52_nrfx`
- New example.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh nrf52_nrfx`
**Before:** red commit: `//:firmware_renode_uart_test` fails (stub `main`).
**After:** all tests pass on Linux; macOS runs the ELF tests.

### Red evidence (2026-11-28, pass 2)

`bazel --nohome_rc test //...` in `examples/nrf52_nrfx` on linux-x86_64:

| Test | Red result | Why |
|---|---|---|
| `//:firmware_elf_machine_test` | PASSED | characterization: an ARM ELF from the MDK startup and linker script |
| `//:firmware_vectors_test` | PASSED | vectors at 0x00000000, SP 0x20040000, Thumb reset 0x000002c5 |
| `//:firmware_symbols_test` | FAILED — `not defined: nrfx_uarte_init` | the red firmware links the MDK only |
| `//:firmware_renode_uart_test` | FAILED — no line in 20 s | stub `main` prints nothing (Renode boots it: PC 0x2C5, SP 0x20040000) |

Planning findings for green: **nrfx v4.7.1**, not v4.7.0 — v4.7.0's `system_nrf52840.c` includes `../system_nrf52.c`, which that release dropped. nrfx 4 leaves `nrfx_glue.h` to the application (the `templates/` copy does not define `nrfx_atomic_t` etc.), so the red firmware does not depend on `@nrfx//:uarte` yet — green adds it with `src/nrfx_glue.h` (and `nrfx_log.h` if needed). The MDK's `nrf52840_xxaa.ld` is merged with `nrf_common.ld` by a genrule (`@nrfx//:nrf52840_ld`).

Green findings (2026-11-28, all three confirmed in the tree):
- nrfx's root `templates/` dir must stay **off** the include path — its placeholder `nrfx_glue.h`/`nrfx_log.h` would shadow the application's (`@nrfx//:uarte` in `nrfx.BUILD`); the app provides both under `src/`.
- nrfx 4's drivers return **errno-style ints** (`0` on success), not `nrfx_err_t` — `main.c` checks `!= 0`, not `!= NRFX_SUCCESS`.
- Renode's `NRF52840_UART` model implements the full UARTE DMA TX (its `nrf52840.repl` ships `easyDMA: true`), including the fake zero-length transfer nrfx's `prepare_tx` uses to raise `TXSTOPPED` — no platform override needed.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh nrf52_nrfx`.

## Acceptance Tests

- **sh_test**: `//:firmware_elf_machine_test` — e_machine 40
- **sh_test**: `//:firmware_vectors_test` — vector table at 0x00000000
- **sh_test**: `//:firmware_symbols_test` — `main`, `Reset_Handler`, `SystemInit`, `nrfx_uarte_init`
- **sh_test**: `//:firmware_renode_uart_test` (Linux) — Renode `nrf52840` prints the line on `uart0`

## Technical Debt & Production Readiness

- Renode runs on Linux hosts only (no portable macOS build); macOS CI runs the ELF and QEMU tests.
- No QEMU run: QEMU has no nRF52 machine (only `microbit`, an nRF51).

## Decisions & Trade-offs

- **Renode only**: QEMU has no nRF52 model; Renode's `nrf52840.repl` has `uart0` (UARTE-compatible).
- **Own copy of the pins**: each example is a separate workspace, so sharing would need a new module; copying 5 pins keeps n1 and n2 parallel.

## References

- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
