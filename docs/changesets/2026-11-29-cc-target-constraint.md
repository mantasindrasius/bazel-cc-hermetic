# Every cc.target gets its own platform constraint, and generated Arduino cores carry it

**Date:** 2026-11-29
**Type:** Feature
**Files:** `cc/private/hub_repo.bzl`, `cc/extensions.bzl`, `arduino/boardgen/render.go`, `arduino/testdata/golden/`, `examples/multi_toolchain/`, `examples/arduino_esp8266/`, `examples/arduino_esp32*/`, `examples/arduino_lora/`, `examples/arduino_nrf52/`, `examples/arduino_stm32/`, `docs/features/toolchains.md`, `docs/features/arduino.md`, `docs/architecture.md`

Each `cc.target` now gets its own constraint value on the hub's `target`
constraint setting (`@cc_toolchains//:target_<name>`), carried by that
target's generated `platform()` (`@cc_toolchains//:<name>`) and matched by
its toolchains through `target_settings` — so two targets with the same cpu
and os (esp32 and esp8266: both `cpu:xtensa` + `os:none`) each resolve their
own toolchain under `--platforms`, instead of the first match winning
(PR [#43](https://github.com/mantasindrasius/bazel_cc_hermetic/pull/43), issue #34).
A custom `platform()` of only cpu and os still matches every hub toolchain of
its platform, as before; to select one of several same-cpu/os targets it adds
the target's `@cc_toolchains//:target_<name>` to its `constraint_values`. The
toolchains' discrimination rides in `target_settings` (a `config_setting` on
the constraint value, the flag-empty clause narrowed to the setting's
`target_any` default), not in a hard `target_<name>` on
`target_compatible_with` — a hard constraint could never match the default
host platform, which carries only cpu/os, and every plain host build would
fail. A `cc.target` named `any` is rejected at module resolution: it would
collide with the setting's `target_any` default value.

`board_gen --cc-target <name>` now also writes that constraint value onto the
generated `:core` (and `:core_headers`) as its `target_compatible_with`, so
every library that depends on the core is skipped as incompatible on a
platform built for another target instead of failing there. The checked-in
generated cores and the goldens are regenerated with the tool. A module that
uses a generated core and runs `bazel build //...` on the host must register a
host toolchain, or core-dependent libraries fail analysis instead of being
skipped — Bazel resolves a target's toolchains before it checks its
dependencies' compatibility.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-29-cc-target-constraint-toolchain-side.md` — where the toolchain-side per-target discrimination lives → b) `target_settings` with a `config_setting` on the constraint value, not a hard `target_compatible_with` (asker | supervisor)
- `docs/deferred-answers/2026-11-29-arduino-esp8266-host-toolchain.md` — how `examples/arduino_esp8266`'s `//:core_user` can be skipped as incompatible on the host → b) reuse the already-pinned zig archives and declare the host targets arduino_lora declares (asker | supervisor)
