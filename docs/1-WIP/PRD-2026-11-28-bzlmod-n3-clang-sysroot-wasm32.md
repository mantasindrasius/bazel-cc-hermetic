# clang family and sysroots - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: clang family, sysroot attribute behaviour

## Summary

clang (official LLVM releases) becomes a supported family, and targets can build against a sysroot archive.

## Background

The old repo had an LLVM archive only for macOS arm64, so wasm never built on Linux. clang is the most common hermetic compiler; one compiler with two targets proves the compiler/target split.

## Proposed Changes

### What's Changing

- New family `clang`.
- `cc.target(sysroot = ...)` now changes compilation and linking.
- New `examples/clang`.

### What's Staying the Same

- The extension API shape (no new attributes).

## Impact Analysis

### Technical Impact

- Family table and args generation in `cc/private/`.

### User Impact

- Consumers can use `family = "clang"` and `sysroot`.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] clang builds a linux binary against a sysroot and a wasm32 module ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: clang family, sysroot attribute behaviour

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md](./2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
