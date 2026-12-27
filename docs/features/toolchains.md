# Toolchains

## Overview

The `cc` module extension turns compiler archives declared in a consumer's
`MODULE.bazel` into hermetic, registered C++ toolchains. A consumer declares
compiler archives (each pinned by checksum), the compilers that use them and
the target platforms to build for; the extension generates one rule-based
toolchain ([rules_cc](https://github.com/bazelbuild/rules_cc) 0.2.x
rule-based API) per `(target, host)` and registers it. `cc_library`,
`cc_binary` and `cc_test` then build with no host compiler, headers or libc
present — cross targets included, in the same build as host targets, through
the `platform_binary` rule.

## Technical Context

### Problem Statement

A Bazel module that needs a specific C/C++ compiler (clang, gcc, zig, an
Arduino/ESP32 gcc, wasi-sdk, …) either relies on the host toolchain — which
breaks hermeticity and reproducibility — or hand-writes a toolchain per
compiler and platform. There was no single API that takes a compiler archive
and produces registered toolchains for any number of target platforms.

### Target Consumers

- **Bazel module authors** who need reproducible C/C++ builds regardless of
  what is installed on the machine.
- **Cross-compiling projects** (firmware, embedded, wasm) that build for
  several target platforms in one build.
- **Integration point**: the consumer's `MODULE.bazel` (the `cc` extension
  tags), `BUILD` files (`platform_binary`), and `.bazelrc`
  (`BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1`).

## Requirements

### Core Capabilities

- Declare compiler and sysroot archives with URLs and a pinned `sha256`.
- Declare compilers that point at an archive and a family, with per-role tool
  overrides and environment.
- Declare targets (triple, constraints, flags, sysroot, sysroot-relative
  include/library/framework directories, freestanding, static C++ runtime)
  and get one registered toolchain per `(target, host)`.
- Toolchain selection is lazy per host: only the archive variant for the
  current host downloads.
- Build a target's binary for another platform in the same build with
  `platform_binary`.
- Pick a toolchain by the name of its `cc.target` with
  `cc_target_binary`/`cc_target_test` and the `//cc:toolchain` flag —
  including two toolchains that target the same platform (see
  [Selecting a toolchain by name](#selecting-a-toolchain-by-name)).
- Invalid declarations (an unknown archive/compiler/sysroot, duplicate
  names, a name containing `__`, unpinned archives) fail at module
  resolution with a message naming the problem.
- A library module declares and registers its own toolchains — its names
  are scoped `<module>__<name>`, and the root can drop them with
  `cc.exclude_module` (see
  [Toolchains from library modules](#toolchains-from-library-modules)).

### Developer Experience

- Clear attribute names and validation errors that name the offending tag.
- A minimal working example: [`examples/zig`](../../examples/zig) — host
  builds, cross builds (linux aarch64, macOS aarch64), freestanding wasm32,
  compilation modes and a static C++ runtime, with no host compiler.
- A clang example: [`examples/clang`](../../examples/clang) — a linux x86_64
  binary built against a Debian sysroot (not the host's glibc), a second
  linux x86_64 target whose C++ runtime is linked statically against the
  gcc 14 toolchain tree (see
  [A static C++ runtime from a gcc install](#a-static-c-runtime-from-a-gcc-install)
  below), and a freestanding wasm32 module, all with the same prebuilt
  clang.
- A gcc example: [`examples/gcc`](../../examples/gcc) — a linux x86_64
  binary built with a prefixed crosstool-NG gcc 14 whose sysroot (glibc
  2.27) ships inside the compiler archive.
- A WASI example: [`examples/wasi`](../../examples/wasi) — C and C++ modules
  built for `wasm32-wasip1` with wasi-sdk (a clang-family compiler) against
  a separate wasi-sysroot archive, run by a pinned wasmtime in the tests.
  The target needs three attributes on top of the sysroot:
  `sysroot_include_dirs` naming the libc++ include directory inside the
  wasi-sysroot archive itself (`include/wasm32-wasip1/noeh/c++/v1` — the
  sysroot's own `include/c++/v1` anchor is deliberately empty, and archive
  repositories keep every empty directory with a placeholder file so it
  survives in action sandboxes, where clang's WASI driver would otherwise
  emit no C++ include path),
  `cxxopts = ["-fno-exceptions"]` (the noeh libc++ the driver links defines
  no `__cxa_throw`), and `static_cxx_runtime = False` (WASI ships only
  static libraries, so the family's `-static-libstdc++` is a no-op warning).
- An Arduino ESP32 example — with the Arduino framework rules
  (`arduino_project`, the core generator `board_gen`, the image, upload and
  OTA rules) — lives in its own module,
  [`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework),
  which builds on this module's toolchains. Its xtensa targets use the
  gcc family with `tool_prefix` on the xtensa gcc archives, `freestanding
  = True` and the constraints `@platforms//cpu:xtensa` +
  `@platforms//os:none`, the same shape the ESP-IDF example below uses.
- An ESP-IDF example: [`examples/esp_idf`](../../examples/esp_idf) — a pure
  ESP-IDF app (`app_main`, a FreeRTOS task, `ESP_LOGI`) built with
  Espressif's current xtensa gcc and linked with Espressif's prebuilt
  ESP-IDF 5 libraries into a complete Xtensa ELF, no Arduino involved. The
  target uses the gcc family with `tool_prefix = "xtensa-esp32-elf-"` on
  the xtensa gcc 14.4.0 archive (`esp-14.4.0_20261030`, the toolchain of
  the arduino-esp32 3.3.13 release / ESP-IDF 5.5), `freestanding = True`
  and the constraints `@platforms//cpu:xtensa` + `@platforms//os:none`.
  The gcc 14 dynconfig compilers resolve their own install prefix
  absolutely, which would put machine-specific absolute paths into every
  depfile — the compiler declares
  `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` through the
  `{archive_root}` placeholder of `cc.compiler(env = …)` (the archive
  repository's root, substituted as a directory label; see
  [Architecture](../architecture.md)) to keep the depfiles
  archive-relative. The prebuilt ESP-IDF libraries for esp32
  (`esp32-libs` 3.3.13 from the same arduino-esp32 release: `include/`,
  148 `lib/*.a` plus the `bt`, `phy` and `rtc` archives the package ships
  in `ld/`, the `qio_qspi/libspi_flash.a` flash-mode variant, the
  `ld/*.ld` linker scripts and the shipped `qio_qspi` sdkconfig) are an
  `http_archive` with the example's own `idf.BUILD`: its lists — the
  target's `copts`/`cxxopts` derived from the package's
  `flags/c_flags`/`flags/cpp_flags` (the flags shared by the C and C++
  lists go to `copts`, the C++-only ones to `cxxopts`, and the quoted
  defines join the `copts` with backslash escapes), the include
  directories, defines and link flags from `flags/*`, the libraries, and
  the linker scripts — are generated from those files' content, the same
  recipe `idf.py` would produce. The binary declares the linker scripts as
  `additional_linker_inputs`, and `run_examples.modes` drops the
  `--force_pic` mode (an ESP32 ELF is not a PIE).
- An STM32 example: [`examples/stm32_cube`](../../examples/stm32_cube) —
  an STM32F411 firmware built with the xPack arm-none-eabi gcc 15.2.1 (a
  `gcc`-family compiler with `tool_prefix = "arm-none-eabi-"` on the
  constraints `@platforms//cpu:armv7e-mf` + `@platforms//os:none`). The
  target is deliberately not `freestanding`: that would render
  `-nostdlib`, and the startup needs gcc's crti/crtn plus the archive's
  own newlib-nano (`--specs=nano.specs --specs=nosys.specs`) — nothing
  comes from the host. The relocated xPack gcc 15 declares
  `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}`, like the
  ESP-IDF example. The firmware stays on the reset HSI clock (QEMU's
  STM32F405 machine has no RCC model) and prints one line on USART1
  (PA9, AF7) from ST's CMSIS device files and LL drivers
  (`cmsis_device_f4` 2.6.11, `stm32f4xx_hal_driver` 1.8.6, CMSIS 6 Core
  from ARM-software), linked by the example's own `stm32f411xe.ld`. Its
  tests execute the firmware: ELF checks through `platform_binary`
  (e_machine 40, the vector table at `0x08000000` with the initial SP in
  RAM and a Thumb reset vector — a shared check in
  `tests/checks/elf_cortexm_vectors.sh` — and the
  `main`/`Reset_Handler`/`SystemInit`/`LL_USART_Init` symbols), and two
  UART tests that boot it in emulators pinned as hermetic test-tool
  archives, selected by a `config_setting` on the host's constraints,
  never a host install: xPack QEMU (`netduinoplus2` — QEMU has no F411
  model; F405 shares USART1 at `0x40011000`) on every host, and Renode
  (`stm32f412`, Linux hosts only) where it passes when the printed line
  appears on USART1. Both run the shared
  `@bazel_cc_hermetic//tests/checks:uart_run.sh` runner (see
  [Emulator UART tests](#emulator-uart-tests) below).
- An nRF52 example: [`examples/nrf52_nrfx`](../../examples/nrf52_nrfx) —
  an nRF52840 firmware built from Nordic's nrfx v4.7.1 drivers and their
  MDK (the GCC startup, the system file and the linker scripts) with the
  same xPack arm-none-eabi gcc 15.2.1 as the STM32 example (a `gcc`
  -family compiler, `tool_prefix = "arm-none-eabi-"`, the constraints
  `@platforms//cpu:armv7e-mf` + `@platforms//os:none`, the same
  `GCC_EXEC_PREFIX` `env`). The target is not `freestanding`: the MDK
  startup calls newlib's crt0. The MDK's `nrf52840_xxaa.ld` is spliced
  with `nrf_common.ld` by a genrule (ld would not find the `INCLUDE`
  target on its own). nrfx 4 leaves its integration headers to the
  application: the example provides `nrfx_config.h`, `nrfx_glue.h` and
  `nrfx_log.h` under `src/`, and nrfx's own `templates/` directory stays
  off the include path so its placeholder glue does not shadow them; the
  nrfx 4 drivers return errno-style ints (`0` on success). The firmware
  prints `nrf52_nrfx: hello from nRF52840 (nrfx + MDK)` on UARTE0
  (P0.06, 115200 8N1) with the nrfx UARTE driver in blocking mode — the
  printed line lives in Data RAM, not flash, because UARTE is an
  EasyDMA peripheral and cannot transfer from flash. Its tests execute
  the firmware: ELF checks through `platform_binary` (`e_machine` 40,
  the vector table at `0x00000000` with initial SP `0x20040000` and a
  Thumb reset vector — the shared
  `tests/checks/elf_cortexm_vectors.sh` — and the
  `main`/`Reset_Handler`/`SystemInit`/`nrfx_uarte_init` symbols), and a
  Renode UART test (`nrf52840` platform, `uart0` at `0x40002000`,
  Linux hosts only — QEMU has no nRF52 machine model) that passes when
  the printed line appears on `uart0`.
- A Zephyr example: [`examples/nrf52_zephyr`](../../examples/nrf52_zephyr) —
  Zephyr v4.4.2's `hello_world` on the nRF52840, built the exported way: a
  `bazel run //:zephyr_gen` generator configures Zephyr once for
  `nrf52840dk/nrf52840` with Zephyr's own CMake and ninja — every tool
  pinned as an archive with a sha256 (CMake 3.31.12, ninja 1.13.2, a
  python-build-standalone CPython 3.12.16 whose wheels are unpacked by a
  `python_env` repository rule straight from a sha256-pinned lock file,
  pip never runs) — and an exporter turns the compile commands, the ninja
  link rules and the generated tree into a checked-in
  `zephyr.generated.BUILD` + `generated/` (Kconfig `autoconf.h`,
  `devicetree_generated.h`, the syscall headers, `offsets.h`, the linker
  scripts), the same review-it-in pattern
  [`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework)'s
  core generator uses. The
  export maps every machine path of the configuring build to a
  repository-relative path or a bare include-resolved name, so no
  `external/…` path or host path is checked in. An up-to-date test re-runs
  the generator into a temporary directory and diffs against the checked-in
  files. Zephyr's own CMake emits a preliminary link before its final one,
  and the ISR table its `gen_isr_tables.py` writes carries the addresses of
  the link it read — meaningless in another link of the same objects — so
  the example links two-stage, like Zephyr's own build: `//:app_pre0`
  links the export's preliminary script, a genrule runs Zephyr's own
  `gen_isr_tables.py` with the pinned Python over that preliminary link,
  and `//:app` links the final script with the regenerated table. The
  kernel and the app compile with the export's flags against the xPack
  arm-none-eabi gcc 15.2.1 of the other Cortex-M examples, and the
  firmware prints `Hello World! nrf52840dk/nrf52840` on UARTE0 in Renode
  (`nrf52840` platform, Linux hosts only — QEMU has no nRF52 machine
  model). The generator's tools are Linux x86_64 only, and the two-stage
  link makes even the app's build need the pinned Linux CPython, so the
  example runs on Linux hosts; macOS is excluded in
  `.github/workflows/ci-macos.yml` with the reason written there.
- A conformance example: [`examples/conformance`](../../examples/conformance) —
  one test per aspect of the toolchain API (see
  [Conformance](#conformance) below), across two compilers and three
  targets in one module.
- A cross-host example: [`examples/cross_host`](../../examples/cross_host) —
  three toolchains build `hello` and a `selftest` for linux aarch64 on an
  x86_64 host, and CI executes the binaries on GitHub's arm64 runner (see
  [Cross-host builds](#cross-host-builds) below).
- A Windows example: [`examples/windows_gnu`](../../examples/windows_gnu) —
  llvm-mingw's clang builds C and C++ programs and a DLL for Windows x86_64
  and arm64 from Linux, macOS and Windows hosts, and CI executes the programs
  on Windows (see [Windows targets](#windows-targets) below).
- An MSVC example: [`examples/windows_msvc`](../../examples/windows_msvc) —
  the same hosts and CPUs with Microsoft's C runtime and Windows SDK (see
  [MSVC targets](#msvc-targets) below).
- An example with Microsoft's own compiler:
  [`examples/windows_msvc_cl`](../../examples/windows_msvc_cl) — the same CPUs
  from Windows hosts (see [Microsoft's own compiler](#microsofts-own-compiler)
  below).
- A multi-toolchain example:
  [`examples/multi_toolchain`](../../examples/multi_toolchain) — one
  workspace registers zig (host and linux aarch64), Chromium clang (linux
  aarch64) and wasi-sdk, and every binary names its toolchain with
  `cc_target_binary`/`cc_target_test` — two toolchains match linux aarch64
  and the target name alone picks between them (see
  [Selecting a toolchain by name](#selecting-a-toolchain-by-name) below).
  One `cc_library` (`//lib:shared`) is built by three of the toolchains and
  every build prints the same line; the host and WASI runs are tests, and
  CI builds and runs the aarch64 binary on GitHub's arm64 runner
  (`.github/workflows/multi-toolchain.yml`).

### Emulator UART tests

The Cortex-M examples' UART tests all boot their firmware through one
shared runner, `tests/checks/uart_run.sh`, consumed from the module as
`@bazel_cc_hermetic//tests/checks:uart_run.sh` — QEMU (`-serial file:`)
and Renode (`CreateFileBackend`) write the UART to a file, and the runner
polls it, passing as soon as the expected line appears. The runner reports
how long the line took, in the log on success and on timeout:

```
ok: renode printed 'stm32_cube: hello from STM32F411 (CMSIS + LL)' after 3 s (limit 20 s)
FAIL: renode did not print '…' after 22 s (limit 20 s). UART output: …
```

The limit is the `UART_RUN_TIMEOUT` environment variable, in seconds
(default 20), so a slow host can raise it without editing a test. The
runner's Renode mode can also load a hex image before the ELF (a sixth
argument — `bazel_arduino_framework`'s nRF52 examples load the softdevice
this way). The
runner itself is exercised by `//tests/checks:uart_run_test` against a
fake emulator, no QEMU or Renode needed.

### Cross-host builds

Building on one machine for another is the same API as any other target —
declare a target whose triple and constraints name the target platform, and
build it with `platform_binary`. [`examples/cross_host`](../../examples/cross_host)
builds for linux aarch64 on an x86_64 host with three toolchains:

- **zig** — the zig archive cross-builds aarch64 out of the box
  (`triple = "aarch64-linux-gnu.2.28"`, the glibc floor keeps the binaries
  runnable on the CI runner and older arm64 hosts).
- **Chromium's prebuilt clang** with Chromium's Debian bullseye arm64
  sysroot as a separate `cc.archive`. The sysroot ships no `libstdc++.a`,
  so the target sets `static_cxx_runtime = False` and the binary links the
  C++ runtime dynamically — it runs wherever a `libstdc++.so.6` is present,
  such as the CI runner.
- **crosstool-NG gcc 14** (`aarch64-rpi3-linux-gnu`, generic ARMv8-A) with
  its sysroot (glibc 2.27, static `libstdc++.a`) inside the compiler
  archive, selected with `tool_prefix = "aarch64-rpi3-linux-gnu-"`.

**Selecting among toolchains for one platform.** Several toolchains may
target the same platform. The module's own selection mechanism is the
target name (see
[Selecting a toolchain by name](#selecting-a-toolchain-by-name) below).
The cross-host example predates it and picks with a local, public
`constraint_setting` `//:compiler` instead: one `constraint_value` per
toolchain; each `cc.target`'s
`target_compatible_with` carries its own value and each `platform()`
(`linux_aarch64_zig`, `linux_aarch64_clang`, `linux_aarch64_gcc`) selects
one, so each `platform_binary` builds with exactly one toolchain. The
constraint values are `//visibility:public` because the extension's
generated toolchains (in the `@cc_toolchains` repository) reference them.

**Proving the binaries run.** An ELF header check only proves the binary
*looks* like the target architecture. The example's local tests check the
ELF machine type (183, aarch64) of all six binaries; CI goes further —
`.github/workflows/cross-host.yml` builds the six binaries on an x86_64
runner and uploads them as one artifact, and a second job executes them on
GitHub's arm64 runner (`ubuntu-24.04-arm`, free for public repositories):
each `selftest` must exit 0 on an aarch64 kernel (`uname` is checked at run
time) and print `cross-host selftest ok: <toolchain> on aarch64`, and each
`hello` must print `Hello, cross-host!`. The `selftest` also exercises the
C++ runtime (strings, containers, exceptions, the statically linked libc++
for zig and gcc) and each binary checks at compile time that the compiler
that built it is the one the target declared, so a binary that only looks
right fails in CI, not in front of a user on real arm64 hardware.

### Windows targets

A `cc.target` with `@platforms//os:windows` in its `target_compatible_with`
builds Windows programs. Its toolchains name executables `<name>.exe` and
shared libraries `<name>.dll`, and `platform_binary`, `cc_target_binary` and
`cc_target_test` keep the `.exe` extension on their own output.

An [llvm-mingw](https://github.com/mstorsjo/llvm-mingw) archive is a complete
compiler for the MinGW-w64 (GNU) ABI: a `clang`-family compiler with the
Windows headers, the C runtime import libraries and libc++ inside, so the
target needs no sysroot:

```python
cc.compiler(name = "llvm_mingw", archive = "llvm_mingw", family = "clang")
cc.target(
    name = "windows_x86_64",
    compiler = "llvm_mingw",
    linkopts = ["-static"],  # no libc++ or libunwind DLL beside the program
    target_compatible_with = ["@platforms//cpu:x86_64", "@platforms//os:windows"],
    triple = "x86_64-w64-windows-gnu",
)
```

The triple is `<arch>-w64-windows-gnu` (or `<arch>-w64-mingw32`) with the
architecture `aarch64`, `armv7`, `i686` or `x86_64`. An action gets the
headers and runtimes of its own architecture only. The example builds and
runs x86_64 and arm64; the other two are not tested.

### MSVC targets

Most prebuilt Windows libraries use the MSVC ABI, which C++ code built for
MinGW-w64 cannot link with. The `clang-cl` family builds for it with clang,
`lld-link` and `llvm-lib` from an LLVM archive, on every supported host:

```python
cc.compiler(name = "clang_cl", archive = "llvm_mingw", family = "clang-cl")
cc.target(
    name = "msvc_x86_64",
    compiler = "clang_cl",
    target_compatible_with = ["@platforms//cpu:x86_64", "@platforms//os:windows"],
    triple = "x86_64-pc-windows-msvc",  # or aarch64-pc-windows-msvc
)
```

The headers and libraries are Microsoft's: the Visual C++ runtime and the
Windows SDK, which the `windows_support` module downloads in pinned versions.
Microsoft requires you to accept its licenses, so an MSVC build fails until
you set both variables, for example in your own `.bazelrc`:

```
common --repo_env=BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA=1
common --repo_env=BAZEL_WINDOWS_SDK_EULA=1
```

The first accepts the
[Visual Studio license](https://visualstudio.microsoft.com/license-terms), the
second the [Windows SDK license](https://learn.microsoft.com/legal/windows-sdk/license).
Other targets need neither, and download nothing from Microsoft.

- **Flags** are `cl.exe`-style: a target's `copts` and `linkopts` take `/W4` or
  `/SUBSYSTEM:WINDOWS`. Clang's own `-W` flags work in `copts` too.
- **C runtime:** `static_cxx_runtime = True` (the default) links it into the
  program (`/MT`), and False uses its DLLs (`/MD`). Debug builds use the same
  release runtime, because Microsoft does not allow redistributing the debug one.
- **Debug information** of a `-c dbg` build is in a `.pdb` file.
- **Not supported:** `sysroot`, `include_dirs`, `lib_dirs`, `gcc_install_dir` and
  `freestanding`, which fail with a message naming the target, and import
  libraries for the DLLs you build.
- An installed Visual Studio is never used.

#### Microsoft's own compiler

Some code compiles only with `cl.exe`. The `msvc` family builds with it, and
with Microsoft's `link.exe` and `lib.exe`:

```python
cc.compiler(name = "msvc", family = "msvc")
cc.target(
    name = "cl_x86_64",
    compiler = "msvc",
    target_compatible_with = ["@platforms//cpu:x86_64", "@platforms//os:windows"],
    triple = "x86_64-pc-windows-msvc",  # or aarch64-pc-windows-msvc
)
```

There is no `cc.archive`: the module downloads the compiler from Microsoft, in
the same version as the runtime. The Visual Studio license covers it, so it
needs the same two variables as above.

- **Hosts:** Windows x86_64 and arm64, each with a compiler built for it, and
  each builds for both CPUs. The compiler is a Windows program, so on Linux and
  macOS a build finds no toolchain; `clang-cl` builds for the MSVC ABI there.
- **Flags, C runtime, debug information** and what is not supported are as
  listed above, without clang's `-W` flags.
- **Reproducible output:** programs and DLLs of a default or `-c opt` build hold
  no dates and no paths of the build machine. Object files name their own absolute path, so an action that
  uses them is not shared between machines that build in different directories.
- **Telemetry:** the download includes `vctip.exe`, which the compiler starts to
  send usage data to Microsoft. The module deletes it.
- Building `<name>.stripped` fails: Microsoft has no strip tool, and debug
  information is in the `.pdb` file already.

### Emscripten

The `emscripten` family builds with `emcc` from an Emscripten release.
[`examples/emscripten`](../../examples/emscripten) is a working example.

- `emcc` is a Python program that starts node. `cc.compiler(python = …, node = …)`
  names a `cc.archive` for each, so neither comes from the machine.
- A `cc_binary` is one JavaScript file without an extension, with the WebAssembly
  module inside it (`-sSINGLE_FILE=1`): Bazel would drop a second file.
  `emscripten_module` links `<name>.js` and `<name>.wasm`.
- The system libraries are the ones the release ships prebuilt. A link that needs
  another variant fails; nothing is built into the archive.
- C++ exceptions need `-fexceptions` in both `copts` and `linkopts`, as always with
  `emcc`.
- `opt` links with `-O2` and `dbg` with `-g`: `emcc` optimizes the module and
  its JavaScript at link time.
- A release holds about 13,000 files, and all of them are inputs of every
  action. The example leaves out the ones `emcc` does not read with `keep`.
- A `cc_test` has no program that starts it: run the output with node from an
  `sh_test`, as the example does.
- The family does not run on Windows hosts: its launchers are `sh` scripts.

### Windows hosts

`cc.archive(host = "windows-x86_64")` and `"windows-aarch64"` declare the
archive a Windows machine uses, and its toolchains run on that machine only.
Fetching an archive runs no program, so it needs no POSIX tools.

The tools of a Windows archive are `.exe` files. A family's tool path and a
`tools` override name the tool without the extension (`bin/clang` is
`bin/clang.exe` there), so one `cc.compiler` serves every host. A path that
already ends in `.exe`, `.bat` or `.cmd` is kept.

Every family runs on Windows. zig needs a launcher for each tool, a `sh` script
on other hosts; on Windows it is a small program that the first build compiles
with the archive's own zig. It does the same as the scripts and needs no shell.
Its cache is below `%TEMP%\zig-cache`.

Compiler archives hold long paths. This repository's CI starts Bazel with
`--output_user_root=C:/b` to stay under the Windows path limit.

### Selecting a toolchain by name

A workspace may register several toolchains for the same platform — the
multi-toolchain example has zig and clang both targeting linux aarch64.
`platform_binary` selects by platform constraints, which cannot tell two
such toolchains apart. The `cc` extension therefore also generates, per
`cc.target`:

- a constraint value `@cc_toolchains//:target_<name>` on the hub's
  `target` constraint setting, carried by a `platform()` named after the
  target (`@cc_toolchains//:<target>`, the target's
  `target_compatible_with` plus its constraint value), so a consumer can
  transition to a target's platform without declaring constraints of its
  own; and
- selection state on the string flag
  `@bazel_cc_hermetic//cc:toolchain` (default empty): every generated
  `toolchain()` carries `target_settings` that match when the flag is
  empty — resolution is exactly as before — or equals that target's name,
  or when the target platform carries that target's constraint value, so a
  named target excludes every other toolchain, including ones that match
  the same platform.

The `--platforms` transition alone therefore picks a target's toolchain:
`--platforms=@cc_toolchains//:esp8266` resolves the esp8266 toolchain even
when a second target (esp32) shares its cpu and os. A custom `platform()`
of only cpu and os still matches every hub toolchain of its platform, as
before (the setting's `target_any` default applies to platforms that name
no target value); to select **one** of several same-cpu/os targets, the
custom platform adds the target's constraint value
`@cc_toolchains//:target_<name>` to its `constraint_values`. The target
name `any` is reserved — `cc.target(name = "any")` fails at module
resolution, because it would collide with the setting's `target_any`
default value.

Two thin wrapper rules use the pair and build with exactly the named
target's toolchain:

- `cc_target_binary(name, target, binary)` — builds `binary` (e.g. a
  `cc_binary`) with the toolchain of the `cc.target` named `target` and
  returns it (executable, runfiles), like `platform_binary` but picked by
  name;
- `cc_target_test(name, target, test)` — runs `test` (e.g. a `cc_test`)
  built with that toolchain.

An unknown `target` name is an analysis-time error whose message names the
target and lists the declared `cc.target`s (assertable with an analysis
test). `cc_target_binary`/`cc_target_test` work wherever the module's hub
is visible: a module that runs the extension `use_repo`s its own hub
(`use_repo(cc, "cc_toolchains")`), which is what `cc/defs.bzl` itself
loads `@cc_toolchains//:targets.bzl` through.

The hub also generates, per `cc.target`, an `objcopy_<target>` alias —
`@cc_toolchains//:objcopy_<target>` — that resolves to the objcopy of the
**target's own toolchain** (the `cc_tool` the target's compiler family
declares for the `objcopy` role), selected per host by the exec
constraints of the host the build runs on. A rule that runs a
target-architecture binary tool (e.g. the flash-image formats of
[`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework):
`objcopy -O binary`/`-O ihex` over an ARM ELF) names the alias instead of spelling the
host- and prefix-dependent `cc_tool` label, and never falls back to a host
objcopy. A family without the role (zig strips through its own driver)
generates no alias, so a consumer fails with a message that names the
family rather than with a missing label.

`targets.bzl` additionally exports `TARGET_FAMILIES` (target name →
compiler family) and `FAMILIES_WITH_OBJCOPY` (the families whose tool
table carries the `objcopy` role, rendered from the family tables so the
two cannot drift) — the checks a macro makes before it names an
`objcopy_<target>` alias.

### Toolchains from library modules

Any module may declare `cc` tags, not only the root. A library module that
needs a specific compiler declares its own archives, compilers and targets,
so its consumers write none of them.

**Naming.** The root module's names stay bare. A non-root module's names
are scoped `<module>__<name>` in everything the extension generates: the
archive repositories (`cc_archive_<module>__<archive>_<host>`), the hub's
toolchains and `objcopy_<…>` alias, the platform
`@cc_toolchains//:<module>__<target>`, the constraint value
`@cc_toolchains//:target_<module>__<target>`, the
`@bazel_cc_hermetic//cc:toolchain` flag value and the
`cc_target_binary`/`cc_target_test` `target` argument. Two modules may
declare the same name — each gets its own scoped key, so collisions are
impossible by construction.

**References stay inside the module.** A non-root module's
`cc.compiler(archive = …)`, `cc.target(compiler = …)` and
`cc.target(sysroot = …)` name that module's own archives and compilers, by
their unscoped names. Cross-module references are not supported (the root
that wants a library's compiler declares the same archive; the download is
shared through the `sha256`).

**`__` is reserved.** No archive, compiler or target name of any module may
contain `__` — a declaration that does fails at module resolution with
`has '__' in its name, which is reserved for module-scoped names`.

**Registration from the library.** `@cc_toolchains//:all` holds the
toolchains of the root and of every non-excluded module. A library may
`use_repo(cc, "cc_toolchains")` and
`register_toolchains("@cc_toolchains//:all")` in its own `MODULE.bazel`,
so a consumer that registers nothing still gets the library's toolchains.

**Exclusion.** The root module can drop a library's toolchains with

```starlark
cc.exclude_module(name = "my_lib")
```

The named module's `cc` tags are skipped as if it declared none — no
archive repository, no toolchain, no `TARGETS` entry. The tag is
root-only (a non-root module using it fails), and naming a module that is
not a non-root module declaring `cc` tags fails with the sorted list of
the modules that do.

**Constraints.** A target's `target_compatible_with` labels resolve in the
hub's repository mapping — bazel_cc_hermetic's dependencies — so a library
can name constraints of this module's dependencies (use
`@platforms//cpu:…`/`@platforms//os:…`), but not a label in its own
repository by its apparent name.

[`examples/library_module`](../../examples/library_module) exercises the
whole feature: the root and two library modules each declare an archive
`zig`, a compiler `zig` and a target `linux_aarch64`; a third library is
excluded; only the libraries register toolchains, and every binary proves
with a compile-time owner string which module's toolchain built it.

### A static C++ runtime from a gcc install

`static_cxx_runtime = True` on a clang target links `-static-libstdc++`,
but the runtime it links must come from the build, not the host: clang
resolves the gcc install that carries the crt objects and libgcc a static
link needs by scanning host gcc installations unless the driver is told
otherwise. When the sysroot archive is a whole toolchain tree that carries
the gcc install next to its glibc sysroot — a crosstool-NG gcc archive —
two attributes name both pieces relative to the archive root:

- `sysroot_dir` — what `--sysroot` points at (the glibc sysroot inside
  the tree); empty means the archive root itself;
- `gcc_install_dir` — the gcc install (`lib/gcc/<triple>/<version>`)
  passed as clang's `--gcc-install-dir` on every compile and link action;
  only the clang family supports the flag.

The libstdc++ headers still go through `sysroot_include_dirs`, which also
puts them into the compile actions' inputs — the include paths clang
derives from the install dir climb out of the install subdirectory.
[`examples/clang`](../../examples/clang) declares the same crosstool-NG
gcc 14 archive as [`examples/gcc`](../../examples/gcc) (same URL and
`sha256`, no new upstream dependency) as a second sysroot and selects the
static target with a local `constraint_setting` — two clang toolchains
match linux x86_64, and each `cc.target`'s `target_compatible_with`
carries its own constraint value:

```starlark
cc.target(
    name = "linux_x86_64_static",
    compiler = "clang",
    static_cxx_runtime = True,
    sysroot = "gcc14_sysroot",
    sysroot_dir = "x86_64-bionic-linux-gnu/sysroot",
    gcc_install_dir = "lib/gcc/x86_64-bionic-linux-gnu/14.4.0",
    sysroot_include_dirs = [
        "x86_64-bionic-linux-gnu/include/c++/14.4.0",
        "x86_64-bionic-linux-gnu/include/c++/14.4.0/x86_64-bionic-linux-gnu",
        "x86_64-bionic-linux-gnu/include/c++/14.4.0/backward",
    ],
    target_compatible_with = [
        "@platforms//cpu:x86_64",
        "@platforms//os:linux",
        "@@//:static_cxx_runtime",
    ],
    triple = "x86_64-linux-gnu",
)
```

The resulting binary names no `libstdc++.so` in its dynamic section and
runs with no host runtime present (`//:static_cxx_runtime_test`).

### Darwin framework directories from a sysroot

A macOS SDK used as a target's `sysroot` keeps its frameworks at
`System/Library/Frameworks/<Name>.framework/Headers`, and `--sysroot` stops
the driver from searching the host's framework paths, so
`#include <CoreFoundation/CFTimeZone.h>` fails even though the framework sits
inside the sysroot archive. `sysroot_framework_dirs` names framework
directories relative to the sysroot archive's root: each entry becomes
`-iframework <dir>` on compile actions (a system framework search path, the
framework counterpart of `-isystem`) and `-F <dir>` on link actions, so
framework includes resolve the native way — no symlinks invented in the
archive. Like the other sysroot-relative directory attributes, setting it
without `sysroot` fails at module resolution.

```starlark
cc.target(
    name = "macos_aarch64",
    compiler = "zig",
    sysroot = "sdk",
    sysroot_framework_dirs = ["System/Library/Frameworks"],
    target_compatible_with = ["@platforms//cpu:aarch64", "@platforms//os:macos"],
    triple = "aarch64-macos",
)
```

The other half of the macOS-SDK recipe — the library search path
(`usr/lib`) and a verified end-to-end recipe on a macOS host — is still
open work (recorded as a TODO record).

### File names with glob characters, and pruning an archive (`keep`)

An archive repository exports its files through `glob()` patterns in a
generated BUILD file, and a Bazel glob has no escape syntax. An archive
whose file names hold a character no target name or glob pattern can carry
still loads: the repository rule removes such files from the extracted
tree before the BUILD file is written — `"` `:` `\` (never legal in a
target name) and the wildcards `*` `?` (wildcards in a pattern; a `**`
inside a name would be a loading error). What is removed is man pages,
systemd units and the like, nothing compilation reads. `[` and `]` are
matched literally by Bazel globs, so a file such as
`usr/share/man/man1/[.1` — which a macOS SDK ships — stays a file of the
repository. The issue asked for these names to be escaped; Bazel 9.3.3
globs offer no escape syntax, so removal is the only sound handling.

`keep` prunes a large archive to the subtrees a target needs. Each entry
is an archive-relative path prefix (after `strip_prefix`); everything
else is deleted from the extracted tree before the BUILD file is
generated, so the repository's size on disk shrinks too. Empty keeps the
whole archive:

```starlark
cc.archive(name = "macos_sdk", host = "macos-aarch64",
           urls = ["https://…/MacOSX14.5.sdk.tar.xz"],
           sha256 = "…",
           keep = [
               "System/Library/Frameworks",
               "usr/lib",
           ])
```

The empty-directory keeping is unaffected inside the kept subtrees: the
pruning runs before the empty-directory scan, so only directories of the
kept subtrees get a placeholder file and a `keep` that removed a subtree
keeps its directories from coming back.

Each entry is validated before anything is pruned. An entry holding a
glob character (`*`, `?`, `[`) fails the fetch — `keep` takes path
prefixes, and the error names the plain prefix to use instead
(`keep entry 'include/**' is a glob; keep takes path prefixes — use 'include'`).
A prefix that matches no path of the extracted archive (after
`strip_prefix`) fails too (`keep prefix 'nope' matches nothing in the
archive`). A wrong `keep` is therefore a fetch-time error naming the
entry, not a silently emptied archive discovered later in a distant link.

### Hermeticity

- The generated toolchains run only binaries from the declared archives —
  never the host compiler, host headers or host libc. Consumers set
  `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` so Bazel never detects a
  host toolchain.
- Compiler include/library paths point only into the downloaded archive.
- Builds are reproducible across days: every compiler family redacts
  `__DATE__`, `__TIME__` and `__TIMESTAMP__` to the literal `redacted`
  through its default args (`-Wno-builtin-macro-redefined` plus the three
  `-D` overrides), so a binary built today and one built next week are
  byte-identical, and sources that expand the macros still compile in
  `-c opt` (zig's driver promotes `-Wdate-time` to an error there without
  the redaction). [`examples/zig`](../../examples/zig) pins it with
  `//:date_redacted_test`, which fails unless all three macros expand to
  `redacted`.

### Conformance

[`examples/conformance`](../../examples/conformance) pins each aspect of the
toolchain API with its own test — one aspect per test, with a compile-time or
byte-level assertion — across two compilers in one module (zig for the linux
x86_64 and linux aarch64 targets, Chromium clang for wasm32) and five run
modes: `tests/run_examples.sh conformance` runs the suite in `fastbuild`,
`-c opt`, `-c dbg`, a `--force_pic` build, and a command-line-flags mode.
The aspects the API guarantees, and the test that pins each:

| Guaranteed aspect | Test(s) |
|---|---|
| Per-target `copts` reach C and C++, `cxxopts` reach C++ only (`-std=c++20`), and `include_dirs` are on the include path — and no other target's flags leak in | `//:target_flags_cxx_test`, `//:target_flags_c_test` |
| Per-target `linkopts` reach the link (`-Wl,-u` pulls an otherwise unreferenced archive member in) | `//:target_linkopts_test` |
| A second target of the same compiler gets only its own flags (cross target, ELF aarch64) | `//:aarch64_target_test` |
| A second compiler in the same module builds its own target with its own flags (clang 24, wasm32) | `//:second_compiler_test` |
| A `cc_library`'s `copts` stay private, `defines` propagate to dependents, `local_defines` do not, and `strip_include_prefix` works | `//:rule_flags_test` |
| Flag order is toolchain < target < rule: a rule's `-UNDEBUG` beats opt's `-DNDEBUG` | `//:flag_order_test` |
| `--copt`/`--cxxopt`/`--conlyopt` reach the right languages | `//:cmdline_flags_cxx_test`, `//:cmdline_flags_c_test` |
| `NDEBUG` is defined exactly in opt, across fastbuild/dbg/opt | `//:compilation_mode_test` |
| A `cc_binary` built in the exec configuration runs in a genrule | `//:exec_tool_test` |
| `select()` on `@platforms//cpu` picks per platform — on the host and through `platform_binary` | `//:arch_host_test`, `//:arch_select_test` |
| A zig fastbuild binary keeps its symbol table | `//:keeps_symbol_table_test` |

**zig fastbuild keeps the symbol table.** Bazel's default `--strip=sometimes`
passes `-Wl,-S` (strip debug information only) to the link in fastbuild, but
zig's driver maps every strip-flavoured linker flag — `-Wl,-S` and
`-Wl,--strip-debug` alike — to lld's strip-all `-s`. The zig family's launcher
therefore drops the strip-debug flag instead of passing it through: a zig
fastbuild binary keeps its `.symtab` and its debug info, where a clang or gcc
binary in the same mode has its debug sections stripped. Only
`//:keeps_symbol_table_test` depends on this; the other zig tests are
indifferent to stripping.

### Supported hosts

- **Hosts:** linux x86_64, macOS arm64, macOS x86_64, Windows x86_64 and
  Windows arm64. Toolchain selection
  is per host by exec constraints; only the archive variant for the current
  host is fetched (lazy download), and every example declares its compiler
  archives per host with a pinned `sha256` each.
- **Examples on a Windows host:** `windows_gnu`, `windows_msvc`, `windows_msvc_cl`, `zig` and `wasi` run on Windows
  x86_64 and arm64, and `stm32_cube` on x86_64 (xPack publishes no arm64
  build of its gcc). The other examples declare no Windows archives. The
  STM32 example checks its firmware there but does not run it: its QEMU and
  Renode tests are skipped as incompatible.
- **macOS targets are not supported.** Building *for* macOS (a Mach-O
  binary) needs the Apple SDK, which is not hermetic — a deliberate design
  decision
  ([bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)).
  On a macOS host the examples build for their host or cross-build to linux
  and wasm32 targets, never to a macOS target.
- **Examples on a macOS host:** `tests/run_examples.sh zig clang wasi`
  passes on macOS arm64 and macOS x86_64 — `.github/workflows/ci-macos.yml`
  lists every example workspace and runs one
  `example (<name>, <runner>)` check per example on each of its two
  runners (`macos-latest` — arm64 — and `macos-15-intel` — x86_64), minus
  `gcc`, `esp_idf`, `conformance`,
  `cross_host` and `multi_toolchain`, whose compiler archives are
  Linux-x86_64-only, and `nrf52_zephyr`, whose generator tools are pinned
  Linux-x86_64 archives and whose two-stage link runs that pinned Linux
  CPython at build time. The `stm32_cube` example runs on macOS too (its gcc
  and QEMU archives have macOS variants); there its Renode UART test is
  skipped as incompatible — Renode publishes Linux builds only. The
  `nrf52_nrfx` example runs on macOS too (its gcc archives have macOS
  variants); there its Renode UART test is skipped as incompatible for
  the same reason.
- **Host-only tests are marked incompatible, not failing.** A target whose
  toolchain exists only on one host declares `target_compatible_with` for
  that host's constraints (for example `examples/clang`'s `:greeting`
  library and its tests for linux x86_64), so Bazel skips it as incompatible
  on a macOS host; a test's host tool that exists per host (the wasmtime
  runner) is selected per host with a `config_setting` on
  `@platforms//os:macos`, so the macOS archive is used there. A target can
  still be cross-built on every host through `platform_binary` —
  `examples/clang` builds its linux x86_64 binary on macOS and checks its
  ELF machine type.
- **A module that uses a generated Arduino core must register a host
  toolchain to skip core-dependent libraries on the host.** Bazel resolves a
  target's toolchains before it checks its dependencies' compatibility, so a
  library depending on a core generated with `--cc-target <name>` (which
  carries `@cc_toolchains//:target_<name>`) can only be skipped as
  incompatible on the host if some registered toolchain matches the host;
  without one, `bazel build //...` fails analysis with
  `No matching toolchains found` instead of skipping the library (see
  [`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework)'s
  documentation, Generated cores and target compatibility).

## API

The full API reference with examples lives in [`README.md`](../../README.md)
(§ The `cc` module extension, § Families, § Toolchain features,
§ `platform_binary`). In short:

- `cc.archive(name, host, urls, sha256, strip_prefix, type, keep)` — one archive
  download per `(name, host)`; `host` ∈ `linux-x86_64`, `linux-aarch64`,
  `macos-x86_64`, `macos-aarch64`, `windows-x86_64`, `windows-aarch64`, or
  `""` (any host). `keep` prunes the
  extracted archive to the listed archive-relative path prefixes, and
  fails the fetch when an entry is a glob or matches nothing (§
  File names with glob characters, and pruning an archive).
- `cc.compiler(name, archive, family, tools, env, python, node)` — a compiler over an
  archive; `family` sets the default tools and flags (`zig`, `clang`,
  `clang-cl`, `emscripten`, `gcc`, `msvc`). `python` and `node` are for `emscripten` only. `msvc` takes no `archive`. A `tools` override for a prefixed family (`gcc`) may carry a
  `{prefix}` placeholder, formatted with the target's `tool_prefix`.
- `cc.target(name, compiler, triple, target_compatible_with, sysroot, copts,
  cxxopts, linkopts, include_dirs, lib_dirs, sysroot_include_dirs,
  sysroot_lib_dirs, sysroot_framework_dirs, sysroot_dir, gcc_install_dir,
  freestanding, static_cxx_runtime, tool_prefix)` — one
  toolchain per `(target, host of
  its compiler)`; `tool_prefix` names the tools of a prefixed family
  (`gcc`) inside the archive — empty means the target's triple.
- `platform_binary(name, binary, platform)` — builds `binary` for `platform`
  via a transition on `--platforms`, executable when the input is.
- `cc_target_binary(name, target, binary)` — builds `binary` with the
  toolchain of the `cc.target` named `target` (a transition on the target's
  generated platform plus the `//cc:toolchain` flag), executable when the
  input is.
- `cc_target_test(name, target, test)` — runs `test` built with that
  toolchain.
- `emscripten_module(name, target, deps, linkopts, additional_linker_inputs)` —
  links `deps` into `<name>.js` and `<name>.wasm` with an `emscripten` target.

## Integration Example

```starlark
# MODULE.bazel — a minimal consumer
bazel_dep(name = "bazel_cc_hermetic", version = "0.1.0")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(name = "zig", host = "linux-x86_64",
           urls = ["https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz"],
           sha256 = "3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a",
           strip_prefix = "zig-x86_64-linux-0.17.1")
cc.compiler(name = "zig", archive = "zig", family = "zig")
cc.target(name = "linux_x86_64", compiler = "zig",
          triple = "x86_64-linux-gnu.2.28",
          target_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"])
use_repo(cc, "cc_toolchains")
register_toolchains("@cc_toolchains//:all")
```

## Acceptance Criteria

### Functional

- ✅ **Completed**: the example `examples/zig/` builds and all its tests pass
  (`tests/run_examples.sh zig`: host `cc_test`s, cross builds for linux
  aarch64, macOS aarch64, Windows x86_64 and Windows aarch64 through
  `platform_binary`, freestanding wasm32, compilation modes, static C++
  runtime).
- ✅ **Completed**: a library module declares its own toolchains —
  `tests/run_examples.sh library_module` passes: the root and two library
  modules each declare an archive `zig`, a compiler `zig` and a target
  `linux_aarch64`; every module's binary is an aarch64 ELF built by its
  own module's toolchain (a compile-time owner string per binary),
  `TARGETS` is exactly `linux_aarch64`, `toolchains_a__linux_aarch64`,
  `toolchains_b__linux_aarch64`, and the root registers nothing.
- ✅ **Completed**: `cc.exclude_module` in a non-root module fails with
  `only the root module may use cc.exclude_module`
  (fixture `tests/fixtures/exclude_module_non_root`).
- ✅ **Completed**: `cc.exclude_module` naming an unknown module fails and
  lists the modules that declare `cc` tags
  (fixture `tests/fixtures/exclude_module_unknown`).
- ✅ **Completed**: a name containing `__` fails with
  `has '__' in its name, which is reserved for module-scoped names`
  (fixture `tests/fixtures/reserved_name_separator`).
- ✅ **Completed**: a compiler naming a missing archive fails with a message
  naming the archive (fixture `tests/fixtures/unknown_archive`).
- ✅ **Completed**: the clang example `examples/clang/` builds and all its
  tests pass (`tests/run_examples.sh clang`): a linux x86_64 `cc_test` with
  a `cc_library` dep, `__GLIBC__`/`__GLIBC_MINOR__` equal to the Debian
  sysroot's glibc rather than the host's (sysroot headers are used), no host
  path in the binary, a freestanding wasm32 module (`\0asm` v1 exporting
  `add`) built with the same compiler, and a second linux x86_64 target
  (`sysroot_dir` + `gcc_install_dir` on the gcc 14 toolchain tree) whose
  binary prints its greeting and names no `libstdc++.so` in its dynamic
  section (`//:hello_static_test`, `//:static_cxx_runtime_test`).
- ✅ **Completed**: the gcc example `examples/gcc/` builds and all its tests
  pass (`tests/run_examples.sh gcc`): a linux x86_64 `cc_test` with a
  `cc_library` dep, `__GLIBC__`/`__GLIBC_MINOR__` equal to the sysroot's
  glibc 2.27 inside the compiler archive, `NDEBUG` iff `opt`, no
  `libstdc++.so` in the binary's dynamic section (static C++ runtime), and
  no host path in the binary.
- ✅ **Completed**: the WASI example `examples/wasi/` builds and all its
  tests pass (`tests/run_examples.sh wasi`): a C module and a C++ module
  (iostream, libc++ from the wasi-sysroot) built with wasi-sdk for
  `wasm32-wasip1`, each run by wasmtime in the test printing its expected
  line, and a module check that the output starts with `\0asm` v1 and
  imports from `wasi_snapshot_preview1`.
- ✅ **Completed**: the zig, clang and wasi examples build and all their
  tests pass on a macOS arm64 host — the CI checks
  `example (zig, macos-latest)`, `example (clang, macos-latest)` and
  `example (wasi, macos-latest)` in `.github/workflows/ci-macos.yml`, each
  running `tests/run_examples.sh <name>`; Linux-only targets are skipped as
  incompatible there, and `examples/clang` still cross-builds its linux
  x86_64 binary through `platform_binary` (`//:linux_x86_64_elf_test`).
- ✅ **Completed**: the zig, clang and wasi examples build and all their
  tests pass on a macOS x86_64 host — the CI checks
  `example (zig, macos-15-intel)`, `example (clang, macos-15-intel)` and
  `example (wasi, macos-15-intel)` in `.github/workflows/ci-macos.yml`,
  each running `tests/run_examples.sh <name>`; the examples declare
  `macos-x86_64` compiler archives (zig 0.17.1, Chromium clang, wasi-sdk 34,
  each `sha256`-pinned) and `examples/wasi` selects its x86_64 macOS
  wasmtime runner through a `:macos_host_x86_64` `config_setting`.
- ✅ **Completed**: the ESP-IDF example `examples/esp_idf/` builds and all
  its tests pass (`tests/run_examples.sh esp_idf`, in both `fastbuild`
  and `-c opt`): a pure ESP-IDF app (`app_main`, a FreeRTOS task,
  `ESP_LOGI`) compiled with the xtensa gcc 14.4.0 against the ESP-IDF 5
  headers (`_Static_assert(ESP_IDF_VERSION_MAJOR == 5)` pins the major
  version) and linked with the prebuilt ESP-IDF 5 libraries and linker
  scripts into a complete ELF whose `e_machine` is 94 (Xtensa), whose
  `.symtab` defines `app_main`, the IDF start-up `call_start_cpu0` and
  `esp_log_write` — the app is linked with the IDF libraries — and whose
  `e_entry` is non-zero (ELF32 executable).
- ✅ **Completed**: the conformance example `examples/conformance/` builds
  and all its 14 tests pass in every mode (`tests/run_examples.sh
  conformance`: fastbuild, `-c opt`, `-c dbg`, a `--force_pic` build, and
  a command-line-flags mode) — each aspect of the toolchain API pinned by
  its own test (the table under
  [Conformance](#conformance)), including the reproduction that a zig
  fastbuild binary keeps its symbol table (`//:keeps_symbol_table_test`).
- ✅ **Completed**: the multi-toolchain example
  `examples/multi_toolchain/` builds and all its tests pass
  (`tests/run_examples.sh multi_toolchain`): two toolchains match linux
  aarch64 and `cc_target_binary` picks each by target name (the binary
  names its compiler at compile time and is an aarch64 ELF), a
  `cc_target_test` runs on the host with the named host toolchain, a
  freestanding wasm32 module is built by name, an unknown target name
  fails at analysis with a message naming it, and one `cc_library`
  (`//lib:shared`) is built by zig for the host (`cc_target_test`),
  by clang for linux aarch64 (`cc_target_binary`; CI runs that binary on
  `ubuntu-24.04-arm` in `.github/workflows/multi-toolchain.yml`) and by
  wasi-sdk for WASI (`cc_target_binary`, run by wasmtime) — every run
  prints `shared: fnv1a(bazel_cc_hermetic)=90b5cd70`.
- ✅ **Completed**: the Windows example `examples/windows_gnu/` builds and
  all its tests pass (`tests/run_examples.sh windows_gnu`): `hello` and
  `selftest` are PE files for x86_64 (machine 0x8664) and arm64 (0xaa64)
  named `.exe`, and a `cc_shared_library` is named `.dll`. The programs built
  on Linux and on macOS run on `windows-latest` and `windows-11-arm`
  (`.github/workflows/cross-host.yml`).
- ✅ **Completed**: an archive declared for a Windows host registers a
  toolchain that runs on that host only, its tools are the archive's `.exe`
  files, and it is fetched and pruned with no `find`, `rm` or `chmod`
  available (`tests/windows_hosts_test.sh`).
- ✅ **Completed**: zig's native launcher forwards every argument unchanged and
  in order, rewrites the same flags as the `sh` launchers, and returns the
  tool's exit code (`tests/zig_launcher_test.sh`).
- ✅ **Completed**: the MSVC example `examples/windows_msvc/` builds for x86_64
  and arm64 on Linux, macOS and Windows, with the C runtime linked in and, for
  x86_64, as DLLs. The programs built on Linux and on macOS run on
  `windows-latest` and `windows-11-arm` (`.github/workflows/cross-host.yml`).
- ✅ **Completed**: without the license variables an MSVC build fails with a
  message naming both, before anything is downloaded from Microsoft
  (`tests/msvc_license_test.sh`).
- ✅ **Completed**: `examples/windows_msvc_cl/` builds with `cl.exe` for x86_64
  and arm64 on `windows-latest` and `windows-11-arm`, and the programs for the
  runner's CPU run there, with the runner's own Visual Studio and Windows SDK
  moved away. The sources reject any other compiler (`.github/workflows/ci.yml`).
- ✅ **Completed**: editing a header rebuilds the programs that include it, and
  editing one they do not include compiles nothing
  (`tests/header_change_test.sh`, on both Windows runners).
- ✅ **Completed**: Microsoft's compiler is not downloaded without the license
  variable, and on Linux and macOS its targets have no toolchain
  (`tests/msvc_compiler_test.sh`).
- ✅ **Completed**: `windows_gnu`, `windows_msvc`, `windows_msvc_cl`, `zig` and `wasi` pass on `windows-latest` and
  `windows-11-arm`, and `stm32_cube` on `windows-latest`
  (`.github/workflows/ci.yml`).
- ✅ **Completed**: the STM32 example `examples/stm32_cube/` builds and all
  its tests pass (`tests/run_examples.sh stm32_cube`): an F411 ELF
  (`e_machine` 40) with its vector table at `0x08000000`, the initial SP in
  RAM and a Thumb reset vector, defining `main`, `Reset_Handler`,
  `SystemInit` and `LL_USART_Init`, which prints
  `stm32_cube: hello from STM32F411 (CMSIS + LL)` on USART1 in QEMU
  (`netduinoplus2`) and, on Linux, in Renode (`stm32f412`). On a macOS host
  CI runs the ELF and QEMU tests; the Renode test is skipped as
  incompatible.
- ✅ **Completed**: the nRF52 example `examples/nrf52_nrfx/` builds and
  all its tests pass (`tests/run_examples.sh nrf52_nrfx`): an nRF52840
  ELF (`e_machine` 40) with its vector table at `0x00000000`, initial SP
  `0x20040000` and a Thumb reset vector, defining `main`,
  `Reset_Handler`, `SystemInit` and `nrfx_uarte_init`, which prints
  `nrf52_nrfx: hello from nRF52840 (nrfx + MDK)` on `uart0` in Renode
  (`nrf52840`, Linux hosts only; QEMU has no nRF52 machine model). On a
  macOS host CI runs the ELF tests; the Renode test is skipped as
  incompatible.
- ✅ **Completed**: the Zephyr example `examples/nrf52_zephyr/` builds and
  all its tests pass (`tests/run_examples.sh nrf52_zephyr`): the
  `bazel run //:zephyr_gen` generator configures Zephyr v4.4.2 for
  `nrf52840dk/nrf52840` with pinned hermetic CMake, ninja and CPython and
  exports `zephyr.generated.BUILD` + `generated/`, checked in and guarded
  by an up-to-date test that re-runs the generator and diffs; the app is
  an nRF52840 ELF (`e_machine` 40) with its vector table at `0x00000000`,
  which prints `Hello World! nrf52840dk/nrf52840` on `uart0` in Renode
  (`nrf52840`, Linux hosts only). The generator and the build are Linux
  x86_64 only — the example is excluded from the macOS CI with the reason
  written there.

### Hermeticity

- ✅ **Completed**: a built binary names no host path (`/usr/include`,
  `/usr/lib/gcc`, `/usr/lib/x86_64-linux-gnu`) — `//:no_host_paths_test`.
- ✅ **Completed**: the host test binary names no `libstdc++.so`/`libc++.so`
  in its dynamic section — `//:static_cxx_runtime_test`.

## Dependencies

- Compiler archives, pinned by `sha256` per `(archive, host)`. The zig family
  currently pins zig 0.17.1 for linux x86_64, macOS and Windows in the example;
  the clang
  example pins Chromium's prebuilt clang
  (`clang-llvmorg-24-init-17044-gc3223914-69`, 59 MB) for linux x86_64 and
  macOS arm64 (same revision, `Mac_arm64` package) and
  Chromium's Debian bullseye amd64 sysroot as its sysroot archive and, as
  a second sysroot, the same crosstool-NG gcc 14 archive the gcc example
  pins (same URL and `sha256`); the gcc
  example pins crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
  (  `x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz`, 129 MB, tool prefix
  `x86_64-bionic-linux-gnu-`), whose bionic sysroot (glibc 2.27) and
  `libstdc++.a` ship inside the compiler archive; the WASI example pins
  wasi-sdk 34 (`wasi-sdk-34.0-x86_64-linux.tar.gz`) and the matching
  wasi-sysroot 34 as a separate sysroot archive (any host), plus wasmtime
  v51.0.0 as a test-only tool; the multi_toolchain example pins the xtensa
  ESP32 gcc 5.2.0
  (`xtensa-esp32-elf-linux64-1.22.0-97-gc752ad5-5.2.0.tar.gz`, tool prefix
  `xtensa-esp32-elf-`) and the ESP8266 lx106 gcc, the same archives the
  Arduino examples of [`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework)
  pin; the ESP-IDF example pins the xtensa gcc 14.4.0
  (`xtensa-esp-elf-14.4.0_20261030-x86_64-linux-gnu.tar.gz`, tool prefix
  `xtensa-esp32-elf-`) and the prebuilt ESP-IDF 5 libraries for esp32
  (`esp32-libs-3.3.13.zip`, esp-idf v5.5.6), both from the arduino-esp32
  3.3.13 release (Linux-only archive in this node). The WASI example additionally pins macOS arm64
  and macOS x86_64 wasi-sdk 34 (`wasi-sdk-34.0-arm64-macos.tar.gz`,
  `wasi-sdk-34.0-x86_64-macos.tar.gz`) and macOS arm64 and macOS x86_64
  wasmtime v51.0.0 test tools; on a macOS host only that host's variants
  are fetched. The STM32 example pins the xPack arm-none-eabi gcc 15.2.1 for
  linux x86_64, macOS arm64 and macOS x86_64 (`tool_prefix =
  "arm-none-eabi-"`), ST's `cmsis_device_f4` 2.6.11 and
  `stm32f4xx_hal_driver` 1.8.6 and CMSIS 6.3.0, and as test tools the
  xPack QEMU arm 9.2.4 for all three hosts and the Renode 1.17.0 portable
  build for Linux. The nRF52 example pins the same xPack arm-none-eabi
  gcc 15.2.1 for linux x86_64, macOS arm64 and macOS x86_64 (with the
  same `GCC_EXEC_PREFIX` `env`), Nordic's nrfx v4.7.1 (MDK and UARTE
  driver) and CMSIS 6.3.0, and as its test tool the Renode 1.17.0
  portable build for linux x86_64 and linux aarch64.
- The Windows example pins llvm-mingw 20261215 (UCRT) for linux x86_64, linux
  aarch64, macOS (one universal archive for both architectures), Windows
  x86_64 and Windows arm64; the MSVC example pins the same archives. The WASI example pins wasi-sdk 34 and wasmtime
  v51.0.0 for both Windows architectures too, and the STM32 example the xPack
  gcc for Windows x86_64.
- The Emscripten example pins Emscripten 7.0.5, CPython 3.13.18
  (python-build-standalone 20261215) and Node.js 26.15.1 for linux x86_64, linux
  aarch64, macOS arm64 and macOS x86_64.
- Bazel 9, `rules_cc` 0.2.28, `platforms`, `bazel_skylib`, `rules_shell`.
- `windows_support` 0.5.0, which downloads Microsoft's Visual C++ runtime and
  Windows SDK, only for a build of a `clang-cl` or `msvc` target.
- Microsoft's compiler 14.50.35717 for the `msvc` family.

## Related Documentation

- [Architecture](../architecture.md) — how an archive becomes a registered toolchain
