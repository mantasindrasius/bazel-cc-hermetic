# `arduino_project` builds non-ESP boards: `image_format`

**Date:** 2026-11-29
**Feature:** [Arduino](../features/arduino.md)

`arduino_project` gains `image_format` (PR
[#31](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/31), node n9
of the `#arduino` stack): `"esp"` (the esptool images, the default —
today's behaviour), `"bin"` / `"hex"` — a raw flash image (`objcopy -O
binary`) or an Intel HEX image (`objcopy -O ihex`) written by the new
`arduino_objcopy_image` rule with the **target toolchain's own objcopy**
(the per-target `@cc_toolchains//:objcopy_<target>` alias the `cc` hub now
generates; never a host objcopy) — or `"none"` (only the `_sketch`/`_elf`
targets). The `_app`/`_upload`/`_ota` targets exist only for `"esp"`.

`examples/arduino_stm32` and `examples/arduino_nrf52` go back to a single
`arduino_project` call (`image_format = "bin"` / `"hex"` — the hand-written
expansion the two previous nodes needed is gone): the STM32 sketch's
`sketch.bin` starts with a valid Cortex-M vector table (word 0 the initial
stack pointer in SRAM, word 1 the Thumb reset handler in flash) and the
nRF52 sketch's `sketch.hex` is well-formed Intel HEX whose first data
record addresses the application start above the SoftDevice (0x00026000).
A loading-time fail guards a family without an objcopy role (zig): an
`image_format` needing one fails with a message that names the family,
covered by a `tests/fixtures/arduino_image_format_without_objcopy`
fixture.
