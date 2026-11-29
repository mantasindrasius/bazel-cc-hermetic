# 2026-11-28 — arduino_project cannot express a board without an ESP flash image

**Category:** Future enhancement
**Source:** `docs/1-WIP/2026-11-28-arduino-n7-arduino-stm32duino.md` (PR #28, stack `#arduino` node 7/8)
**Touches:** `arduino/firmware.bzl` (`arduino_project`, `arduino_firmware`), any future non-ESP Arduino example
**Consent:** n/a — future enhancement
**Status:** Open

## What is left

`arduino_project` (and the `arduino_firmware` it expands to) only supports chips with an
esptool flash image: `chip` is `["esp32", "esp8266"]` and defaults to `esp32`, whose image
assembly requires `partitions_csv`/`bootloader` at analysis. A board whose firmware is the ELF
itself (STM32 — an emulator loads the ELF; its real image would be `objcopy -O binary`, upload
through STM32CubeProgrammer) cannot call the macro: `//:sketch` fails analysis with
"`partitions_csv is required to build an esp32 image`", and `bazel test //...` in the example's
package analyzes every target, so the whole example cannot run.

## Why it could not be done now

The natural fix — a `chip` value that skips the esptool image assembly (or an STM32 branch that
runs the toolchain's objcopy, per STM32duino's `recipe.objcopy.bin.pattern`) — extends
`arduino_firmware`, which this stack's node n3 (#17) owns and this node's contract does not:
green.md 4a forbids implementing predecessor-owned surface from here, and the changeset's owned
API surface for n7 lists only `arduino/boardgen` changes. Faking an ESP image for an STM32 ELF
(passing the core's partition CSVs) would be a hack that produces a garbage image.

## What was done instead

`examples/arduino_stm32/BUILD.bazel` writes the imageless wiring arduino_project itself expands
to for its `_elf` target — a `cc_binary` (`sketch_sketch`, deps on the generated core and
SrcWrapper, the core's `ld_scripts` as additional linker inputs) plus a `cc_target_binary`
(`sketch_elf`, target `stm32f411`) — and skips the image, upload and OTA targets the macro would
also create (upload is out of this PR's scope anyway). The tests are unchanged: they exercise
`:sketch_elf`, exactly the target `arduino_project` would have produced.

**Progress:** follow-up PR — a node that owns `arduino/firmware.bzl` (n3's surface, #17) adds a
non-esptool image mode (an STM32 branch running the toolchain's objcopy, per STM32duino's
`recipe.objcopy.bin.pattern`, or a chip value that skips image assembly); then
`examples/arduino_stm32/BUILD.bazel` collapses back to a single `arduino_project` call and
`arduino_upload` can hang an STM32CubeProgrammer upload off it. Stackable after #arduino's tail.

## What would close it

When a PR owns `arduino/firmware.bzl` (n3's surface) and adds a chip or image mode for non-esptool
boards: then `examples/arduino_stm32/BUILD.bazel` can go back to a single `arduino_project` call,
and an STM32CubeProgrammer upload can hang `arduino_upload` off it. Until then, every new
non-ESP Arduino board repeats the imageless wiring.
