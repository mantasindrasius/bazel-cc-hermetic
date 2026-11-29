# The nrf52_zephyr example — Zephyr v4.4.2 via an exported build, printed on UARTE0 in Renode

**Date:** 2026-11-29
**Type:** Feature
**Files:** `examples/nrf52_zephyr/`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`

Added the Zephyr example (node n3 of the `#cortexm` stack,
PR [#26](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/26)):
`examples/nrf52_zephyr` configures Zephyr v4.4.2 for
`nrf52840dk/nrf52840` with a `bazel run //:zephyr_gen` generator and
exports the result into a checked-in `zephyr.generated.BUILD` +
`generated/`, which Bazel compiles and links with the xPack
arm-none-eabi gcc 15.2.1 the other Cortex-M examples use.

Every tool the generator needs is a pinned archive with a `sha256`:
CMake 3.31.12 (Kitware's Linux build), ninja 1.13.2, a
python-build-standalone CPython 3.12.16 (release 20261110), Zephyr
v4.4.2, its `hal_nordic`, `CMSIS_6` and `cmsis` west modules, the xPack
gcc and Renode 1.17.0 — every release or commit at least two weeks old
at wrap. The Python environment is the pinned interpreter plus the
wheels of `tools/python_lock.json` (every wheel sha256-pinned), unpacked
by a `python_env` repository rule: pip never executes and nothing is
fetched at build time. The generator's `PATH` carries only the pinned
tool directories (plus `/usr/bin:/bin` for the shell's own utilities,
after them), and the exporter (`tools/zephyr_export.py`) maps every
machine path of the configuring build to a repository-relative path or a
bare include-resolved name — no `external/…` path is ever written.

The link is two-stage, as Zephyr's own build is: `CONFIG_ISR_TABLES_LOCAL_DECLARATION`
does not remove Zephyr's preliminary link, and the `isr_tables.c` its
`gen_isr_tables.py` emits carries the ISR handlers' addresses of the
link it read — meaningless in another link of the same objects. The
export therefore ships both link stages (their scripts as
`generated/zephyr/linker.cmd` and `linker_pre0.cmd`), and the example's
build runs Zephyr's own `gen_isr_tables.py` with the pinned Python over
its own preliminary link (`//:app_pre0` → `//:gen_isr_tables`) before
the final link of `//:app`. Still one user-visible link to build the
app; the preliminary link is an input of the table generator.

The firmware prints `Hello World! nrf52840dk/nrf52840` on UARTE0 in
Renode (`nrf52840` platform, Linux hosts only — QEMU has no nRF52
machine model). The generator's tools are Linux x86_64 only, and the
two-stage link makes even the app's build need the pinned Linux CPython,
so the example is excluded from `ci-macos.yml` with the reason written
there.
