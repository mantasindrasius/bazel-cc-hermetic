# The Arduino ESP32 example — `examples/arduino_esp32`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

Added `examples/arduino_esp32`, which proves an embedded Arduino target
end to end: the xtensa ESP32 gcc 5.2.0 (a gcc-family compiler with
`tool_prefix = "xtensa-esp32-elf-"`) compiles a sketch and links it with
the Arduino core 1.0.6 and its ESP-IDF SDK libraries and linker scripts
into a complete Xtensa ELF. The core archive is wired from the core's own
`platform.txt` in `esp32_core.BUILD` — core sources, SDK headers, defines,
prebuilt SDK libraries (linked inside a `--start-group`/`--end-group`
group) and linker scripts passed with `-T`. The target is freestanding
(`@platforms//cpu:xtensa` + `@platforms//os:none`). Three acceptance
tests: the ELF's `e_machine` is 94 (Xtensa), its `.symtab` defines
`app_main`, `_Z5setupv` (setup) and `_Z4loopv` (loop) — the core and the
sketch are linked together — and its entry point is non-zero inside the
ranges the linker scripts set. `run_examples.modes` drops the
`--force_pic` mode (an ESP32 ELF is not a PIE) and never strips. No `cc/`
API changed.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
