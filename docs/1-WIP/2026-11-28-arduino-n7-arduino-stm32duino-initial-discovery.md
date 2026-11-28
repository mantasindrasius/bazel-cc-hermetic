# Initial Discovery: STM32duino 3.1.0 on the Nucleo-F411RE: a board_gen-generated core, a sketch, and UART runs in QEMU and Renode

**Changeset**: [2026-11-28-arduino-n7-arduino-stm32duino.md](./2026-11-28-arduino-n7-arduino-stm32duino.md)
**Date**: 2026-11-28
**Passes**: 3 (copied from the `#arduino` whole-work discovery; node-specific passes are appended below)

## Combined Conclusions

**For this node (n7)**: STM32duino 3.1.0's platform.txt uses `{build.system.path}`, `{build.variant.path}`, `-Wl,--default-script` and a link group; the board is `Nucleo_64` with menu `pnum`.


- **Requirements** come from issue #13 (woodstalk's migration to Bazel 9 + `bazel_cc_hermetic`):
  generated Arduino cores (ESP32 2.x, ESP8266) instead of a hand-written core BUILD per version,
  board menu options, firmware images (`.bin`) and upload/OTA, third-party Arduino libraries, and
  macos-aarch64 + linux-x86_64 hosts for every tool. `.ino` support is optional (planned out: sketches are `.cpp`).
- **The developer's direction** (#arduino interview, 2026-11-28):
  - Arduino-facing rules are **thin wrappers** — `arduino_project` / `arduino_firmware` — over the plain `cc_*` rules.
  - One repo must **mix toolchains** (gcc, zig, Arduino …); where built-in rules cannot pick a toolchain, wrapper rules name it.
  - The **board generator is a `bazel run` binary** written in **Go**; its output (a core BUILD file) is checked into the consumer's repo.
  - Parse like woodstalk/arduino-cli with `github.com/arduino/go-properties-orderedmap` (+ `go-paths-helper`); fix woodstalk's two gaps: boards come from `boards.txt` (not `variants/` folder names) and menu options are selectable (not always `options[0]`).
- **State on `main`** (#bzlmod n1–n6 merged, `2ec0242`):
  - `cc/extensions.bzl` (`archive`/`compiler`/`target` tags), `cc/private/{archive_repo,families,hosts,hub_repo}.bzl`; the hub writes one `cc_toolchain` + `toolchain()` per (target, host) with `exec_compatible_with` from the host and `target_compatible_with` from the target (`hub_repo.bzl:278–340`). There is no per-target platform and no way to pick one of several toolchains that match the same platform, except example-local constraints (as #bzlmod n10 does).
  - `cc/defs.bzl` has one rule, `platform_binary` (transition on `//command_line_option:platforms`, symlinked executable).
  - `examples/arduino_esp32`: arduino-esp32 **1.0.6** + xtensa gcc 5.2.0, a hand-written `esp32_core.BUILD` (SDK component list, defines, `cc_import`s, `-T` scripts) taken from `platform.txt`/`boards.txt` — exactly the hand work the generator must replace.
- **Versions available today**: rules_go 0.65.0 (BCR), gazelle 2.0.0-beta.2 is the newest (pin the newest stable instead), go-properties-orderedmap v1.9.1, go-paths-helper v1.14.0, esptool v5.7.0 (standalone binaries per host), PubSubClient v2.8.
- **#bzlmod still open above `main`**: n7–n10 (#9–#12) edit `.github/workflows/ci-macos.yml` (Linux-only exclusion list) and `docs/features/toolchains.md`; expect small conflicts there when either stack rebases.

## Exploration 1: issue #13 and woodstalk's generators — 2026-11-28

**Agent**: parent (gh, developer's notes)
**Scope**: what is asked and how woodstalk does it today

### Sequence

1. `gh issue view 13` — requirements 1–7, acceptance, out of scope
2. Developer's notes on woodstalk (`build/private/arduino/arduino_impl.bzl:355`, `board_config_gen.go`, `platform_makefile_gen.go`)

### Findings

- woodstalk: `arduino_platform_import_impl` downloads the board package, lists `cores/`, `variants/`, `libraries/` and writes a BUILD per folder; every `variants/` folder becomes an `arduino_platform` (`board_name` = folder name) — `boards.txt` is not read there.
- `board_config_gen.go` reads `boards.txt` with `go-properties-orderedmap`, takes `<board>.*` and **the first option of every menu** (`options[0]`) → JSON; `platform_makefile_gen.go` turns `platform.txt` recipes into a Makefile; bundled libraries compile from source via generated `libraries/<name>/BUILD.bazel`; outside libraries via `github_tag_repository` + `arduino_library_build_file`.
- Gaps to fix: folder-name boards; first-menu-option only.

## Exploration 2: main's toolchain code and the 1.0.6 example — 2026-11-28

**Agent**: parent (git show origin/main)
**Scope**: where toolchain selection and Arduino wiring live

### Inspected files

#### `cc/private/hub_repo.bzl` (outline)

```
def _toolchain_lines(tname, t, host, hostsuffix, repo, fam, archives, tool_owner):   # :278
    ... cc_toolchain( ... )                                                          # :324
    ... toolchain(                                                                   # :334
        exec_compatible_with = HOST_EXEC_COMPATIBLE_WITH[host],                       # :338
        target_compatible_with = t.target_compatible_with,                            # :339
def hub_build_file(archives, compilers, targets):                                     # :344
```

#### `examples/arduino_esp32/esp32_core.BUILD` (head)

```python
# The wiring follows the core's own build description: `platform.txt` (the
# compiler and link recipes) and `boards.txt` (the `esp32` board). ...
_SDK_COMPONENTS = ["config", "app_trace", "app_update", "asio", "bootloader_support", "bt", ...]
```

#### `cc/defs.bzl`

```python
def _platform_transition_impl(settings, attr):
    return {"//command_line_option:platforms": [attr.platform]}
platform_binary = rule(...)
```

### Findings

- Toolchain selection is by platform constraints only; a per-target platform and a selector flag are the missing pieces for "name the toolchain".
- The 1.0.6 core BUILD is ~300 lines of hand-copied `platform.txt` data — the generator's reference output.

## Exploration: STM32duino and Adafruit nRF52 cores — 2026-11-28

**Agent**: planning fork (gh api, streamed sha256)

- STM32duino **3.1.0** (2026-11-12, `63e388a7…20e0`): `platform.txt` needs `{runtime.tools.CMSIS-6.3.0.path}`, `CMSIS_DSP-1.17.0`, `CMSIS_NN-7.0.0`; link: `-Wl,--default-script={build.variant.path}/{build.ldscript} -Wl,--script={build.system.path}/ldscript.ld … -Wl,--start-group {object_files} … -lc -Wl,--end-group -lm -lgcc -lstdc++`. Board `Nucleo_64`, menu `pnum.NUCLEO_F411RE` (cortex-m4, fpv4-sp-d16, hard). Variant `variants/STM32F4xx/F411R(C-E)T`.
- Pins: CMSIS_6 v6.3.0 `331df740…c5bf7`, CMSIS-DSP v1.17.0 `68f1f570…434b`, CMSIS-NN v7.0.0 `cc2c0eb0…81c7`.
- Adafruit_nRF52_Arduino **1.7.0** (2025-05-30, `f63a9b8b…21e4`): submodules `libraries/Adafruit_TinyUSB_Arduino` `9806375c…` (`aabb70bb…0a52`) and `libraries/Adafruit_nRFCrypto` `2be11062…` (`7d037b34…3867`); recipe `-Wl,--start-group {compiler.arm.cmsis.ldflags} -lm {archive} … -Wl,--end-group`; bootloader hexes with SoftDevice under `bootloader/<variant>/`.
- Renode 1.17.0: `platforms/cpus/stm32f412.repl` (`usart1`, `usart2`, STM32F4 RCC), `platforms/cpus/nrf52840.repl` (`uart0` 0x40002000). QEMU 9.2.4: `netduinoplus2` (F405, no RCC model).
