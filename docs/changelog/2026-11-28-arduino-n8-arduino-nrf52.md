# The Adafruit nRF52 example — `examples/arduino_nrf52`

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

Added `examples/arduino_nrf52`, which proves the Arduino generator on the
Adafruit nRF52 core (PR
[#29](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/29), node n8
of the `#arduino` stack): `board_gen` now maps a git submodule of the core
(the new repeatable `--submodule <dir>=<label>` argument) onto the label
pinned at the commit the core's release records — the submodule's directory
is empty in the release archive, so the mapping wins before the existence
check, and the generated BUILD declares `:core_headers`, the core's
headers-only view, for the mapped library to compile against. The generated
BUILD also emits the core's legacy-layout bundled libraries (`SPI`, `Wire`,
…) beside the 1.5-layout ones for the submodule stack's references, and a
`-l` whose search directory lies under a mapped tool's path (the
`-larm_cortexM4lf_math` of the Adafruit CMSIS-DSP recipes) is provided by the
tool's label instead of a broken flag. A linker script that pulls its
siblings in with `INCLUDE` (the Adafruit core's
`nrf52840_s140_v6.ld` INCLUDEs `nrf52_common.ld`; ld searches INCLUDE files
in the current directory and the `-L` directories only) gets all the scripts
copied into one flat `:ld_dir` tree artifact (the new `file_dir` rule) that
the link `-L`s.

The example vendors Adafruit_nRF52_Arduino 1.7.0 for the Feather nRF52840
Express (with its TinyUSB submodule pinned at the commit the 1.7.0 tag
records and CMSIS 6.3.0), builds the sketch with the xPack ARM gcc 15.2.1
above the SoftDevice S140 6.1.1 (vectors at 0x26000, RAM from 0x20006000),
and prints on `Serial1` (UARTE0) in Renode (`nrf52840`), which loads the
core's bootloader+SoftDevice hex before the app ELF — the app calls the
SoftDevice's `sd_*` SVCs. The sketch's `setup`/`loop` have C linkage (the
core's `Arduino.h` declares them inside `extern "C"`), like the ESP8266 and
STM32duino cores'.
