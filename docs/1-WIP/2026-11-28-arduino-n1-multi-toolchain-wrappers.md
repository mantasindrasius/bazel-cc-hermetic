# Changeset: Multi-toolchain wrappers — pick a toolchain by `cc.target` name (`cc_target_binary`, `cc_target_test`)

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a public API addition (per-target platforms, a selector flag, two wrapper rules) in the shared hub generator, proven across three toolchains in one workspace

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [ ] Build and baseline healthy (Step 7)
- [wf 2] ⬜ `/plan-pr-stack` Red — acceptance and failing tests, committed ·
  - [ ] Failing tests written and failing for the right reason
  - [ ] Tests committed with the changeset
- [wf 3] ⬜ `/green #glm` Green — implement until every red test passes ·
  - [ ] Milestone 1: per-target platforms and the selector flag in the hub
  - [ ] Milestone 2: `cc_target_binary`, `cc_target_test`
  - [ ] Milestone 3: `examples/multi_toolchain` green; all other examples unchanged
  - [ ] Acceptance: `//:pick_clang_test`
  - [ ] Acceptance: `//:pick_zig_test`
  - [ ] Acceptance: `//:host_named_test`
  - [ ] Acceptance: `//:wasm_named_test`
  - [ ] Acceptance: `//:unknown_target_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — selecting a toolchain by target name
  - [ ] `docs/changesets/2026-11-28-arduino-n1-multi-toolchain-wrappers.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n1-multi-toolchain-wrappers-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **1 of 5** · #pending
**Branch**: `pr-1-arduino` · **Base**: `origin/main`
**Successor**: `pr-2-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: Toolchain selection is generic, not Arduino-specific: the hub learns to name a target's toolchain, and two thin wrapper rules use it. Everything Arduino builds on it.

### Owned API surface

- the hub (`cc/private/hub_repo.bzl`) also writes, per `cc.target`, a `platform` `@cc_toolchains//:<target>` (the target's `target_compatible_with`) and, on every generated `toolchain()`, `target_settings` that match when the string flag `@bazel_cc_hermetic//cc:toolchain` is empty (today's behaviour, unchanged) **or** equals the target's name
- `//cc:toolchain` — a `string_flag` (default `""`) in `cc/BUILD.bazel`
- `//cc:defs.bzl`: `cc_target_binary(name, target, binary)` and `cc_target_test(name, target, test)` — thin rules that transition `binary`/`test` to `--platforms=@cc_toolchains//:<target>` and `--@bazel_cc_hermetic//cc:toolchain=<target>` and return it (executable, runfiles)
- `examples/multi_toolchain/`

### Green wave

**Wave:** 1 of 3
**Node:** n1 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n2
**Blocks:** n3 (`arduino_project` builds its ELF with `cc_target_binary`), and through n3: n4, n5

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**yes** — it owns everything its tests drive.

### Trunk-merge safety

**When this PR merges alone:** Without the flag every toolchain still matches as before: `tests/run_examples.sh` (all examples) and `tests/extension_errors_test.sh` stay green. The new rules are additive.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/hub_repo.bzl` | per-target `platform`, `target_settings` on each `toolchain()` |
| `cc/BUILD.bazel` | `string_flag` `toolchain`, its `config_setting`s |
| `cc/defs.bzl` | `cc_target_binary`, `cc_target_test` |
| `examples/multi_toolchain/**` | new |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n1-multi-toolchain-wrappers.md](./PRD-2026-11-28-arduino-n1-multi-toolchain-wrappers.md)

## Summary

Let one repository mix toolchains and pick one per binary by naming its `cc.target`: the hub generates a platform per target and a selector flag, and two thin rules, `cc_target_binary` and `cc_target_test`, build a binary or test with exactly that target's toolchain.

## Background

Issue #13 and the developer's direction: one repo mixes gcc, zig and Arduino builds; where built-in rules cannot pick a toolchain, wrapper rules name it. Today two toolchains for the same cpu/os are told apart only by example-local constraints (#bzlmod n10).

## Scope

In: per-target platforms, the selector flag, the two wrapper rules, `examples/multi_toolchain`. Out: Arduino rules (n3), changing default resolution.

## Technical Changes

### State A (Current)

- One `toolchain()` per (target, host); selection by platform constraints only (`hub_repo.bzl:334–340`).
- `platform_binary` transitions `--platforms` only; with two toolchains for the same platform the first registered wins.

### State B (Target)

- `cc_target_binary(name = "fw", target = "esp32", binary = ":sketch")` builds `:sketch` with the `esp32` target's toolchain, whatever else is registered for xtensa.
- `@cc_toolchains//:<target>` platforms exist for every target.
- With the flag unset, resolution is exactly as before.

### Delta (What's Changing)

#### `cc/private/hub_repo.bzl`
- **Implementation**: per-target `platform`; `target_settings` on `toolchain()`.

#### `cc/BUILD.bazel`, `cc/defs.bzl`
- **API**: `//cc:toolchain` flag; `cc_target_binary`, `cc_target_test`.

#### `examples/multi_toolchain`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh multi_toolchain`
**Before:** recorded in pass 2 (commit 2).
**After:** exits 0; every other example unchanged (`tests/run_examples.sh`).

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh multi_toolchain`, plus the full `tests/run_examples.sh` for the unchanged default.

## Acceptance Tests

- **sh_test**: two toolchains match linux aarch64 (zig and clang+sysroot): `cc_target_binary(target = "linux_aarch64_clang")` yields a binary built by clang 24 (compile-time check) and an aarch64 ELF (`//:pick_clang_test`)
- **sh_test**: the same source with `target = "linux_aarch64_zig"` is built by zig (`//:pick_zig_test`)
- **cc_test**: `cc_target_test(target = "linux_x86_64")` runs on the host with the named host toolchain (`//:host_named_test`)
- **sh_test**: a freestanding wasm32 module from `cc_target_binary(target = "wasm32")` in the same BUILD (`//:wasm_named_test`)
- **fixture**: `target = "no_such_target"` fails with a message naming the target (`//:unknown_target_test`, an analysis-failure test)

## Technical Debt & Production Readiness

- `cc_library` needs no wrapper (it builds in its dependent's configuration).

## Decisions & Trade-offs

- **String flag + `target_settings`**, so default resolution is unchanged when the flag is unset.
- **Per-target `platform` generated in the hub**, so users need no constraint of their own for the common case.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
