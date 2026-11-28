# STM32duino 3.1.0 on the Nucleo-F411RE - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - add: STM32duino

## Summary

Generate the STM32duino 3.1.0 core for the Nucleo-F411RE (`Nucleo_64`, menu `pnum=NUCLEO_F411RE`) with `board_gen`, build a sketch that prints on `Serial` (USART2), and run it in QEMU (`netduinoplus2`) and Renode (`stm32f412`).

## Background

The developer asked for STM32 Arduino examples (2026-11-28) on the same F411 as the native `#cortexm` n1.

## Proposed Changes

### What's Changing

- `examples/arduino_stm32/**` — MODULE (STM32duino 3.1.0, CMSIS 6.3.0, CMSIS-DSP 1.17.0, CMSIS-NN 7.0.0, xPack gcc 15.2.1 ×3 hosts, xPack QEMU 9.2.4 ×3, Renode 1.17.0 ×2), the generated `core.BUILD` + up-to-date test, `src/main.cpp` sketch, ELF and UART tests

### What's Staying the Same

- The `cc` and `arduino` rule APIs

## Impact Analysis

### Technical Impact

New archives; generator changes if needed.

### User Impact

A new example to copy.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-arduino-n7-arduino-stm32duino.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `//:generated_core_up_to_date_test` — board_gen reproduces `core.BUILD`
- [ ] `//:sketch_elf_machine_test` (40), `//:sketch_vectors_test` (0x08000000)
- [ ] `//:sketch_elf_test` — `_Z5setupv`, `_Z4loopv`, `main`, `Reset_Handler`
- [ ] `//:sketch_renode_uart_test` (Linux) — Renode `stm32f412` prints the line on `usart2`
- [ ] `//:sketch_qemu_uart_test` — QEMU `netduinoplus2` prints the line (serial index 1 = USART2)

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - add: STM32duino

### Related Documentation

- Changeset: [2026-11-28-arduino-n7-arduino-stm32duino.md](./2026-11-28-arduino-n7-arduino-stm32duino.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
