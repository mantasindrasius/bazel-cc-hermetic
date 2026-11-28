# The Arduino ESP32 example — `examples/arduino_esp32`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/arduino_esp32/`, `docs/features/toolchains.md`

Added `examples/arduino_esp32` with three acceptance tests
(`sketch_elf_machine_test`, `sketch_symbols_test`, `sketch_entry_test`):
the xtensa ESP32 gcc 5.2.0
(`xtensa-esp32-elf-linux64-1.22.0-97-gc752ad5-5.2.0.tar.gz`, declared with
the gcc family and `tool_prefix = "xtensa-esp32-elf-"`) compiles a sketch
(`setup`/`loop` over `Arduino.h`) and links it with the Arduino core 1.0.6
(`esp32-1.0.6.zip` as an `http_archive` with a `build_file`) into a
complete Xtensa ELF. The core is wired from the core's own `platform.txt`
in `esp32_core.BUILD`: the core sources and the `esp32` board variant as a
`cc_library` with the ESP-IDF SDK include directories, defines and quoted
defines, the prebuilt SDK libraries as `cc_import`s linked inside a
`--start-group`/`--end-group` group (`-nostdlib` links no default library,
so `-lgcc`/`-lstdc++` are named like the recipe does), and the linker
scripts passed with `-T` — the binary declares them as
`additional_linker_inputs`, since a dep's linkopts cannot add link inputs.
The target is `freestanding = True` with `@platforms//cpu:xtensa` +
`@platforms//os:none` (`@platforms` 1.1.0 already has the xtensa CPU, so
no example-local constraint was needed); `run_examples.modes` drops the
`--force_pic` mode (an ESP32 ELF is not a PIE) and never strips (`-g3`
keeps the plain source names beside the mangled ones). No `cc/` file
changed.

The green row halted once and was resumed by the developer's decision:
the red symbol test grepped the ELF bytes for the bare names `setup` and
`loop`, but they are C++ and enter `.symtab` mangled (`_Z5setupv`,
`_Z4loopv`), and GNU ld suffix-merges mergeable `.debug_str`, so the
pulled SDK members' own debug strings always swallow the bare names — the
raw byte-grep cannot pass on any faithful build of this core. The
developer chose to fix the test: `examples/arduino_esp32/tests/elf_symbols.sh`
now parses the ELF section headers and `.symtab` (POSIX `od`/`awk`) and
requires each given name to be defined (mangled names passed in).

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
