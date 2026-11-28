# ESP8266 example - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: ESP8266 recipe

## Summary

A WiFi + PubSubClient sketch on esp8266 3.0.2 builds into a flashable image.

## Background

Issue #13 requirement 3 and acceptance (woodstalk's mqtt_touch_relay).

## Proposed Changes

### What's Changing

- New example; prelink support in board_gen.

### What's Staying the Same

- APIs.

## Impact Analysis

### Technical Impact

- Example and generator.

### User Impact

- A working ESP8266 recipe.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n5-arduino-esp8266.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A flashable `.bin` with no hand-written core BUILD ([Arduino](../features/arduino.md))

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: ESP8266 recipe

### Related Documentation

- Changeset: [2026-11-28-arduino-n5-arduino-esp8266.md](./2026-11-28-arduino-n5-arduino-esp8266.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
