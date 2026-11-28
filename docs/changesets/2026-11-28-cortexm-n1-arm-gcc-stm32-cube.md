# The stm32_cube example — the first Cortex-M toolchain and firmware executed in emulators

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/stm32_cube/`, `tests/checks/elf_cortexm_vectors.sh`, `docs/features/toolchains.md`

Added a Cortex-M toolchain and the first example whose firmware is
*executed*, not only inspected (node n1 of the `#cortexm` stack,
PR [#24](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/24)):
`examples/stm32_cube` builds an STM32F411 firmware with the xPack
arm-none-eabi gcc 15.2.1 — a `gcc`-family `cc.compiler` with
`tool_prefix = "arm-none-eabi-"`, archives for linux x86_64, macOS arm64
and macOS x86_64, each pinned by `sha256`, and
`env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` against the
relocated gcc 15's absolute prefix resolution (the settled answer of
`docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md`).
The target is not `freestanding` — that renders `-nostdlib`, and the
startup needs gcc's crti/crtn plus the archive's own newlib-nano
(`--specs=nano.specs --specs=nosys.specs`); nothing comes from the host.

The firmware (`src/main.c`, its own `stm32f411xe.ld`) stays on the reset
HSI 16 MHz clock — QEMU's STM32F405 machine has no RCC model, so a
configured clock tree would not survive the emulator run — and prints
`stm32_cube: hello from STM32F411 (CMSIS + LL)` on USART1 (PA9, AF7,
115200 8N1) from ST's `cmsis_device_f4` 2.6.11 and
`stm32f4xx_hal_driver` 1.8.6 LL drivers with CMSIS 6.3.0 Core.

Five tests, in both `fastbuild` and `-c opt`: the ELF is ARM (e_machine
40, the new shared check `tests/checks/elf_cortexm_vectors.sh` —
vector table at `0x08000000`, initial SP `0x20020000`, Thumb reset
vector — and `tests/elf_symbols.sh` for `main`, `Reset_Handler`,
`SystemInit`, `LL_USART_Init`); and two UART tests boot it in emulators
pinned as hermetic test-tool archives selected by a `config_setting` on
the host's constraints, never a host install — xPack QEMU arm 9.2.4
(`netduinoplus2`; QEMU has no F411 model, F405 shares USART1 at
`0x40011000`) on every host, Renode 1.17.0 portable (`stm32f412`) on
Linux hosts only, skipped as incompatible on macOS.

One shared check script: `tests/checks/elf_cortexm_vectors.sh` asserts a
Cortex-M ELF's vector-table placement, initial SP and Thumb reset vector,
readable by later Cortex-M examples.

**Verification:** V1-fail→pass — `BAZEL_STARTUP_OPTS=--nohome_rc
tests/run_examples.sh stm32_cube` red at the red commit (stub `main`
printed nothing: both UART tests and `firmware_symbols_test` failed, the
ELF tests were characterization of the linker script), green after
`/green` — 5/5 tests in both modes on linux x86_64, and root
`bazel --nohome_rc build //...` green. The macOS part is the PR's
`example (stm32_cube, macos-*)` checks; Renode is skipped there.
