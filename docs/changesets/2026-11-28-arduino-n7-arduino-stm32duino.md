# The STM32duino core on the Nucleo-F411RE: recipe-driven board_gen, a sketch on USART2 in QEMU and Renode

**Date:** 2026-11-28
**Type:** Feature
**Files:** `arduino/boardgen/boardgen.go`, `arduino/boardgen/render.go`, `arduino/cmd/board_gen/main.go`, `arduino/BUILD.bazel`, `arduino/boardgen/boardgen_stm32_test.go`, `arduino/testdata/core_stm32/`, `arduino/testdata/golden/`, `examples/arduino_stm32/`, `docs/features/arduino.md`, `README.md`

`board_gen` generates the recipe-driven core family beside the ESP layouts:
a core that defines no `compiler.cpreprocessor.flags` and no
`compiler.c.elf.libs` (STM32duino 3.1.0) carries its defines and include
directories in the compile recipe's flags section (`{build.info.flags}`,
`{compiler.stm.extra_include}`, `{compiler.arm.cmsis.c.flags}`), its linker
scripts as `-Wl,--default-script`/`-Wl,--script` and its libraries as `-l`
entries in `recipe.c.combine.pattern`. The board's `build.mcu`/`build.variant`
come from the `pnum` menu; `--arch` passes the platform's architecture when it
is not the mcu upper-cased (cortex-m4 boards, architecture `stm32`); `--tool`
maps an include directory under `{runtime.tools.<name>.path}` (the CMSIS
packs, the core's `cores/arduino/api` submodule) to the BUILD label that
provides it — an unmapped tool is an error naming the tool. A recipe-driven
core's macro values keep their quotes and are re-escaped for Bazel; the ESP
cores' tokenizing drops them, the behaviour their goldens pin, and the ESP
goldens and the prelink generation are unchanged. The bundled libraries' and
the system tree's headers are declared as hdrs of their own globs (the
SrcWrapper shims include the HAL driver sources textually), and the
`cc.target` snippet drops a token that still holds an unexpanded builder
placeholder (`@{build.path}/sketch/build.opt`).

`examples/arduino_stm32` vendors STM32duino 3.1.0 (with the ArduinoCore-API
submodule commit pinned the release ships, CMSIS 6.3.0/DSP 1.17.0/NN 7.0.0),
the xPack ARM gcc 15.2.1, QEMU 9.2.4 and Renode 1.17.0: the generated
Nucleo-F411RE core BUILD is checked in and an `sh_test` fails when it drifts
from what the tool would write today. The sketch (a `cc_binary` +
`cc_target_binary` — the imageless wiring `arduino_project` itself expands to
for its `_elf` target, since this board has no ESP flash image) is an ARM ELF
(machine 40, vectors at 0x08000000, `setup`/`loop` defined with C linkage —
the ArduinoCore-API declares them inside `extern "C"`) that prints on USART2
in QEMU (`netduinoplus2`, serial index 1) and in Renode (`stm32f412`). The
QEMU test's binary alone links a no-op `SystemClock_Config` override (QEMU's
F405 machine has no RCC model); the shipped sketch and the Renode test run
the board's real clock config.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-arduino-n7-elf-symbol-mangling.md` — the red `sketch_elf_test` expected the ESP cores' C++ mangling (`_Z5setupv`); STM32duino sketches define `setup`/`loop` with C linkage → b) expect the unmangled names (the assertion set unchanged) (`/green` row 3 | supervisor: Answered — verified against the pinned ArduinoCore-API: `Common.h` declares them inside `extern "C"`)
