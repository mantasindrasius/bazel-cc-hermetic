# cc.archive rejects a keep entry that is a glob or matches nothing - PRD

**Date**: 2026-11-29
**PRD Type**: Bug fix (user-visible)

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - change: `cc.archive(keep = …)` validation

## Summary

`cc.archive(keep = [...])` takes archive-relative path prefixes. Today an entry such as
`"usr/lib/**"` is read as a literal path, matches nothing, and the whole archive is pruned without a
word; the failure surfaces far away (a link that cannot find `libresolv`). After this change the
archive repository fails at fetch time, naming the entry and the plain prefix to use, and it also
fails when a prefix matches nothing in the extracted archive.

## Background

Issue #46 (observed on `af5580e`). The attribute docs already say "path prefixes"; the defect is the
silent prune.

## Proposed Changes

### What's Changing

- A `keep` entry that holds `*`, `?` or `[` fails: `cc: archive '<name>': keep entry 'usr/lib/**' is a glob; keep takes path prefixes — use 'usr/lib'`.
- A `keep` prefix that matches no path of the extracted archive (after `strip_prefix`) fails: `cc: archive '<name>': keep prefix 'usr/lub' matches nothing in the archive`.

### What's Staying the Same

- Valid `keep` prefixes prune exactly as before; an empty `keep` keeps the whole archive.

## Impact Analysis

### Technical Impact

`cc/private/archive_repo.bzl` only.

### User Impact

A `keep` mistake fails at fetch time with the entry named, instead of a far-away link error. A
`MODULE.bazel` that today carries a wrong entry stops building — that build was already broken.

## Implementation Plan

1. Pass 2 of `#issue-sweep` writes the reproduction cases in `tests/archive_repo_test.sh`.
2. `/green #glm` fixes until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `keep = ["include/**"]` fails, naming the entry and suggesting `include`
- [ ] `keep = ["nope"]` fails with "matches nothing"
- [ ] `keep = ["include"]` still keeps `include/ok.h` and no `man/` files

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - change: `keep` validation

### Related Documentation

- Changeset: [2026-11-29-issue-sweep-n1-keep-validation.md](./2026-11-29-issue-sweep-n1-keep-validation.md)
- Issue: https://github.com/mantasindrasius/bazel-cc-hermetic/issues/46
