# The Adafruit nRF52 core on the Feather nRF52840: submodules, INCLUDE'd linker scripts, a sketch on UARTE0 in Renode

**Date:** 2026-11-28
**Type:** Feature
**Files:** `arduino/boardgen/boardgen.go`, `arduino/boardgen/render.go`, `arduino/cmd/board_gen/main.go`, `arduino/boardgen/boardgen_submodule_test.go`, `arduino/file_dir.bzl`, `arduino/BUILD.bazel`, `examples/arduino_nrf52/`, `docs/features/arduino.md`, `README.md`

`board_gen` maps a git submodule of the core with the new repeatable
`--submodule <dir>=<label>` argument: the submodule's directory is empty in
the release archive (GitHub tag tarballs omit submodules), so the mapping
wins before the existence check, and the generated BUILD declares
`:core_headers` — the core's headers-only view, because `:core` itself
depends on the mapped library — for the mapped library's `cc_library` to
compile against. The generated BUILD also emits the core's legacy-layout
bundled libraries (headers at the library root, `utility/` beside them; deps
on `:core_headers` and the submodule labels) beside the 1.5-layout ones, and
a `-l` the recipes name but the core never ships — whose search directory
lies under a mapped tool's path — is provided by that tool's label instead
of a broken flag. The flag tokenizer gained single-quote runs
(`'-DUSB_MANUFACTURER="Adafruit"'`, the shape the Adafruit recipes write) and
define values with spaces in them are escaped whole
(`-DUSB_PRODUCT="Feather nRF52840 Express"` stays one definition); a
link-only flag of the compile flags' line (`-u _printf_float`) is skipped
with its argument. When a linker script pulls its siblings in with
`INCLUDE`, the generated BUILD copies every script into one flat `:ld_dir`
tree artifact (the new `file_dir` rule — `$(location)` can name a directory
only through a tree artifact), the link `-L`s it and takes the `-T` script
out of it.

`examples/arduino_nrf52` vendors Adafruit_nRF52_Arduino 1.7.0 for the
Feather nRF52840 Express (the TinyUSB submodule pinned at the commit the
1.7.0 tag records, `Adafruit_nRFCrypto` pinned but unreferenced — nothing
the example builds reaches it), CMSIS 6.3.0 and the xPack ARM gcc 15.2.1:
the generated core BUILD is checked in and an `sh_test` fails when it drifts
from what the tool would write today. The sketch (a `cc_binary` +
`cc_target_binary` — the imageless wiring `arduino_project` expands to for
its `_elf` target, since the macro's `arduino_firmware` assembles esptool
images for esp32/esp8266 only) is an ARM ELF (machine 40, vectors at
0x00026000, RAM from 0x20006000 — the app sits above the SoftDevice S140
6.1.1) that prints on `Serial1` (UARTE0) in Renode (`nrf52840`), which loads
the core's bootloader+SoftDevice hex before the app ELF. The core's recipe
always compiles at `-Ofast`; at `-O0` the out-of-line base constructor of
`HardwareSerial` survives and references its never-emitted vtable, which the
`-Ofast` build inlines away — the target's copts carry the core's own
optimization level.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-arduino-n8-sketch-symbols-unmangled.md` — the red `sketch_elf_test` expected the ESP cores' C++ mangling (`_Z5setupv`); the Adafruit core's `Arduino.h` declares `setup`/`loop` inside `extern "C"` → b) expect the unmangled names (the assertion set unchanged) (`/green` row 3 | supervisor: Answered — verified against the pinned 1.7.0 core: `Arduino.h:23-44` wraps the declarations in `extern "C"`)
- `docs/deferred-answers/2026-11-28-arduino-n8-nrfcrypto-pinned-only.md` — Milestone 1 said "submodules wired" for both submodules, but nothing the example builds reaches `Adafruit_nRFCrypto` (only the BLE bundled libraries use it) → b) leave it pinned at the 1.7.0 submodule commit and record the wiring condition: the first BLE sketch wires it with `--submodule`, as TinyUSB is (`/green` row 3 | supervisor: Answered — nothing the PR builds reaches the library; a mapping would emit nothing)

**Verification addendum (2026-11-29, post-wrap reliability check of `//:sketch_renode_uart_test`, asked for after one loaded-host failure at 22.5 s on the pre-rebase head `8c614c1`):** three consecutive `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh arduino_nrf52` runs (each runs the suite twice: fastbuild and `-c opt`) all passed — 136.9 s, 15.9 s, 109.7 s wall — and three further executions of the single test with `--cache_test_results=no` all passed at 8.5 s, 7.6 s and 5.1 s of test time on an idle machine: the UART line lands ~3–6 s after the emulator starts, well inside the runner's 20 s limit, so the limit was not moved. The loaded-host failure mode (the emulator's emulation is throttled by CPU contention) is recorded in `docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md`.
