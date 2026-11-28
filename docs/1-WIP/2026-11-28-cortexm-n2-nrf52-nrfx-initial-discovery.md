# Initial Discovery: nRF52840 firmware with nrfx and the Nordic MDK, run in Renode

**Changeset**: [2026-11-28-cortexm-n2-nrf52-nrfx.md](./2026-11-28-cortexm-n2-nrf52-nrfx.md)
**Date**: 2026-11-28
**Passes**: 2 (copied from the `#cortexm` whole-work discovery; node-specific passes are appended below)

## Combined Conclusions

**For this node (n2)**: nrfx v4 moved the MDK under `bsp/stable/mdk`; the startup file is `gcc_startup_nrf52840.S`.


- **Request** (2026-11-28): "let's also plan adding NRF52 and STM32 Arduino (and native stacks if such exists) examples". Interview answers: nRF native = **both** (nrfx + CMSIS now, Zephyr as a separate later node); STM32 native = **STM32CubeF4 HAL/LL on an STM32F411**; execution = **both hermetic QEMU and Renode**. The request is the consent for the new external archives below.
- **Compiler**: `developer.arm.com` is unreachable from this machine (HTTP 000 for every Arm GNU Toolchain 14.3/15.2 URL), so the plan pins the **xPack** rebuild of the Arm GNU toolchain from GitHub, which has linux-x64, darwin-arm64 and darwin-x64 builds and publishes sha256 digests. It is the gcc family with `tool_prefix = "arm-none-eabi-"`, the same shape as `examples/esp_idf`'s xtensa gcc.
- **QEMU has no STM32F411 machine.** `qemu-system-arm -machine help` of xPack QEMU 9.2.4 lists `netduinoplus2` and `olimex-stm32-h405` (STM32F405, Cortex-M4F), `b-l475e-iot01a` (STM32L475), `netduino2`, `stm32vldiscovery`. The F405 has the F411's USART1 at `0x40011000`, the same Cortex-M4F core and more flash and RAM, so an F411 image that stays on the reset HSI clock and writes USART1 boots there. QEMU's F405 has no RCC model (reads 0): the firmware must not wait for PLL-ready flags.
- **Renode 1.17.0** has `platforms/cpus/stm32f412.repl` (includes `stm32f4.repl`: `usart1` `0x40011000`, `usart2` `0x40004400`, an `STM32F4_RCC` model) and `platforms/cpus/nrf52840.repl` (`uart0` `0x40002000`, UARTE-compatible). It ships portable builds for linux x86_64 and linux arm64 only (macOS is a `.dmg`), so the Renode tests are Linux-only and macOS runs the rest. 1.17.1 (2026-11-23) is too new.
- **nrfx v4.7.1** carries the nRF52840 MDK: `bsp/stable/mdk/nrf52/nrf52840/{gcc_startup_nrf52840.S,system_nrf52840.c,nrf52840_xxaa.ld}` and `bsp/stable/mdk/common/nrf_common.ld`; config templates under `bsp/stable/templates/`.
- **Zephyr v4.4.2** pins `hal_nordic` `44fd3d44`, `CMSIS_6` `30a859f4`, `cmsis` `512cc7e8` in `west.yml`. Its build is CMake + Kconfig + devicetree + Python generators; see n3.
- **Disk** on the developer machine was at 0.8–4.6 GB free while two stages ran, so no compiler was downloaded at planning; every pin above was hashed by streaming (`curl | sha256sum`) or read from GitHub's asset digests.

### Pins

| Archive | Version | Released | sha256 |
|---|---|---|---|
| xPack GNU Arm Embedded GCC `arm-none-eabi` (linux-x64, darwin-arm64, darwin-x64) | 15.2.1-1.1 | 2026-03-03 | `da6a49ad…1ff6`, `574082d3…d870`, `5be906a5…f1b6` |
| xPack QEMU Arm (linux-x64, darwin-arm64, darwin-x64) | 9.2.4-1 | 2025-10-09 | `203dc2c7…b698`, `2752ae3b…1b6d`, `c8be0221…a140` |
| Renode portable (linux x86_64, linux arm64) | 1.17.0 | 2026-09-07 | `4ba7c68b…a5f`, `e9051578…f1f` |
| ARM CMSIS 6 (Core) | v6.3.0 | 2026-01-12 | `331df740…c5bf7` |
| ST `cmsis_device_f4` | v2.6.11 | 2025-05-20 | `c0dce054…7a0c` (v2.6.12 is 10 days old — too new) |
| ST `stm32f4xx_hal_driver` | v1.8.6 | 2026-11-04 | `cecb60c0…1edc` |
| Nordic `nrfx` (with the MDK under `bsp/stable/mdk`) | v4.7.1 | 2026-11-10 | `5e86e28e…8c0e` (v4.7.0 dropped `mdk/nrf52/system_nrf52.c`, which `system_nrf52840.c` still includes) |
| Zephyr | v4.4.2 | 2026-08-06 | `f7dc23a6…1d54` |
| Zephyr modules at v4.4.2's `west.yml`: `hal_nordic` `44fd3d44`, `CMSIS_6` `30a859f4`, `cmsis` `512cc7e8` | — | — | `c703178d…68e2b`… (full values in MODULE.bazel) |
