# The nrf52_nrfx example — nRF52840 firmware with nrfx and the Nordic MDK, run in Renode

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/nrf52_nrfx/`, `docs/features/toolchains.md`

Added the nRF52 example (node n2 of the `#cortexm` stack,
PR [#25](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/25)):
`examples/nrf52_nrfx` builds an nRF52840 firmware from Nordic's nrfx
v4.7.1 and its MDK with the xPack arm-none-eabi gcc 15.2.1 — the same
`gcc`-family `cc.compiler` declaration pattern as the STM32 example,
archives for linux x86_64, macOS arm64 and macOS x86_64, each pinned by
`sha256`, and
`env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` against the
relocated gcc 15's absolute prefix resolution (the settled answer of
`docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md`).
The target is not `freestanding` — the MDK startup calls newlib's
`_start` (crt0) — and links with `--specs=nano.specs
--specs=nosys.specs`; nothing comes from the host.

The MDK's `nrf52840_xxaa.ld` is merged with `nrf_common.ld` by a
genrule (`@nrfx//:nrf52840_ld`): ld would look for the `INCLUDE`
target in the working directory or a `-L` path, not beside the script.
nrfx 4 leaves the integration headers to the application — the example
provides `src/nrfx_config.h`, `src/nrfx_glue.h` and `src/nrfx_log.h`
through a `//:nrfx_config` `cc_library`, and nrfx's root `templates/`
directory stays off the include path so its placeholder
`nrfx_glue.h`/`nrfx_log.h` do not shadow them (the placeholder glue
does not define `nrfx_atomic_t`). The nrfx 4 drivers return errno-style
ints (`0` on success), and `main.c` checks `!= 0`. The firmware prints
`nrf52_nrfx: hello from nRF52840 (nrfx + MDK)` on UARTE0 (P0.06,
115200 8N1) in blocking mode; the printed line lives in Data RAM, not
flash, because UARTE is an EasyDMA peripheral and can only transfer
from RAM.

Four tests, in both `fastbuild` and `-c opt`: the ELF is ARM
(`e_machine` 40), its vector table sits at `0x00000000` with initial SP
`0x20040000` and a Thumb reset vector (the shared check
`tests/checks/elf_cortexm_vectors.sh` from n1), its `.symtab` defines
`main`, `Reset_Handler`, `SystemInit` and `nrfx_uarte_init`, and the
Renode UART test (Linux hosts only; QEMU has no nRF52 machine model)
boots the firmware in Renode 1.17.0 portable — pinned as a hermetic
test-tool archive selected by a `config_setting` on the host's
constraints, never a host install — on the `nrf52840` platform
(`uart0` at `0x40002000`). Renode's `NRF52840_UART` model implements
the full UARTE DMA TX including the fake zero-length transfer nrfx's
`prepare_tx` uses to raise `TXSTOPPED`, so no platform override was
needed.

**Verification:** V1-fail→pass — `BAZEL_STARTUP_OPTS=--nohome_rc
tests/run_examples.sh nrf52_nrfx` red at the red commit (`firmware_symbols_test`
failed on the missing `nrfx_uarte_init`, the Renode test on the stub
`main` printing nothing; the ELF tests were characterization), green
after `/green` — 4/4 tests in both modes on linux x86_64, and root
`bazel --nohome_rc build //...` green. The macOS part is the PR's
`example (nrf52_nrfx, macos-*)` checks; Renode is skipped there.
