# ESP32 2.x example - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: ESP32 2.x recipe

## Summary

A WiFi + PubSubClient sketch on arduino-esp32 2.0.14 builds into a flashable image.

## Background

Issue #13 requirement 2 and acceptance (woodstalk's birdhouse_camera is on 2.0.14).

## Proposed Changes

### What's Changing

- New example.

### What's Staying the Same

- APIs.

## Impact Analysis

### Technical Impact

- Example only.

### User Impact

- A working 2.x recipe.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n4-arduino-esp32-2x.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A flashable `.bin` with no hand-written core BUILD ([Arduino](../features/arduino.md))

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: ESP32 2.x recipe

### Related Documentation

- Changeset: [2026-11-28-arduino-n4-arduino-esp32-2x.md](./2026-11-28-arduino-n4-arduino-esp32-2x.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
