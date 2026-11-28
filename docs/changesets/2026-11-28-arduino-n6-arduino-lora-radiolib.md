# `examples/arduino_lora` — LoRa on ESP32 with RadioLib as an external dependency, the same archive built and tested on the host

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/arduino_lora/` (new: `MODULE.bazel`, `MODULE.bazel.lock`, `radiolib.BUILD`, `core.BUILD` (generated), `BUILD.bazel`, `src/main.cpp`, `host/fake_sx127x_hal.h`, `host/radiolib_host_test.cpp`, `tests/`, `.bazelrc`, `.bazelversion`, `run_examples.modes`), `README.md`, `docs/features/arduino.md`

The LoRa example proves the external-library consumer recipe (PR
[#23](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/23), node n6
of the `#arduino` stack): RadioLib 8.0.0 pinned once as an `http_archive`
with `sha256`, wrapped with `arduino_library` for the ESP32 sketch (`deps`
on the generated 2.0.14 core and its bundled SPI library, which RadioLib's
`Module.h` includes) and built as a plain `cc_library` for the host from
the same `BUILD` file — no patch needed, because RadioLib's `BuildOpt.h`
selects its "Generic" platform when `ARDUINO` is undefined and the caller
supplies a `RadioLibHal`. The sketch uses n3's `arduino_project` with the
esp32 board's menu defaults (`qio`/`80m`, the matching `bootloader_qio_80m.elf`,
generated `core.BUILD` from n2/n4's `board_gen`) and links RadioLib's
SX1276 driver into a flashable image. The host test emulates the SX1276 at
the SPI-register level (datasheet framing, `RegVersion` 0x12) and asserts
the datasheet's time-on-air formula (168960 µs for 10 bytes) and the
FIFO payload writes — values computed in the test, not read back from
RadioLib.

The host build exposed that the zig family carries no default date
redaction: RadioLib's `RADIOLIB_INFO` expands `__DATE__`/`__TIME__`, and
zig's driver rejects the expansion in `-c opt` (`-Wdate-time` promoted to
an error), so the example applies the redaction the clang/gcc families
apply by default as `copts` on the host target. The toolchain-level fix is
recorded as
`docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` and stays
with `cc/`'s owner; the consumer `copts` are the interim workaround. The
red-phase API guesses were corrected to the delivered signatures during
green (`arduino_project` takes `deps`, not `libraries`; the image test
passes the `chip` argument; the up-to-date test feeds `board_gen` the
whole `core_dir`) — no acceptance assertion was weakened.

**Verification:** V1-fail→pass — `BAZEL_STARTUP_OPTS=--nohome_rc
tests/run_examples.sh arduino_lora` red at the red commit (the inherited
`arduino_project`/`arduino_library` stubs, then the host link failing on
the missing RadioLib sources), green after `/green` — 5/5 tests on linux
x86_64, plus root `bazel --nohome_rc build //...` green. The branch was
rebased twice before wrap (onto `origin/pr-5-arduino`, then onto
`origin/main` after n5 merged with the board_gen fix), the second rebase
surfacing a generator-output refresh fixed by re-running `board_gen` with
the recorded arguments (`generated_core_up_to_date_test` pins the result);
the macOS hosts and the other examples are the PR's CI checks.
