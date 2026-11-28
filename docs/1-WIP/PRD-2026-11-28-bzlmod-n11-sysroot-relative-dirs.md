# Sysroot-relative directories - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: `sysroot_include_dirs`, `sysroot_lib_dirs`; empty directories in archives

## Summary

A target names include and library directories inside its sysroot archive, and empty archive directories survive in sandboxes.

## Background

The developer answered the `#bzlmod` open-records gate on 2026-11-28: continue all three open todo records ("let's fix those issues even if something is being retired"). This node closes `docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md`: `include_dirs`/`lib_dirs` resolve only against the compiler archive, and the archive's `glob(["**"])` drops empty directories, so the wasi-sysroot's empty `include/c++/v1` vanishes in the sandbox.

## Proposed Changes

### What's Changing

- Two `cc.target` attributes.
- Archive repos keep empty directories.
- `examples/wasi` uses its own sysroot's headers.

### What's Staying the Same

- `include_dirs` / `lib_dirs` meaning.
- Every other example.

## Impact Analysis

### Technical Impact

`cc/extensions.bzl`, `cc/private/hub_repo.bzl`, `cc/private/archive_repo.bzl`.

### User Impact

Consumers with a sysroot in a non-default layout can name its directories; WASI C++ builds no longer depend on the compiler archive's copy of the headers.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n11-sysroot-relative-dirs.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `examples/wasi` passes with `sysroot_include_dirs`
- [ ] `//:sysroot_empty_anchor_test` passes
- [ ] the misuse error names the target

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: `sysroot_include_dirs`, `sysroot_lib_dirs`; empty directories in archives

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n11-sysroot-relative-dirs.md](./2026-11-28-bzlmod-n11-sysroot-relative-dirs.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
