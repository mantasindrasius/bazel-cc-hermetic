# Initial Discovery: ESP-IDF on the gcc family: Espressif's xtensa gcc 15 and `examples/esp_idf` with the prebuilt ESP-IDF 5 libraries

**Changeset**: [2026-11-28-bzlmod-n8-esp-idf-example.md](./2026-11-28-bzlmod-n8-esp-idf-example.md)
**Date**: 2026-11-28
**Passes**: 3 (copied from the `#bzlmod` whole-work discovery; node-specific passes are appended below)

## Combined Conclusions

**For this node (n8)**: Exploration 3 (below) lists the two archives. The old repo had no ESP-IDF support; n6 (Arduino ESP32 1.0.6, gcc 5.2.0) is the nearest prior art.


- The repo is a proof of concept on **Bazel 5.4.0** (`.bazelversion`) with a single `WORKSPACE`
  (workspace name `bazel_hermetic`). There is no `MODULE.bazel`. Bazel 9 does not read
  `WORKSPACE`, so the move to Bazel 9 and to `MODULE.bazel` must happen in one change.
- `.bazelrc` holds one line: `build --host_cxxopt="-std=c++14" --incompatible_enable_cc_toolchain_resolution`.
  The incompatible flag is the default since Bazel 7 and must go.
- **Toolchain code** lives in `toolchain/`:
  - `toolchain.bzl` (699 lines): macros `cc_toolchain_config` (downloads one archive per host OS
    through `_cc_toolchain_repository`, writes bash wrapper scripts per tool, a `setup` script with
    env/dirs, and filegroups from `ls`/`glob` "target selectors") and `register_cc_toolchain`
    (`_sysroot_repository` + `native.register_toolchains`). Host choice is made at fetch time
    with `rctx.os` in `_cc_toolchain_select_host`. Paths are hardcoded as `external/<repo>/…`.
  - `toolchain_config.bzl` (414 lines): the legacy `cc_toolchain_config` API
    (`create_cc_toolchain_config_info`, hand-written `feature()`s, `tool_path`).
  - `BUILD.sysroot.bazel`, `BUILD.cc_toolchain.bazel`: templates for the generated repos.
  - `wasm_adapter.bzl`: a rule with a transition on `//command_line_option:platforms` to `//:wasm64`.
  - `templates/`, `wrappers/`: unused helpers.
- Only **zig 0.11.0** (linux x86_64, macOS) is registered (`cc_target_linux_x86_64`). The LLVM
  17.0.6 archive for wasm64 exists only for macOS arm64, so wasm cannot build on Linux. The ESP32
  toolchain (`xtensa_esp32_elg_gcc`, gcc 5.2.0) and core (`esp32_core` 1.0.6) are downloaded but
  their registration is commented out; `BUILD.bazel` names `hello_esp32.cc`, which does not exist.
- `WORKSPACE` also carries experiments that are not toolchains: `hermetic_cc_toolchain` v2.1.2
  (unused), `rules_foreign_cc` 0.9.0, OpenCV 4.8.1, QEMU 8.1.1 + a Debian qcow2 image +
  `//qemu:qemu.bzl` `virtual_machine`, `rules_python` 0.26.0 + `pip_parse` (`requirements.txt`),
  `io_bazel` 6.4.0 sources, `com_google_protobuf` 4.24.4, a macOS SDK from Dropbox,
  `llvm_project` 17.0.4, and large commented-out blocks (bootlin gcc, toolchains_llvm, aspect gcc).
- Root `BUILD.bazel` has `hello_world`, `hello_world_lib` (with `-I external/zig_cc/...`),
  `hello_world_bin`, `hello_world_wasm`, `hello_esp32` (missing source), platforms `linux_x86`,
  `wasm64`, and `wasm_adapter`.
- The repo now has agent tooling (`.agents/`, `AGENTS.md`), `docs/` layout, and
  `scripts/check-unwrapped-wip.sh` (PR #1). No stable feature docs exist yet; no
  `docs/architecture.md`; no `README.md`.
- **Reference design for the generated code**: rules_cc 0.2.22
  `examples/rule_based_toolchain` builds clang/gcc toolchains by hand with `cc_tool`,
  `cc_tool_map`, `cc_args`, `cc_toolchain` from `@rules_cc//cc/toolchains:*`, selects the host
  archive with `select()` on exec constraints, and sets
  `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` in `.bazelrc`.
- Latest Bazel: **9.3.3** (GitHub releases API, 2026-11-28). `bazel` on this machine is Bazelisk.
- The approved design is `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`.

## Exploration 1: repository layout and toolchain code — 2026-11-28

**Agent**: parent Grep/Glob/Read (shell)
**Scope**: what the repo holds, how toolchains are declared and generated today

### Sequence

1. `git ls-files` (filtered) — list tracked files
2. Read `.bazelversion`, `WORKSPACE`, `.bazelrc` — Bazel version and external deps
3. `bazel --version` — confirm Bazelisk downloads 5.4.0
4. Read `BUILD.bazel`, `toolchain/toolchain.bzl`, `toolchain/BUILD.bazel`, `toolchain/wasm_adapter.bzl` — how targets and toolchains are declared
5. `wc -l toolchain/*.bzl toolchain/*/* qemu/*` — size of the code
6. `curl https://api.github.com/repos/bazelbuild/bazel/releases/latest` — latest Bazel
7. Read `toolchain/BUILD.sysroot.bazel`, `toolchain/BUILD.cc_toolchain.bazel`, `qemu/BUILD.bazel` (head) — generated repo templates
8. Grep `feature\(|name = "|action_names|tool_path|sysroot` in `toolchain/toolchain_config.bzl` — which legacy API it uses

### Grep / glob

| Tool | Pattern / glob | Path scope | Notable hits |
|------|----------------|------------|--------------|
| Grep | `feature\(` | `toolchain/toolchain_config.bzl` | `compile_flags` :124, `link_flags` :152, `executable_link_flags` :168, `library_link_flags` :190, `__toolchain_environment_vars` :235 |
| Grep | `tool_path` | `toolchain/toolchain_config.bzl` | `tool_path(name = name, path = wrapper_file.path)` :105 |
| ls | `toolchain/` | repo | `toolchain.bzl` 699, `toolchain_config.bzl` 414, `wasm_adapter.bzl` 30 lines |

### Inspected files

#### `.bazelversion`, `.bazelrc`

```
5.4.0
build --host_cxxopt="-std=c++14" --incompatible_enable_cc_toolchain_resolution
```

#### `WORKSPACE` (excerpts)

```python
workspace(name = "bazel_hermetic")
load("//toolchain:toolchain.bzl", "cc_toolchain_config", "cc_toolchain_targets",
     "cc_include_target_selectors", "register_cc_toolchain", "cc_libs_target_selectors")

cc_toolchain_config(
    name = "zig_cc",
    os_archives = {
        "linux:x86_64": {"url": "https://ziglang.org/download/0.11.0/zig-linux-x86_64-0.11.0.tar.xz", ...},
        ...
    },
    c = {"executable": "zig", "args": ["cc"]},
    cc = {"executable": "zig", "args": ["c++"]},
    ar = {"executable": "zig", "args": ["ar"]},
    directories = {"ZIG_LOCAL_CACHE_DIR": "$TMPDIR/$TOOLCHAIN_NAME/zig_cache", ...},
    env = {"ZIG_LIB_DIR": "$OS_TOOLCHAIN_PATH/lib", ...},
    targets = [cc_include_target_selectors()],
    export_targets = ["x86_64-linux-gnu_includes"],
)
register_cc_toolchain(
    name = "cc_target_linux_x86_64",
    target = "x86_64-linux-gnu",
    target_compatible_with = ["@platforms//cpu:x86_64", "@platforms//os:linux"],
    toolchain = "@zig_cc",
    include_files = ["@zig_cc//:x86_64-linux-gnu_includes"],
)
cc_toolchain_config(name = "llvm_cc", os_archives = {"mac os x:aarch64": {... clang+llvm-17.0.6-arm64-apple-darwin22.0 ...}}, ...)
register_cc_toolchain(name = "cc_target_wasm64", target = "wasm64",
    target_compatible_with = ["@platforms//cpu:wasm64"], toolchain = "@llvm_cc",
    copts = ['-v', '-Os'], linkopts = ['-v', '-nostdlib', '-Wl,--no-entry'])
```

Non-toolchain experiments in the same file: `rules_foreign_cc` 0.9.0, `rules_python` 0.26.0 +
`pip_parse(requirements_lock = "//:requirements.txt")`, `io_bazel` 6.4.0, `com_google_protobuf`
4.24.4, `opencv_opencv` 4.8.1 (cmake), `qemu_qemu` 8.1.1 (configure_make),
`debian-12-nocloud-amd64` qcow2, `virtual_machine(...)` from `//qemu:qemu.bzl`, `macosx_sdk`
(Dropbox URL), `llvm_project` 17.0.4, `esp32_core` 1.0.6 and `xtensa_esp32_elg_gcc` 5.2.0.

#### `BUILD.bazel`

```python
cc_library(
  name = "hello_world_lib",
  hdrs = ["hello_world_lib.h"],
  srcs = ["hello_world_lib.cc"],
  copts = ['-I', "external/zig_cc/lib/libcxx/include/"],
)
cc_binary(name = "hello_esp32", srcs = ["hello_esp32.cc"], ...)   # source file does not exist
platform(name = "wasm64", constraint_values = ["@platforms//cpu:wasm64"])
wasm_adapter(name = "hello_world_wasm_adapt", dep = ":hello_world_wasm")
```

#### `toolchain/toolchain.bzl` (excerpts)

```python
def _cc_toolchain_repository_impl(rctx):
    result = rctx.download_and_extract(url = rctx.attr.url, sha256 = rctx.attr.sha256, stripPrefix = rctx.attr.strip_prefix)
    if rctx.attr.sha256 == None and result.success:          # never true: the default is ""
        print("No sha256 provided for %s. Downloaded hash: $s" % (...))   # `$s` should be `%s`
    ...
    for tool in ['c', 'cc', 'ar', 'ld', 'nm']:
        _write_command_wrapper(rctx, script_path, _enrich_with_run_before_script(...), ...)

def _cc_toolchain_select_host_impl(rctx):
    os_name = '%s:%s' % (rctx.os.name, rctx.os.arch)        # host chosen at fetch time
    ...
def _write_command_wrapper(rctx, filepath, command_desc, script_dir = ""):
    ...
{run_before} && $EXECUTABLE {args} $@                         # unquoted $@
...
    env.update({'OS_TOOLCHAIN_PATH': 'external/%s' % rctx.attr.name})   # hardcoded external/ path
...
    native.register_toolchains("@%s//:toolchain" % name)
```

#### `toolchain/wasm_adapter.bzl`

```python
def _wasm_impl(settings, attr):
    return {"//command_line_option:platforms": ["//:wasm64"]}
wasm_transition = transition(implementation = _wasm_impl, inputs = [], outputs = ["//command_line_option:platforms"])
wasm_adapter = rule(implementation = _wasm_adapter_impl, attrs = {
    "dep": attr.label(allow_single_file = True, cfg = wasm_transition),
    "_whitelist_function_transition": attr.label(default = "@bazel_tools//tools/whitelists/function_transition_whitelist"),
})
```

### Findings

- Everything that registers a toolchain goes through `WORKSPACE` macros and must be rewritten as a
  module extension; nothing can be kept as is under Bazel 9.
- The legacy `toolchain_config.bzl` and the bash wrappers are replaced by the rules_cc rule-based
  API (design doc, approach A).
- `wasm_adapter` is the seed of the generic `platform_binary` rule.
- `ld`, `nm`, `objdump`, `strip` are unconfigured stubs that exit 1.

## Exploration 2: rules_cc rule-based toolchain example — 2026-11-28

**Agent**: parent Grep/Glob/Read (shell)
**Scope**: the API the generated toolchains will use

### Sequence

1. Download and extract `rules_cc` 0.2.22 source into the session scratchpad — read the API
2. `ls cc/toolchains examples` — what the API offers
3. Read `examples/rule_based_toolchain/MODULE.bazel`, `.bazelrc`, `.bazelversion`, `toolchains/clang/BUILD.bazel`, `toolchains/clang/tools/BUILD.bazel` — a complete hand-written hermetic toolchain

### Grep / glob

| Tool | Pattern / glob | Path scope | Notable hits |
|------|----------------|------------|--------------|
| ls | `cc/toolchains/` | rules_cc 0.2.22 | `args.bzl`, `tool.bzl`, `tool_map.bzl`, `toolchain.bzl`, `feature.bzl`, `make_variable.bzl`, `actions/`, `args/`, `features/` |
| find | `-type f` | `examples/rule_based_toolchain` | `toolchains/{clang,gcc}/{BUILD.bazel,*.BUILD,args/,tools/}`, `constraint/BUILD.bazel` |

### Inspected files

#### `examples/rule_based_toolchain/MODULE.bazel` (excerpt)

```python
bazel_dep(name = "platforms", version = "0.0.10")
bazel_dep(name = "rules_cc")
http_archive = use_repo_rule("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")
http_archive(name = "clang-linux-x86_64", build_file = "//toolchains/clang:clang.BUILD", sha256 = "...", type = "zip", url = "https://chrome-infra-packages.appspot.com/dl/fuchsia/third_party/clang/linux-amd64/+/git_revision:...")
http_archive(name = "linux_sysroot", build_file = "//toolchains/clang:linux_sysroot.BUILD", ...)
http_archive(name = "gcc-linux-x86_64", build_file = "//toolchains/gcc:gcc.BUILD", strip_prefix = "x86-64--glibc--stable-2024.05-1", urls = ["https://toolchains.bootlin.com/downloads/releases/toolchains/x86-64/tarballs/x86-64--glibc--stable-2024.05-1.tar.xz"])
register_toolchains("//toolchains:host_toolchain", dev_dependency = True)
```

#### `.bazelrc`

```
build --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1
```

#### `toolchains/clang/BUILD.bazel` (excerpt)

```python
cc_toolchain(
    name = "host_clang",
    args = select({"@platforms//os:linux": ["//toolchains/clang/args:linux_sysroot"], "//conditions:default": []}) + [
        "//toolchains/args:no_absolute_paths_for_builtins", "//toolchains/args:warnings", "//toolchains/args:target"],
    compiler = "clang",
    enabled_features = ["@rules_cc//cc/toolchains/args:experimental_replace_legacy_action_config_features"],
    known_features = ["@rules_cc//cc/toolchains/args:experimental_replace_legacy_action_config_features"],
    tool_map = select({"@platforms//os:macos": "//toolchains/clang/tools:macos_tools", "//conditions:default": "//toolchains/clang/tools:default_tools"}),
)
toolchain(name = "host_clang_toolchain", toolchain = ":host_clang", toolchain_type = "@bazel_tools//tools/cpp:toolchain_type")
```

#### `toolchains/clang/tools/BUILD.bazel` (excerpt)

```python
COMMON_TOOLS = {
    "@rules_cc//cc/toolchains/actions:assembly_actions": ":clang",
    "@rules_cc//cc/toolchains/actions:c_compile": ":clang",
    "@rules_cc//cc/toolchains/actions:cpp_compile_actions": ":clang++",
    "@rules_cc//cc/toolchains/actions:link_actions": ":lld",
    "@rules_cc//cc/toolchains/actions:objcopy_embed_data": ":llvm-objcopy",
    "@rules_cc//cc/toolchains/actions:strip": ":llvm-strip",
}
cc_tool_map(name = "default_tools", tools = COMMON_TOOLS | {"@rules_cc//cc/toolchains/actions:ar_actions": ":llvm-ar"})
cc_tool(
    name = "clang",
    src = select({"//constraint:linux_x86_64": "@clang-linux-x86_64//:bin/clang", "//constraint:macos_aarch64": "@clang-macos-aarch64//:bin/clang", ...}),
    data = [":exec_platform_builtin_headers", ":exec_platform_multicall_support_files"],
)
```

### Findings

- `cc_tool` + `cc_tool_map` + `cc_args` + `cc_toolchain` cover everything the old legacy config did,
  with the host archive chosen by `select()` on exec-platform constraints.
- `BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` removes the host autodetected toolchain, which is the
  hermeticity proof the examples need.
- The generated hub repo can emit the same shape as this hand-written example.

## Exploration 3: ESP-IDF archives — 2026-11-28

**Agent**: parent Grep/Glob/Read (shell)
**Scope**: which toolchain and which prebuilt ESP-IDF to pin

### Sequence

1. `curl https://espressif.github.io/arduino-esp32/package_esp32_index.json` — the latest non-rc platform (4.0.0) and its tool versions
2. Stream-list `xtensa-esp-elf-15.2.0_20251204-x86_64-linux-gnu.tar.gz` — tool names, dynconfig
3. Download and list `esp32-libs-4.0.0.zip` — libraries, linker scripts, flags

### Grep / glob

| Tool | Pattern / glob | Path scope | Notable hits |
|------|----------------|------------|--------------|
| json | platform 4.0.0 toolsDependencies | package index | `esp-x32` 2512, `esp32-libs` 4.0.0 |
| tar -t | `bin/*-(gcc|g++|ar|strip|objcopy)` | toolchain | `xtensa-esp32-elf-{gcc,g++,ar,strip,objcopy}`, `xtensa-esp-elf-*`, s2/s3 variants |
| tar -t | `dynconfig` | toolchain | `xtensa-esp-elf/lib/xtensa_esp32.so` |
| unzip -l | `*.ld`, `*.a`, `flags/` | esp32-libs | `ld/{sections.ld,esp32.rom.*.ld,…}`, 174 `.a`, `qio_qspi/include/sdkconfig.h`, `flags/{defines,includes,c_flags,cpp_flags,ld_flags,…}` |

### Findings

- Toolchain: `https://github.com/espressif/crosstool-NG/releases/download/esp-15.2.0_20251204/xtensa-esp-elf-15.2.0_20251204-x86_64-linux-gnu.tar.gz`, SHA-256 `25c88f84ec4a6538e370dfb9af11d2d67cb4cc698e1062272412dcab3be19b38`, 334 MB, top dir `xtensa-esp-elf/`; macOS arm64 build exists (`…-aarch64-apple-darwin.tar.gz`, `2479d4b7…da51`).
- Prebuilt ESP-IDF for esp32: `https://github.com/espressif/arduino-esp32/releases/download/4.0.0/esp32-libs-4.0.0.zip`, SHA-256 `2dd193923a6483a00116edfc7026a0789225e345785d4bd7a9871c5e14f8d927`, 47 MB, top dir `esp32-libs/`.
