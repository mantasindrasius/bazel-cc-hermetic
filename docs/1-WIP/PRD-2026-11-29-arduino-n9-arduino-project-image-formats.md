# arduino_project builds non-ESP boards: an image-format choice (ESP image, plain .bin/.hex, none) - PRD

**Date**: 2026-11-29
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - change: `arduino_project` image formats

## Summary

`arduino_project` gains `image_format`: `esp` (today's esptool image, the default), `bin` / `hex` (objcopy from the target's own toolchain), or `none` (no image targets). STM32duino and Adafruit nRF52 use the macro instead of a hand-written expansion.

## Background

n7 (STM32duino) and n8 (Adafruit nRF52) expanded `arduino_project` by hand, because its `arduino_firmware` builds only ESP images (`docs/todo/2026-11-28-arduino-project-esp-image-only.md`). The developer chose to close it (gate, 2026-11-29).

## Proposed Changes

### What's Changing

- `arduino_project(..., image_format = "esp" | "bin" | "hex" | "none")` in `arduino/firmware.bzl` (default `"esp"`, today's behaviour)

### What's Staying the Same

- Existing callers and families behave as before

## Impact Analysis

### Technical Impact

One rule/macro change

### User Impact

Non-ESP boards use the macro

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-29-arduino-n9-arduino-project-image-formats.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `examples/arduino_stm32` `//:sketch_bin_test` — `sketch.bin` exists, is non-empty, and its first 4 bytes equal the ELF's initial stack pointer (the vector table at 0x08000000)
- [ ] `examples/arduino_nrf52` `//:sketch_hex_test` — `sketch.hex` is Intel HEX whose first data record addresses the application start (0x00027000)
- [ ] the ESP examples' tests pass unchanged

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - change: `arduino_project` image formats

### Related Documentation

- Changeset: [2026-11-29-arduino-n9-arduino-project-image-formats.md](./2026-11-29-arduino-n9-arduino-project-image-formats.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
