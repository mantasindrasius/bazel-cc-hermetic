# Changeset: The zig family redacts __DATE__/__TIME__/__TIMESTAMP__ like clang and gcc

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 2 — one family entry in cc/private/families.bzl, one example test, one workaround removed

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — examples/zig green on main before the red
- [wf 2] ✅ 2026-11-29 `/plan-pr-stack` Red — acceptance and failing tests, committed · fastbuild prints the real date; opt fails with -Werror,-Wdate-time
  - [x] Failing tests written and failing for the right reason — `//:date_redacted_test`: fastbuild `FAIL: the zig family does not redact the date macros`; opt `error: expansion of date or time macro is not reproducible [-Werror,-Wdate-time]`
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · 3/3 green @ 476f26b (M1) + 25db8fe (M2); final HEAD after the row commit
  - [x] Milestone 1: zig family redaction args; `//:date_redacted_test` green — commit 476f26b; fastbuild and opt both print `redacted redacted`
  - [x] Milestone 2: arduino_lora workaround removed; every example green; code-issue record deleted — commit 25db8fe; `radiolib_host_test` passes in test and opt without the copts
  - [x] Acceptance: `//:date_redacted_test` (examples/zig) — PASSED in fastbuild and in `-c opt`
  - [x] Acceptance: arduino_lora without the workaround — `tests/run_examples.sh arduino_lora` all three modes pass

  Note: `arduino_nrf52` and `arduino_stm32` do not run in this tree — n9's red-phase
  `image_format` stub (`fail("arduino_project: image_format = %r is not implemented yet
  (#arduino n9)")`, `cc/arduino/firmware.bzl`) breaks package loading. That is n9's planned
  red, not this node's change; neither example uses the zig family.
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — reproducible builds: all families redact the date macros
  - [ ] `docs/changesets/2026-11-29-arduino-n10-zig-date-redaction.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-arduino-n10-zig-date-redaction-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **10 of 11** · #pending
**Branch**: `pr-10-arduino` · **Base**: `pr-9-arduino`
**Successor**: `pr-11-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A shared-rules fix found by n6; it is small and independent, so it is its own node.

### Owned API surface

- the zig family's default `args` in `cc/private/families.bzl` (date redaction, matching clang/gcc)
- `examples/zig` `//:date_redacted_test`
- removal of the consumer-side redaction in `examples/arduino_lora/radiolib.BUILD`

### Green wave

**Wave:** 1 of 4
**Node:** n10 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n9, n11
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n7 (#28) → n8 (#29), n9      n8 (#29) → n9, n11      n10 → (none; needs only main)
    (n1–n6 merged into main)

### Greenable independently?

**yes** — it needs only `main` (cc/ from #bzlmod and n1; arduino_lora from n6 #23, merged).

### Trunk-merge safety

**When this PR merges alone:** Only adds compile flags that make zig builds reproducible; every example is re-run (cc/ change).

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| zig family, hub `_family_args_lines` | #bzlmod n2 (merged) | finished | adds the redaction args |
| `examples/arduino_lora/radiolib.BUILD` workaround | n6 (#23, merged) | finished | removes it |

**Greenable independently?** **yes** — it needs only `main` (cc/ from #bzlmod and n1; arduino_lora from n6 #23, merged).

## Prerequisites

Cross-check (`/add-to-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `pr-8-arduino` (the stack tail) and `main`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-arduino-project-esp-image-only.md` (on `pr-7-arduino`) | **not related — n9** | ➖ **Unchanged** — record untouched; n9 owns its closure |
| `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` (on `main`, from #23) | **closed by this node** | ✅ **Resolved** — zig family redaction args in `476f26b` (`cc/private/families.bzl`); workaround removed and record deleted in `25db8fe` |
| `docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md` (on `pr-8-arduino`) | **not related — n11** | ➖ **Unchanged** — record untouched; n11 owns its closure |
| `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md` | not related — closed by #bzlmod n13 (#22) | ➖ **Unchanged** — closed elsewhere, not here |
| `docs/deferred-answers/*` (Awaiting review / supervisor) | not related — no open answer touches this node's files | ➖ **Unchanged** — no new deferred answer written this node |

The developer chose **continue** for these three records at the `#arduino` open-records gate (2026-11-29); each closes in its own node. No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/families.bzl` | zig `args`: date redaction |
| `cc/private/hub_repo.bzl` | `_family_args_lines` docstring (zig no longer "needs none") |
| `examples/zig/{BUILD.bazel,src/date_redacted_test.cc}` | `//:date_redacted_test` (cc_test) |
| `examples/arduino_lora/radiolib.BUILD` | workaround removed |
| `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` | deleted at green |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-29-arduino-n10-zig-date-redaction.md](./PRD-2026-11-29-arduino-n10-zig-date-redaction.md)

## Summary

The zig family gets the same default `args` as clang and gcc: `-Wno-builtin-macro-redefined -D__DATE__="redacted" -D__TIME__="redacted" -D__TIMESTAMP__="redacted"`. zig builds become reproducible, opt builds of sources that expand these macros compile, and arduino_lora drops its local workaround.

## Background

Found by n6 (`docs/code-issues/2026-11-28-zig-family-no-date-redaction.md`): zig embeds the real date, and zig 0.17.1 promotes `-Wdate-time` to an error at `-O2`. The developer chose to close it (gate, 2026-11-29).

## Scope

In: the zig family entry, one test, the workaround removal. Out: other families (they already redact).

## Technical Changes

### State A (Current)

- clang and gcc families redact the date macros (`families.bzl:51-59`, `:90-99`); zig has no `args`.
- `examples/arduino_lora/radiolib.BUILD` redacts them in `copts`.

### State B (Target)

- A zig-compiled TU that prints `__DATE__ __TIME__` prints `redacted redacted`, in fastbuild and in opt.
- `radiolib.BUILD` has no redaction `copts`; arduino_lora still passes in opt.

### Delta (What's Changing)

#### `cc/private/families.bzl`
- zig `args` with the redaction.

#### `examples/zig`
- `//:date_redacted_test`.

#### `examples/arduino_lora/radiolib.BUILD`
- Workaround removed.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh zig` (both modes)
**Before:** red commit: fastbuild prints the real date (assertion fails); opt fails to compile with `-Werror,-Wdate-time`.
**After:** both modes print `redacted redacted`; every example passes (cc/ change).

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): cc/ changes, so: `tests/extension_errors_test.sh` and every example one at a time.

## Acceptance Tests

- **sh_test**: `examples/zig` `//:date_redacted_test` — the zig-built `date_probe` prints `redacted redacted` (both modes)
- **existing**: `examples/arduino_lora` passes in both modes without its `copts` redaction

## Technical Debt & Production Readiness

- none

## Decisions & Trade-offs

- **Same flags as clang/gcc** (zig's driver is clang): one behaviour across families.
- **Placed in #arduino** because the gate that found it is this stack's; it needs only `main`.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
