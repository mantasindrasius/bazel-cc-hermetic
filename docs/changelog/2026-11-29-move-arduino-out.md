# Arduino framework support moves to bazel_arduino_framework

**Date:** 2026-11-29
**Feature:** Arduino

The Arduino rules (`arduino_project`, `arduino_firmware`, `arduino_library`, the core generator
`board_gen`, the image, serial-upload and OTA rules) and their six example workspaces left
`bazel_cc_hermetic` and live in their own module,
[`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework), which uses
this module for its C/C++ toolchains. This is a breaking change for Arduino users: change
`@bazel_cc_hermetic//arduino:defs.bzl` to `@bazel_arduino_framework//arduino:defs.bzl` and add
`bazel_dep(name = "bazel_arduino_framework")`. Toolchain-only users see no API change — the `cc`
extension, its hub (including the generic `objcopy_<target>` aliases and `FAMILIES_WITH_OBJCOPY`)
and `tests/checks` stay — but the root module no longer depends on `rules_go`, `gazelle` or the
esptool binaries, and CI no longer runs the `arduino_*` examples.
