# Changeset: macOS hosts: macOS archives in the zig, clang and wasi examples, and a macOS CI job

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a second host platform across three examples (row-4: more than one platform)

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `1430c7b` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; examples red on n2's stubs (inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · `ci-macos.yml` job + macOS archives + `//:linux_x86_64_elf_test` (clang), red on the macOS runner — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 3/3 green @ `9d79482`
  - [x] Milestone 1: macOS archives in zig, clang, wasi examples — landed in the Red commits (`2d4ad04`), proven on CI
  - [x] Milestone 2: macOS CI job — `.github/workflows/ci-macos.yml`, landed in the Red commits (`c178d4e`)
  - [x] Milestone 3: CI green on macOS and Linux — all PR #9 checks pass on `9d79482` (`example (zig|clang|wasi, macos-latest)` and every Linux check)
  - [x] Acceptance: CI `example (zig, macos-latest)`, `example (clang, macos-latest)`, `example (wasi, macos-latest)`
  - [x] Acceptance: `examples/clang` `//:linux_x86_64_elf_test` on both hosts — PASSED in the macOS job (run 46163765385) and in the Linux `example (clang)` job; the linux-only tests (`:greeting`, `hello_test`, `sysroot_glibc_version_test`, `no_host_paths_test`) are skipped as incompatible on macOS
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts
  - [ ] `docs/changesets/2026-11-28-bzlmod-n7-macos-hosts.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n7-macos-hosts-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **7 of 8** · [#9](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/9)
**Branch**: `pr-7-bzlmod` · **Base**: `pr-6-bzlmod`
**Successor**: `pr-8-bzlmod` ([#10](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/10)). This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Host support is proven only by running on that host; it touches every example that has macOS archives, so it sits on top.

### Owned API surface

- macOS (`macos-aarch64`) `cc.archive` entries in `examples/zig`, `examples/clang`, `examples/wasi`
- `.github/workflows/ci-macos.yml` — a separate workflow with one check per example, `example (<name>, macos-latest)`, from a discovered list minus `gcc` and `arduino_esp32` (developer request 2026-11-28: each example its own PR check), so n2's `ci.yml` is not edited here
- `tests/run_examples.sh` skip handling per host, if needed

### Green wave

**Wave:** 5 of 5
**Node:** n7 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n3 and n5** (`pr-3-bzlmod`, `pr-5-bzlmod`): it adds macOS archives to `examples/clang` and `examples/wasi`.

### Trunk-merge safety

**When this PR merges alone:** Linux CI and `tests/run_examples.sh` on Linux are unchanged; the macOS archives download only on macOS hosts (lazy fetch, exec constraints).

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| extension, hub, `exec_compatible_with` per host | n2 | finished | relies on host selection by exec constraints |
| `examples/clang` | n3 | finished | adds archives |
| `examples/wasi` | n5 | finished | adds archives |

**Greenable independently?** **no — blocked by n3 and n5** (`pr-3-bzlmod`, `pr-5-bzlmod`): it adds macOS archives to `examples/clang` and `examples/wasi`.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/{zig,clang,wasi}/MODULE.bazel` | macOS archives |
| `.github/workflows/ci.yml` | macos job |
| `tests/run_examples.sh` | host skip list (if needed) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n7-macos-hosts.md](./PRD-2026-11-28-bzlmod-n7-macos-hosts.md)

## Summary

Prove macOS hosts: the zig, clang and wasi examples build on macOS arm64 in CI, with Linux host tests marked incompatible there.

## Background

Host selection by exec constraints (not `rctx.os`) is a design anti-goal fix; only a real second host proves it.

## Scope

In: macOS archives in three examples, macOS CI. Out: macOS targets (the Apple SDK is not hermetic — design decision 3).

## Technical Changes

### State A (Current)

After n6: every example runs on Linux only.

### State B (Target)

- `tests/run_examples.sh zig clang wasi` passes on `macos-latest` in CI; Linux-only tests are skipped as incompatible there.

### Delta (What's Changing)

#### `examples/*/MODULE.bazel`
- macOS archives.

#### `.github/workflows/ci.yml`
- macOS job.

## Verification

**Method:** V1-fail→pass, on the GitHub Actions `macos-latest` runner only (no local macOS host)
**Command:** the CI checks `example (<name>, macos-latest)` for zig, clang and wasi, each running `tests/run_examples.sh <name>`
**Before:** recorded 2026-11-28 in pass 2 (commit 2): the workflow is added in this commit and runs on PR #9; today it fails on n2's extension stub (inherited). Once n2, n3 and n5 are green, what is left red on macOS is this node's own work: host-compatibility of targets that have no `target_compatible_with` (for example `examples/clang` `:greeting` has no macOS toolchain) and a `wasmtime` that runs on macOS (`@wasmtime_macos` is declared; the BUILD must pick it per host).
**After:** the job passes on the PR head SHA.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): CI only for macOS; Linux examples re-run locally to prove nothing regressed.

## Acceptance Tests

- **CI checks**: `example (zig, macos-latest)`, `example (clang, macos-latest)`, `example (wasi, macos-latest)` pass on the head SHA (`.github/workflows/ci-macos.yml`)
- **sh_test**: `examples/clang` builds `hello` for linux x86_64 through `platform_binary` and checks ELF `e_machine` = 62 (`//:linux_x86_64_elf_test`) — the cross build the design requires on macOS

## Technical Debt & Production Readiness

- macOS x86_64 hosts are declared but not tested in CI.

## Decisions & Trade-offs

- **Separate workflow file** (`ci-macos.yml`) so this node never edits n2's `ci.yml`.
- **macOS archives**: zig 0.17.1 `aarch64-macos` (`75f1bc7a…dd8d`), Chromium clang `Mac_arm64` same revision (`27f5e31c…99bc4`), wasi-sdk 34 `arm64-macos` (`9c593981…49e9`), wasmtime v51 `aarch64-macos` (`61dd882b…93dc`).
- **Edits in predecessor examples** (`examples/{zig,clang,wasi}`) are this node's owned macOS entries only; expect small rebase conflicts after their greens and keep both sides.
- **V1 on CI only** (accepted in the interview): no local macOS host.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
