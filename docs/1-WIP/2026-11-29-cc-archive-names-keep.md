# Changeset: cc.archive loads archives whose file names hold glob characters, and keep= prunes an archive to the subtrees a target needs

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — cc/private/archive_repo.bzl (unnameable files, a new attribute), cc/extensions.bzl, a new end-to-end test script and its CI step
**Issue**: #36

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-red` Plan — PRD, changeset, initial discovery · commit 1
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes on origin/main
- [wf 2] ✅ 2026-11-29 `/plan-red` Red — acceptance and failing tests, committed · commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · this commit
  - [x] Milestone 1: problem-named files removed after extraction; names case green
  - [x] Milestone 2: `keep` attribute and pruning; keep case green; CI step added (the `Archive repository tests` step came with the red commit)
  - [x] Acceptance: names case (`tests/archive_repo_test.sh`)
  - [x] Acceptance: keep case (`tests/archive_repo_test.sh`)
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — `cc.archive(keep = …)` and how unnameable files are handled
  - [ ] `docs/changesets/2026-11-29-cc-archive-names-keep.md` — write the history entry
  - [ ] `docs/todo/` — record the macOS-host sysroot recipe (out of scope)

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-cc-archive-names-keep-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Branch

**Branch**: `fix/cc-archive-glob-escape-keep` · **Base**: `main` — an independent PR (the developer, 2026-11-29: "it can be off-master if no deps on the open PRs"). It depends on no open PR (#31–#33) and on neither of the two sibling issue PRs; it merges alone in any order.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `origin/main`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/*`, `docs/code-issues/*` | not related | ➖ **Unchanged** — nothing to reconcile |
| #bzlmod n11 (merged): empty directories are kept alive in archive repos | related — `keep` must keep that behaviour inside the kept subtrees; documented | ✅ **Resolved** — pruning and the unnameable-file removal run before the empty-directory scan, so placeholders land only in kept subtrees (`cc/private/archive_repo.bzl`, the `_cc_archive_impl` pruning comment) |

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/archive_repo.bzl` | files Bazel cannot glob safely are removed from the extracted tree instead of turned into `exclude` patterns; `keep` prunes the tree after extraction |
| `cc/extensions.bzl` | `cc.archive(keep = [...])` |
| `tests/archive_repo_test.sh` (new) | end-to-end: a generated tarball with `[.1`, `w**:v`, `s*:t` and a `keep` case, loaded by a scratch workspace |
| `.github/workflows/ci.yml` | the `extension errors` job also runs `tests/archive_repo_test.sh` |

## Related Feature Documentation

- [Toolchains](../features/toolchains.md) — `cc.archive`
- PRD: [PRD-2026-11-29-cc-archive-names-keep.md](./PRD-2026-11-29-cc-archive-names-keep.md)

## Summary

`cc.archive` loads archives whose file names contain glob characters (a macOS SDK ships `usr/share/man/man1/[.1`), and gains `keep = [...]`: archive-relative path prefixes to keep, so a multi-GB sysroot is pruned to the subtrees a target needs.

## Background

Issue #36, from using a macOS SDK as the zig `aarch64-macos` sysroot: (1) the archive repository turns the names of unnameable files into `glob()` exclude patterns verbatim, and a name with glob characters breaks loading; (2) there is no way to keep only the needed subtrees of a multi-GB SDK. The reporter carries a local patch in woodstalk and offered to upstream it.

## Scope

In: safe handling of file names with glob characters, `keep`, the end-to-end test and its CI step. Out: a documented macOS-host sysroot recipe (`-F/System/Library/Frameworks -L/usr/lib` inside the sysroot) — recorded as a todo; #22's `sysroot_dir` may cover part of it.

## Technical Changes

### State A (Current)

- `_bad_target_paths` (`cc/private/archive_repo.bzl`) finds files whose names hold `"`, `:` or `\\` and `_glob_expr` writes each name verbatim into every `glob(…, exclude = [...])` of the generated BUILD.
- Probed with Bazel 9.3.3 (2026-11-29): a `[` in an exclude is matched literally (no error, `[.1` loads); `*` and `?` act as wildcards; `**` inside a segment is a loading error (`recursive wildcard must be its own segment`). Bazel globs have no escape syntax.
- `cc.archive` has no way to prune.

### State B (Target)

- Files whose paths hold a character no target name or glob exclude pattern can carry (`"`, `:`, `\`, and the wildcards `*`, `?`) are deleted from the extracted repository before the BUILD file is written, so no exclude pattern ever carries a name; nothing compilation reads is lost (such files are man pages, systemd units, and the like). `[` and `]` are matched literally by Bazel globs (probed 9.3.3), so a file like `man/[.1` stays a file of the repository.
- `cc.archive(keep = ["usr/include", "System/Library/Frameworks/CoreFoundation.framework"])` keeps only those archive-relative subtrees (after `strip_prefix`); empty (the default) keeps the whole archive. Empty directories inside kept subtrees stay alive as before.

### Delta (What's Changing)

#### `cc/private/archive_repo.bzl`
- Remove problem-named files after extraction; prune to `keep`.

#### `cc/extensions.bzl`
- `keep` attribute, passed to the archive repository.

#### `tests/archive_repo_test.sh`, `ci.yml`
- End-to-end test, run by CI's `extension errors` job.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/archive_repo_test.sh`
**Before:** red commit: the `names` case fails loading the archive (`recursive wildcard must be its own segment` from the file `w**:v`); the `keep` case fails because `cc.archive` has no `keep` attribute.
**After:** both cases pass: the archive loads with `[.1` present and the problem files absent; the kept repository holds only the kept subtree.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain — scoped; the full suite runs in CI on the ready PR): `tests/archive_repo_test.sh` and `tests/extension_errors_test.sh` (cc/ extension change), plus one example that exercises a sysroot archive end to end: clang (Debian sysroot, many files) — scoped; the full suite runs in CI.

## Acceptance Tests

- **script**: `tests/archive_repo_test.sh` names case — an archive holding `man/[.1`, `man/w**:v`, `man/s*:t` and `include/ok.h` loads; `include/ok.h` and `man/[.1` are files of the repository; `w**:v` and `s*:t` are not
- **script**: `tests/archive_repo_test.sh` keep case — `cc.archive(keep = ["include"])` gives a repository with `include/ok.h` and no `man/` files

## Technical Debt & Production Readiness

- A macOS-host sysroot recipe stays undocumented (out of scope; recorded as a todo at wrap).

## Decisions & Trade-offs

- **Remove, not escape.** The issue asks to escape `[`, `]`, `*`, `?` in exclude patterns, but Bazel globs have no escape syntax (probed with 9.3.3: `[` is already literal, `*`/`?` are wildcards, `**` in a segment errors). Deleting such files from the extracted tree removes the patterns entirely; the deleted files are ones Bazel could never name as targets or ones compilation does not read. Decided without review — the developer sees it here and in the PR body.
- **`keep` takes path prefixes, not globs**, matched against archive-relative paths after `strip_prefix`; pruning deletes everything else before the BUILD file is generated, so the repository's size on disk shrinks too.
- The reporter offered woodstalk's `patches/bazel-cc-hermetic-glob-escape.patch`; this PR is implemented independently (the patch was not fetched).

## References

- Issue: #36
- `cc/private/archive_repo.bzl` `_FIND_BAD_NAME_ARGS`, `_bad_target_paths`, `_glob_expr`
