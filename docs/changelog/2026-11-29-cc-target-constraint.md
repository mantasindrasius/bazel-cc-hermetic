# Per-target platform constraints, and generated Arduino cores that carry them

**Date:** 2026-11-29
**Feature:** Toolchains — per-target platforms; Arduino — generated cores

Every `cc.target` now gets its own constraint value
(`@cc_toolchains//:target_<name>`) on its generated platform
(`@cc_toolchains//:<name>`), and its toolchains match it through their
`target_settings`: two targets that share cpu and os (ESP32 and ESP8266) each
resolve their own toolchain under `--platforms`, and a plain host build or a
custom cpu/os platform keeps matching every toolchain of its platform as
before. `board_gen --cc-target <name>` writes the same constraint value onto
the generated Arduino core, so libraries that depend on the core are skipped
as incompatible on other platforms instead of failing under the wrong
toolchain — no hand-written `target_compatible_with` per library. A target
named `any` is rejected (it would collide with the constraint setting's
default value), and a module that uses a generated core must register a host
toolchain for its host builds to skip core-dependent libraries.
