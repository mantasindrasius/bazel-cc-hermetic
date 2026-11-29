# Zephyr v4.4.2 on the nRF52840: an exported build, run in Renode

**Date:** 2026-11-29
**Feature:** Toolchains (the Cortex-M examples)

Added the Zephyr example (node n3 of the `#cortexm` stack,
PR [#26](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/26)):
`examples/nrf52_zephyr` builds Zephyr v4.4.2's `hello_world` for
`nrf52840dk/nrf52840` the exported way. A `bazel run //:zephyr_gen`
generator configures Zephyr once with Zephyr's own CMake and ninja —
CMake 3.31.12, ninja 1.13.2 and a python-build-standalone CPython
3.12.16, every archive sha256-pinned, the wheels unpacked by a
`python_env` repository rule straight from a pinned lock file so pip
never runs — and an exporter writes the compile commands and the
generated tree into a checked-in `zephyr.generated.BUILD` + `generated/`
(Kconfig `autoconf.h`, `devicetree_generated.h`, the syscall headers,
`offsets.h`, the linker scripts), the same review-it-in pattern as the
Arduino `board_gen`. The exporter maps every machine path of the
configuring build to a repository-relative path or a bare
include-resolved name, so no `external/…` or host path is checked in. An
up-to-date test re-runs the generator and diffs against the checked-in
files. Because Zephyr's ISR table generator bakes the addresses of the
link it read, the app links two-stage like Zephyr's own build: a
preliminary link, `gen_isr_tables.py` over it with the pinned Python, and
the final link with the regenerated table. The firmware prints
`Hello World! nrf52840dk/nrf52840` on UARTE0 in Renode (`nrf52840`
platform, Linux hosts only; QEMU has no nRF52 machine model). The
generator's tools are Linux x86_64 only and the two-stage link makes even
the app's build need the pinned Linux CPython, so the example is excluded
from the macOS CI with the reason written in
`.github/workflows/ci-macos.yml`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-cortexm-n3-zephyr-scope.md` — is
  Zephyr one node or a stack of its own? → keep Zephyr as `#cortexm` n3
  (PR #26), not a separate `#zephyr` stack (developer, 2026-11-28)
