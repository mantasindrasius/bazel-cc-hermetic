# The Arduino ESP8266 example — `examples/arduino_esp8266`

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

Added `examples/arduino_esp8266`, which proves the Arduino support on the
ESP8266 core (PR
[#19](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/19), node n5
of the `#arduino` stack): the xtensa-lx106-elf gcc 10.3 of
esp-quick-toolchain 3.0.4-gcc10.3 (the toolchain of esp8266 3.0.2, pinned
with `sha256` on linux-x86_64 and macOS x86_64 — the archive has no macOS
arm64 build, so arm64 hosts use the x86_64 one through Rosetta) compiles a
WiFi + PubSubClient sketch against the generated core BUILD into a
flashable image. The ESP8266 core preprocesses its linker scripts in
`recipe.hooks.linking.prelink.*` with the toolchain's compiler
(`gcc -CC -E -P`): the generator now parses those hooks into one
`prelink_ld` target per script — the rule preprocesses the script the way
the hook does, rewrites every `INCLUDE` reference it can resolve to the
actual path of the file it names (a Bazel link action has neither the
Arduino build directory nor the combine recipe's `-L` search paths),
normalizes the irom0/flash input-section rules that key on the Arduino
builder's object-file names to Bazel's, and keeps the SDK and toolchain
archives out of the flash wildcard. Generating a core with prelink hooks
requires the new `--cc-target` argument, the `cc.target` whose toolchain
runs the hooks; the generated `-T` options name the generated targets.

The sketch is one thin `arduino_project` target — `chip = "esp8266"`,
`eboot` the core's `bootloaders/eboot/eboot.elf` placed at 0x0 (a new
pass-through on `arduino_project`), flash parameters `dio`/`40m`/`4MB` from
the `nodemcuv2` board's menu. The image is assembled with no Python: the Go
`elf2bin` tool combines esptool's own `elf2image --chip esp8266` outputs in
the layout the core's `tools/elf2bin.py` produces. Five tests in the
example: the ELF is Xtensa, its symbol table defines the sketch's
`setup`/`loop` (the core declares them `extern "C"`, so they are unmangled)
plus `PubSubClient::publish` and the SDK's `wifi_station_set_config`, the
image is a valid ESP8266 image (magic `0xE9`, checksum), the prelinked
linker scripts carry no preprocessor directive left, and the checked-in
core BUILD is exactly what the generator writes today.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-esp8266-sketch-symbols-unmangled.md` —
  the red `sketch_elf_test` asserted the mangled `_Z5setupv`/`_Z4loopv`
  spellings copied from the esp32 example, but the ESP8266 core's
  `Arduino.h` declares `setup`/`loop` inside `extern "C"`, so no build of
  this core defines them → the two names were corrected to the unmangled
  `setup`/`loop` the core's ABI produces; the assertion set is unchanged
  (Product) (asker `/green` #glm n5; supervisor review pending)
