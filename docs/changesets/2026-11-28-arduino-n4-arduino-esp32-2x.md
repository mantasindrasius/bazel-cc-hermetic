# `examples/arduino_esp32_2x` — arduino-esp32 2.0.14 on a generated core, WiFi and PubSubClient into a flashable image

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/arduino_esp32_2x/`, `arduino/boardgen/` (`boardgen.go`, `render.go`), `arduino/defs.bzl`, `arduino/firmware.bzl`, `arduino/testdata/` (`core_2x_recipe/` fixture, regenerated goldens), `examples/arduino_esp32/esp32_core.generated.BUILD`, `README.md`, `docs/features/arduino.md`

The arduino-esp32 2.0.14 example proves the generator and the firmware rules
on the 2.x core layout (PR
[#18](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/18), node n4
of the `#arduino` stack). `board_gen` now resolves the 2.x linker search
dirs the way the core's own build does: a 2.x platform.txt names the SDK
lib, ld and memory-type directories only in `recipe.c.combine.pattern`
(`-L{compiler.sdk.path}/lib -L{compiler.sdk.path}/ld
-L{compiler.sdk.path}/{build.memory_type}`), while its chip-suffixed
`compiler.c.elf.flags` carry the `-T` and `-l` names bare — the search path
therefore starts with the `-L` options of the combine recipe itself, and
cores that keep `-L` in the flags resolve the same way (the recipe repeats
those directories). `board_gen` also exports the core's own `boards.txt` and
`platform.txt`, a `core_dir` filegroup over the whole extracted core, and
the firmware inputs the board's build assembles, so a consumer's tests and
tools can re-run the generator and pass the bootloader and partition files
without hand-listing core paths. The generated core/variant and bundled
library globs tolerate empty results. `arduino_library` tolerates an absent
`utility/` directory and libraries without `.S`/`.c` sources (`allow_empty`
on its layout-detection and source globs — PubSubClient v2.8 is a src-layout
library with neither). `arduino_firmware` accepts an ELF bootloader: a 2.x
core ships only ELFs, so a bootloader whose name ends in `.elf` is converted
with `esptool elf2image` using the rule's flash mode/frequency/size — the
invocation of the core's own prebuild hook — while a `.bin` bootloader (the
1.x path) passes through unchanged. The example pins the 2.0.14 core
archive, the `xtensa-esp32-elf-gcc8_4_0-esp-2021r2-patch5` toolchain on
linux-x86_64, macos-aarch64 and macos-x86_64, and PubSubClient v2.8, each
with `sha256`; the acceptance tests (`sketch_elf_machine_test`,
`sketch_elf_test` for `setup`/`loop`/`PubSubClient::publish`/
`esp_wifi_start`, `firmware_image_test` at 0x10000,
`generated_core_up_to_date_test`) all pass, and the regenerated 1.x example
stays green.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-arduino-library-allow-empty-glob.md` — n2's merged `arduino_library` failed at load on any library without `utility/` (or without `.S`/`.c` sources) under the default `--incompatible_disallow_empty_glob` → fixed here with `allow_empty = True` on the macro's globs, the layout semantics unchanged (Technical) (asker `/green` #glm n4; supervisor review pending)
- `docs/deferred-answers/2026-11-28-arduino-firmware-elf-bootloader.md` — n3's `arduino_firmware` accepted only a prebuilt `.bin` bootloader, and arduino-esp32 2.0.14 ships only ELFs → extended here: an `.elf` bootloader is converted with `esptool elf2image` (the core's own prebuild-hook invocation), the 1.x `.bin` path unchanged (Technical) (asker `/green` #glm n4; supervisor review pending)
