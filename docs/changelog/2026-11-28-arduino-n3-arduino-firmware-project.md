# One `arduino_project` target — a flashable image plus `bazel run` upload and OTA

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

A sketch is now one thin target (node n3 of the `#arduino` stack, PR
[#17](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/17)).
`arduino_project(name = "blink", srcs = …, target = …, core = …)` expands to
plain, individually usable targets: `:blink` is the flashable `blink.bin`,
`:blink_elf` the ELF built by the named `cc.target`'s toolchain,
`:blink_app` the app image alone, and `:blink_upload` / `:blink_ota` are
runnable — `bazel run :blink_upload -- --port /dev/ttyUSB0` flashes over
serial, `bazel run :blink_ota -- --host 192.168.1.42` uploads over the
network. The image is built by a hermetic esptool (v5.7.0 standalone
binaries, one pinned archive per exec platform): esp32's merged image places
the bootloader, the partition table (built by the Go `gen_esp32part`, not
`gen_esp32part.py`), `boot_app0` and the app at the classic flash offsets;
esp8266's image is assembled by the Go `elf2bin` tool in the layout the
core's `elf2bin.py` produces, so no Python runs on any host — the OTA client
is Go too (`//arduino/ota/cmd/arduino_ota`, the espota protocol, optional
password). `arduino_firmware` is also usable on its own over any ELF.
