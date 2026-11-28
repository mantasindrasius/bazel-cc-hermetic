# Cortex-M firmware with STM32CubeF4 - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: Cortex-M targets, emulator tests

## Summary

A consumer can build STM32 firmware with a hermetic arm-none-eabi gcc and test it by running it in QEMU and Renode.

## Background

The developer asked for nRF52 and STM32 examples, Arduino and native (2026-11-28). The repo has ESP32 (Xtensa) firmware but no ARM microcontroller, and no firmware is executed anywhere — only header and symbol checks.

## Proposed Changes

### What's Changing

- A Cortex-M example with vendor CMSIS/LL archives
- Emulator-run tests

### What's Staying the Same

- The `cc` extension API (no change)

## Impact Analysis

### Technical Impact

New archives only.

### User Impact

A new example to copy.

## Implementation Plan

1. Pass 2 of `#cortexm` writes the failing acceptance tests listed in the changeset `2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] The firmware prints its line in QEMU and Renode in CI

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: Cortex-M targets, emulator tests

### Related Documentation

- Changeset: [2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md](./2026-11-28-cortexm-n1-arm-gcc-stm32-cube.md)
