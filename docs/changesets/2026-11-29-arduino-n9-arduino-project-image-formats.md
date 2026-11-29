# `arduino_project` builds non-ESP boards: an image-format choice (ESP image, plain .bin/.hex, none)

**Date:** 2026-11-29
**Type:** Feature
**Files:** `arduino/firmware.bzl`, `arduino/defs.bzl`, `cc/private/hub_repo.bzl`, `tests/extension_errors_test.sh`, `tests/fixtures/arduino_image_format_without_objcopy/`, `examples/arduino_stm32/`, `examples/arduino_nrf52/`, `docs/features/arduino.md`, `docs/features/toolchains.md`, `docs/architecture.md`

`arduino_project` gains `image_format = "esp" | "bin" | "hex" | "none"`
(default `"esp"`, today's behaviour). `"bin"`/`"hex"` build the image with
the new `arduino_objcopy_image` rule: the target toolchain's own objcopy —
the `@cc_toolchains//:objcopy_<target>` alias the `cc` hub generates per
target, selecting the family's `cc_tool` for the `objcopy` role on the
host the build runs on (a family without the role — zig — gets no alias,
so the macro fails at loading with a message that names the family instead
of a missing label) — running `objcopy -O binary` (a raw flash image: the
loadable sections at their link addresses; for a Cortex-M sketch the
vector table first) or `objcopy -O ihex` (an Intel HEX image). `"none"`
creates only `_sketch` and `_elf`. The `_app`/`_upload`/`_ota` targets
exist only for `"esp"`.

The hub's `targets.bzl` additionally exports `TARGET_FAMILIES` (target
name → compiler family) and `FAMILIES_WITH_OBJCOPY` (rendered from the
family tables, so it cannot drift from them), which the macro reads before
it names an alias.

`examples/arduino_stm32` and `examples/arduino_nrf52` replace the
hand-written `_sketch`/`_elf` expansion with one `arduino_project` call
(`image_format = "bin"` / `"hex"`), closing the
esp-image-only todo: `//:sketch_bin_test` asserts the STM32 `sketch.bin`
starts with a valid vector table (word 0 the initial stack pointer inside
SRAM, word 1 a Thumb reset handler inside flash) and `//:sketch_hex_test`
asserts the nRF52 `sketch.hex` is well-formed Intel HEX whose first data
record addresses the application start above the SoftDevice (0x00026000).
The ESP examples' targets and outputs are unchanged (the default). The zig
family's missing-objcopy failure is covered by the
`tests/fixtures/arduino_image_format_without_objcopy` fixture (the fixture
harness gained an optional per-fixture `query.txt` naming the query that
reaches a loading-time failure).
