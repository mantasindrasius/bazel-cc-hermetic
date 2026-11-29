# Changeset: cc.archive rejects a keep entry that is a glob or matches nothing (#46)

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Bug Fix
**Behaviour**: changes
**Complexity**: 2 — one repository rule (`cc/private/archive_repo.bzl`), two new cases in one shell test, one feature-doc paragraph

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — changeset, PRD (user-visible), initial discovery · PRD + this file (commit 1 `5d9fb1e`)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — `bazel build //...` ok; `tests/archive_repo_test.sh` names, keep ok
- [wf 2] ✅ 2026-11-29 `/plan-pr-stack` Red — reproduction test, committed · 2 red (`keep_glob`, `keep_unmatched`: the repository loads) — commit 2
  - [x] Reproduction written and failing because of the defect
  - [x] Reproduction committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — fix until the reproduction passes · 2/2 green @ commit 3
  - [x] Milestone 1: `_cc_archive_impl` validates `keep` (glob characters; prefixes that match nothing) before pruning
  - [x] Acceptance: `tests/archive_repo_test.sh` — cases `names`, `keep`, `keep_glob`, `keep_unmatched` all `ok`
  - [x] Acceptance: `tests/extension_errors_test.sh` and `bazel test //...` still green
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — § *File names with glob characters, and pruning an archive (`keep`)*: the two failures
  - [ ] PR body says `Closes #46`
  - [ ] `docs/changesets/2026-11-29-issue-sweep-n1-keep-validation.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-issue-sweep-n1-keep-validation-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: GitHub issue sweep — #46, #45, #13 req 6 · slug **`#issue-sweep`** — this PR is **1 of 3** · [#47](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/47)
**Branch**: `pr-1-issue-sweep` · **Base**: `main`
**Successor**: `pr-2-issue-sweep`. This PR's own GitHub URL is recorded here after submit.
**Kind**: bug fix · behaviour-changes — the `Type` from the header
**Workflow**: preset `bugfix` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = reproduction test (`/plan-red` 6c-ter) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: one issue, one repository rule; it shares no file with n2 or n3.

### Owned API surface

- `cc.archive`'s `keep` validation in `cc/private/archive_repo.bzl` (the two fail messages)
- cases `keep_glob` and `keep_unmatched` in `tests/archive_repo_test.sh`

### Green wave

**Wave:** 1 of 1
**Node:** n1 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n2, n3
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → (none)      n2 → (none)      n3 → (none)      — every node needs only main

### Greenable independently?

**yes** — it needs only `main`.

### Trunk-merge safety

**When this PR merges alone:** only `cc.archive` repositories with a wrong `keep` change behaviour (they now fail at fetch); no example uses `keep`, so `bazel build //...` and every example are unaffected.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `main` @ `af5580e`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` | not related — n2 | ➖ **Unchanged** — record untouched; n2's scope |
| `docs/todo/2026-11-29-boardgen-bundled-library-hpp-headers.md` | not related | ➖ **Unchanged** — record untouched; nothing in this change touches it |
| `docs/code-issues/` | empty | ➖ **Nothing to reconcile** — no records exist |
| `docs/deferred-answers/*` (Awaiting review / supervisor) | not related — none touches `archive_repo.bzl` | ➖ **Unchanged** — records untouched |

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/archive_repo.bzl` | validate `keep` before pruning |
| `tests/archive_repo_test.sh` | cases `keep_glob`, `keep_unmatched` |
| `docs/features/toolchains.md` | the two failures (at wrap) |

## Related Feature Documentation

- Issue: [#46](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/46)
- PRD: [PRD-2026-11-29-issue-sweep-n1-keep-validation.md](./PRD-2026-11-29-issue-sweep-n1-keep-validation.md)
- Feature: [Toolchains](../features/toolchains.md) § *File names with glob characters, and pruning an archive (`keep`)*

## Summary

`cc.archive(keep = …)` fails at fetch time when an entry holds a glob character or a prefix matches
nothing in the extracted archive, instead of silently pruning the whole archive.

## Background

Issue #46: `keep = ["usr/lib/**", …]` pruned every subtree; the error surfaced in a downstream Go
link (`unable to find dynamic system library "resolv"`). The issue's doc fix (say "path prefixes")
already holds on `af5580e` (`cc/extensions.bzl:27`).

## Scope

In: the two validations, their tests, the feature-doc paragraph. Out: accepting `dir/**` as a
spelling of `dir` (decided in the interview: fail, no leniency).

## Technical Changes

### State A (Current)

- `_keep_prefixes` (`archive_repo.bzl:83`) normalizes entries as literal paths; `_unwanted_paths`
  deletes everything outside them. `"include/**"` → literal `include/**` → every top-level entry is
  deleted; the repository loads with no files.
- Nothing checks that a prefix matched.

### State B (Target)

- An entry with `*`, `?` or `[` → `fail("cc: archive '<name>': keep entry '<entry>' is a glob; keep takes path prefixes — use '<entry up to the first glob segment, trailing / removed>'")`.
- A normalized prefix with no equal path and no path under it in `_tree_paths` →
  `fail("cc: archive '<name>': keep prefix '<prefix>' matches nothing in the archive")`.
- Both run before any deletion.

### Delta (What's Changing)

#### `cc/private/archive_repo.bzl`
- validation in `_cc_archive_impl` (or `_keep_prefixes`, given the tree paths).

#### `tests/archive_repo_test.sh`
- `cc.archive(name = "fx_glob", keep = ["include/**"], …)` and `cc.archive(name = "fx_unmatched", keep = ["nope"], …)`; querying each repository must fail with the message.

## Verification

**Method:** V1-fail→pass (reproduction)
**Command:** `tests/archive_repo_test.sh` (CI `ci.yml` root job)
**Before:** red commit (recorded 2026-11-29: `FAIL keep_glob: expected a failure, but the repository loads`, `FAIL keep_unmatched: expected a failure, but the repository loads`; `names`, `keep` ok): `keep_glob` FAIL — the query succeeds and the repository has no files (the defect); `keep_unmatched` FAIL — the query succeeds.
**After:** all four cases `ok`.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/archive_repo_test.sh`, `tests/extension_errors_test.sh`, `bazel test //...`. A `cc/` change: the one example closest to the path is none (no example uses `keep`); CI runs every example.

## Acceptance Tests

- **sh**: `tests/archive_repo_test.sh` case `keep_glob` — querying `@cc_archive_fx_glob_any//:all_files` fails with `keep entry 'include/**' is a glob` and `use 'include'`
- **sh**: `tests/archive_repo_test.sh` case `keep_unmatched` — fails with `keep prefix 'nope' matches nothing in the archive`
- **existing**: cases `names` and `keep` stay `ok`

## Technical Debt & Production Readiness

- none

## Decisions & Trade-offs

- **Fail, not warn** (interview, 2026-11-29): a warning still leaves the far-away link error; `AGENTS.md` forbids fallbacks.
- **No `dir/**` sugar** (interview): one spelling for one thing.
- **Validated in the repository rule**, not the extension: only the extracted tree can say whether a prefix matched.

## Validation Results

### Change Validation (/validate-changes)

**Last Run**: 2026-11-29
**Status**: ✅ Passed

**Summary**:
- Files changed: 5 (all this PR's own: `cc/private/archive_repo.bzl`, `tests/archive_repo_test.sh`, 3 in `docs/1-WIP/`)
- Test impact: `tests/archive_repo_test.sh` (4 cases ok incl. the two new ones), `tests/extension_errors_test.sh` (6 fixtures), `bazel test //...` (15 pass), `bazel build //...` ok
- Risk assessment: Low

**Critical Issues**: none

**Recommendations**: none

## Refactoring Needed

### From /validate-changes
- none — the two incidental whitespace fixes in `archive_repo.bzl` (blank line, final newline) were applied during Green

### Completed refactorings
- none needed

## References

- Issue #46; PR #42 (introduced `keep`)
