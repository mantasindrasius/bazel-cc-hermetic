# Multi-toolchain wrappers - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: pick a toolchain by target name

## Summary

Users mix toolchains in one repo and choose one per binary by `cc.target` name.

## Background

Issue #13 and the developer's direction: one repo mixes gcc, zig and Arduino builds; where built-in rules cannot pick a toolchain, wrapper rules name it. Today two toolchains for the same cpu/os are told apart only by example-local constraints (#bzlmod n10).

## Proposed Changes

### What's Changing

- New: `@cc_toolchains//:<target>` platforms, `@bazel_cc_hermetic//cc:toolchain` flag, `cc_target_binary`, `cc_target_test`.

### What's Staying the Same

- Default toolchain resolution when the flag is unset.

## Impact Analysis

### Technical Impact

- Hub generator and `cc/defs.bzl`.

### User Impact

- Additive; no migration.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n1-multi-toolchain-wrappers.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] One BUILD file builds with three named toolchains ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: pick a toolchain by target name

### Related Documentation

- Changeset: [2026-11-28-arduino-n1-multi-toolchain-wrappers.md](./2026-11-28-arduino-n1-multi-toolchain-wrappers.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
