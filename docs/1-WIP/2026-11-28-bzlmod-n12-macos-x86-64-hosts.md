# Changeset: macOS x86_64 hosts: x86_64 macOS archives in the zig, clang and wasi examples, and a `macos-15-intel` CI runner

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Infra
**Behaviour**: preserves
**Complexity**: 3 — three example MODULE files and one CI workflow; no `cc/` change; CI-only proof

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — changeset with a V3 `## Verification` and its before-state · before-state recorded (commit 2)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] State A, State B, Delta
  - [x] Milestones and Testing Plan
  - [x] Verification rung chosen and the V3 before-output recorded
  - [x] Rows and their TODOs written
- [wf 2] ⛔ 2026-11-28 `/green #glm` Implement — GitHub wedge: the PR's merge ref is not created, so no CI runs on the head ·
  - [x] Milestone 1: x86_64 macOS archives with sha256 in zig, clang, wasi
  - [x] Milestone 2: `macos-15-intel` in the `ci-macos.yml` matrix
  - [ ] Milestone 3: checks green on the PR head; todo record deleted
  - [ ] Acceptance: CI `example (<name>, macos-15-intel)`

**Result (⛔ 2026-11-28, #yolo):** Milestones 1–2 implemented and pushed
(`71c2efb`): sha256-pinned `macos-x86_64` archives in `examples/{zig,clang,wasi}`,
wasi's wasmtime `select` fixed so an x86_64 macOS host takes the x86_64 build
(new `macos_host_x86_64` config setting), `ci-macos.yml` matrix
`runner: [macos-latest, macos-15-intel]` with per-runner repo-cache keys.
Locally on Linux, `tests/run_examples.sh zig clang wasi` each green (one at a
time, output bases expunged after each). `buildifier` is not installed on this
machine — not installed for this run.

Milestone 3 is blocked by GitHub infrastructure, not by the code: PR #21
reports `mergeable: CONFLICTING` / `mergeStateStatus: dirty`, so GitHub never
creates `refs/pull/21/merge` and **no `pull_request` workflow runs** — zero
runs for heads `71c2efb` and `223fa9d` ~40 min after their pushes (two pushes,
no self-heal). The stale merge ref `0cc040a` merges `db10661` into `489cc0c`
(a stale main-side snapshot carrying main's `ci-macos.yml` and
`examples/multi_toolchain`), and `git merge-tree` against that snapshot
reproduces GitHub's conflict exactly — `.github/workflows/ci-macos.yml`, main's
n1 `multi_toolchain` exclusion vs this PR's matrix edit. Against the real base
tip `0bceb2a` (an ancestor of the head) the merge is trivial.

Side observation recorded in the Background note: the one run that did fire
(`db10661`) failed `example (multi_toolchain)` — that example exists only on
main/stale merge refs, and the same check fails on PR #20's own head; it is
PR #20's (base `main`) to fix, not this tree's.

Nothing was retriggered (per the no-retrigger rule).

Options: a) nudge the mergeability recompute from the GitHub UI on PR #21
("Update branch" or close+reopen), then re-invoke `/green` — no code work
remains, Milestone 3 is watch + todo-record deletion + row closure; b) wait
for PR #20 to land, then repoint and re-invoke; c) wait for GitHub to
self-heal and re-invoke.
- [wf 3] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts: macOS x86_64 tested
  - [ ] `docs/architecture.md` § CI checks — runner matrix
  - [ ] `docs/changesets/2026-11-28-bzlmod-n12-macos-x86-64-hosts.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n12-macos-x86-64-hosts-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **12 of 13** · #pending
**Branch**: `pr-12-bzlmod` · **Base**: `pr-11-bzlmod` (restacked onto n11's red after #11 and #12 landed)
**Successor**: `pr-13-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: infra · behaviour-preserves — the `Type` from the header
**Workflow**: preset `infra` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = the V3 command with its before-output recorded — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A host platform is proven only by a runner of that platform; it touches only examples and CI.

### Owned API surface

- `host = "macos-x86_64"` `cc.archive` entries in `examples/zig`, `examples/clang`, `examples/wasi` (and the x86_64 macOS wasmtime `http_archive` with its host select)
- the runner matrix of `.github/workflows/ci-macos.yml`: `macos-latest` and `macos-15-intel`; check names `example (<name>, <runner>)`

### Green wave

**Wave:** 1 of 2 (tail nodes; n1–n10 delivered)
**Node:** n12 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n11
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4, n10      n3 → n5, n7, n9      n4 → n6, n8      n5 → n7      n11 → n13      (n12: none)

### Greenable independently?

**yes** — host selection by exec constraints is on `main` (n2, n7 merged). Wave 1.

### Trunk-merge safety

**When this PR merges alone:** Linux CI is unchanged; the x86_64 macOS archives download only on that host. The existing `example (<name>, macos-latest)` checks keep their names.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| host selection by `exec_compatible_with` | n2 (merged) | finished | relies on it |
| macOS arm64 archives and `ci-macos.yml` | n7 (merged) | finished | adds a second macOS arch |

**Greenable independently?** **yes** — host selection by exec constraints is on `main` (n2, n7 merged). Wave 1.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/{zig,clang,wasi}/MODULE.bazel` | `macos-x86_64` archives, sha256 pinned |
| `examples/wasi/{MODULE,BUILD}.bazel` | wasmtime for x86_64 macOS |
| `.github/workflows/ci-macos.yml` | runner matrix |
| `docs/todo/2026-11-28-macos-x86-64-hosts-untested.md` | deleted (closed) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- Feature doc: [Toolchains](../features/toolchains.md)

## Summary

Prove macOS x86_64 hosts: the zig, clang and wasi examples declare x86_64 macOS archives, and CI runs them on GitHub's `macos-15-intel` runner next to `macos-latest`.

## Background

The developer answered the `#bzlmod` open-records gate on 2026-11-28: continue all three open todo records ("let's fix those issues even if something is being retired"). This node closes `docs/todo/2026-11-28-macos-x86-64-hosts-untested.md`: `macos-x86_64` is a declared host but no CI job ran on one.

**Green note (2026-11-28, #yolo run):** the `CI` run triggered by the step-0
rebase push ran on a merge ref that still contained `examples/multi_toolchain`
(from main, via the stale PR-#20 merge ref) and failed there — n11's
sysroot-relative include dirs against main's multi_toolchain wasi test. That
example does not exist on this branch or on `pr-11-bzlmod`; on this PR's head
merge ref the job does not run. It belongs to PR #20 (base `main`), not here.

## Scope

In: x86_64 macOS archives in three examples, the CI runner matrix. Out: macOS targets (no hermetic Apple SDK), Rosetta, self-hosted runners.

## Technical Changes

### State A (Current)

- Examples declare `linux-x86_64` and `macos-aarch64` archives only.
- `ci-macos.yml` runs on `macos-latest` (arm64) only.

### State B (Target)

- `examples/{zig,clang,wasi}` declare `macos-x86_64` archives (zig 0.17.1 `zig-x86_64-macos`, Chromium clang `Mac/` same revision, wasi-sdk 34 `x86_64-macos`, wasmtime v51 `x86_64-macos`).
- `example (<name>, macos-15-intel)` passes for zig, clang, wasi; `example (<name>, macos-latest)` still passes.

### Delta (What's Changing)

#### `examples/*/MODULE.bazel`
- x86_64 macOS archives.

#### `.github/workflows/ci-macos.yml`
- `runner: [macos-latest, macos-15-intel]` matrix.

## Verification

**Method:** V1-fail→pass, on GitHub Actions only (no local macOS host)
**Command:** checks `example (zig, macos-15-intel)`, `example (clang, macos-15-intel)`, `example (wasi, macos-15-intel)` running `tests/run_examples.sh <name>`
**Before:** (commit 2) no `macos-x86_64` archive is declared and no x86_64 macOS runner exists, so toolchain resolution on an x86_64 macOS host finds no C++ toolchain and no check covers it:

```
$ grep -n 'host = "macos' examples/*/MODULE.bazel; grep -n 'runs-on: macos' .github/workflows/ci-macos.yml
examples/wasi/MODULE.bazel:26:    host = "macos-aarch64",
examples/zig/MODULE.bazel:25:    host = "macos-aarch64",
examples/clang/MODULE.bazel:27:    host = "macos-aarch64",
36:    runs-on: macos-latest
```

Note for green: `examples/wasi/BUILD.bazel` selects `@wasmtime_macos` (aarch64) for every macOS host (`:macos_host`); the x86_64 macOS host needs its own `config_setting` on `@platforms//cpu:x86_64`.
**After:** the three checks green on the head SHA; Linux checks unchanged.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): CI only for macOS x86_64; `tests/run_examples.sh zig clang wasi` locally on Linux to prove nothing regressed.

## Acceptance Tests

- **CI**: `example (<name>, macos-15-intel)` green for zig, clang, wasi
- **CI**: `example (<name>, macos-latest)` still green

## Technical Debt & Production Readiness

- GitHub retires the Intel macOS runner images (`macos-15-intel` is the last, supported until August 2027); the check then needs a self-hosted runner or removal.

## Decisions & Trade-offs

- **Cover x86_64 macOS although the runners are being retired** — the developer's explicit choice at the open-records gate (2026-11-28).
- **`macos-15-intel`** is GitHub's x86_64 macOS runner label (`macos-13` is gone).
- **V1 on CI only**: no local macOS host.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
