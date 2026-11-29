# The STM32duino example — `examples/arduino_stm32`

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

Added `examples/arduino_stm32`, which proves the Arduino generator on a
non-ESP platform (PR
[#28](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/28), node n7
of the `#arduino` stack): `board_gen` now covers the recipe-driven core
family — a core that defines no `compiler.cpreprocessor.flags` and no
`compiler.c.elf.libs` (STM32duino 3.1.0) carries its defines and include
directories in the compile recipe's flags section, its linker scripts as
`-Wl,--default-script`/`-Wl,--script` and its libraries as `-l` entries in
`recipe.c.combine.pattern`. The new `--arch` argument passes the platform's
architecture when it is not the mcu upper-cased (STM32duino: cortex-m4
boards, architecture `stm32`), and the new repeatable `--tool` argument maps
an include directory under `{runtime.tools.<name>.path}` (the CMSIS packs,
the core's `cores/arduino/api` submodule) to the BUILD label that provides
it. A recipe-driven core's macro values keep their quotes and are re-escaped
for Bazel; the ESP cores' tokenizing and every ESP golden are unchanged.

The example vendors STM32duino 3.1.0 for the Nucleo-F411RE (the board part
number is the core's `pnum` menu) with the xPack ARM gcc 15.2.1, and runs the
sketch on USART2 in QEMU (`netduinoplus2`) and in Renode (`stm32f412`). The
sketch's ELF defines `setup`/`loop` with C linkage — the ArduinoCore-API the
core vendors declares them inside `extern "C"` — and the QEMU test's binary
alone links a no-op `SystemClock_Config` override (QEMU's F405 machine has no
RCC model); the shipped sketch and the Renode test run the board's real
clock config.
