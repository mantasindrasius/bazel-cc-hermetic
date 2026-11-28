# Changeset: Cross-host example — zig, clang and gcc on x86_64 build for linux aarch64, and CI runs the binaries on GitHub's arm64 runner

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Infra
**Behaviour**: preserves
**Complexity**: 3 — one example workspace and one new CI workflow with two jobs on two runner architectures, no `cc/` change

## Workflow

- [wf 1] ✅ 2026-11-28 `/add-to-pr-stack` Plan — changeset with a V1 `## Verification` (characterization + CI execution) and its before-state · plan `0bfeb58` (commit 1) · example + before-state — commit 2
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] State A, State B, Delta
  - [x] Milestones and Testing Plan
  - [x] Verification rung chosen and the before-state recorded
  - [x] Rows and their TODOs written
- [wf 2] ✅ 2026-11-28 `/green #glm` Implement — both `cross-host` checks green on the PR head SHA `aac6880` and the run job's output recorded in `## Verification` After; local `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh cross_host` green ·
  - [x] Milestone 1: `.github/workflows/cross-host.yml` — build job (x86_64, upload the six binaries as one artifact) and run job (`ubuntu-24.04-arm`, download, execute each, check each output; one step per toolchain) · `aac6880`
  - [x] Milestone 2: both CI checks green on the PR head SHA; record the run job's output in `## Verification` · [cross-host build](https://github.com/mantasindrasius/bazel-cc-hermetic/actions/runs/46169076229/job/141053120099), [cross-host run](https://github.com/mantasindrasius/bazel-cc-hermetic/actions/runs/46169076229/job/141053780840)
- [wf 3] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — a cross-host section: build on x86_64, run on arm64, and the CI checks that prove it
  - [ ] `docs/architecture.md` § CI checks — the two cross-host checks
  - [ ] `docs/changesets/2026-11-28-bzlmod-n10-cross-host-arm64.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n10-cross-host-arm64-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **10 of 10** · [#12](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/12)
**Branch**: `pr-10-bzlmod` · **Base**: `pr-9-bzlmod`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: infra · behaviour-preserves — the `Type` from the header
**Workflow**: preset `infra` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = the V3 command with its before-output recorded — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Cross-host execution is a verification of existing behaviour (zig already cross-builds aarch64, see `examples/zig`); what is new is running the result on a real arm64 host, which only CI can do here.

### Owned API surface

- `examples/cross_host/` — three toolchains for linux aarch64 on an x86_64 host: zig, Chromium clang with Chromium's Debian bullseye arm64 sysroot (dynamic C++ runtime), and crosstool-NG gcc 14 `aarch64-rpi3-linux-gnu` (glibc 2.27, static libstdc++); an example-local `//:compiler` constraint (zig/clang/gcc, public) selects one per `platform()`; `hello` and an aarch64 `selftest` (C++ runtime, `uname`, and a compile-time check of which compiler built it) for each toolchain through `platform_binary`; 6 local ELF tests
- `.github/workflows/cross-host.yml` — job `cross-host build (x86_64 → aarch64)` on `ubuntu-latest` builds and uploads the six aarch64 binaries; job `cross-host run (arm64)` on `ubuntu-24.04-arm` downloads and executes all six (one step per toolchain, so a failure names it)
- the macOS CI exclusion entry for `cross_host` (Linux-x86_64 archive only)

### Green wave

**Wave:** 3 of 5
**Node:** n10 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n3, n4 (both merged)
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4, n10      n3 → n5, n7, n9      n4 → n6, n8      n5 → n7

### Greenable independently?

**no — blocked by n2** (`pr-2-bzlmod`, merged as #3): the example uses the zig family and `platform_binary`. n2 is in `main`, so in practice it can start as soon as it is planned.

### Trunk-merge safety

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; no shared code changes. Linux CI gets `example (cross_host)`; the two new checks run on every PR from this node on.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| zig family, `platform_binary` | n2 (#3, merged) | finished | uses them |

**Greenable independently?** **no — blocked by n2** (`pr-2-bzlmod`, merged as #3): the example uses the zig family and `platform_binary`. n2 is in `main`, so in practice it can start as soon as it is planned.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/cross_host/**` | new |
| `.github/workflows/cross-host.yml` | new |
| `.github/workflows/ci-macos.yml` | exclude `cross_host` (commit 2) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- Feature doc: [Toolchains](../features/toolchains.md)

## Summary

Prove cross-host builds end to end: zig on an x86_64 host builds a C++ program and a self-test for linux aarch64, and a CI job on GitHub's arm64 runner (`ubuntu-24.04-arm`, free for public repos) executes them.

## Background

The developer asked for a cross-host building example — compiling for ARM with zig on x86 — and a GitHub PR check on ARM that proves the binaries execute (2026-11-28, `/add-to-pr-stack`). Until now the stack only checked the ELF header of cross-built binaries (`examples/zig`).

## Scope

In: `examples/cross_host`, `cross-host.yml`, the macOS CI exclusion. Out: qemu emulation, other architectures, any `cc/` change.

## Technical Changes

### State A (Current)

- zig cross-builds linux aarch64 (`examples/zig` `//:linux_aarch64_elf_test` checks the ELF header only).
- No CI job runs a cross-built binary on its target architecture.

### State B (Target)

- `examples/cross_host` cross-builds `hello` and `selftest` for linux aarch64 on x86_64 with each of zig, clang and gcc.
- CI: `cross-host build (x86_64 → aarch64)` uploads the six binaries; `cross-host run (arm64)` executes them on `ubuntu-24.04-arm` — for each toolchain `<t>`: `selftest_linux_aarch64_<t>` exits 0 and prints `cross-host selftest ok: <t> on aarch64`, `hello_linux_aarch64_<t>` prints `Hello, cross-host!`.

### Delta (What's Changing)

#### `examples/cross_host`
- New example and local ELF tests.

#### `.github/workflows/cross-host.yml`
- New: build on x86_64, run on arm64.

## Verification

**Method:** V1 — local characterization tests (green before and after) plus the CI execution checks this node adds
**Command:** `tests/run_examples.sh cross_host` locally; on PR #12 the checks `cross-host build (x86_64 → aarch64)` and `cross-host run (arm64)`
**Before:** recorded 2026-11-28 (commit 3, extended to three toolchains at the developer's request): `bazel --nohome_rc test //...` in `examples/cross_host` against `origin/main` — 6/6 PASSED: `//:{hello,selftest}_aarch64_{zig,clang,gcc}_elf_test` (characterization, green before). The first probe found that the `//:compiler` constraint values must be public (the generated toolchains in `@cc_toolchains` reference them). No CI job executes a cross-built binary: the checks `cross-host build (x86_64 → aarch64)` and `cross-host run (arm64)` do not exist yet.
**After:** local tests green; both CI checks green on the head SHA, the run job's log showing, for zig, clang and gcc, `cross-host selftest ok: <toolchain> on aarch64` and `Hello, cross-host!`.
**After, recorded 2026-11-28** (commit `aac6880`; run [46169076229](https://github.com/mantasindrasius/bazel-cc-hermetic/actions/runs/46169076229)) — local `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh cross_host`: `all examples passed: cross_host` (all three modes). CI, both checks pass on the head SHA. The `cross-host run (arm64)` job's output lines, in order:

    cross-host selftest ok: zig on aarch64
    Hello, cross-host!
    cross-host selftest ok: clang on aarch64
    Hello, cross-host!
    cross-host selftest ok: gcc on aarch64
    Hello, cross-host!

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh cross_host` (x86_64 host) and the two CI jobs (arm64 execution). No local arm64 host or qemu exists on the developer machine.

## Acceptance Tests

- **sh_test** ×6: `hello` and `selftest`, built for linux aarch64 by each of zig, clang and gcc, are ELF with e_machine 183 (`//:<program>_aarch64_<toolchain>_elf_test`)
- **CI**: `cross-host run (arm64)` executes all six on `ubuntu-24.04-arm`: each `selftest` exits 0 with its line naming its toolchain, each `hello` prints `Hello, cross-host!`

## Technical Debt & Production Readiness

- Only linux aarch64 is executed; macOS arm64 binaries are header-checked only (`examples/zig`).

## Decisions & Trade-offs

- **Three toolchains, not only zig** (developer request 2026-11-28: "cross-compile with other toolchains that support this, i.e. clang"): zig, Chromium clang + Debian arm64 sysroot (`278c36fe…6fd6`, dynamic libstdc++ — runs with the runner's libstdc++.so.6), crosstool-NG gcc 14 `aarch64-rpi3-linux-gnu` (`39c42ae5…2cec`; the only aarch64 gcc 14 build in `tttapa/toolchains` 1.4.0, generic ARMv8-A, runs on Neoverse).
- **Selecting among toolchains for one platform** is part of what the example shows: an example-local, public `constraint_setting` `//:compiler` in each target's `target_compatible_with` and each `platform()`.
- **Kind: Infra** — zig already cross-builds aarch64; this node adds the proof that the result runs, so nothing in the toolchain changes (V1 characterization + CI execution).
- **`ubuntu-24.04-arm`**: GitHub's arm64 runner, free for public repositories; this repository is public.
- **glibc 2.28 floor** (`aarch64-linux-gnu.2.28`) so the binaries run on the runner's Ubuntu 24.04 and older arm64 hosts.
- **The selftest exercises the C++ runtime** (strings, containers, exceptions, statically linked libc++) and checks `uname` at run time, so a binary that only *looks* right fails.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
