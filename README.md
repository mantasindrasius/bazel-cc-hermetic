# bazel_cc_hermetic

Bazel rules that turn any C/C++ compiler archive — clang, gcc, zig, an
Arduino/ESP32 gcc, wasi-sdk, … — into hermetic, registered C++ toolchains.
Declare the archives, compilers and targets in your `MODULE.bazel`; the module
generates rule-based toolchains ([rules_cc](https://github.com/bazelbuild/rules_cc)
0.2.x rule-based API) so that `cc_library`, `cc_binary` and `cc_test` build
with no host compiler, headers or libc present — cross targets included, in
the same `bazel test //...` as host targets.

```sh
bazel test //...
```

with `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` (put it in your
`.bazelrc`) and nothing but the declared archives on the machine.

## Quick start

```python
# MODULE.bazel
bazel_dep(name = "bazel_cc_hermetic", version = "0.1.0")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")

# One tag for each (archive, host). Same name + different host = host variants;
# host = "" means any host. Every archive must be pinned with sha256.
cc.archive(
    name = "zig",
    host = "linux-x86_64",
    urls = ["https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz"],
    sha256 = "3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a",
    strip_prefix = "zig-x86_64-linux-0.17.1",
)

cc.compiler(
    name = "zig",
    archive = "zig",
    family = "zig",          # sets the default tool paths and flags
    tools = {},              # optional: role -> path inside the archive
    env = {},                # optional: environment for every action
)

cc.target(
    name = "linux_x86_64",
    compiler = "zig",
    triple = "x86_64-linux-gnu.2.28",
    target_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"],
    # optional: sysroot = "sysroot_archive", copts = [], cxxopts = [],
    #           linkopts = [], include_dirs = [], lib_dirs = [],
    #           sysroot_include_dirs = [], sysroot_lib_dirs = [],
    #           sysroot_dir = "", gcc_install_dir = "",
    #           freestanding = False, static_cxx_runtime = True
)

cc.target(
    name = "wasm32",
    compiler = "zig",
    triple = "wasm32-freestanding",
    freestanding = True,     # no startfiles, no default libraries
    target_compatible_with = ["@platforms//cpu:wasm32", "@platforms//os:none"],
)

use_repo(cc, "cc_toolchains")
register_toolchains("@cc_toolchains//:all")
```

```python
# BUILD.bazel
cc_binary(
    name = "hello",
    srcs = ["hello.cc"],
)

# Build a binary for another platform in the same build, no --platforms flag:
platform_binary(
    name = "hello_wasm",
    binary = ":hello",
    platform = ":wasm32",
)
```

Bazel picks the host variant of an archive with toolchain resolution, so only
the archive for the current host ever downloads. Runnable examples:
[`examples/zig`](examples/zig) — host builds, cross builds (linux aarch64,
macOS aarch64), freestanding wasm32, compilation modes and a static C++
runtime, with no host compiler; [`examples/clang`](examples/clang) — a linux
x86_64 binary built against a Debian sysroot and a freestanding wasm32
module, both with the same prebuilt clang, plus a second linux x86_64
target whose C++ runtime is linked statically (`-static-libstdc++`)
against the gcc 14 toolchain tree `examples/gcc` pins (`sysroot_dir`
points `--sysroot` at the glibc sysroot inside the tree, `gcc_install_dir`
at its gcc install); [`examples/gcc`](examples/gcc) —
a linux x86_64 binary built with a prefixed gcc whose sysroot ships inside
the compiler archive; [`examples/wasi`](examples/wasi) — C and C++ modules
built for `wasm32-wasip1` with wasi-sdk (a clang-family compiler) against a
separate wasi-sysroot, run by wasmtime in the tests;
[`examples/arduino_esp32`](examples/arduino_esp32) — a full Arduino ESP32
sketch built with the xtensa ESP32 gcc and linked with the Arduino core
and the ESP-IDF SDK libraries and linker scripts into a complete Xtensa
ELF, through `arduino_project` into a flashable image with `bazel run`
serial-upload and OTA targets;
[`examples/arduino_esp32_2x`](examples/arduino_esp32_2x) — the same shape
on arduino-esp32 2.0.14: a generated core BUILD, a WiFi + PubSubClient
sketch (a src-layout third-party library), and the core's ELF bootloader
converted into the flashable image;
[`examples/arduino_esp8266`](examples/arduino_esp8266) — the same shape on
the ESP8266 core 3.0.2 with the xtensa-lx106 gcc: a generated core BUILD
whose linker scripts the core's prelink hooks preprocess through
`prelink_ld` targets, a WiFi + PubSubClient sketch, and the flashable image
assembled with the core's `eboot` bootloader;
[`examples/arduino_lora`](examples/arduino_lora) — an external library
used from one pinned archive twice: RadioLib 8.0.0 wrapped with
`arduino_library` and linked into an ESP32 + SX1276 sketch, and built as a
plain `cc_library` for the host, where a `cc_test` runs its SX1276 driver
against an emulated radio;
[`examples/arduino_stm32`](examples/arduino_stm32) — the same generator on
a non-ESP platform: the STM32duino 3.1.0 core for the Nucleo-F411RE
generated from its recipe-driven `platform.txt` (the defines and include
directories live in the compile recipe, the linker scripts and libraries in
the combine recipe, the board part number in the `pnum` menu), the sketch
as one `arduino_project` call (`image_format = "bin"`: the raw flash image
the target's own objcopy writes) linked with the xPack ARM gcc, and the
ELF run on USART2 in QEMU
(`netduinoplus2`) and Renode (`stm32f412`);
[`examples/arduino_nrf52`](examples/arduino_nrf52) — the same generator on
the Adafruit nRF52 core 1.7.0 for the Feather nRF52840 Express: a generated
core BUILD with the TinyUSB git submodule mapped onto its pinned label
(`--submodule`, with the generated `:core_headers` view and the core's
legacy-layout bundled libraries), the INCLUDE'd SoftDevice linker scripts in
one flat `ld_dir` tree the link `-L`s, and the sketch — one `arduino_project`
call (`image_format = "hex"`: the Intel HEX image the target's own objcopy
writes) built with the xPack
ARM gcc above the SoftDevice S140 (vectors at 0x26000) — printing on
`Serial1` in Renode (`nrf52840`) with the bootloader+SoftDevice hex loaded
first;
[`examples/multi_toolchain`](examples/multi_toolchain) — zig, clang
and wasi-sdk in one workspace, each binary naming its toolchain with
`cc_target_binary`/`cc_target_test`, one `cc_library` built by three of
them and shared with the workspace's ESP32 sketch through
`arduino_project`.

## The `cc` module extension

Tags are declared in the **root module only**; a non-root module using any
`cc` tag fails with a clear message.

### `cc.archive(name, host, urls, sha256, strip_prefix, type, keep)`

Downloads one compiler or sysroot archive. `host` is one of `linux-x86_64`,
`linux-aarch64`, `macos-x86_64`, `macos-aarch64`, or `""` (any host — for a
sysroot or a header-only archive). Declare the same `name` once per host
variant; every URL must hold the bytes pinned by `sha256`.

An archive whose file names hold a character no Bazel target name or glob
pattern can carry still loads: such files (`"` `:` `\` and the wildcards
`*` `?` — man pages, systemd units and the like, nothing compilation reads)
are removed from the extracted tree; `[` and `]` are matched literally by
Bazel globs and their names stay. Bazel globs have no escape syntax, so
removal is the only sound handling. `keep` prunes the extracted archive to
the listed archive-relative path prefixes (after `strip_prefix`) —
everything else is deleted before the BUILD file is generated, so the
repository's size on disk shrinks too; empty keeps the whole archive:

```starlark
cc.archive(name = "macos_sdk", host = "macos-aarch64",
           urls = ["https://…/MacOSX14.5.sdk.tar.xz"],
           sha256 = "…",
           keep = ["System/Library/Frameworks", "usr/lib"])
```

Empty directories inside the kept subtrees are still kept alive with a
placeholder file, as for an unpruned archive; directories of pruned
subtrees do not come back.

### `cc.compiler(name, archive, family, tools, env)`

Points at an archive (by name, any of its host variants) and a family that
sets the default tool paths and flags. `tools` overrides single roles, e.g.
`{"c": "bin/xtensa-esp32-elf-gcc"}`; an override for a prefixed family may
carry a `{prefix}` placeholder, formatted with the target's `tool_prefix`.
`env` is set for every action. A value may carry the `{archive_root}`
placeholder, which stands for the archive repository's execroot-relative
root: such a value is rendered as a `cc_args` whose `env` substitutes the
archive root's directory label, so no repository path is hardcoded — e.g.
`env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` for a gcc whose
dynconfig resolves its own install prefix absolutely and would otherwise
put machine-specific absolute paths into every depfile.

### `cc.target(name, compiler, triple, target_compatible_with, sysroot, copts, cxxopts, linkopts, include_dirs, lib_dirs, sysroot_include_dirs, sysroot_lib_dirs, sysroot_dir, gcc_install_dir, freestanding, static_cxx_runtime, tool_prefix)`

One registered toolchain per `(target, host of its compiler)`:

- `triple` becomes `-target <triple>` (families that select the target by
  driver name — `gcc` — need no triple flag);
- `tool_prefix` is the prefix of the tools of a prefixed family (`gcc`)
  inside the archive (`x86_64-linux-`); empty means the target's triple.
  Families whose tools are not named after the target (`zig`, `clang`)
  reject a `tool_prefix`;
- `target_compatible_with` are the target's constraint values;
- `sysroot` names a `cc.archive` whose root is passed as `--sysroot`; its
  headers and libraries are used instead of the host's, and its files are
  added to the tools' inputs so they download with the toolchain;
- `copts`, `cxxopts`, `linkopts` are appended to compile, C++ compile and
  link actions;
- `include_dirs` and `lib_dirs` are relative to the compiler archive root
  and passed as `-isystem`/`-L`;
- `sysroot_include_dirs` and `sysroot_lib_dirs` are relative to the root
  of the target's `sysroot` archive and passed as `-isystem`/`-L`; they
  require `sysroot` (setting them without one fails with a message naming
  the target). The sysroot archive keeps its empty directories (a
  placeholder file per empty directory), so a directory that ships empty
  — such as the wasi-sysroot's `include/c++/v1` anchor — still exists in
  action sandboxes;
- `sysroot_dir` is the directory, relative to the root of the target's
  `sysroot` archive, that is passed to every action as `--sysroot`; empty
  means the archive root itself. Set it when the sysroot archive is a
  whole toolchain tree that carries the glibc sysroot as a subdirectory
  (a crosstool-NG gcc archive), so the archive can also name the C++
  runtime around the sysroot — `gcc_install_dir`, `sysroot_include_dirs`,
  `sysroot_lib_dirs` all stay relative to the archive root. Requires
  `sysroot`;
- `gcc_install_dir` is the directory, relative to the root of the
  target's `sysroot` archive, that is passed to every compile and link
  action as clang's `--gcc-install-dir`. It makes clang's driver resolve
  the gcc install's own surface — the crt objects, libgcc and the
  libstdc++ headers it derives from the install — from the archive
  instead of a host gcc installation. Only the clang family supports the
  flag (setting it on another family fails with a message naming the
  target); it requires `sysroot`. A static C++ link usually needs both:
  clang passes `crtbeginS.o`/`crtendS.o` as bare names and lld does not
  search `-L` for them, so the gcc install must be resolvable by the
  driver — see the static-runtime example under
  [`examples/clang`](examples/clang).
- `freestanding = True` links with no startfiles and no default libraries
  (`-nostdlib`) for targets like `wasm32-freestanding`;
- `static_cxx_runtime = True` (the default) links the C++ runtime
  statically — zig links its libc++ statically by default, clang passes
  `-static-libstdc++`, gcc `-static-libstdc++ -static-libgcc`.

Invalid names fail at module resolution with a message that names the
problem: an unknown archive, compiler, sysroot or family, a duplicate
`(name, host)`, or an archive without a pinned checksum.

## Families

A family is a small table of default tool paths and flags
(`cc/private/families.bzl`):

| Family | c / c++ | link | ar | strip / objcopy | Notes |
|---|---|---|---|---|---|
| `zig` | `zig cc`, `zig c++` | `zig c++` | `zig ar` | not supported | a POSIX `sh` launcher per tool sets `ZIG_LOCAL_CACHE_DIR`/`ZIG_GLOBAL_CACHE_DIR` (under `${TMPDIR:-/tmp}/zig-cache`) and adds the subcommand; default args add `-Wno-builtin-macro-redefined` and date redaction (zig's driver rejects the macros' expansion at `-O2` without it) |
| `clang` | `bin/clang`, `bin/clang++` | `clang++ -fuse-ld=lld` | `bin/llvm-ar` | `bin/llvm-strip` / `bin/llvm-objcopy` | direct archive binaries, no launcher; default args add `-no-canonical-prefixes`, `-Wno-builtin-macro-redefined` and date redaction; the linker (`ld.lld` on ELF, `wasm-ld` on wasm) resolves from the archive's `bin/` |
| `gcc` | `bin/{prefix}gcc`, `bin/{prefix}g++` | `bin/{prefix}g++` | `bin/{prefix}ar` | `bin/{prefix}strip` / `bin/{prefix}objcopy` | direct archive binaries, no launcher; `{prefix}` is the target's `tool_prefix` (empty means the triple); default args add `-no-canonical-prefixes`, `-fno-canonical-system-headers` and date redaction; static runtime links `-static-libstdc++ -static-libgcc` |

## Toolchain features

Every generated toolchain supports, in every family:

- compilation modes: `fastbuild` (no extra flags), `dbg` (`-g -O0`), `opt`
  (`-O2 -DNDEBUG -ffunction-sections -fdata-sections`, and `--gc-sections`
  at link);
- PIC (`-fPIC` when Bazel asks for it, e.g. `--force_pic`);
- static linking of the C++ runtime;
- freestanding targets with no startfiles and no default libraries.

## `platform_binary(name, binary, platform)`

Applies a transition on `--platforms` and builds `binary` (e.g. a
`cc_binary`) for `platform` (a `platform()` target) in the same build as the
host targets. The rule returns the binary's files and runfiles, and is
executable when the binary is, so its output can be run or used as `data` —
for example by an `sh_test` that checks the produced bytes.

## `cc_target_binary(name, target, binary)` and `cc_target_test(name, target, test)`

Build with exactly the toolchain of the `cc.target` named `target` — the
extension generates a `platform()` per target (`@cc_toolchains//:<target>`)
and a `//cc:toolchain` string flag whose value selects the target's
toolchains; the wrappers transition `binary`/`test` to both. With the flag
unset (the default) toolchain resolution is unchanged.

```python
cc_target_binary(
    name = "hello_aarch64_clang",
    binary = ":hello",
    target = "linux_aarch64_clang",  # picks clang even if zig matches too
)
```

An unknown `target` fails at analysis with a message naming the target and
the declared `cc.target`s.

## Requirements

- Bazel 9 (the examples pin 9.3.3 via `.bazelversion`; Bazelisk reads it),
  `rules_cc` 0.2.28, `platforms`, `bazel_skylib`, `rules_shell`.
- POSIX `sh` on the exec host (the zig family's launchers are `sh` scripts);
  Windows hosts are not supported.

## Development

```sh
bazel build //...        # the root module (loads and checks the .bzl files)
tests/run_examples.sh zig            # every mode of one example
tests/run_examples.sh                # every example
tests/extension_errors_test.sh       # the tag-validation fixtures
```

On a machine whose `~/.bazelrc` sets options that must not leak into these
builds, pass `BAZEL_STARTUP_OPTS=--nohome_rc` to the two scripts (and run
Bazel as `bazel --nohome_rc …`).

## Documentation

- Feature: [`docs/features/toolchains.md`](docs/features/toolchains.md) —
  requirements and acceptance criteria for the toolchains capability
- Feature: [`docs/features/arduino.md`](docs/features/arduino.md) —
  the Arduino core generator (`board_gen`), `arduino_library`, and the
  firmware rules (`arduino_firmware`, `arduino_project`, serial upload, OTA)
- Architecture: [`docs/architecture.md`](docs/architecture.md) — how an
  archive becomes a registered toolchain
- History: [`docs/changelog/`](docs/changelog/) — one entry per wrapped PRD
