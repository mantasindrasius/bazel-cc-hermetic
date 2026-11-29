# Changeset: One shared emulator UART runner that reports its timing and takes its wait limit from the environment

**Date**: 2026-11-29
**Status**: ✅ Complete
**Type**: Infra
**Behaviour**: preserves
**Complexity**: 2 — four copies of one shell script become one shared script with timing output

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — changeset with a V3 `## Verification` and its before-state · before-output recorded; `uart_run_test` red on the stub
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] State A, State B, Delta
  - [x] Milestones and Testing Plan
  - [x] Verification rung chosen and the V3 before-output recorded — V1; before: the four copies print `ok: <mode> printed: <line>` with no timing; `//tests/checks:uart_run_test` fails on the stub (`not implemented yet`); a probe runner with timing makes it pass
  - [x] Rows and their TODOs written
- [wf 2] ✅ 2026-11-29 `/green #glm` Implement — the recorded command produces the planned after-state · Result: 5/5 green @ 8f4a2eb (rebased onto origin/pr-10-arduino 5f183bb after its rebase onto n9's green resolved the 0b halt) ·
  - [x] Milestone 1: shared `tests/checks/uart_run.sh` with timing and `UART_RUN_TIMEOUT`; `uart_run_test` green
  - [x] Milestone 2: the five examples (incl. `nrf52_zephyr`, now in main) use it, copies deleted, code-issue record deleted — all five green with timing in the log after the rebase
  - [x] Acceptance: `//tests/checks:uart_run_test` — PASSED (34.1 s)
  - [x] Acceptance: five emulator examples green with timing in the log — stm32_cube qemu 0 s / renode 3 s; nrf52_nrfx renode 4 s; nrf52_zephyr renode 8 s; arduino_stm32 qemu 0 s / renode 4 s; arduino_nrf52 renode 4 s (all `limit 20 s`)
  - [x] Step 0 rerun after the halt: rebased onto `origin/pr-10-arduino` (5f183bb, contains n9's green); no conflicts; the two arduino BUILDs carry both n9's `arduino_project` form and the shared runner
- [wf 3] ⏳ 2026-11-29 `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [x] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — emulator tests: timing in the log, `UART_RUN_TIMEOUT`
  - [ ] `docs/changesets/2026-11-29-arduino-n11-uart-runner-timing.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-arduino-n11-uart-runner-timing-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **11 of 11** · #pending
**Branch**: `pr-11-arduino` · **Base**: `pr-10-arduino`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: infra · behaviour-preserves — the `Type` from the header
**Workflow**: preset `infra` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = the V3 command with its before-output recorded — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The code issue names the runner's fixed wait; fixing it once in a shared script removes four copies of the same code.

### Owned API surface

- `tests/checks/uart_run.sh` (shared) with `UART_RUN_TIMEOUT` (default 20 s) and the measured time in its output
- `tests/checks/uart_run_test.sh` — the runner against a fake emulator
- the four examples (`stm32_cube`, `nrf52_nrfx`, `arduino_stm32`, `arduino_nrf52`) call the shared script; their copies are deleted

### Green wave

**Wave:** 4 of 4
**Node:** n11 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n9, n10
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n7 (#28) → n8 (#29), n9      n8 (#29) → n9, n11      n9 → n11 (via BUILD)      n10 → (none; needs only main)
    (n1–n6 merged into main)

The n9 → n11 edge was **found by the tree at green, not planned**: n9's red commit 5925333 put
`arduino_stm32`/`arduino_nrf52` on `arduino_project(image_format = "bin"/"hex")`, and this node
verifies those examples — so n11 needs n9's real `image_format`, not the stub.

### Greenable independently?

**no — blocked by n8 (#29)**: two of the four runner copies arrive with n7 and n8.

### Trunk-merge safety

**When this PR merges alone:** Behaviour-preserving for the emulator tests (same pass condition and default limit); they are the characterization.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| the runner copies | #cortexm n1/n2 (merged), n7 (#28), n8 (#29) | finished | replaces them with the shared script |
| `arduino_project` `image_format = "bin"/"hex"` (`cc/arduino/firmware.bzl`) | n9 (#31) | stub at the first green attempt (base cut from n9's red); **arrived green** when `origin/pr-10-arduino` moved to 5f183bb | nothing — never implemented here; the rebase pulled n9's implementation in and the two arduino examples verify |

**Greenable independently?** **no — blocked by n8 (#29)**: two of the four runner copies arrive with n7 and n8.

## Prerequisites

Cross-check (`/add-to-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `pr-8-arduino` (the stack tail) and `main`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-arduino-project-esp-image-only.md` (on `pr-7-arduino`) | **not related — n9** | ➖ **Unchanged** — closed by n9, not this node |
| `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` (on `main`, from #23) | **not related — n10** | ➖ **Unchanged** — closed by n10, not this node |
| `docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md` (on `pr-8-arduino`) | **closed by this node** | ✅ **Resolved** — the shared runner prints `after <t> s (limit <L> s)` on success and on timeout and reads `UART_RUN_TIMEOUT`; record `git rm`-ed in this commit |
| `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md` | not related — closed by #bzlmod n13 (#22) | ➖ **Unchanged** |
| `docs/deferred-answers/*` (Awaiting review / supervisor) | not related — no open answer touches this node's files | ➖ **Unchanged** |

The developer chose **continue** for these three records at the `#arduino` open-records gate (2026-11-29); each closes in its own node. No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `tests/checks/uart_run.sh`, `tests/checks/BUILD.bazel` | new shared runner |
| `tests/checks/uart_run_test.sh` | new |
| `examples/{stm32_cube,nrf52_nrfx,arduino_stm32,arduino_nrf52}/tests/uart_run.sh` | deleted |
| `examples/{stm32_cube,nrf52_nrfx,arduino_stm32,arduino_nrf52}/BUILD.bazel` | point at `@bazel_cc_hermetic//tests/checks:uart_run.sh` |
| `docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md` | deleted at green |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)


## Summary

The four identical `uart_run.sh` copies become `tests/checks/uart_run.sh`. It prints how long the line took (`ok: renode printed '…' after 4.5 s`), prints the elapsed time and the limit on failure, and reads `UART_RUN_TIMEOUT` (default 20 s) so a slow host can raise it without editing the test.

## Background

n8 saw one Renode UART failure at 22.5 s under heavy host load and could not find the cause (`docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md`). Without timing in the log there is no evidence to act on. The developer chose to close it (gate, 2026-11-29).

## Scope

In: the shared runner, its test, the four call sites. Out: `examples/nrf52_zephyr` (#cortexm n3, #26, not merged on this branch) — if #26 is in main when this node greens, its copy switches too.

## Technical Changes

### State A (Current)

- Four byte-similar `tests/uart_run.sh` copies; each polls 40 × 0.5 s and prints only `ok:` or `FAIL: … within 20 s`.

### State B (Target)

- One `tests/checks/uart_run.sh`; output `ok: <mode> printed '<line>' after <t> s (limit <L> s)` or `FAIL: … after <t> s (limit <L> s)`; `UART_RUN_TIMEOUT` overrides the limit.
- `//tests/checks:uart_run_test` proves both outputs and the override with a fake emulator.

### Delta (What's Changing)

#### `tests/checks`
- Shared runner and its test.

#### four examples
- Call the shared runner; copies deleted.

## Verification

**Method:** V1 — characterization (the emulator tests stay green) plus a new unit test of the runner
**Command:** `bazel --nohome_rc test //tests/checks:uart_run_test`, then `tests/run_examples.sh` for stm32_cube, nrf52_nrfx, arduino_stm32, arduino_nrf52
**Before:** red commit: `uart_run_test` fails (`tests/checks/uart_run.sh` is a stub); the four emulator tests pass with their own copies and print no timing.
**After:** `uart_run_test` passes; the four emulator tests pass and their logs show `after <t> s (limit 20 s)`.

**Executed (wrap, 2026-11-29):** `//tests/checks:uart_run_test` PASSED in 34.0 s (fresh run).
Emulator runs this wrap, timing to the UART line: stm32_cube qemu after 0 s / renode after 3 s;
arduino_nrf52 renode after 4 s (all `limit 20 s`). nrf52_nrfx (4 s), nrf52_zephyr (8 s) and
arduino_stm32 (qemu 0 s / renode 4 s) were measured at green (@ 8f4a2eb) and are unchanged by the
wrap. Selection scoped; full suite in CI.

## Validation Results

### Change Validation (/validate-changes)

**Last Run**: 2026-11-29
**Status**: ✅ Passed

**Summary**:
- Files changed: 15 (4 example runner copies deleted, 5 example BUILDs repointed, shared runner +
  its test added, the code-issue record deleted, the 1-WIP pair added)
- Test impact: `//tests/checks:uart_run_test` plus the emulator tests of the five switched examples
- Risk assessment: Low — behaviour-preserving; the pass condition and the default 20 s limit are
  unchanged, only the output gains the timing and the limit reads `UART_RUN_TIMEOUT`

**Findings**: no critical issues, no warnings. Deletion safety: every deleted path maps to a
changeset item (the four runner copies, the code-issue record). No `TODO(pr-11)` stubs left; no
predecessor-owned file or stub touched. Stack rebase gate passed: branch current with
`origin/pr-10-arduino` (5f183bb), commit range is n11's five commits only.

## Refactoring Needed

### From /validate-changes
- None found.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `//tests/checks:uart_run_test` and the four examples one at a time (Renode/QEMU tests are Linux-only).

## Acceptance Tests

- **sh_test**: `//tests/checks:uart_run_test` — a fake emulator that prints the line after 1 s passes with `after 1.` in the output; with `UART_RUN_TIMEOUT=1` and a 3 s fake it fails and reports the elapsed time and `limit 1 s`
- **existing**: the four examples' QEMU/Renode tests pass through the shared runner and log their timing

## Technical Debt & Production Readiness

- The 22.5 s failure's cause stays unknown until a timed log shows it.

## Decisions & Trade-offs

- **One shared script** under `tests/checks/` (the examples already use `@bazel_cc_hermetic//tests/checks:*`), instead of four edits.
- **Default limit stays 20 s**; raising it needs a timed failure as evidence.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
