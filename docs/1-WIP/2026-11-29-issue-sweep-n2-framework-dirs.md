# Changeset: cc.target sysroot_framework_dirs — Darwin framework includes resolve from a sysroot (#45)

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — one new attribute through the extension and the hub (two `cc_args` shapes), one new shell test that builds against a scratch sysroot with zig, one error fixture, CI wiring, a TODO record update

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1 `ff0c563`)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — `bazel build //...` ok; fixture `sysroot_dirs_without_sysroot` ok
- [wf 2] ✅ 2026-11-29 `/plan-pr-stack` Red — acceptance and failing tests, committed · 3 red (`compile`: 'Foo/foo.h' file not found; `link_flag`: no -F; fixture: query succeeds) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · 3/3 green — commit 3
  - [x] Milestone 1: `sysroot_framework_dirs` rendered by `_dir_args_lines` — compile `-iframework <dir>` (with `data` and `allowlist_include_directories`), link `-F<dir>`; wired into the toolchain args list
  - [x] Milestone 2: the no-sysroot check names `sysroot_framework_dirs`
  - [x] Acceptance: `tests/sysroot_framework_dirs_test.sh` — `compile`, `link_flag` cases `ok`
  - [x] Acceptance: `tests/extension_errors_test.sh sysroot_framework_dirs_without_sysroot` `ok`
  - [x] `tests/run_examples.sh zig` and `tests/run_examples.sh clang` still green (the sysroot-dirs path)
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — `sysroot_framework_dirs` in the `cc.target` attribute list and a macOS SDK sysroot snippet
  - [ ] `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` — record that `sysroot_framework_dirs` now covers the framework half; still open (needs a macOS host)
  - [ ] PR body says `Closes #45`
  - [ ] `docs/changesets/2026-11-29-issue-sweep-n2-framework-dirs.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-issue-sweep-n2-framework-dirs-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: GitHub issue sweep — #46, #45, #13 req 6 · slug **`#issue-sweep`** — this PR is **2 of 3** · [#48](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/48)
**Branch**: `pr-2-issue-sweep` · **Base**: `pr-1-issue-sweep`
**Successor**: `pr-3-issue-sweep`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stub attribute + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: one issue; it touches `cc/extensions.bzl` and `cc/private/hub_repo.bzl`, which n1 (`archive_repo.bzl`) and n3 (`arduino/`) do not.

### Owned API surface

- `cc.target(sysroot_framework_dirs = [...])` in `cc/extensions.bzl` and its rendering in `cc/private/hub_repo.bzl`
- `tests/sysroot_framework_dirs_test.sh` and its CI step
- `tests/fixtures/sysroot_framework_dirs_without_sysroot/`

### Green wave

**Wave:** 1 of 1
**Node:** n2 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n1, n3
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → (none)      n2 → (none)      n3 → (none)      — every node needs only main

### Greenable independently?

**yes** — it needs only `main`; nothing of n1 is used.

### Trunk-merge safety

**When this PR merges alone:** an additive attribute with an empty default; no existing target sets it, so `bazel build //...` and every example render the same toolchains.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc.archive` `keep` validation | n1 | stub or finished — not used | nothing; the test's sysroot uses no `keep` |

**Greenable independently?** **yes** — it needs only `main`.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` @ `af5580e`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` | **related — updated by this node, not closed**: `sysroot_framework_dirs` gives the `-F` half of the recipe; the documented recipe still needs a macOS-host verification | ◐ **Partly** — `sysroot_framework_dirs` now covers the framework half (rendered in `cc/private/hub_repo.bzl`, `-iframework` compile / `-F` link); the record itself is updated at wrap per `[wf 4]` and stays open — the recipe still needs a macOS host |
| `docs/todo/2026-11-29-boardgen-bundled-library-hpp-headers.md` | not related | ➖ **Unchanged** — record untouched |
| `docs/code-issues/` | empty | ➖ nothing to reconcile |
| `docs/deferred-answers/*` (Awaiting review / supervisor) | not related — none touches `hub_repo.bzl`'s dir args | ➖ **Unchanged** — records untouched |

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/extensions.bzl` | `sysroot_framework_dirs` attribute; no-sysroot check |
| `cc/private/hub_repo.bzl` | `_dir_args_lines` + args list |
| `tests/sysroot_framework_dirs_test.sh` | new |
| `tests/fixtures/sysroot_framework_dirs_without_sysroot/` | new |
| `.github/workflows/ci.yml` | run the new test in the root job |
| `docs/features/toolchains.md`, `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` | at wrap |

## Related Feature Documentation

- Issue: [#45](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/45)
- PRD: [PRD-2026-11-29-issue-sweep-n2-framework-dirs.md](./PRD-2026-11-29-issue-sweep-n2-framework-dirs.md)
- Feature: [Toolchains](../features/toolchains.md)

## Summary

`cc.target` gains `sysroot_framework_dirs`: framework directories relative to the sysroot archive,
passed as `-iframework` on compile and `-F` on link, so `<CoreFoundation/CFTimeZone.h>` resolves
from a macOS SDK sysroot.

## Background

Issue #45; plan approved in the `#issue-sweep` interview (2026-11-29): an explicit attribute, not
symlinks in the archive and not an implicit macOS default.

## Scope

In: the attribute, its rendering, the no-sysroot check, a synthetic-framework test, docs. Out: a real
macOS SDK archive (a new external dependency — interview chose the synthetic fixture), the full
macOS-host recipe (TODO stays open).

## Technical Changes

### State A (Current)

- Sysroot-relative dirs: `sysroot_include_dirs` → `-isystem`, `sysroot_lib_dirs` → `-L` (`hub_repo.bzl:316–352`).
- No framework search path is ever passed; `<Name/x.h>` from `<Name>.framework/Headers` fails: `fatal error: 'Foo/foo.h' file not found`.

### State B (Target)

- `cc.target(..., sysroot = "sdk", sysroot_framework_dirs = ["System/Library/Frameworks"])` →
  per entry a `subdirectory` of `@<sysroot>//:root`, a compile `cc_args` `["-iframework", "{dir}"]`
  (with `data` and `allowlist_include_directories`) and a link `cc_args` `["-F{dir}"]` (with `data`).
- If zig 0.17.1 rejects `-iframework`, the compile flag is `-F{dir}` instead (pre-decided in the
  interview) — recorded in `## Decisions & Trade-offs` by green.
- Without `sysroot`: `fail("cc: target '<t>' sets sysroot_framework_dirs but declares no sysroot")`
  (joined with the other dir attributes as today).

### Delta (What's Changing)

#### `cc/extensions.bzl`
- attribute with doc; added to the no-sysroot check; forwarded into the target struct.

#### `cc/private/hub_repo.bzl`
- framework branch in `_dir_args_lines`; arg labels in the toolchain args list.

#### `tests/`
- `sysroot_framework_dirs_test.sh` (scratch workspace like `archive_repo_test.sh`: a `file://`
  tarball with `System/Library/Frameworks/Foo.framework/Headers/foo.h` as a `cc.archive`, zig
  0.17.1 pinned like `examples/zig`, a `cc.target` `macos_aarch64` with that sysroot; builds a
  `cc_binary` whose `main.c` includes `<Foo/foo.h>` for the macos platform; `bazel aquery` of the link
  shows `-F…/System/Library/Frameworks`).
- fixture `sysroot_framework_dirs_without_sysroot`.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/sysroot_framework_dirs_test.sh` and `tests/extension_errors_test.sh sysroot_framework_dirs_without_sysroot`
**Before:** red commit (recorded 2026-11-29: `main.c:1:10: fatal error: 'Foo/foo.h' file not found`; `FAIL link_flag: no -F…System/Library/Frameworks in the link arguments`; `FAIL sysroot_framework_dirs_without_sysroot: expected an error, but the query succeeded`): the stub attribute is accepted and ignored → `compile` FAIL (`'Foo/foo.h' file not found`), `link_flag` FAIL (no `-F`), fixture FAIL (query succeeds).
**After:** all `ok`; `tests/run_examples.sh zig` and `clang` still green.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): the two commands above, `bazel test //...`, and — a `cc/` change — the examples closest to the changed path: `zig` (the family the test uses, has a macOS target) and `clang` (uses `sysroot_include_dirs`, the code beside the change). CI runs every example.

## Acceptance Tests

- **sh**: `tests/sysroot_framework_dirs_test.sh` case `compile` — the `cc_binary` including `<Foo/foo.h>` builds for `aarch64-macos`
- **sh**: `tests/sysroot_framework_dirs_test.sh` case `link_flag` — the link action's arguments contain `-F` and `System/Library/Frameworks`
- **sh**: `tests/extension_errors_test.sh` fixture `sysroot_framework_dirs_without_sysroot` — fails with `sets sysroot_framework_dirs but declares no sysroot`

## Technical Debt & Production Readiness

- The test downloads zig 0.17.1 (~50 MB) in the root CI job; the repository cache makes reruns cheap.

## Decisions & Trade-offs

- **Explicit attribute** (interview): no symlinks invented in the archive, no hidden macOS default.
- **`-iframework` on compile** (system search, like `-isystem`), **`-F` on link** (the linker has no `-iframework`).
- **Synthetic fixture, not a real SDK** (interview): no new external dependency; runs on Linux CI.
- **`-iframework` accepted**: zig 0.17.1 (clang driver) accepts `-iframework` — the pre-decided `-F` fallback on compile was not needed.

## References

- Issue #45; `docs/todo/2026-11-29-macos-host-sysroot-recipe.md`
