# One shared emulator UART runner that reports its timing

**Date:** 2026-11-29
**Type:** Infra
**Files:** `tests/checks/uart_run.sh`, `tests/checks/uart_run_test.sh`, `tests/checks/BUILD.bazel`, `examples/{stm32_cube,nrf52_nrfx,nrf52_zephyr,arduino_stm32,arduino_nrf52}/`

The four byte-similar per-example `uart_run.sh` copies became one shared runner,
`tests/checks/uart_run.sh`, consumed by the emulator UART tests of all five examples
(`stm32_cube`, `nrf52_nrfx`, `nrf52_zephyr`, `arduino_stm32`, `arduino_nrf52`) as
`@bazel_cc_hermetic//tests/checks:uart_run.sh`. The runner boots the firmware in QEMU or Renode,
polls the UART file and passes as soon as the expected line appears — and now reports how long the
line took, in the log on success and on timeout: `ok: <mode> printed '<line>' after <t> s
(limit <L> s)` / `FAIL: … after <t> s (limit <L> s)` followed by the UART output. The wait limit
comes from `UART_RUN_TIMEOUT` (default 20 s), so a slow host can raise it without editing a test;
the runner rejects a non-positive or non-numeric value. The runner is exercised by
`//tests/checks:uart_run_test` against a fake emulator, which asserts both output forms and the
override.

The timing closes the `stm32` Renode UART timeout question (`after 22.5 s under heavy host load`):
a failure now carries its own evidence, and a host that needs more than 20 s can say so through the
environment variable instead of a code edit.

Verified with `//tests/checks:uart_run_test` (34.0 s) and the emulator tests of the five switched
examples, timing to the line: stm32_cube qemu 0 s / renode 3 s, nrf52_nrfx renode 4 s,
nrf52_zephyr renode 8 s, arduino_stm32 qemu 0 s / renode 4 s, arduino_nrf52 renode 4 s
(all `limit 20 s`).
