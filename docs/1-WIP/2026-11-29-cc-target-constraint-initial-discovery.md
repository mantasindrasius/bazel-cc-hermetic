# Initial Discovery: Each cc.target gets its own platform constraint, and generated Arduino cores carry it

**Changeset**: [2026-11-29-cc-target-constraint.md](./2026-11-29-cc-target-constraint.md)
**Date**: 2026-11-29
**Passes**: 1

## Combined Conclusions

- The hub already renders a per-target `platform()` and per-target toolchain selection by flag; the missing piece is a constraint that differs per target.
- `board_gen` already knows the cc.target when `--cc-target` is passed, so the core can carry the constraint without a new flag.
- multi_toolchain has one xtensa target (esp32, 1.0.6 toolchain); a second (esp8266, lx106) proves the resolution.

## Exploration 1 — 2026-11-29

**Agent**: planning fork (git show on origin/main; local probes, deleted afterwards)
**Scope**: cc/private/hub_repo.bzl, arduino/cmd/board_gen/main.go, arduino/boardgen/render.go, examples/multi_toolchain, examples/arduino_esp8266

### Findings

- `hub_repo.bzl:497-498`: each toolchain's `target_compatible_with` + `target_settings = [":toolchain_match_<t>"]`; `:541-545`: `platform(name = <t>, constraint_values = target_compatible_with)`.
- `examples/multi_toolchain/MODULE.bazel:147-181`: `cc.target(name = "esp32", … target_compatible_with = [cpu:xtensa, os:none])`.
- `examples/arduino_esp8266/MODULE.bazel`: `xtensa_lx106_gcc` archive (linux `0a8819d7…`), `cc.target(name = "esp8266", … cpu:xtensa, os:none)`.
- lx106 gcc defines `__XTENSA_CALL0_ABI__`; esp32 gcc the windowed ABI — the compiler path is the simpler probe.
