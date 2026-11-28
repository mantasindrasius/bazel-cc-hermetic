# The STM32 example — Cortex-M firmware with the xPack arm-none-eabi gcc, run in QEMU and Renode

**Date:** 2026-11-28
**Feature:** Toolchains

A consumer can build STM32 firmware with a hermetic arm-none-eabi gcc and
test it by running it: `examples/stm32_cube` builds an STM32F411 firmware
from ST's CMSIS device files and LL drivers with the xPack arm-none-eabi
gcc 15.2.1 (declared per host, pinned by `sha256`), and its tests boot the
ELF in emulators pinned as hermetic test-tool archives — xPack QEMU
(`netduinoplus2`) on every host and Renode (`stm32f412`, Linux hosts only)
— and pass when the firmware's line appears on USART1. The firmware stays
on the reset HSI clock, because QEMU's STM32F405 machine has no RCC model.

Node n1 of the `#cortexm` stack
([PR #24](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/24));
the nRF52 native and Zephyr nodes build on it.
