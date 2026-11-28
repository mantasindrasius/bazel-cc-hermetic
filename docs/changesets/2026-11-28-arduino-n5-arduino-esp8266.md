# `examples/arduino_esp8266` — esp8266 3.0.2 on xtensa-lx106 with a generated core, WiFi and PubSubClient, flashable image

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/arduino_esp8266/` (new), `arduino/boardgen/` (`boardgen.go`, `render.go`, `boardgen_prelink_test.go`, `boardgen_shared_variant_test.go`), `arduino/cmd/board_gen/main.go`, `arduino/prelink.bzl` (new), `arduino/prelink/` (new Go `prelink` tool), `arduino/firmware.bzl`, `arduino/testdata/` (`core_prelink/` fixture, `core_prelink_boardA.BUILD` golden, regenerated goldens), `arduino/BUILD.bazel`, `README.md`, `docs/features/arduino.md`

The ESP8266 example proves the generator and the firmware rules on a core
whose build preprocesses its linker scripts (PR
[#19](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/19), node n5
of the `#arduino` stack). `board_gen` parses
`recipe.hooks.linking.prelink.*`: a hook that copies a core file into the
build directory is build-directory bookkeeping whose source becomes the next
hook's real input; a hook that runs the toolchain's compiler must have the
preprocessing shape `<compiler> -CC -E -P <flags> <input> -o
{build.path}/<output>` and becomes a `prelink_ld` target. The generated
BUILD selects the preprocessor per exec host from the `@cc_toolchains` hub
(the consumer's `cc.target`'s compiler, named by the new `--cc-target`
argument, required when a core has prelink hooks), and the board's `-T`
options name the generated targets. The `prelink` tool runs the
preprocessing, rewrites the `INCLUDE` references the mapping names (another
prelink output, or a core file — resolved relative to the input's directory
or the core root), applies the object-name rule replacements (the Arduino
builder's `<source>.cpp.o` matchers become wildcards over Bazel's
`<basename>.o` names, with the rule's own `EXCLUDE_FILE` objects and the
link's SDK and toolchain archives kept out of the flash), and errors when an
`INCLUDE` resolves some other way. The generated `:core` hdrs glob became
whole-core (the ESP8266 core includes headers outside the core/variant/SDK
trees and compiles `.c` sources of `cores/<core>` from C++ sources), the
compile recipes' own defines join the preprocessor flags' (the lwip menu's
`-D` flags, `-D{build.sdk}=1`), include directories the core does not ship
(the builder's `{build.path}/core`) are dropped, `runtime.tools.eboot`
joins the exported firmware inputs, and the shared-variant test's assertion
moved from the hdrs glob to the `srcs` glob.

`arduino_firmware`'s esp8266 path (`_elf2image`, `_firmware_esp8266`)
carried three latent bugs fixed here: the `elf2bin` action passed the
`Args` object bare instead of as a one-element list; the `run_shell`
esptool invocation's `$`-arguments started one short (a `run_shell`
argument list lands as `$1`, `$2`, … after the `$0` placeholder, so the
esptool path comes first); and the output case matched esptool 4.x's
`0x000000.bin` offsets while esptool 5.7 writes `0x00000.bin`. The esp32
path now uses a plain `ctx.actions.run` (it never needed the shell). The
example pins the esp8266 3.0.2 core archive, the lx106 toolchain on both
x86_64 hosts, and PubSubClient v2.8, each with `sha256`; its five
acceptance tests pass in `fastbuild` and `-c opt`.

**Verification:** V1-fail→pass — `BAZEL_STARTUP_OPTS=--nohome_rc
tests/run_examples.sh arduino_esp8266` red at the red commit (the
inherited `arduino_project` stub, then the placeholder `core.BUILD` with no
`:core` and no prelink rules), green after `/green` — 5/5 tests in both
modes on linux x86_64, plus root `bazel --nohome_rc build //...` and
`bazel --nohome_rc test //arduino/...` (11/11, the regenerated shared
goldens included) green. The esp32 re-runs (arduino_esp32,
arduino_esp32_2x) and the macOS hosts are the PR's CI checks.
