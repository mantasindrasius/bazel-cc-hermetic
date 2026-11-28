# macOS hosts - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: supported hosts

## Summary

The examples build on macOS arm64 hosts.

## Background

Host selection by exec constraints (not `rctx.os`) is a design anti-goal fix; only a real second host proves it.

## Proposed Changes

### What's Changing

- macOS archives in three examples; macOS CI.

### What's Staying the Same

- The `cc` API.

## Impact Analysis

### Technical Impact

- Examples and CI only.

### User Impact

- macOS developers can use the module.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n7-macos-hosts.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] macOS CI green ([Toolchains](../features/toolchains.md))

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: supported hosts

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n7-macos-hosts.md](./2026-11-28-bzlmod-n7-macos-hosts.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
