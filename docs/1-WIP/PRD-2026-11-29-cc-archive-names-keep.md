# cc.archive loads archives whose file names hold glob characters, and keep= prunes an archive to the subtrees a target needs - PRD

**Date**: 2026-11-29
**PRD Type**: Enhancement
**Issue**: #36

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - change: `cc.archive` file-name handling; add: `keep`

## Summary

`cc.archive` loads archives whose file names contain glob characters (a macOS SDK ships `usr/share/man/man1/[.1`), and gains `keep = [...]`: archive-relative path prefixes to keep, so a multi-GB sysroot is pruned to the subtrees a target needs.

## Background

Issue #36, from using a macOS SDK as the zig `aarch64-macos` sysroot: (1) the archive repository turns the names of unnameable files into `glob()` exclude patterns verbatim, and a name with glob characters breaks loading; (2) there is no way to keep only the needed subtrees of a multi-GB SDK. The reporter carries a local patch in woodstalk and offered to upstream it.

## Proposed Changes

### What's Changing

- Archives whose file names contain glob characters load
- `cc.archive(keep = [...])` prunes an archive to the listed subtrees

### What's Staying the Same

- Archives without such names and without `keep` produce the same repository as before

## Impact Analysis

### Technical Impact

Archive repository rule and the extension's `archive` tag.

### User Impact

Large SDK sysroots (macOS) load and can be pruned to what a target needs.

## Implementation Plan

1. The red commit adds the failing acceptance tests listed in [the changeset](./2026-11-29-cc-archive-names-keep.md).
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `tests/archive_repo_test.sh` names case — an archive holding `man/[.1`, `man/w**:v`, `man/s*:t` and `include/ok.h` loads; `include/ok.h` and `man/[.1` are files of the repository; `w**:v` and `s*:t` are not
- [ ] `tests/archive_repo_test.sh` keep case — `cc.archive(keep = ["include"])` gives a repository with `include/ok.h` and no `man/` files

## References

- Changeset: [2026-11-29-cc-archive-names-keep.md](./2026-11-29-cc-archive-names-keep.md)
- Issue: #36
