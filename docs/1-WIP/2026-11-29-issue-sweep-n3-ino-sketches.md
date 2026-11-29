# Changeset: Arduino .ino sketches — arduino_sketch and .ino in arduino_project (#13 req 6)

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new Go package with a C++-aware scanner (prototype generation, `#line` mapping) and goldens, a new Starlark rule, a change to `arduino_project`'s macro, an example test that runs the result in QEMU

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1 `74c7e9e`)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — `bazel build //...` ok; `//arduino/...` ok; `tests/run_examples.sh arduino_stm32` 7/7
- [wf 2] ✅ 2026-11-29 `/plan-pr-stack` Red — acceptance and failing tests, committed · 7 red (5 Go: `sketch.Merge: not implemented`; `ino_qemu_uart_test`: `arduino_sketch: not implemented`; `sketch_ino_elf_machine_test`: `.ino` misplaced in cc_binary) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · 7/7 green @ `8997f79`
  - [x] Milestone 1: `//arduino/sketch` `Merge` — order, `#include <Arduino.h>`, `#line`; `TestMergeOrdersTabs`, `TestMergeErrors` pass (commit `9ffd950`)
  - [x] Milestone 2: prototypes — `TestPrototypeForForwardCall`, `TestNoPrototypeForDeclaredFunction`, `TestPrototypeKeepsQualifiers`, `TestNoPrototypeWhereTheBuilderGivesNone` pass (commit `9ffd950`)
  - [x] Milestone 3: `cmd/ino_to_cpp` + `arduino_sketch` rule (`//arduino:defs.bzl`) + `arduino_project` `.ino` split (commit `8997f79`)
  - [x] Acceptance: `bazel test //arduino/...` — 15/15
  - [x] Acceptance: `tests/run_examples.sh arduino_stm32` — `ino_qemu_uart_test` and `sketch_ino_elf_machine_test` pass, existing tests unchanged (9/9)
  - [x] `tests/run_examples.sh arduino_esp32_2x` still green (`arduino_project`'s ESP path) — 4/4
- [wf 4] ⏳ 2026-11-29 `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [x] Verification executed — result recorded: buildifier on the changed .bzl/BUILD files clean; `bazel --nohome_rc build //...` ok; `bazel --nohome_rc test //arduino/...` 15/15; `tests/run_examples.sh arduino_stm32` 9/9 (incl. `ino_qemu_uart_test`, `sketch_ino_elf_machine_test`); `tests/run_examples.sh arduino_esp32_2x` 4/4
  - [ ] `docs/features/arduino.md` — `.ino` sketches: `arduino_sketch`, `.ino` in `arduino_project.srcs`, the conversion rules and their limits
  - [ ] PR body says `Closes #13`
  - [ ] `docs/changesets/2026-11-29-issue-sweep-n3-ino-sketches.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-issue-sweep-n3-ino-sketches-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: GitHub issue sweep — #46, #45, #13 req 6 · slug **`#issue-sweep`** — this PR is **3 of 3** · [#50](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/50)
**Branch**: `pr-3-issue-sweep` · **Base**: `pr-2-issue-sweep`
**Successor**: none — top of stack.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: one requirement of #13, all under `arduino/` and `examples/arduino_stm32`; no file shared with n1 or n2.

### Owned API surface

- Go package `//arduino/sketch` (`sketch.Merge`) and `//arduino/sketch/cmd/ino_to_cpp`
- rule `arduino_sketch` (`arduino/sketch.bzl`, re-exported by `//arduino:defs.bzl`)
- the `.ino` split in `arduino_project` (`arduino/firmware.bzl`)
- `examples/arduino_stm32` targets `ino_sketch*`, `sketch_ino*`, `ino_qemu_uart_test`, `sketch_ino_elf_machine_test`

### Green wave

**Wave:** 1 of 1
**Node:** n3 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n1, n2
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → (none)      n2 → (none)      n3 → (none)      — every node needs only main

### Greenable independently?

**yes** — it needs only `main`.

### Trunk-merge safety

**When this PR merges alone:** additive — a new rule and a new branch in `arduino_project` taken only for `.ino` sources; existing sketches build the same targets. The new example targets build only in `examples/arduino_stm32`.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc.archive` `keep` validation | n1 | not used | nothing |
| `cc.target` `sysroot_framework_dirs` | n2 | not used | nothing |

**Greenable independently?** **yes** — it needs only `main`.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` @ `af5580e`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-29-boardgen-bundled-library-hpp-headers.md` | not related — bundled-library globs, not sketches | ➖ **Unchanged** — record untouched |
| `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` | not related — n2 | ➖ **Unchanged** — record untouched |
| `docs/code-issues/` | empty | ➖ **Unchanged** — still empty |
| `docs/deferred-answers/2026-11-28-arduino-n8-sketch-symbols-unmangled.md`, `…-esp8266-sketch-symbols-unmangled.md` | not related — Answered; about ELF symbol names, which the merged `.cpp` keeps (`setup`/`loop` stay C++ symbols as from a `.cpp` sketch) | ➖ **Unchanged** — records untouched |
| other `docs/deferred-answers/*` (Awaiting review / supervisor) | not related | ➖ **Unchanged** — records untouched |

## Affected Files and Docs

| File | Change |
|---|---|
| `arduino/sketch/{BUILD.bazel,sketch.go,sketch_test.go}` | new Go package + its tests |
| `arduino/sketch/cmd/ino_to_cpp/{BUILD.bazel,main.go}` | new tool |
| `arduino/sketch.bzl` | `arduino_sketch` rule |
| `arduino/defs.bzl` | re-export `arduino_sketch` |
| `arduino/firmware.bzl` | `.ino` split in `arduino_project` |
| `examples/arduino_stm32/{BUILD.bazel,src/ino_sketch/*.ino}` | the `.ino` sketch and its tests |
| `docs/features/arduino.md` | at wrap |

## Related Feature Documentation

- Issue: [#13](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) requirement 6
- PRD: [PRD-2026-11-29-issue-sweep-n3-ino-sketches.md](./PRD-2026-11-29-issue-sweep-n3-ino-sketches.md)
- Feature: [Arduino](../features/arduino.md)

## Summary

`.ino` sketches build as the Arduino builder builds them: one generated `.cpp` per sketch, through
`arduino_sketch` or directly from `arduino_project(srcs = [...".ino"])`.

## Background

Issue #13 requirement 6; the `#issue-sweep` interview (2026-11-29) chose `.ino` support over a
"sketches are `.cpp`" note. No ctags, no new dependency: a Go scanner beside `board_gen`/`prelink`.

## Scope

In: the converter, the rule, the `arduino_project` split, goldens, the STM32 QEMU proof, docs.
Out: `.pde` files; preprocessing of non-`.ino` sources; library auto-detection from `#include`
(the Arduino builder's library discovery — `deps` stay explicit).

## Technical Changes

### State A (Current)

- `arduino_project` passes `srcs` to `cc_binary`; a `.ino` there is an error (not a source extension).
- No converter, no `arduino_sketch`.

### State B (Target)

**Converter** (`sketch.Merge(files []File, main string) ([]byte, error)`, `File{Name, Content}`; the CLI: `ino_to_cpp --main <path> --out <file.cpp> <ino>...`):

1. Order: `main` first, then the rest sorted by base name. Error if `main` is not among the files or a file is not `.ino`.
2. Output starts `#include <Arduino.h>` then `#line 1 "<main path>"` and the main file's text; each further file is preceded by `#line 1 "<path>"`.
3. Prototypes: every function **defined** at brace depth 0 (outside any namespace, class, struct, enum or extern block) in the merged text — return type + name + parameter list, with the qualifiers that precede it (`static`, `inline`) — whose prototype does not already appear in the merged text. Functions with a default argument and template functions get no prototype (the Arduino builder skips them too). The scanner ignores comments, string/char literals and preprocessor lines.
4. The prototypes are inserted immediately before the first function definition, followed by `#line <n> "<file>"` mapping back to that definition's source line.

**Rule:** `arduino_sketch(name, srcs, main = None)` → `<name>.cpp` (one action running `//arduino/sketch/cmd/ino_to_cpp`); `main` defaults to `<name>.ino` in `srcs`, else `srcs[0]`.

**`arduino_project`:** `.ino` entries of `srcs` → `arduino_sketch(name = <name>_ino, srcs = <the .ino>, main = <name>.ino if present)`; the `cc_binary`'s `srcs` = non-`.ino` entries + `:<name>_ino`.

**Example** (`examples/arduino_stm32`): `src/ino_sketch/ino_sketch.ino` (`setup()` calls `report()` defined later in the same file, and `blink_once()` from the second tab) + `src/ino_sketch/blink.ino`; `report()` prints `arduino_stm32: hello from an .ino sketch`. Targets: `arduino_sketch(name = "ino_sketch", …)`; `cc_binary ino_qemu_sketch` (`:ino_sketch` + `src/qemu_clock_override.cpp`, deps as `sketch_qemu_sketch`); `cc_target_binary ino_qemu_elf`; `sh_test ino_qemu_uart_test` (like `sketch_qemu_uart_test`, the new line); `arduino_project(name = "sketch_ino", srcs = the two .ino, image_format = "none", …)` + `sh_test sketch_ino_elf_machine_test` (`elf_machine.sh` on `:sketch_ino_elf`, machine 40).

### Delta (What's Changing)

#### `arduino/sketch/`, `arduino/sketch/cmd/ino_to_cpp/`
- new package, tool, tests (line assertions on the merged output, not whole-file goldens: the spec is the order, the prototypes and the `#line` lines, not every blank line).

#### `arduino/sketch.bzl`, `arduino/defs.bzl`, `arduino/firmware.bzl`
- rule, re-export, split.

#### `examples/arduino_stm32/`
- `.ino` sketch, targets, two tests.

## Verification

**Method:** V1-fail→pass
**Command:** `bazel test //arduino/...` and `tests/run_examples.sh arduino_stm32`
**Before:** red commit (recorded 2026-11-29): `Merge` stub returns `sketch.Merge: not implemented` → 5 of 6 Go tests FAIL (`TestMergeErrors` passes on the stub's error); `ino_qemu_uart_test` fails at analysis (`Error in fail: arduino_sketch: not implemented`), `sketch_ino_elf_machine_test` fails at analysis (`source file '@@//:src/ino_sketch/blink.ino' is misplaced here` — `arduino_project` does not split `.ino` yet); `sketch_qemu_uart_test`, `sketch_elf_machine_test` pass. While red, `bazel test //...` in `examples/arduino_stm32` stops at analysis; run the other tests by name.
**After:** all pass; `tests/run_examples.sh arduino_esp32_2x` still green.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `bazel test //arduino/...`, `tests/run_examples.sh arduino_stm32` (the touched example) and — `arduino/firmware.bzl` is shared — `tests/run_examples.sh arduino_esp32_2x` (the `arduino_project` ESP image path). CI runs every example.

## Acceptance Tests

- **go_test** `//arduino/sketch:sketch_test` (`arduino/sketch/sketch_test.go`):
  - `TestMergeOrdersTabs` — `#include <Arduino.h>` first; main first, then `a.ino`, `b.ino` whatever the input order, each after its `#line 1 "<file>"`
  - `TestPrototypeForForwardCall` — `void report();`, `void setup();`, `void loop();` after the sketch's own `#include <Wire.h>` and before the first definition, which is preceded by `#line 4 "main.ino"`
  - `TestNoPrototypeForDeclaredFunction` — a hand-written `int add(int a, int b);` is not duplicated
  - `TestPrototypeKeepsQualifiers` — `static inline int twice(int a);`
  - `TestNoPrototypeWhereTheBuilderGivesNone` — none for a name in a comment or string, a default-argument function, a template, a method, a function in a namespace
  - `TestMergeErrors` — `main` not among the files; a non-`.ino` input (passes against the stub already, because the stub returns an error; it guards the implementation)
- **sh** `examples/arduino_stm32:ino_qemu_uart_test` — QEMU prints `arduino_stm32: hello from an .ino sketch`
- **sh** `examples/arduino_stm32:sketch_ino_elf_machine_test` — `arduino_project` with `.ino` `srcs` links an ARM ELF (machine 40)

## Technical Debt & Production Readiness

- The scanner is not a C++ parser: unusual declarations (function pointers as return types, macros that expand to definitions) may get no prototype — as with ctags; documented as a limit.

## Decisions & Trade-offs

- **`.ino` support, not a doc note** (interview).
- **Go scanner, not ctags** (interview): no new dependency; same toolchain as the other `arduino/` tools.
- **Proof on STM32 in QEMU**: the one Arduino example that runs a sketch and checks its output on Linux CI.

## References

- Issue #13; arduino-cli sketch preprocessing (`arduino/builder/preprocess`, ctags prototypes)

## Validation Results

### Change Validation (/validate-changes)

**Last Run**: 2026-11-29 (via /validate-changes)
**Status**: ✅ Passed

**Summary**:
- Stack branch: yes — `/pr-stack-rebase` ran (already current, leak-free: `origin/pr-2-issue-sweep..HEAD` is this PR's 5 commits only), published
- Files changed: 14, all in the changeset's Affected Files list; no deletions; inherited `TODO(pr-2)` stub untouched
- Test impact: `//arduino/sketch:sketch_test`, the new `examples/arduino_stm32` targets, the `arduino_project` ESP path — all green (see Verification)
- Risk assessment: Low

**Critical Issues**: none

**Recommendations**: none open — one Minor fixed at wrap (a leftover thinking artifact in a comment in `arduino/sketch/sketch.go`)
