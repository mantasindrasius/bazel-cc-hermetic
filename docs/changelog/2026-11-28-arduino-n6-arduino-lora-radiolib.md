# The Arduino LoRa example — `examples/arduino_lora`

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

Added `examples/arduino_lora`, which shows a consumer using an external
Arduino library from one pinned archive twice (PR
[#23](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/23), node n6
of the `#arduino` stack). RadioLib 8.0.0 (the newest release, 2026-11-07,
pinned with `sha256`) is wrapped with `arduino_library` — `deps` naming the
generated arduino-esp32 2.0.14 core and the core's bundled SPI library,
which RadioLib's `Module.h` includes — and linked into a TTGO LoRa32-style
ESP32 + SX1276 sketch through `arduino_project`: `flash_mode = "qio"`,
`flash_freq = "80m"` and the matching `bootloader_qio_80m.elf` bootloader,
the board's menu defaults, into a flashable image. The same archive is built
as a plain `cc_library` for the host toolchain (zig, the pins of
`examples/zig`, so the example runs on every CI host the 2.x example runs
on): RadioLib's `BuildOpt.h` selects its "Generic" platform when `ARDUINO`
is not defined, so the host build needs no patch, and the caller supplies
the hardware abstraction instead — the example's `cc_test` drives the
SX1276 driver through a `RadioLibHal` emulated at the SPI-register level
(datasheet framing: address byte, bit 7 = write, auto-increment except the
FIFO, `RegVersion` 0x12) and asserts `begin()` finds the chip,
`getTimeOnAir(10)` is 168960 µs (the datasheet formula, computed in the
test, not taken from RadioLib), and `transmit()` writes exactly the payload
bytes to the FIFO.

Five tests in the example: the sketch ELF is Xtensa, its symbol table
defines `app_main`, `setup`, `loop`, `SX1276::begin` and `SX127x::transmit`,
the image is a valid ESP image at the app offset 0x10000, the host test
above, and the checked-in core BUILD is exactly what `board_gen` writes
today with the recorded arguments.

Because the host build compiles third-party sources that expand
`__DATE__`/`__TIME__` (RadioLib's `RADIOLIB_INFO`), and the zig family
carries no default date redaction (the clang and gcc families do) — zig's
driver even rejects the expansion in `-c opt` — the example applies the
redaction the toolchain would as `copts` on the host target. The
toolchain-level fix is recorded for `cc/`'s owner in
`docs/code-issues/2026-11-28-zig-family-no-date-redaction.md`; the consumer
`copts` go away when the zig family gains the default.
