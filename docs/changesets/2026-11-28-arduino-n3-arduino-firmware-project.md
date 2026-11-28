# `arduino_firmware` and the thin `arduino_project` — flashable `.bin`, `bazel run` upload and OTA

**Date:** 2026-11-28
**Type:** Feature
**Files:** `arduino/` (`firmware.bzl`, `defs.bzl`, `private/` esptool select, `ota/`, `parttool/`, `elf2bin/`), `MODULE.bazel`, `tests/checks/esp_image.sh`, `examples/arduino_esp32/`, `examples/multi_toolchain/`, `README.md`, `docs/features/arduino.md`

The `arduino` package makes a sketch flashable (PR
[#17](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/17), node
n3 of the `#arduino` stack). `arduino_firmware` turns a sketch ELF into the
flashable `<name>.bin` with a hermetic esptool: for esp32,
`esptool elf2image --chip esp32` writes the app image and `esptool merge-bin`
assembles the classic flash image — the bootloader at 0x1000, the partition
table built from the core's CSV by the Go `gen_esp32part` at 0x8000,
`boot_app0` at 0xe000 and the app at 0x10000 (`merge = False` yields the app
image alone, what OTA sends); for esp8266 no Python is used — the core's
`tools/elf2bin.py` is not run, and the image is assembled by the Go `elf2bin`
tool from esptool's own `elf2image --chip esp8266` outputs (a version-1
image) in `elf2bin.py`'s layout: the `eboot` bootloader image at 0x0, the app
image at 0x1000 with `.irom0.text` first (its load address maps to its flash
offset) and the eboot CRC over the whole file. The esptool standalone
binaries (v5.7.0, one `http_archive` per host — linux-x86_64, macos-aarch64,
macos-x86_64, each pinned with `sha256`) are selected by the exec platform in
`arduino/private/BUILD.bazel`, so a host downloads only its own archive.
`arduino_project(name, srcs, target, core, …)` is the thin macro the
developer writes: it expands to plain, individually usable targets —
`<name>_sketch` (`cc_binary` of the sketch, the core and the deps),
`<name>_elf` (`cc_target_binary` built by that `cc.target`'s toolchain),
`<name>` (the merged image), `<name>_app` (the app image alone),
`<name>_upload` (`arduino_upload`: `bazel run :x_upload -- --port <dev>`
flashes over serial with esptool) and `<name>_ota` (`arduino_ota`:
`bazel run :x_ota -- --host <ip>` uploads the app image over the network).
The OTA client is Go (`arduino/ota/cmd/arduino_ota`, the espota protocol with
an optional password), not `espota.py` — no Python on any host; the Go
`gen_esp32part` replaces `gen_esp32part.py` and is pinned by a `go_test`
against partition-table goldens the 1.0.6 core's own script produced.
`tests/checks/esp_image.sh` parses an ESP image as esptool writes it (magic,
segment count, flash mode/frequency, entry point, every segment, the checksum
byte, the appended SHA-256) with POSIX `od`/`awk` only. The acceptance tests:
`examples/arduino_esp32` proves the merged image's bytes (`firmware_image_test`
at the app offset 0x10000, `firmware_layout_test` for the four flash
positions, with `boot_app0` byte-for-byte the core's file) and that
`arduino_project` creates its targets with executable launchers
(`project_targets_test`); `examples/multi_toolchain` builds the workspace's
shared `//lib:shared` into an ESP32 sketch through `arduino_project` and
proves the linkage (Xtensa ELF machine, the library's report string in the
ELF, a valid image at 0x10000).

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-arduino-n3-base-predates-n1-green.md` — green's step-0 gate found the base branch carrying n1's pre-green `cc_target_binary` stub → proceeded on the given base, implemented everything n3 owns, halted the row naming the blocked tests; the supervisor rebased the base and the row reopened (Technical) (asker `/green` #glm n3; supervisor `/yolo-pr-stack` orchestrator)
