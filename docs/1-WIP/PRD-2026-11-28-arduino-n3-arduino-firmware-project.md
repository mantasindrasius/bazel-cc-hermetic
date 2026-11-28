# Arduino firmware and project - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: arduino_firmware, arduino_project, upload, OTA

## Summary

One thin `arduino_project` target produces a flashable image and runnable upload/OTA targets.

## Background

Issue #13 requirement 4 and the developer's thin-wrapper direction.

## Proposed Changes

### What's Changing

- New rules and macro.

### What's Staying the Same

- `cc_*` rules stay the building blocks.

## Impact Analysis

### Technical Impact

- esptool archives, Go OTA client.

### User Impact

- `bazel run :x_upload -- --port …`.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n3-arduino-firmware-project.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A sketch builds into a flashable `.bin` ([Arduino](../features/arduino.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: arduino_firmware, arduino_project, upload, OTA

### Related Documentation

- Changeset: [2026-11-28-arduino-n3-arduino-firmware-project.md](./2026-11-28-arduino-n3-arduino-firmware-project.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
