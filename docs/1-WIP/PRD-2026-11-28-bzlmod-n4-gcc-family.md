# gcc family - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: gcc family, `tool_prefix`

## Summary

Prefixed gcc distributions become a supported family.

## Background

Many embedded and Linux toolchains are prefixed gcc distributions; bootlin is a pinned, self-contained one and the rules_cc example uses it.

## Proposed Changes

### What's Changing

- New family `gcc`.
- New `cc.target(tool_prefix = ...)`.
- New `examples/gcc`.

### What's Staying the Same

- Other families and attributes.

## Impact Analysis

### Technical Impact

- Family table, extension attribute.

### User Impact

- Consumers can declare gcc toolchains.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n4-gcc-family.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A bootlin gcc builds and runs host tests hermetically ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: gcc family, `tool_prefix`

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n4-gcc-family.md](./2026-11-28-bzlmod-n4-gcc-family.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
