# The nRF52 example — nRF52840 firmware with nrfx and the Nordic MDK, run in Renode

**Date:** 2026-11-28
**Feature:** Toolchains

A consumer can build Nordic nRF52 firmware with a hermetic arm-none-eabi
gcc and test it by running it: `examples/nrf52_nrfx` builds an nRF52840
firmware from Nordic's nrfx v4.7.1 drivers and their MDK (the GCC
startup, the system file and the linker scripts, spliced with
`nrf_common.ld` by a genrule) with the same xPack arm-none-eabi gcc
15.2.1 as the STM32 example, and its tests boot the ELF in Renode
(`nrf52840`, Linux hosts only — QEMU has no nRF52 machine model) and
pass when the firmware's line appears on `uart0`. nrfx 4 leaves its
integration headers to the application (`nrfx_config.h`, `nrfx_glue.h`,
`nrfx_log.h` under `src/`), its drivers return errno-style ints, and
the printed line lives in Data RAM because UARTE is an EasyDMA
peripheral.

Node n2 of the `#cortexm` stack
([PR #25](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/25));
the Zephyr node builds on it.
