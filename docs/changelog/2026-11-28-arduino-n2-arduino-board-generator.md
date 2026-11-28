# Generate an Arduino core's BUILD file with `bazel run` — `board_gen` and `arduino_library`

**Date:** 2026-11-28
**Feature:** [Arduino](../features/arduino.md)

The module now generates an Arduino core's `BUILD` file and its `cc.target`
flags instead of asking consumers to hand-write them (node n2 of the
`#arduino` stack, PR [#15](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/15)).
`@bazel_cc_hermetic//arduino:board_gen` reads a core's `boards.txt` and
`platform.txt` with the arduino-cli parser and, for any board id and any
menu option, writes the core's `BUILD` file (`:core` with the recipe's
defines, includes and link group, `:ld_scripts`, `:sdk_libs`, one
`cc_import` per resolved prebuilt SDK library, one `cc_library` per bundled
library) and prints the matching `copts`/`cxxopts` snippet for the
consumer's `cc.target`. It covers the 1.x, 2.x (inline chip keys) and 3.x
(`flags/*` response files) core layouts; `--list-boards` lists a core's
boards. Unlike generators that take boards from `variants/` folder names
and always apply the first menu option, boards are selected by their
`boards.txt` id and every menu option is selectable, the chosen ones
recorded in the output. The generation is a tool the developer runs, not a
repository rule: its output is reviewed and checked in
(`examples/arduino_esp32/esp32_core.generated.BUILD`, with an `sh_test`
failing when it drifts), so builds never parse Arduino files.
`arduino_library` wraps a third-party Arduino library as a `cc_library`
with the layout the Arduino builder detects (`src/` 1.5 format or legacy
flat plus `utility/`). The generated file names no `external/…` path:
`-L` directories are resolved at generation time into repo-relative
inputs, `-T`/`-l` into `$(execpath)`/`$(locations)` expressions over
declared prerequisites. `rules_go` and `gazelle` are now public
`bazel_dep`s of the module.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` — the generated core BUILD's format cannot build a real core (ld-script declaration, SDK link group) → refined to a) (the hand-written `esp32_core.BUILD` mechanics: raw ld scripts in `data`, an `sdk_libs` filegroup, the recipe's link group; implemented in this change, goldens regenerated with the tool) (asker `/green` #yolo n2; supervisor `/yolo-pr-stack` orchestrator)
