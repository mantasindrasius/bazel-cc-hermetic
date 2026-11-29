# Changeset: arduino_library counts .hpp, .hh and .inl files as headers

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Bug Fix
**Behaviour**: changes
**Complexity**: 1 — one function in arduino/defs.bzl (two glob lists), one fixture library, one test
**Issue**: #35

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-red` Plan — changeset (no PRD: not user-visible beyond the fix), initial discovery · commit 1
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - ➖ PRD — bugfix kind, the fix is the user-visible change; the changeset carries it
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes on origin/main
- [wf 2] ✅ 2026-11-29 `/plan-red` Red — reproduction test, committed · commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — fix until the reproduction passes ·
  - [x] Milestone 1: both layouts glob `.hh`, `.hpp`, `.inl`; `//arduino:arduino_library_test` green
  - [x] Acceptance: layouts list .h/.hh/.hpp/.inl
  - [x] Acceptance: Hpp fixtures' headers are covered
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — `arduino_library` header extensions
  - [ ] `docs/changesets/2026-11-29-arduino-library-hpp.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-arduino-library-hpp-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Branch

**Branch**: `fix/arduino-library-hpp` · **Base**: `main` — an independent PR (the developer, 2026-11-29: "it can be off-master if no deps on the open PRs"). It depends on no open PR (#31–#33) and on neither of the two sibling issue PRs; it merges alone in any order.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `origin/main`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/*`, `docs/code-issues/*` | not related — none touches `arduino/defs.bzl` | ➖ **Unchanged** — none exists to touch; this change records its own follow-up in `docs/todo/` at wrap |
| `docs/deferred-answers/2026-11-28-arduino-library-allow-empty-glob.md` | related, not blocking — n4's empty-glob tolerance; this change keeps `allow_empty = True` | ➖ **Unchanged** — all globs keep `allow_empty = True` (`arduino/defs.bzl:53-55`, `:59-60`); the record's decision is untouched |

## Affected Files and Docs

| File | Change |
|---|---|
| `arduino/defs.bzl` | `arduino_library_layout`: `hdrs` add `*.hpp`, `*.hh`, `*.inl` in both layouts |
| `arduino/arduino_library_test.bzl` | expected `hdrs` lists, and a fixture-driven check that every fixture header matches a pattern |
| `arduino/testdata/libs/HppSrcLayout/`, `arduino/testdata/libs/HppFlatLayout/` | new fixture libraries whose only headers are `.hpp` / `.hh` / `.inl` |

## Related Feature Documentation

- [Arduino](../features/arduino.md) — `arduino_library`

## Summary

`arduino_library` (`arduino/defs.bzl`) treats `.hpp`, `.hh` and `.inl` files as headers in both library layouts, so libraries such as Arduino-IRremote 4.x (`#include <IRremote.hpp>`) build.

## Background

Issue #35: `arduino_library_layout` globs headers as `src/**/*.h` (1.5 layout) or `*.h` + `utility/**/*.h` (flat layout). A library that keeps its code in `.hpp` gets no headers: `fatal error: IRremote.hpp: No such file or directory`. The Arduino builder treats all of them as headers.

## Scope

In: `arduino_library_layout` (both layouts) and its test. Out: the bundled-library `cc_library` targets that `board_gen` writes into generated cores (`arduino/boardgen/render.go`, `src/**/*.h` there too) — changing them regenerates every golden and checked-in core; recorded as Technical Debt, a follow-up.

## Technical Changes

### State A (Current)

- 1.5 layout `hdrs = ["src/**/*.h"]`; flat layout `hdrs = ["*.h", "utility/**/*.h"]` (`arduino/defs.bzl:27`, `:32`).
- `//arduino:arduino_library_test` asserts exactly those lists.

### State B (Target)

- 1.5 layout `hdrs = ["src/**/*.h", "src/**/*.hh", "src/**/*.hpp", "src/**/*.inl"]`; flat layout the same four extensions at the root and under `utility/`.
- `//arduino:arduino_library_test` asserts the new lists and that every header file of the `HppSrcLayout` / `HppFlatLayout` fixtures matches a `hdrs` pattern.

### Delta (What's Changing)

#### `arduino/defs.bzl`
- Two `hdrs` lists gain `.hh`, `.hpp`, `.inl`.

#### `arduino/arduino_library_test.bzl`, `arduino/testdata/libs/Hpp*`
- New expectations and fixtures.

## Verification

**Method:** V1-fail→pass
**Command:** `bazel --nohome_rc test //arduino:arduino_library_test`
**Before:** red commit: the test fails — the `hdrs` lists lack `.hpp`/`.hh`/`.inl`, and the fixtures' headers match no pattern.
**After:** the test passes.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain — scoped; the full suite runs in CI on the ready PR): `bazel --nohome_rc test //arduino/...` (the root module — CI's `root (build + test)` job runs it too). No example changes behaviour: no example library ships `.hpp`/`.hh`/`.inl` headers today, and adding patterns only adds files.

## Acceptance Tests

- **unittest**: `//arduino:arduino_library_test` — the 1.5 and flat layouts list `.h`, `.hh`, `.hpp`, `.inl` headers
- **unittest**: `//arduino:arduino_library_test` — every header file of `testdata/libs/HppSrcLayout` and `testdata/libs/HppFlatLayout` matches one of the layout's `hdrs` patterns

## Technical Debt & Production Readiness

- `board_gen`'s bundled-library targets (`arduino/boardgen/render.go`) still glob only `.h`. A core's bundled library with `.hpp` headers stays broken until a follow-up changes the renderer and regenerates the goldens and checked-in cores. Wrap records it in `docs/todo/`.

## Decisions & Trade-offs

- **Kind: bugfix** — the existing rule mis-detects a valid library layout; the fix changes behaviour only for libraries that were broken. No PRD: the fix itself is the user-visible change and the changeset describes it.
- **`.hh` and `.inl` too**, as the issue proposes: the Arduino builder compiles only `.c`/`.cpp`/`.S` and treats the rest as headers; `.inl` is included so template implementation files are visible to includers.

## References

- Issue: #35
- `arduino/defs.bzl` `arduino_library_layout`, `arduino/arduino_library_test.bzl`
