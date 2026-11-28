# Bazel 9 + bzlmod modernization: generic hermetic C++ toolchains

Date: 2026-11-28
Status: decisions settled, waiting for approval of this document

## Intent

This repo must export **hermetic C++ toolchain rules** that other Bazel
modules can use. A user declares a compiler archive (clang, gcc, zig, an
Arduino/ESP32 gcc, wasi-sdk, or any other) and one or more targets for it in
their `MODULE.bazel`. Then `cc_binary`, `cc_library` and `cc_test` build with
that compiler, with no dependency on the host compiler.

Why: no existing project gives one general API for any compiler archive.
`toolchains_llvm` supports LLVM only, `hermetic_cc_toolchain` zig only,
`toolchains_arm_gnu` ARM GCC only. rules_cc gives the rule-based toolchain API
but no distribution of compilers. This repo fills that gap.

The repo today is a proof of concept on Bazel 5.4.0 with `WORKSPACE`. Bazel 9
does not read `WORKSPACE`, so the migration must happen in one step.

## Goals

1. Use Bazel **9.3.3** (`.bazelversion`) and `MODULE.bazel` only. Delete
   `WORKSPACE`.
2. Export a module (`bazel_cc_hermetic`) with a module extension that changes
   declared compiler archives and targets into registered C++ toolchains.
3. Generate toolchains with the **rules_cc rule-based API**
   (`@rules_cc//cc/toolchains:{cc_toolchain,cc_tool,cc_tool_map,cc_args}`).
4. Keep the good ideas of the current design:
   - any compiler archive, not one family only;
   - a compiler is separate from a target: one compiler, many targets;
   - one archive for each host OS/CPU;
   - environment variables for each compiler (for example zig cache folders).
5. Test the approach with **example workspaces**, one for each kind of
   compiler. Each example is a separate Bazel module that uses this repo with
   `local_path_override`. `bazel test //...` in each example must pass.
6. The examples must prove hermeticity: they set
   `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1`, so no host compiler
   fallback exists.
7. CI on GitHub Actions runs all examples.

## Non-goals

- Windows as a host. Do not add things that block it later, but do not test it.
- Flashing firmware to a device, or making `.bin` images for ESP32. The ELF
  file is the end product.
- Publishing to the Bazel Central Registry. The layout must allow it later.
- Toolchains contributed by non-root modules (see "Root module only").
- Shared libraries (`cc_shared_library`, `linkstatic = False` outputs), sanitizers, coverage.
- Fully static binaries (musl, static glibc).
- Keeping backward compatibility with the old `cc_toolchain_config` /
  `register_cc_toolchain` macros.

## Anti-goals (it fails even if it "works")

- A toolchain that silently uses `/usr/bin/gcc`, host headers, or host libc **at build time**.
  At run time, a host `cc_test` may load the host's glibc dynamically; the C++ runtime
  (libstdc++ / libc++) is always linked statically (see "Toolchain features").
- Hardcoded `external/<repo>/...` paths. These break under bzlmod canonical
  repo names (`+cc+zig`).
- Toolchain choice done at fetch time with `rctx.os`. That breaks remote
  execution and cross-host builds. The choice must use exec platform
  constraints.
- A separate, different API for each compiler family.

## Approaches considered

**A. Module extension on top of the rules_cc rule-based API (chosen).** The
extension downloads archives and generates `cc_tool` / `cc_args` /
`cc_toolchain` targets. A `family` value sets default tool paths and flags.
Each target can override them. It uses the API that rules_cc supports now,
and it removes most of the current code. Cost: a near-full rewrite of
`toolchain/`.

**B. Port the current design as it is.** Change the macros to a module
extension and keep `toolchain_config.bzl` (old `cc_toolchain_config` API) and
the bash wrappers. Smaller change, but it keeps an API that rules_cc is moving
away from, the bash wrappers, and fetch-time host choice.

**C. Combine existing modules** (`toolchains_llvm`, `hermetic_cc_toolchain`,
custom ESP32). Least code, but users get three APIs. That is against the goal.

The user chose **A**.

## Design

### Repo layout

```
MODULE.bazel                 # module(name = "bazel_cc_hermetic"), deps: rules_cc, platforms, bazel_skylib
.bazelversion                # 9.3.3
cc/
  extensions.bzl             # public: the `cc` module extension
  defs.bzl                   # public: platform_binary (see "Platform transition")
  private/                   # repo rules, BUILD generators, family defaults
examples/
  zig/                       # each one is a separate module with its own MODULE.bazel,
  gcc/                       #   .bazelversion, .bazelrc, BUILD files, sources, tests
  clang/
  wasi/
  arduino_esp32/
tests/run_examples.sh        # runs `bazel test //...` in each example
.github/workflows/ci.yml
README.md                    # user docs for the public API
```

Delete: `WORKSPACE`, `toolchain/`, `qemu/`, `requirements.in`,
`requirements.txt`, the hello world files at the root (they move into
examples), and all experiments that are not toolchains (QEMU VM, OpenCV,
protobuf, Bazel 6.4 sources, macOS SDK from Dropbox). Git history keeps them.

### Public API (module extension)

Tag classes cannot hold nested dicts, so archives are a separate tag.

```starlark
bazel_dep(name = "bazel_cc_hermetic", version = "0.1.0")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")

# One tag for each (archive, host). Same name + different host = host variants.
# host = "" means "any host" (for example a sysroot or a header-only archive).
cc.archive(
    name = "llvm",
    host = "linux-x86_64",           # one of: linux-x86_64, linux-aarch64, macos-x86_64, macos-aarch64
    urls = ["https://.../clang+llvm-...-x86_64-linux-gnu.tar.xz"],
    sha256 = "...",
    strip_prefix = "clang+llvm-...",
)
cc.archive(name = "llvm", host = "macos-aarch64", urls = [...], sha256 = "...", strip_prefix = "...")
cc.archive(name = "debian_sysroot", urls = [...], sha256 = "...")

cc.compiler(
    name = "llvm",
    archive = "llvm",
    family = "clang",                # clang | gcc | zig : sets default tool paths and flags
    tools = {},                      # optional override, tool -> path in archive, e.g. {"c": "bin/xtensa-esp32-elf-gcc"}
    env = {},                        # optional env for all actions
)

cc.target(
    name = "linux_x86_64",
    compiler = "llvm",
    triple = "x86_64-linux-gnu",
    target_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"],
    sysroot = "debian_sysroot",      # optional, name of a cc.archive
    copts = [], cxxopts = [], linkopts = [],
    include_dirs = [],               # optional, relative to the compiler archive root
    lib_dirs = [],
)
cc.target(
    name = "wasm32",
    compiler = "llvm",               # same compiler, second target
    triple = "wasm32-unknown-unknown",
    target_compatible_with = ["@platforms//cpu:wasm32", "@platforms//os:none"],
    linkopts = ["-nostdlib", "-Wl,--no-entry", "-Wl,--export-all"],
)

use_repo(cc, "cc_toolchains")
register_toolchains("@cc_toolchains//:all")
```

The final attribute names can change during build, but the shape (archive /
compiler / target, string attributes only, one generated hub repo) is fixed.

**Root module only.** Only the root module's `cc` tags make toolchains. When a non-root module
uses any `cc` tag, the extension fails with a clear message that names the module and says that
only the root module may declare toolchains. So names cannot collide between modules, and the
hub repo `@cc_toolchains` always holds the root module's toolchains only. A library module that
needs a toolchain documents it, and the root module declares it.

### What the extension generates

- One repo for each `(archive, host)`: downloads and extracts the archive, and
  writes a `BUILD` file with `:all_files` and an exported file for each tool.
  Path references use `Label`s, never `external/...` strings.
- One hub repo `@cc_toolchains`:
  - for each `(target, host of its compiler)`: `cc_tool`s that point into the
    host archive repo, a `cc_tool_map`, `cc_args` for triple, sysroot,
    include/lib folders, copts and linkopts, and env, then `cc_toolchain`, and
    a `toolchain()` with `exec_compatible_with` = host constraints and
    `target_compatible_with` = target constraints;
  - so Bazel picks the host archive with toolchain resolution, not at fetch
    time. Lazy fetch means only the archive for the current host downloads.
- Tag validation in the extension: unknown archive/compiler names, unknown
  host keys, a compiler with no archive for any host, and duplicate
  `(name, host)` give a clear `fail()` message.

### Families

A family is a small table in `cc/private/` with default tool paths and default
`cc_args`:

| Family | c / c++ | link | ar | strip / objcopy | Defaults |
|---|---|---|---|---|---|
| clang | `bin/clang`, `bin/clang++` | `bin/clang++` (lld through `-fuse-ld=lld`) | `bin/llvm-ar` | `bin/llvm-strip`, `bin/llvm-objcopy` | `--target=<triple>`, `-no-canonical-prefixes`, `-Wno-builtin-macro-redefined`, date redaction (`-D__DATE__="redacted"` etc.) |
| gcc | `bin/<prefix>gcc`, `bin/<prefix>g++` | `bin/<prefix>g++` | `bin/<prefix>ar` | `bin/<prefix>strip`, `bin/<prefix>objcopy` | `-no-canonical-prefixes`, `-fno-canonical-system-headers`, date redaction |
| zig | `zig cc`, `zig c++` | `zig c++` | `zig ar` | not supported | `-target <triple>`, cache folders in env |

For gcc, `<prefix>` is a target attribute (`tool_prefix`, for example
`xtensa-esp32-elf-`) or comes from the triple.

zig needs a subcommand as the first argument (`zig cc`) and a writable cache. `cc_tool` cannot
add a fixed first argument, and `cc_args` env values are fixed strings (no `$TMPDIR`
expansion). So the zig family uses a **minimal POSIX `sh` launcher** for each zig tool
(`cc`, `c++`, `ar`), made by the archive repo rule. The launcher:
- sets `ZIG_LOCAL_CACHE_DIR` and `ZIG_GLOBAL_CACHE_DIR` to `${TMPDIR:-/tmp}/zig-cache` (the same
  choice as `hermetic_cc_toolchain`; the cache is outside the sandbox but content-addressed);
- runs `exec "<zig>" <subcommand> "$@"` with `"$@"` quoted.
This is the only place where a shell launcher is allowed. The clang and gcc families call the
compiler binaries directly.

Built-in include folders: the rule-based API needs the compiler's built-in
include folders for header checks. Use `cc_args` /
`cxx_builtin_include_directories` support in rules_cc with folders relative to
the archive; for clang and zig, `-no-canonical-prefixes` plus archive-relative
paths. The builder chooses the exact mechanism that rules_cc 0.2.x supports.

### Toolchain features

Each generated toolchain supports, in every family:
- compilation modes `fastbuild`, `dbg` (`-g`, `-O0`) and `opt` (`-O2`, `-DNDEBUG`,
  `-ffunction-sections -fdata-sections`, `--gc-sections` at link);
- PIC (`-fPIC` when Bazel asks for it);
- static linking of the C++ runtime: `-static-libstdc++ -static-libgcc` for gcc, the
  equivalent for clang (`-static-libstdc++` with libc++ from the archive or sysroot) and zig
  (zig links its libc++ statically by default);
- freestanding targets (wasm32, xtensa) with no startfiles where the target needs it, set by
  the target's `linkopts`.

Use the rule-based API's features from `@rules_cc//cc/toolchains/args/...` where rules_cc
already defines them; define only what is missing. Each feature has a test in at least one
example (for example an `opt` build in the `gcc` example).

### Platform transition

The examples must build wasm and ESP32 binaries in the same `bazel test //...`
as host binaries, with no `--platforms` flag. So the module exports one small
rule (replaces the current `wasm_adapter`):

```starlark
load("@bazel_cc_hermetic//cc:defs.bzl", "platform_binary")

platform_binary(
    name = "hello_wasm",
    binary = ":hello_wasm_cc",       # a cc_binary
    platform = ":wasm32",            # a platform() target
)
```

It applies a transition on `//command_line_option:platforms` and returns the
binary file (and is executable when the binary is). Tests use its output as
`data`.

### Example workspaces

All examples run on a linux-x86_64 host. Examples with macOS archives also
run on macOS in CI.

| Example | Compiler | Targets | Test |
|---|---|---|---|
| `zig` | zig (latest stable) | linux x86_64 gnu, linux aarch64 gnu (cross), macos aarch64 (cross) | `cc_test` runs on host; cross binaries are checked by an `sh_test` that reads the ELF/Mach-O header (machine type) |
| `gcc` | bootlin x86-64 glibc gcc (has its own sysroot) | linux x86_64 | `cc_test` with a `cc_library` dependency runs on host |
| `clang` | official LLVM release (linux x86_64, macos aarch64) + a Debian sysroot archive | linux x86_64 (sysroot), wasm32 freestanding (same compiler) | on Linux: `cc_test` runs on host. On macOS: no macOS target (the Apple SDK is not hermetic), so the host `cc_test` is marked incompatible there, and only the linux x86_64 cross build and wasm32 are built and checked. wasm32 output is checked for the wasm magic bytes and an exported function |
| `wasi` | wasi-sdk (clang + wasi sysroot in one archive) | wasm32-wasip1 | `sh_test` runs the `.wasm` with a downloaded `wasmtime` archive and checks stdout |
| `arduino_esp32` | xtensa-esp32-elf gcc 5.2.0 + arduino-esp32 core 1.0.6 (the versions pinned now) | xtensa esp32 | a **full Arduino link**: the core is a `cc_library` built from the core sources, linked with the core's precompiled ESP-IDF SDK libraries, its linker scripts (`-T …`) and the `esp32` board variant, into a complete sketch ELF. The example does this wiring itself (its own `http_archive` for the core with a `build_file`, and the `linkopts`); the public API does not change. `sh_test` checks ELF machine = Xtensa (94) and that `setup`/`loop`/`app_main` resolve |

Each example has:
- `MODULE.bazel` with `bazel_dep(name = "bazel_cc_hermetic")` and
  `local_path_override(module_name = "bazel_cc_hermetic", path = "../..")`;
- `.bazelversion` = `9.3.3`;
- `.bazelrc` with `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1`;
- its own `platform()` targets.

Header and ELF checks use `rules_shell` `sh_test` (Bazel 9 has no built-in
`sh_test`) and plain POSIX tools (`od`, `head`). They must work on macOS too
(no GNU-only flags).

`tests/run_examples.sh` runs `bazel test //...` in each example folder and
stops on the first failure. With an argument, it runs one example only.

The root module also has `bazel build //...` that must pass (it loads and
checks the `.bzl` files). Starlark unit tests for tag validation are the
builder's call.

### CI

`.github/workflows/ci.yml`: a matrix of `{ubuntu-latest, macos-latest}` x
example. On macOS, skip examples that have no macOS archives (`gcc`,
`arduino_esp32`). The `clang` example runs on macOS with its host test marked
incompatible (see the examples table). Use Bazelisk (it reads `.bazelversion`). Cache the Bazel
repository cache.

## Things the old code did that are dropped (and why)

- **Target selectors** (`ls`/`glob` to make filegroups for each target from
  archive contents): `cc_tool` `data` = the archive's `:all_files` covers it,
  and zig/clang find their own target headers from `--target`. Add back only
  if a real compiler needs it.
- **`setup` script and bash wrappers for each tool**: replaced by `cc_args`
  env and direct `cc_tool`s (except the zig launcher, if it is needed).
- **`directories` (mkdir for cache folders)**: zig makes its own cache
  folders.

## Decided by the user

- Approach A.
- The repo exports hermetic C++ rules for other repos.
- Example/test workspaces test the approach against different compilers.

## Decided by the user (2026-11-28, after the builder check)

1. Only the root module's `cc` tags make toolchains; a non-root module's tags fail clearly.
2. Builds are fully hermetic; at run time host tests may load the host glibc; the C++ runtime
   is linked statically. No musl / fully static binaries.
3. The `clang` example on macOS builds the linux and wasm32 cross outputs only; its host test
   is marked incompatible there.
4. Toolchain features: `fastbuild`/`dbg`/`opt`, PIC, static C++ runtime. No shared libraries,
   sanitizers or coverage in 0.1.
5. zig: a POSIX `sh` launcher sets the cache folders under `$TMPDIR` and adds the subcommand.
6. ESP32: a full Arduino link (core + SDK libraries + linker scripts + `esp32` variant), wired
   in the example, not in the public API.

## How the work runs

The work follows the repo's `pr-lifecycle` flow with the **infra** preset: `/plan-ft-dev`
writes the changeset in `docs/1-WIP/` (this session's model), `/green #glm` implements it (the
Cursor agent on `glm-5p3-flash`, watched by a driver subagent), `/pr-wrap` validates and wraps.

## Calls made by Claude (the user can change them)

- Module name `bazel_cc_hermetic` (same as the GitHub repo name).
- Bazel 9.3.3, rules_cc latest (0.2.22 today), platforms latest.
- Remove all experiments that are not toolchains.
- The set of 5 examples and their compilers (above).
- Keep ESP32 at the versions pinned now (gcc 5.2.0, core 1.0.6). Updating to
  arduino-esp32 3.x / gcc 13 is later work.
- Update zig from 0.11.0 to the latest stable.
- Toolchain choice by exec platform constraints, not `rctx.os`.
- CI on Linux and macOS.

## Left to the builder

- Exact URLs and sha256 values of all archives.
- Exact default flags for each family, and how built-in include folders are
  declared with rules_cc 0.2.x.
- Whether to add Starlark unit tests for tag validation.
- README content, in line with the public API above.
