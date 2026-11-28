# Changeset: `examples/arduino_esp32`: a full Arduino ESP32 sketch link with the xtensa gcc

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new target platform (xtensa), a full embedded link with SDK libraries and linker scripts

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `a999ae6` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; examples red on n2's stubs (inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 3 ELF tests in `examples/arduino_esp32` + the `esp32_core.BUILD` stub, red (blocked on n2's stub and n4's gcc family, then on this node's core wiring) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 3/3 green @ `a186e95` — `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh arduino_esp32` exits 0 (fastbuild and `--strip=never -c opt`); `tests/run_examples.sh gcc` still passes
  - [x] Stack rebased onto origin/pr-5-bzlmod (base rewritten 8176a4e → b5cc8bd) and published; ancestor-functionality gate passed — n4's gcc family with `tool_prefix` and n2's `platform_binary`/freestanding/extension core are real, no stubs left in `cc/`
  - [x] Red verified — failed inside this node's own `esp32_core.BUILD` stub (its empty `cc_library` cannot even load under Bazel 9 without a `load()`), not an environment failure
  - [x] Milestone 1: xtensa toolchain declared with the gcc family
  - [x] Milestone 2: Arduino core `cc_library` + `esp32` variant
  - [x] Milestone 3: full sketch link (SDK libs, linker scripts)
  - [x] Milestone 4: `examples/arduino_esp32` green — full Xtensa sketch ELF: e_machine 94, entry 0x40081ee4, and the ELF defines `app_main`, `_Z5setupv`, `_Z4loopv`
  - [x] Acceptance: `//:sketch_elf_machine_test`
  - [x] Acceptance: `//:sketch_symbols_test` — green after the developer chose a) (fix the test): `a186e95` rewrote `elf_symbols.sh` to read `.symtab` and assert the defined symbols `app_main`, `_Z5setupv`, `_Z4loopv`
  - [x] Acceptance: `//:sketch_entry_test`

  2026-11-28 ⛔→✅ the earlier halt on `sketch_symbols_test`: the sketch's `setup`/`loop` are C++
  and enter the symtab mangled (`_Z5setupv`, `_Z4loopv`); the raw byte-grep for the plain names
  cannot pass on any faithful build of this core — GNU ld suffix-merges mergeable `.debug_str`, so
  the pulled SDK members' own debug strings (`__esp_stack_guard_setup`, `arc4_setup`,
  `mbedtls_platform_setup`, …) always swallow the bare names (proven with a minimal replica). The
  developer chose option a): the test now reads `.symtab` (`a186e95`) and the row closed green.
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — add the Arduino ESP32 example
  - [ ] `docs/changesets/2026-11-28-bzlmod-n6-arduino-esp32-example.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n6-arduino-esp32-example-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **6 of 7** · [#8](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/8)
**Branch**: `pr-6-bzlmod` · **Base**: `pr-5-bzlmod`
**Successor**: `pr-7-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Arduino/ESP32 is a target proven by an example on the gcc family; the Arduino core wiring is the example's own (design decision 6).

### Owned API surface

- `examples/arduino_esp32/` (xtensa-esp32-elf gcc 5.2.0, arduino-esp32 core 1.0.6 as an `http_archive` with a `build_file`, the core `cc_library`, the `esp32` board variant, SDK libraries, linker scripts, a sketch)

### Green wave

**Wave:** 4 of 5
**Node:** n6 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n5
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n4** (`pr-4-bzlmod`): the xtensa toolchain uses the gcc family and `tool_prefix`.

### Trunk-merge safety

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; no shared code changes.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| gcc family, `tool_prefix` | n4 | finished when this node starts green | uses them |
| `platform_binary`, `freestanding`, extension core | n2 | finished | uses them |

**Greenable independently?** **no — blocked by n4** (`pr-4-bzlmod`): the xtensa toolchain uses the gcc family and `tool_prefix`.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_esp32/**` | new |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n6-arduino-esp32-example.md](./PRD-2026-11-28-bzlmod-n6-arduino-esp32-example.md)

## Summary

Prove an embedded Arduino target: the xtensa ESP32 gcc builds the Arduino core and a sketch, links them with the ESP-IDF SDK libraries and linker scripts into a complete ELF.

## Background

The old repo downloaded the ESP32 toolchain and core but never registered them; `hello_esp32.cc` was missing.

## Scope

In: `examples/arduino_esp32`. Out: flashing, `.bin` images (non-goals).

## Technical Changes

### State A (Current)

After n4: gcc family with `tool_prefix`; no embedded example.

### State B (Target)

- `examples/arduino_esp32` produces a fully linked Xtensa ELF of a sketch.

### Delta (What's Changing)

#### `examples/arduino_esp32`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh arduino_esp32`
**Before:** recorded 2026-11-28 in pass 2 (commit 2), `bazel --nohome_rc test //...` in `examples/arduino_esp32`: fails at module extension evaluation (`Error in fail: not implemented`, n2's stub — inherited; this node waits on n4, wave 4). With n2 and n4 green, the remaining failure is this node's own: `@esp32_core//:core` is an empty `cc_library` stub (`esp32_core.BUILD`, `TODO(pr-6)`), so `#include <Arduino.h>` does not compile and nothing links.
**After:** exits 0.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_esp32` (default mode and `-c opt`; `--force_pic` is skipped for this freestanding target by the example's own runner flags).

## Acceptance Tests

- **sh_test**: the sketch ELF has `e_machine` = 94 (Xtensa) (`//:sketch_elf_machine_test`)
- **sh_test**: the ELF's symbol table defines `app_main`, `_Z5setupv` (setup) and `_Z4loopv` (loop) — the core and the sketch are linked together (`//:sketch_symbols_test`)
- **sh_test**: the ELF has an entry point inside the IRAM/flash ranges set by the linker scripts (non-zero `e_entry`) (`//:sketch_entry_test`)

## Validation Results

**Last Synced with Code**: 2026-11-28 (via /validate-changes)

### Change Validation (/validate-changes)

**Last Run**: 2026-11-28
**Status**: ✅ Passed

**Summary**:
- Files changed: 13 (all under `examples/arduino_esp32/` + this changeset's 1-WIP docs)
- Test impact: 3 new sh_tests in `examples/arduino_esp32` (`sketch_elf_machine_test`, `sketch_symbols_test`, `sketch_entry_test`); `tests/run_examples.sh arduino_esp32` and `gcc` green after the rebase
- Risk assessment: Low

**Critical Issues**: none

**Recommendations**: none

## Refactoring Needed

### From the Red step
- none recorded

### From /validate-changes
- none found — the example-local `tests/elf_symbols.sh` awk program is long but self-contained POSIX `sh`+`awk`, no GNU-only flags, no host fallbacks; both downloads pinned with `sha256`

### Completed refactorings
- none

## Technical Debt & Production Readiness

- gcc 5.2.0 / core 1.0.6 are old; moving to arduino-esp32 3.x is later work (design: calls made by Claude).

## Decisions & Trade-offs

- **Symbol test fixed after the green halt** (developer's answer to the ⛔, 2026-11-28): the red test grepped the ELF bytes for bare names, but `setup`/`loop` are C++ symbols (`_Z5setupv`, `_Z4loopv`) and GNU ld suffix-merges strings. `tests/elf_symbols.sh` now parses the ELF section headers and `.symtab` (POSIX `od`/`awk`) and requires each name to be defined.
- **The core wiring is this node's green** (`esp32_core.BUILD`, owned here): sources `cores/esp32/**`, `variants/esp32`, `tools/sdk/include/**`, defines and link recipe from the core's `platform.txt` (`recipe.c.combine.pattern`, board "ESP32 Dev Module"), `tools/sdk/lib/*.a`, `tools/sdk/ld/*.ld`.
- **Archives** are the ones the old `WORKSPACE` pinned (gcc 5.2.0 `96f5f6e7…`, core 1.0.6 `982da9aa…`); both reachable on GitHub on 2026-11-28.
- **`@platforms//cpu:xtensa`** exists in platforms 1.1.0, so no example-local constraint is needed.
- **`run_examples.modes`** drops the `--force_pic` mode.
- **Example-local constraint** for the xtensa CPU if `@platforms//cpu` has none.
- **Full link** (design decision 6).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
