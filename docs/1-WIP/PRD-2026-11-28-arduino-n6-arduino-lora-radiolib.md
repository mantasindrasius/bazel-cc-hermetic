# LoRa example with RadioLib - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: external libraries

## Summary

An external Arduino library (RadioLib, LoRa) is pinned once and used by an ESP32 sketch and by a host test in one workspace.

## Background

The developer asked (2026-11-28, during the #arduino run): "for Arduino, let's also add examples of i.e. how to use an external dependency. For instance, RadioLib for LoRa". Earlier they asked for one library used by the main toolchain and by Arduino in a single workspace, with a test that runs it. n4 covers a small library (PubSubClient) on ESP32 only; nothing shows a library that is also built and executed for the host.

## Proposed Changes

### What's Changing

- New example `examples/arduino_lora`.

### What's Staying the Same

- Rule APIs.

## Impact Analysis

### Technical Impact

- Example only; a new pinned archive (RadioLib 8.0.0).

### User Impact

- A copyable recipe for third-party Arduino libraries, including testing their code on the host.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n6-arduino-lora-radiolib.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] The SX1276 sketch builds into a flashable `.bin` ([Arduino](../features/arduino.md))
- [ ] The same RadioLib archive is built and run on the host by `//:radiolib_host_test`

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: external libraries

### Related Documentation

- Changeset: [2026-11-28-arduino-n6-arduino-lora-radiolib.md](./2026-11-28-arduino-n6-arduino-lora-radiolib.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
