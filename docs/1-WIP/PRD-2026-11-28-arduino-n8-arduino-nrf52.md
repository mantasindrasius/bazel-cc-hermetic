# Adafruit nRF52 1.7.0 on the Feather nRF52840 - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: Adafruit nRF52

## Summary

Generate the Adafruit nRF52 1.7.0 core for the Feather nRF52840 Express with `board_gen`, build a sketch that prints on `Serial1` (UARTE0), and run it in Renode (`nrf52840`) with the core's SoftDevice image loaded first.

## Background

The developer asked for nRF52 Arduino examples (2026-11-28).

## Proposed Changes

### What's Changing

- `examples/arduino_nrf52/**` — MODULE (Adafruit_nRF52_Arduino 1.7.0 + its submodules Adafruit_TinyUSB_Arduino and Adafruit_nRFCrypto at the 1.7.0 commits, CMSIS 6.3.0, xPack gcc ×3 hosts, Renode ×2), the generated `core.BUILD` + up-to-date test, `src/main.cpp`, ELF and Renode tests

### What's Staying the Same

- The `cc` and `arduino` rule APIs

## Impact Analysis

### Technical Impact

New archives; generator changes if needed.

### User Impact

A new example to copy.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n8-arduino-nrf52.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `//:generated_core_up_to_date_test`
- [ ] `//:sketch_elf_machine_test` (40), `//:sketch_vectors_test` (0x00027000)
- [ ] `//:sketch_elf_test` — `_Z5setupv`, `_Z4loopv`
- [ ] `//:sketch_renode_uart_test` (Linux) — Renode prints the line on `uart0` (SoftDevice hex loaded first)

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: Adafruit nRF52

### Related Documentation

- Changeset: [2026-11-28-arduino-n8-arduino-nrf52.md](./2026-11-28-arduino-n8-arduino-nrf52.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
