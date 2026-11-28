# WASI example - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: WASI with wasi-sdk

## Summary

WASI modules build with wasi-sdk through the clang family and run in tests.

## Background

Running the module is a stronger proof than checking magic bytes; wasi-sdk is the reference WASI toolchain.

## Proposed Changes

### What's Changing

- New `examples/wasi`.

### What's Staying the Same

- The `cc` API.

## Impact Analysis

### Technical Impact

- Example workspace only.

### User Impact

- Consumers have a working WASI recipe.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n5-wasi-example.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] WASI C and C++ modules build and run ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: WASI with wasi-sdk

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n5-wasi-example.md](./2026-11-28-bzlmod-n5-wasi-example.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
