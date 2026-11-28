# Changeset: The gcc family with `tool_prefix`, and `examples/gcc` (bootlin)

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new compiler family and a new `cc.target` attribute (row-4: public API change)

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `b3573e9` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; examples red on n2's stubs (inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 5 tests in `examples/gcc` + the `tool_prefix` stub, red (blocked on n2's extension stub, then on this node's missing `gcc` family) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 5/5 green @ commit 3 (this commit)
  - [x] Milestone 1: `tool_prefix` attribute — `cc/extensions.bzl` `_target` (resolved per target: explicit prefix, else the triple; rejected on families that name no prefixed tools), plumbed through `_collect_targets` → hub → archive repo
  - [x] Milestone 2: gcc family row — `cc/private/families.bzl` `FAMILIES["gcc"]` (prefixed tool paths `bin/{prefix}gcc` / `g++` / `ar` / `strip` / `objcopy`, g++ links; `-no-canonical-prefixes -fno-canonical-system-headers` + date redaction; `-static-libstdc++ -static-libgcc`)
  - [x] Milestone 3: `examples/gcc` green in all modes — `tests/run_examples.sh gcc`: `test //...`, `test -c opt //...`, `build --force_pic //...` all exit 0
  - [x] Acceptance: `//:hello_test`
  - [x] Acceptance: `//:sysroot_glibc_version_test`
  - [x] Acceptance: `//:compilation_mode_test`
  - [x] Acceptance: `//:static_cxx_runtime_test`
  - [x] Acceptance: `//:no_host_paths_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — add the gcc family and `tool_prefix`
  - [ ] `docs/changesets/2026-11-28-bzlmod-n4-gcc-family.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n4-gcc-family-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **4 of 7** · [#6](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/6)
**Branch**: `pr-4-bzlmod` · **Base**: `pr-3-bzlmod`
**Successor**: `pr-5-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A family is the unit of extension. gcc toolchains name their tools with a target prefix (`x86_64-linux-`, `xtensa-esp32-elf-`), so `tool_prefix` belongs with the gcc family.

### Owned API surface

- the **gcc** row in `cc/private/families.bzl` (tools `bin/<prefix>gcc`, `bin/<prefix>g++`, link through `<prefix>g++`, `bin/<prefix>ar`, `bin/<prefix>strip`, `bin/<prefix>objcopy`; default args `-no-canonical-prefixes`, `-fno-canonical-system-headers`, date redaction; `-static-libstdc++ -static-libgcc`)
- `cc.target(tool_prefix = "")` — new attribute (the only API addition in this node)
- `examples/gcc/`

### Green wave

**Wave:** 3 of 5
**Node:** n4 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n3
**Blocks:** n6 (ESP32 uses the gcc family with `tool_prefix`)

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n2** (`pr-2-bzlmod`): the gcc family plugs into the extension core n2 implements.

### Trunk-merge safety

**When this PR merges alone:** `bazel build //...` and `tests/run_examples.sh zig gcc` pass; other families untouched.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc` extension, tags, validation, hub generator, features | n2 | finished when this node starts green | adds the gcc family row and the `tool_prefix` attribute only |

**Greenable independently?** **no — blocked by n2** (`pr-2-bzlmod`): the gcc family plugs into the extension core n2 implements.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/extensions.bzl` | `tool_prefix` attribute on `target` |
| `cc/private/families.bzl` | gcc row |
| `examples/gcc/**` | new |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n4-gcc-family.md](./PRD-2026-11-28-bzlmod-n4-gcc-family.md)

## Summary

Add the gcc family and the `tool_prefix` target attribute, proven by `examples/gcc` with a bootlin x86-64 glibc toolchain (which carries its own sysroot).

## Background

Many embedded and Linux toolchains are prefixed gcc distributions; bootlin is a pinned, self-contained one and the rules_cc example uses it.

## Scope

In: gcc family, `tool_prefix`, `examples/gcc`. Out: ESP32 (n6).

## Technical Changes

### State A (Current)

After n2: zig only.

### State B (Target)

- `family = "gcc"` with `tool_prefix = "x86_64-linux-"` works with the bootlin archive.
- `examples/gcc` builds and runs host tests, with the gcc sysroot inside the compiler archive.

### Delta (What's Changing)

#### `cc/extensions.bzl`
- **API**: `tool_prefix` on `target`.

#### `cc/private/families.bzl`
- **API**: new `gcc` family.

#### `examples/gcc`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass — acceptance tests in `examples/gcc`
**Command:** `tests/run_examples.sh gcc`
**Before:** recorded 2026-11-28 in pass 2 (commit 2), `bazel --nohome_rc test //...` in `examples/gcc`:

```
Error in fail: not implemented
ERROR: Analysis of target '//:hello' failed; build aborted: error evaluating module extension @@bazel_cc_hermetic+//cc:extensions.bzl%cc
```

Re-verified at the start of green (after the rebase onto n2's tip): `tests/run_examples.sh gcc`
failed with `cc: compiler 'gcc' has unknown family 'gcc'; known families: clang, zig` — exactly this
node's gap. `zig` and `tests/extension_errors_test.sh` stayed green, and root `bazel build //...`
passed.
**After:** exits 0 in all three modes.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh gcc`.

## Acceptance Tests

- **cc_test**: C++ hello with a `cc_library` dep builds and runs (`//:hello_test`)
- **cc_test**: `__GLIBC_MINOR__` equals the bootlin sysroot's glibc (`//:sysroot_glibc_version_test`)
- **cc_test**: `NDEBUG` iff `opt` (`//:compilation_mode_test`)
- **sh_test**: no `libstdc++.so` in the dynamic section (`//:static_cxx_runtime_test`)
- **sh_test**: no host path in the binary (`//:no_host_paths_test`)

## Technical Debt & Production Readiness

- Linux hosts only (bootlin ships Linux binaries).

## Decisions & Trade-offs

- **crosstool-NG gcc 14 from `tttapa/toolchains`** instead of bootlin (unreachable on 2026-11-28) — deferred answer `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md`. Prefix `x86_64-bionic-linux-gnu-`, sysroot inside the archive (glibc 2.27, `libstdc++.a`); gcc finds that sysroot relative to its own install, so the target declares no `sysroot`.
- **`tool_prefix` stub** is a one-line attribute in n2's `_target` tag class (this node owns the attribute; n2 owns the file) — expect a small rebase conflict there after n2's green; keep both sides.
- **bootlin stable x86-64 glibc**: self-contained sysroot, pinned, used by the rules_cc example.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
