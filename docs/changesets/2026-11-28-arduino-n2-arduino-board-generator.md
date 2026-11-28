# `board_gen` — an Arduino core's BUILD file and `cc.target` flags from `boards.txt`/`platform.txt`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `arduino/` (new package: `board_gen`, `arduino/boardgen`, `defs.bzl`, tests, `testdata/`), `MODULE.bazel`, `go.mod`, `go.sum`, `examples/arduino_esp32/`, `README.md`, `docs/features/arduino.md`

The `arduino` package adds `board_gen`, a Go tool run with
`bazel run @bazel_cc_hermetic//arduino:board_gen`, and the `boardgen`
library behind it (PR
[#15](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/15), node
n2 of the `#arduino` stack). It parses a core's `boards.txt` and
`platform.txt` with the arduino-cli parser
(`go-properties-orderedmap`, `go-paths-helper`), applies the requested
menu options (unset menus take the first listed option, Arduino's
default, and the chosen options are recorded in the output), expands
property references and response files, and renders the core repository's
`BUILD` file: `:core` (core and variant sources, SDK headers, defines in
recipe order — the `cpreprocessor` `-D`s then `F_CPU`, `ARDUINO=10607`,
`ARDUINO_<board>`, `ARDUINO_ARCH_*`, `ARDUINO_BOARD`, `ARDUINO_VARIANT`,
`build.extra_flags` — includes in recipe order, `data` carrying the raw
ld scripts and the `:sdk_libs` filegroup as the declared prerequisites of
the linkopts' `$(execpath)`/`$(locations)` expressions, the recipe's
`-Wl,--start-group … $(locations :sdk_libs) … -Wl,--end-group` link group
over the prebuilt SDK libraries, `alwayslink`), `:ld_scripts`,
`:sdk_libs`, one `cc_import` per `-l` resolved inside the core (unresolved
`-lgcc`/`-lstdc++` stay link options), and one `cc_library` per bundled
`libraries/<name>`. The three Arduino core layouts are covered: 1.x flat
recipes, 2.x inline chip keys with `build.memory_type = {build.boot}_qspi`
and the SDK under `tools/sdk/<chip>/`, and 3.x
`@{compiler.sdk.path}/flags/*` response files. `-L` directories are
resolved at generation time (never emitted), `-T` scripts become
`-T$(execpath …)`, `-u` symbols become `-Wl,-u,<sym>`; `-O*`/`-g*`/`-c`/
`-MMD` are dropped in favour of Bazel's compilation mode, and C-only flags
are reported in a comment (`cc.target` has no C-only attribute). The tool
prints the matching `cc.target` snippet and supports `--list-boards`.
`arduino/defs.bzl` adds `arduino_library`, a `cc_library` wrapper
detecting the Arduino library layout (`src/` 1.5 format or legacy flat
plus `utility/`). `MODULE.bazel` gains `rules_go` and `gazelle` as public
`bazel_dep`s with `go_deps` for the two Arduino modules (`go.sum` pins
them). `examples/arduino_esp32` regenerates its core `BUILD` file with the
tool (`esp32_core.generated.BUILD`, checked in) and proves it: the
generated core builds the example sketch into an Xtensa ELF with
`app_main`/`setup`/`loop`, and an `sh_test` fails when the checked-in
output drifts from what the tool writes today. Seven `go_test`s pin the
renderer against fixture cores and golden files under `arduino/testdata/`.
