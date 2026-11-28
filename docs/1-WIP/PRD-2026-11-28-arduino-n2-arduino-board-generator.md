# Arduino board generator - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - new: board_gen, arduino_library

## Summary

Generate an Arduino core's BUILD file and target flags from boards.txt/platform.txt with `bazel run`.

## Background

Issue #13 requirement 1–2 and 5; woodstalk's generators take boards from `variants/` folder names and always the first menu option — both fixed here.

## Proposed Changes

### What's Changing

- New `@bazel_cc_hermetic//arduino:board_gen`, `arduino_library`.
- New bazel_deps: rules_go, gazelle.

### What's Staying the Same

- The `cc` extension API.

## Impact Analysis

### Technical Impact

- Go tool, go_deps.

### User Impact

- Consumers run the tool once per core/board and check in the output.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n2-arduino-board-generator.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] Any boards.txt board with any menu option generates a working core BUILD ([Arduino](../features/arduino.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - new: board_gen, arduino_library

### Related Documentation

- Changeset: [2026-11-28-arduino-n2-arduino-board-generator.md](./2026-11-28-arduino-n2-arduino-board-generator.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
