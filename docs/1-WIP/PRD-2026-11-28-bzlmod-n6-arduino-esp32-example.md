# Arduino ESP32 example - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: Arduino ESP32 recipe

## Summary

An Arduino ESP32 sketch builds and links hermetically.

## Background

The old repo downloaded the ESP32 toolchain and core but never registered them; `hello_esp32.cc` was missing.

## Proposed Changes

### What's Changing

- New `examples/arduino_esp32`.

### What's Staying the Same

- The `cc` API.

## Impact Analysis

### Technical Impact

- Example workspace only.

### User Impact

- Consumers have a working ESP32 recipe.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n6-arduino-esp32-example.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A sketch links into an Xtensa ELF ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: Arduino ESP32 recipe

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n6-arduino-esp32-example.md](./2026-11-28-bzlmod-n6-arduino-esp32-example.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
