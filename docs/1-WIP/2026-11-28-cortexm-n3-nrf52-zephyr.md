# Changeset: Zephyr v4.4.2 on the nRF52840: a `bazel run` generator exports Zephyr's configured build into a checked-in BUILD, run in Renode

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 5 — Zephyr's CMake, Kconfig, devicetree and Python generators made hermetic and exported, three module archives, a firmware and a Renode test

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
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes ·
  - [x] Milestone 1: hermetic cmake, ninja and Python for the generator; Zephyr configures for `nrf52840dk/nrf52840` (CMake 3.31.12, ninja 1.13.2, CPython 3.12.16, all sha256-pinned; configure and full build green)
  - [x] Milestone 2: the export — compile commands → `zephyr.generated.BUILD`, generated headers → `generated/`; single-pass link with `CONFIG_ISR_TABLES_LOCAL_DECLARATION` (the export ships both link stages; see the deviation note under Decisions)
  - [x] Milestone 3: app links; Renode prints the line; up-to-date test (`Hello World! nrf52840dk/nrf52840` on UARTE0; `//:generated_up_to_date_test` green in fastbuild and opt)
  - [x] Acceptance: `//:generated_up_to_date_test`
  - [x] Acceptance: `//:app_renode_uart_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — Zephyr via an exported build
  - [ ] `docs/changesets/2026-11-28-cortexm-n3-nrf52-zephyr.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-cortexm-n3-nrf52-zephyr-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Cortex-M examples: STM32 and nRF52 native stacks with emulator runs · slug **`#cortexm`** — this PR is **3 of 3** · #26
**Branch**: `pr-3-cortexm` · **Base**: `pr-2-cortexm`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (added to the `/yolo-pr-stack #glm` run on 2026-11-28) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Zephyr is the largest native stack; it reuses n2's board and emulator, so it sits on top.

### Owned API surface

- `examples/nrf52_zephyr/**` — MODULE (Zephyr v4.4.2, `hal_nordic`, `CMSIS_6`, `cmsis`, xPack gcc, Renode, and the generator's hermetic tools), `zephyr.generated.BUILD` + `generated/` (Kconfig `autoconf.h`, `devicetree_generated.h`, syscall headers, `offsets.h`, linker script) checked in, `//:zephyr_gen` (`bazel run`), up-to-date test, `samples/hello_world`-style app, Renode test

### Green wave

**Wave:** 2 of 2
**Node:** n3 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 (wave 1)      n2 (wave 1)      n2 → n3

### Greenable independently?

**no — blocked by n2**: it reuses n2's nRF52840 Renode runner and pins.

### Trunk-merge safety

**When this PR merges alone:** A new example only.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| nRF52840 Renode runner and pins | n2 | finished when this node starts green | reuses them |

**Greenable independently?** **no — blocked by n2**: it reuses n2's nRF52840 Renode runner and pins.

## Prerequisites

Cross-check (`/plan-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` (`e156f0e`):

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-{clang-static-cxx-runtime-untested,macos-x86-64-hosts-untested,wasi-sysroot-cxx-include-anchor}.md` | not related — `cc/` clang, macOS x86_64 and wasi; being closed by `#bzlmod` n11–n13 (#20–#22) | ➖ Unchanged — unrelated records untouched |
| `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` | **relevant, settled** — a relocated gcc may resolve its install prefix absolutely; the `{archive_root}` placeholder in `cc.compiler(env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"})` is the decided fix, and the xPack gcc 15 starts with the same `env` as `examples/esp_idf` | ✅ Resolved for this node — the toolchain keeps the relative `GCC_EXEC_PREFIX`; the exporter maps every machine path of the configuring build to a repository-relative path or a bare include-resolved name, so no absolute path is checked in (`tools/zephyr_export.py`, the `Mapper`) |
| `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` | machine note — run Bazel as `bazel --nohome_rc` here | ✅ Applied — every bazel invocation of this change ran with `--nohome_rc` |
| other `docs/deferred-answers/*` | not related — clang, zig, the x86_64 gcc source, ESP-IDF generation, query wildcard, static C++ runtime | ➖ Unchanged |
| `docs/code-issues/` | empty | ➖ nothing to reconcile |

No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/nrf52_zephyr/**` | new |

## Related Feature Documentation

- PRD: [PRD-2026-11-28-cortexm-n3-nrf52-zephyr.md](./PRD-2026-11-28-cortexm-n3-nrf52-zephyr.md)
- Deferred answer: `docs/deferred-answers/2026-11-28-cortexm-n3-zephyr-scope.md`

## Summary

Build a Zephyr v4.4.2 application for `nrf52840dk/nrf52840` with Bazel: a `bazel run` generator configures Zephyr once with its own CMake (hermetic cmake, ninja and Python) and exports the compile commands and generated headers into a checked-in `zephyr.generated.BUILD`, the way `board_gen` exports an Arduino core; Bazel then compiles and links it in one pass, and Renode runs it.

## Background

The developer chose 'both' for the nRF native stack: nrfx now and Zephyr as a separate node (2026-11-28).

## Scope

In: the generator, the checked-in output, one app, the Renode test. Out: west, sysbuild, MCUboot, multi-image, Bluetooth, userspace (needs the kobject two-pass link), `CONFIG_DEVICE_DEPS` (two-pass).

## Technical Changes

### State A (Current)

- No Zephyr support.

### State B (Target)

- `examples/nrf52_zephyr`: `bazel run //:zephyr_gen` rewrites `zephyr.generated.BUILD` + `generated/`; `//:generated_up_to_date_test` passes; `//:app` (ARM ELF) prints `Hello World! nrf52840dk/nrf52840` in Renode.

### Delta (What's Changing)

#### `examples/nrf52_zephyr`
- New example and generator.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh nrf52_zephyr`
**Before:** red commit: the generator stub exits `not implemented`; every test fails.
**After:** all tests pass on Linux.

### Red evidence (2026-11-28, pass 2)

`bazel --nohome_rc test //... --keep_going` in `examples/nrf52_zephyr` on linux-x86_64:

| Test | Red result | Why |
|---|---|---|
| `//:generated_up_to_date_test` | FAILED — `zephyr_gen: not implemented` | the generator is a stub |
| `//:app_elf_machine_test`, `//:app_vectors_test`, `//:app_renode_uart_test` | not built — loading `@zephyr` fails: `zephyr.generated.BUILD is not generated yet: run bazel run //:zephyr_gen` | the checked-in export is a placeholder `fail()` |

The Zephyr v4.4.2 archive fetches and its sha256 verifies. The module archives' sha256 were taken by streaming.
**Open scope question** for the supervisor: `docs/deferred-answers/2026-11-28-cortexm-n3-zephyr-scope.md` (recommended: a `#zephyr` stack of its own). Do not start this node's `[G]` before it is answered.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh nrf52_zephyr` (Linux; the generator's tools may be Linux-only — record it).

## Acceptance Tests

- **sh_test**: `//:generated_up_to_date_test` — re-running the generator reproduces the checked-in files
- **sh_test**: `//:app_elf_machine_test`, `//:app_vectors_test` — ARM ELF, vectors at 0x00000000
- **sh_test**: `//:app_renode_uart_test` (Linux) — Renode prints `Hello World! nrf52840dk/nrf52840`

## Technical Debt & Production Readiness

- Renode runs on Linux hosts only (no portable macOS build); macOS CI runs the ELF and QEMU tests.
- The export is per configuration: a Kconfig change means re-running the generator.

## Decisions & Trade-offs

- **Upstream Zephyr, not nRF Connect SDK**: NCS is Zephyr plus Nordic's west manifest of ~40 repos (sdk-nrf, nrfxlib, MCUboot …); upstream Zephyr with three modules covers an nRF52840 app, so it is the realistic Bazel target.
- **Export, not build-time CMake**: Kconfig, devicetree, syscall and offset generation run once through Zephyr's own CMake in a `bazel run` tool, and the result is checked in with an up-to-date test (the `board_gen` pattern). `rules_foreign_cc` around CMake at build time is rejected: non-hermetic Python and host tools inside actions.
- **Single-pass link**: `CONFIG_ISR_TABLES_LOCAL_DECLARATION` (Zephyr ≥ 3.7) lets the linker place the ISR tables, so the `gen_isr_tables.py` second link is not needed; userspace and device deps stay off.
- **Scope** is recorded as an open deferred answer (`docs/deferred-answers/2026-11-28-cortexm-n3-zephyr-scope.md`): the export may prove to be a stack of its own.

### Green deviations from this design (recorded, not reviewed)

- **The link is two-stage, and the ISR table is regenerated by the build.** `CONFIG_ISR_TABLES_LOCAL_DECLARATION` does not remove Zephyr's preliminary link (its own build still links `zephyr_pre0` before the final), and the `isr_tables.c` its `gen_isr_tables.py` emits carries the ISR handlers' and arguments' *addresses of the link it read* — meaningless in another link of the same objects (they landed inside other functions and the firmware died in an interrupt). The export therefore ships **both** link stages (their scripts as `generated/zephyr/linker.cmd` and `linker_pre0.cmd`, their flags on the generated `zephyr`/`zephyr_pre0` targets and in `generated/app_flags.bzl`), and the example's build runs Zephyr's own `gen_isr_tables.py` over **its own** preliminary link (`//:app_pre0` → `//:gen_isr_tables` → the generated BUILD's `isr_tables` library) with the pinned Python. Still one *user-visible* link to build the app; the preliminary link is an input of the table generator.
- **The Python environment is a pinned interpreter plus pinned wheels, with no `rules_python` and no pip run.** The developer's answer named "Python with a pip lock"; the lock is `tools/python_lock.json` (every wheel sha256-pinned, releases ≥ two weeks old), and the `python_env` repository rule unpacks the wheels itself — pip never executes and nothing is fetched at build time.
- **The generator's tools are Linux x86_64 only** (as the Testing Plan anticipated recording): the example's Arm GCC archive has no linux-aarch64 build here, so the cmake/ninja/Python pins and the `zephyr_gen`/`generated_up_to_date_test` targets are gated to `linux-x86_64`; macOS still builds and tests the app from the checked-in export.

## References

- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
