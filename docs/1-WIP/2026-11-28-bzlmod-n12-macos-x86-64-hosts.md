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
- [wf 2] ✅ 2026-11-28 `/green #glm` Implement — the recorded command produces the planned after-state ·
  1/1 CI-green on head f4dd2fa: 32/32 checks pass, all `macos-15-intel` included
  - [x] Milestone 1: x86_64 macOS archives with sha256 in zig, clang, wasi
  - [x] Milestone 2: `macos-15-intel` in the `ci-macos.yml` matrix
  - [x] Milestone 3: checks green on the PR head; todo record deleted (`docs/todo/2026-11-28-macos-x86-64-hosts-untested.md` git-rm'd, closed by this change)
  - [x] Acceptance: CI `example (<name>, macos-15-intel)`

**Result (⛔ 2026-11-28, resolved):** the GitHub wedge (no merge ref → no CI)
cleared when n11 squash-merged into main as `758a889`. The branch was rebased
`--onto origin/main` (both n11's old commits and then the moved tip `7ce9563`,
nRF52 example), the `ci-macos.yml` conflict with main's n1 `multi_toolchain`
exclusion resolved by union, MODULE.bazel.lock files regenerated, and
zig/clang/wasi re-run green locally (one at a time, output base expunged after
each). Now waiting on the PR head's checks.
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
