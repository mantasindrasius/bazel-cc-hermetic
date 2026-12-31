# Architecture

How `bazel_cc_hermetic` works inside: the module extension, the generated
repositories, the hub, the compiler families and the launchers, and the
hermeticity design. The consumer-facing API is documented in
[`README.md`](README.md) and [`docs/features/toolchains.md`](docs/features/toolchains.md).

## The `cc` module extension

`cc/extensions.bzl` defines the `cc` module extension with four tag classes:
`archive`, `compiler`, `target` and `exclude_module`. Its implementation:

1. Drops the tags of every module the root names in `cc.exclude_module`
   (root only — a non-root module using the tag fails): the named module's
   tags are skipped before validation, as if it declared none. A name that
   is not a non-root module declaring `cc` tags fails with the sorted list
   of the modules that do.
2. Collects and validates the tags (`_collect_archives`,
   `_collect_compilers`, `_collect_targets`): a non-root module's archive,
   compiler and target names are keyed `<module>__<name>` (the root's stay
   bare) and its references (compiler → archive, target → compiler,
   sysroot → archive) resolve inside the declaring module; `__` in a
   declared name fails — so every generated repository and hub name is
   unique by construction and the hub and archive rules need no knowledge
   of modules. Beyond naming, every archive must carry a
   `sha256`, names must be unique per `(name, host)` / per compiler / per
   target, references must resolve, sysroot-relative directories require a `sysroot`,
   tool-role overrides must exist in the family table,
   and every `fail()` message names the offending tag.
3. Generates one repository per `(archive, host)` variant via the
   `cc_archive` repository rule (`cc/private/archive_repo.bzl`), which
   downloads the pinned archive and exports its tool files.
4. Generates the hub repository `@cc_toolchains` (`cc/private/hub_repo.bzl`)
   whose `BUILD` file is rendered from the validated tag model.

The extension declares `reproducible = True` in its metadata.

## Generated repositories

One `cc_archive` repository per `(archive, host)`:

- downloads the archive with `urls` + `sha256` (+ optional `strip_prefix`,
  `type`) — a hermetic, checksum-pinned download;
- exports `:all_files` plus one target per tool role (the binary, or the
  launcher script when the family runs a subcommand; a prefixed family
  exports every distinct tool path its targets resolve to — role → the
  list of paths), `:compiler_files` and `:toolchain_root`/`:root` (the
  archive root, used for include/library allowlists and sysroots);
- has one `:mingw_files_<arch>` filegroup per MinGW-w64 architecture
  (`cc/private/mingw.bzl`): the headers and runtimes that such an archive
  keeps in `<arch>-w64-mingw32/`, empty for every other archive. They are
  not part of `:compiler_files`, because the archive repeats its thousands of
  headers for each architecture and an action reads only one;
- runs no program: it lists, deletes and writes files through the repository
  context, so the same code works on a Windows host. The listing does not
  enter links to directories, which could lead back to a parent;
- links a tool's name to the program that is the same tool, when the archive
  ships only the latter (a family's `aliases`): llvm-mingw's Windows archives
  have `lld-link` as `ld.lld.exe` only;
- prunes the extracted tree before anything below reads it: when `keep`
  lists archive-relative path prefixes, everything outside them is
  deleted, and files whose paths hold a character no Bazel target name or
  glob pattern can carry (`"` `:` `\`, the wildcards `*` `?` — Bazel globs
  have no escape syntax) are removed as well. `[` and `]` are matched
  literally by globs and their names stay. The deleted files are man
  pages, systemd units and the like, nothing compilation reads;
- writes a placeholder file into every empty directory of the extracted
  archive. Bazel materializes only files into action sandboxes, and the
  `directory()` targets the generated BUILD globs list files only, so an
  archive directory that ships empty would vanish wherever the directory
  itself is what a tool looks for — clang's WASI driver, for one, emits
  C++ include paths only when `<sysroot>/include/c++/v1` exists, which
  the wasi-sysroot release keeps deliberately empty. A placeholder inside
  an include path is inert to the compiler.

Repo names are `cc_archive_<archive><hostsuffix>`, where the host suffix comes
from `cc/private/hosts.bzl` (`_linux_x86_64`, …, or `_any` for `host = ""`).
`host_executable()` in the same file adds `.exe` to the tool paths of a
Windows variant; the archive repository and the hub both resolve paths with it.

`@cc_msvc` (`cc/private/msvc.bzl`) holds the arguments of the MSVC ABI
toolchains, and is the only repository that names Microsoft's files
(`@msvc_runtime` and `@windows_sdk`, from the `windows_support` module). Its
rule fails until the user has accepted both licenses, so nothing can reach the
downloads without passing that check. `windows_support` itself checks the Visual
Studio license only.

`@cc_archive_microsoft__compiler_<host>` (`cc/private/msvc_compiler.bzl`) holds
Microsoft's own compiler for one Windows host, with the tools for each target
CPU in `bin/x64/` and `bin/arm64/`. It is put together from the packages of
Visual Studio's installer, pinned in that file, and has the same license check.
It has the layout of an archive repository, so the hub treats it as one.

Code never hardcodes `external/<repo>/…` paths; everything crosses repository
boundaries as `Label`s.

## The hub: `@cc_toolchains`

`cc/private/hub_repo.bzl` renders the hub's `BUILD` file with the rules_cc
rule-based API, all targets in sorted order for a stable generated file:

- one `cc_tool` per `(compiler, host, tool role)` — per `(target, host,
  tool role)` for a family whose tool paths carry a `{prefix}` placeholder
  (the gcc family names its tools after the target): its `src` lives in the
  archive repository of that host variant, with the archive's
  `allowlist_include_directories`. A gcc tool runs with the whole archive
  as its data (its headers live under the target directory and the sysroot
  it carries) and the archive root as its include allowlist. Toolchain
  resolution picks the host variant, so only the archive for the current
  host ever downloads;
- one `cc_tool_map` per `(compiler, host)`, or per `(target, host)` for a
  prefixed family, mapping the rules_cc action sets
  (`c_compile` + assembly → `cc`, the C++ compile/link sets → `cxx`,
  `ar_actions` → `ar`; disjoint by design). A family with a `link` role links
  with that tool instead of `cxx`;
- per-target `cc_args` that are pure strings: `-target <triple>` for the
  families that select the target by flag (`zig`, `clang` — a prefixed
  family's driver is named after the target, which is the selection
  itself), the freestanding `-nostdlib -fno-sanitize=undefined`, and the
  consumer's `copts`/`cxxopts`/`linkopts`;
- per-`(target, host)` `cc_args` that point into a host's archive: include
  and library directories as `subdirectory()` + formatted `-isystem`/`-L`
  args (resolved against the compiler's archive by default;
  `sysroot_include_dirs`/`sysroot_lib_dirs` resolve against the target's
  sysroot archive instead — the sysroot repository resolves by the
  sysroot archive's own host variants — the compiler's host first, then
  the any-host variant — and the sysroot's files join the tools' data),
  and a `cc_sysroot` when the target declares a sysroot archive;
- per-`(compiler, host)` `cc_args` that set a compiler's `{archive_root}`
  `env` values: a `cc.compiler(env = …)` value carrying the `{archive_root}`
  placeholder cannot stay a static `cc_tool` env string — the archive's
  execroot-relative root is a generated repository name no consumer may
  hardcode — so the hub renders it as a `cc_args` whose `env` substitutes
  the archive repository's `:root` directory label (the same
  label-substitution mechanism the `--sysroot` args use), and the toolchain
  adds it to every action that compiles or links with that compiler. The
  placeholder is opt-in and inert for every compiler whose `env` does not
  use it;
- shared compilation-mode `cc_args` selected on `--compilation_mode`:
  `fastbuild` adds nothing, `dbg` adds `-g -O0`, `opt` adds
  `-O2 -DNDEBUG -ffunction-sections -fdata-sections` and `-Wl,--gc-sections`
  at link;
- one `cc_toolchain` + `toolchain()` per `(target, host)`, with
  `exec_compatible_with` from the host table and `target_compatible_with`
  from the target;
- for a target whose triple is `<arch>-w64-windows-gnu` or
  `<arch>-w64-mingw32`, a data-only `cc_args` that makes the archive's
  `:mingw_files_<arch>` inputs of the target's compile and link actions
  (clang finds the directory from the triple; a prefixed family already runs
  with its whole archive);
- the `cc_artifact_name_pattern`s of `cc/private/artifacts.bzl`, attached to
  the toolchains of every target with `@platforms//os:windows`: executables
  are `<name>.exe` and shared libraries `<name>.dll`. Other targets keep
  Bazel's default names;
- the per-target selection machinery: a `constraint_setting` `target` with a
  `constraint_value` per `cc.target` (`target_<name>`, plus the
  `default_constraint_value` `target_any` for platforms that name no
  target), a `platform()` named after each `cc.target` (its
  `target_compatible_with` plus its `target_<name>` value), a
  `config_setting` on the `@bazel_cc_hermetic//cc:toolchain` string flag for
  the empty value, one per target, and one per target on the target's
  constraint value; each target's three settings are combined into a
  `selects.config_setting_group` of `match_any`, and every generated
  `toolchain()` carries its target's group as its `target_settings` — so
  a named target excludes every other toolchain. The empty-flag clause
  additionally requires `target_any`, so it matches only platforms that
  name no target value at all: the default host platform and a custom
  platform of only cpu/os keep matching every toolchain of their platform,
  while a platform that carries a `target_<name>` value matches only that
  target's toolchains. The discrimination rides in `target_settings`, not
  in a hard `target_<name>` on the toolchains' `target_compatible_with` —
  a hard constraint could never match `@platforms//host`, which carries
  only cpu/os, and every plain host build would fail. A `cc.target` named
  `any` is rejected at module resolution: it would collide with the
  setting's `target_any` default value;
- a `config_setting` per host key (the host table's exec constraints), and
  a per-target `objcopy_<target>` alias for every target whose family's
  tool table carries an `objcopy` role: the alias `select`s the family's
  `cc_tool` for that role on the host the build runs on (an any-host
  archive variant becomes the select's default), so a rule that runs the
  target toolchain's own objcopy (rules outside this module, e.g. the
  image formats of [`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework))
  names `@cc_toolchains//:objcopy_<target>` without spelling the
  host- and prefix-dependent tool label. A family without the role (zig)
  gets no alias — its consumer fails with a message that names the family;
- a `targets.bzl` exporting the known `cc.target` names, which
  `cc/defs.bzl` loads to validate a wrapper's `target` at analysis time
  without building anything, plus `TARGET_FAMILIES` (target name →
  compiler family) and `FAMILIES_WITH_OBJCOPY` (the families with an
  `objcopy` role, rendered from the family tables) — the image-format
  macros read both to fail with a named-family message instead of a
  missing label.

The toolchain enables the
`experimental_replace_legacy_action_config_features` flag, so the rule-based
args replace Bazel's legacy action-config features instead of stacking on
them — the generated toolchain, not the legacy feature set, decides the
flags. The static C++ runtime needs no generated flags for zig, whose family
links its libc++ statically by default; the clang and gcc families render
their `static_cxx_flags` at link when the target sets
`static_cxx_runtime = True` (clang `-static-libstdc++`, gcc
`-static-libstdc++ -static-libgcc`), and freestanding targets get none. The
legacy `static_libgcc` behaviour is covered by the replacement args.

## Families and the launcher

`cc/private/families.bzl` holds one table per compiler family — the default
tool path per role, the subcommand each tool runs, the environment lines
every launcher exports, and optional per-role shell preambles. The `zig`,
`clang`, `clang-cl`, `emscripten`, `gcc` and `msvc` families are defined.

The gcc family runs the archive's prefixed binaries directly
(`bin/{prefix}gcc`, `bin/{prefix}g++`, `bin/{prefix}ar`,
`bin/{prefix}strip`, `bin/{prefix}objcopy`) — no launcher. `{prefix}` is
the target's `tool_prefix` (empty means the target's triple): a gcc
toolchain names every tool after its target triplet
(`x86_64-linux-gcc`, `xtensa-esp32-elf-gcc`, …), so its tools resolve per
target — the hub renders one `cc_tool`/`cc_tool_map` per `(target, host)`
for it, and no `-target` flag is generated (the driver's name selects the
target). Family default args: `-no-canonical-prefixes`,
`-fno-canonical-system-headers` and date redaction;
`static_cxx_runtime = True` adds `-static-libstdc++ -static-libgcc` at
link. gcc finds the sysroot an archive carries relative to its own install,
so the tools run with the whole archive as their data and the archive's
`libexec/` (cc1, cc1plus, collect2) joins the compiler files.

The clang family runs the archive's binaries directly (`bin/clang`,
`bin/clang++`, `bin/llvm-ar`, `bin/llvm-strip`, `bin/llvm-objcopy`) — no
launcher — with family default args (`-no-canonical-prefixes`,
`-Wno-builtin-macro-redefined`, date redaction) and `-fuse-ld=lld` at link.
No family entry is needed for the linker: clang's driver picks the lld
flavour that matches the target (`ld.lld` on ELF, `wasm-ld` on a wasm
triple) from the archive's `bin/`, which the archive repository therefore
puts into the tools' data.

The emscripten family's compilers are Python scripts (`script_roles`):

- the archive repository writes a `sh` launcher per script. It starts the Python
  that `CC_PYTHON` names; the hub sets `CC_PYTHON` and `CC_NODE` with `cc_args`
  that hold the labels of the two archives, so no repository name is written down;
- the archive repository also writes `emscripten/.emscripten`, `emcc`'s
  configuration (`files`). `FROZEN_CACHE` stops `emcc` from building libraries into
  the archive;
- the path of clang is relative and `--sysroot` is passed (`archive_sysroot`).
  `emcc`'s defaults are absolute and would put the machine's paths into the depfiles;
- Bazel accepts only `.exe`, `.wasm` or nothing as the extension of a toolchain's
  executables. `emscripten_module` therefore calls `cc_common.link` with a name that ends in
  `.js`, and declares the `.wasm` file as an additional output.

The clang-cl family (`msvc = True` in its table) shares no flag with the
others. The hub leaves out its GNU-style args and takes `cl.exe`-style ones from
`@cc_msvc`, which also switch off Bazel's own defaults (`no_legacy_features`):

- the compiler is `bin/clang` with `--driver-mode=cl`, because not every archive
  has a `clang-cl`;
- `lld-link` is called directly. `/X` for the compiler and `LIB` for the linker
  keep both from looking for an installed Visual Studio;
- `/Brepro` leaves out timestamps, so equal inputs give equal files;
- long commands go into a file (`supports_param_files`), because Windows limits
  a command line to 32,767 characters.

The msvc family is Microsoft's compiler (`microsoft_compiler = True`). Its
`{prefix}` is Microsoft's name of the target CPU. `msvc.bzl` renders its
arguments beside clang's (the `cl_` targets of `@cc_msvc`). They differ where
`cl.exe` lacks a clang flag:

- it writes no `.d` file, so it prints the headers it reads (`/showIncludes`)
  and Bazel's `parse_showincludes` feature takes them from its output;
- `/Brepro` makes it ignore definitions of `__DATE__`. The undocumented
  `/d1nodatetime` lets the usual redaction work. That is safe because the
  compiler's version is pinned; check it when updating;
- Microsoft's headers are external headers (`/external:I`), so they cause no
  warnings.

Bazel requires a strip tool, and Microsoft has none, so the role names
`link.exe` and fails if it is ever run.

The zig family runs `zig cc` / `zig c++` / `zig ar` through a generated POSIX
`sh` launcher per tool (written by `cc_archive` into the archive repository).
Family default args add `-Wno-builtin-macro-redefined` and date redaction
(`-D__DATE__="redacted"`, `-D__TIME__`, `-D__TIMESTAMP__`), the same redaction
the clang and gcc families carry — zig's clang frontend accepts the flags, and
its driver promotes `-Wdate-time` to an error at `-O2` without the redaction.
The launcher:

- sets `ZIG_LOCAL_CACHE_DIR`/`ZIG_GLOBAL_CACHE_DIR` to
  `${TMPDIR:-/tmp}/zig-cache/<inode of the zig binary>` — zig needs a writable
  cache, and outside the sandbox is the same choice hermetic_cc_toolchain makes
  (zig creates the directory itself). Each copy of zig on disk has its own
  folder: concurrent zig processes that run from different copies deadlock on
  the file locks of a shared cache. `tests/zig_cache_test.sh` checks the
  folders; `tools/stress/zig_cache_contention.sh` is the manual stress test
  that starts several Bazel servers with several copies of zig and looks for
  stalled links. A folder is ~80 MiB after one small target and is not
  removed: a new output base (expunge, worktree) leaves the old one behind in
  `TMPDIR`, `bazel clean` does not;
- sets `ZIG_LIB_DIR` relative to the launcher itself
  (`$(dirname "$0")/lib`), so the include paths zig emits stay
  exec-root-relative and Bazel can match them against the archive's
  allowlisted directories;
- `exec`s the zig binary with the role's subcommand and the arguments.

A Windows host cannot start these scripts, so its archive repository has none.
The hub instead renders one `zig_launcher` (`cc/private/zig_launcher.bzl`) per
tool role, constrained to that host. Its action compiles
`cc/private/launcher/launcher.zig` with the archive's zig, without a shell and
with a cache folder of its own. The program does what the scripts do, with
`%TEMP%` in place of `TMPDIR`; `tests/zig_launcher_test.sh` checks it on Linux.
The two are separate implementations: a new rewrite goes into both.

Three incompatibilities between zig and Bazel's legacy features are normalized
in the launcher's per-role preambles, so the generated `cc_args` stay plain:

- **`ar` flag normalization** — zig's archiver only understands llvm-ar
  style flags (`rcsD <archive> <objects>`), while Bazel passes
  llvm-libtool-darwin style flags (`-D -no_warning_for_no_symbols -static -o
  <archive>`) for apple targets. The `ar` preamble rewrites the latter into
  `rcsD` form.
- **Dropping `-pie`** — Bazel's force-PIC feature passes `-pie`/`-Wl,-pie`
  at link, which zig's driver rejects as unsupported linker args; the `cxx`
  preamble filters them out.
- **Dropping the strip-debug flag** — Bazel's default `--strip=sometimes`
  passes `-Wl,-S` (strip debug information only) at link in fastbuild, but
  zig's driver maps every strip-flavoured linker flag — `-Wl,-S` and
  `-Wl,--strip-debug` alike — to lld's strip-all `-s`, which removes the
  symbol table along with the debug sections. zig offers no strip-debug-only
  path (`zig objcopy --strip-debug` is unimplemented for ELF, and no flag
  spelling reaches lld undisguised), so the `cxx` preamble drops the flag
  the same way it drops `-pie`: a zig fastbuild binary keeps its symbol
  table and its debug info, where clang and gcc strip only the debug
  sections (`examples/conformance`'s `//:keeps_symbol_table_test` pins the
  behaviour).

## `platform_binary`

`cc/defs.bzl` defines `platform_binary(name, binary, platform)`: a rule whose
`binary` attribute carries a transition on `//command_line_option:platforms`
(inputs are kept, only the platforms change), so the binary builds for the
given `platform()` in the same build as the host targets. Bazel requires an
executable rule to produce its own executable, so the rule emits a **symlink**
to the transitioned binary's executable as its own executable output and
forwards the binary's files and runfiles; `bazel run` can execute it and
byte-level checks read the produced bytes through it. The symlink is named
`<name>.exe` when the binary is an `.exe`, because Windows starts no other
file; the wrappers below share the same implementation.

## `cc_target_binary` and `cc_target_test`

`cc/defs.bzl` defines the two wrapper rules the same way — a transition on
the named target's generated platform plus the
`@bazel_cc_hermetic//cc:toolchain` flag, then the shared symlink-and-forward
implementation. The transition keeps the incoming configuration for an
unknown `target` name and the rule's implementation `fail()`s instead: a
`fail()` inside a transition aborts the analysis of every dependent target
and no analysis test could assert on its message, so the failure must come
from the rule, where an analysis test can pin it.

The wrappers see the hub through the module's own repository mapping: a
module that runs the `cc` extension declares the extension with no tags and
`use_repo`s the same hub it generates for consumers
(`use_repo(cc, "cc_toolchains")` in the root `MODULE.bazel`), which is what
lets `cc/defs.bzl` load the hub's generated `targets.bzl` wherever the rules
are used.

## Test infrastructure

- `tests/run_examples.sh` runs `bazel test //...` in each example workspace
  (one per argument, all without) in the default mode and in `-c opt`, then
  `bazel build --force_pic //...`; it takes extra Bazel startup options from
  `BAZEL_STARTUP_OPTS`.
- `tests/extension_errors_test.sh` runs `bazel mod graph` in each fixture
  under `tests/fixtures/` and asserts the expected `fail()` message.
- `tests/windows_hosts_test.sh` declares an archive for a Windows host and
  checks its registration, its `.exe` tools and that it is fetched without
  `find`, `rm` and `chmod`. It runs on any host.
- `tests/msvc_license_test.sh` builds an MSVC target without the license
  variables: the build must fail and name both, and the hub must not name
  Microsoft's repositories.
- `tests/msvc_compiler_test.sh` checks the `msvc` family on any host without the
  compiler: its toolchains run on Windows only, no other compiler takes over,
  and the license is checked before the download.
- `tests/header_change_test.sh` edits headers and checks what `cl.exe` compiles
  again. It needs Windows.
- `cc/private/tests/` holds the unit tests of the pure functions under
  `cc/private/` (`bazel test //cc/private/tests/...`).
- `tests/checks/*.sh` are shared byte-level checks (`od`/`grep -a`, portable
  to macOS) of produced binaries, exported as `sh_test`s for every example.

## CI checks

`.github/workflows/ci.yml` runs on pushes to `main` and on pull requests:

- **`extension errors`** — `tests/extension_errors_test.sh`, the
  tag-validation fixtures under `tests/fixtures/`. It needs no compiler
  archives, so it fails fast and independent of the examples.
- **`discover examples`** — lists every `examples/*/MODULE.bazel` workspace
  and feeds the matrix of the next job, so a new example workspace becomes
  its own check with no workflow edit. `windows_msvc_cl` is left out: its
  compiler runs on Windows only.
- **`example (<name>)`** — one check per example workspace, each running
  `tests/run_examples.sh <name>` in all of that script's modes.
- **`examples (windows-latest)`** and **`examples (windows-11-arm)`** — the
  examples with Windows archives, listed in the job, one after another. The
  tests are shell scripts and use the runner's Git Bash; the toolchains need no
  shell. The job first moves the runner's Visual Studio and Windows SDK away, so
  a toolchain that used them would fail.

The workflow is least-privilege (`permissions: contents: read`), cancels
superseded runs (a `ci-<PR-or-ref>` concurrency group with
`cancel-in-progress`), installs Bazelisk v1.31.0 — pinned and
checksum-verified — only when the runner has no `bazel`, and caches only the
Bazel repository cache (the archives are what is expensive to re-download).

`.github/workflows/ci-macos.yml` runs the examples on macOS hosts in **two checks**, because
macOS runners are few and queue (one check per example per runner was 20 macOS jobs per PR):

- **`examples (macos-latest)`** — every example whose archives exist on macOS, on arm64.
- **`examples (macos-15-intel)`** — the same examples on x86_64.

Each check runs its examples one after another with `tests/run_examples.sh <name>`, runs
`bazel clean --expunge` after each to free the runner's disk, and fails listing every example that
failed (with one `::error` annotation per example). The Linux-only examples are skipped by name:
`gcc`, `esp_idf`, `conformance`, `cross_host`, `multi_toolchain` (their compiler
archives have no macOS variant) and `nrf52_zephyr` (its build runs a Linux x86_64 CPython).
`windows_msvc` is skipped too: it runs on macOS in `cross-host.yml`; and
`windows_msvc_cl`, whose compiler runs on Windows only. Inside
an example, targets whose toolchain has no macOS variant are skipped as incompatible by their
`target_compatible_with`. A new example joins the check with no workflow edit.

It carries the same least-privilege permissions and
`ci-macos-<PR-or-ref>` cancel-in-progress concurrency group, and caches the
Bazel repository cache under `~/Library/Caches`. Linux keeps running the
examples in `ci.yml`.

`.github/workflows/cross-host.yml` proves that cross-built binaries run on
the system they were built for. Two chained jobs cover linux aarch64:

- **`cross-host build (x86_64 → aarch64)`** — on an x86_64 runner, runs
  the `examples/cross_host` tests (`bazel test //...`, the ELF-header
  characterization tests), then `bazel build`s the six aarch64 binaries
  (`hello` and `selftest` for zig, clang and gcc) and uploads them as one
  artifact.
- **`cross-host run (arm64)`** — on GitHub's arm64 runner
  (`ubuntu-24.04-arm`), downloads the artifact, checks `uname -m` is
  `aarch64`, and executes all six binaries — one step per toolchain, so a
  failure names the toolchain that broke: each `selftest` must exit 0 and
  print `cross-host selftest ok: <toolchain> on aarch64`, each `hello`
  must print `Hello, cross-host!`.

`examples/cross_host` is excluded from the macOS workflow (its compiler
archives are Linux-x86_64-only), so the two cross-host checks are its only
CI execution.

Two more jobs of the workflow cover Windows with `examples/windows_gnu` and
`examples/windows_msvc`:

- **`windows cross-build (<runner>)`** — runs the example's tests on
  `ubuntu-latest` and on `macos-latest`, and uploads the x86_64 and arm64
  programs each of them built.
- **`windows run (<cpu>, built on <runner>)`** — executes both sets on
  `windows-latest` (x86_64) and `windows-11-arm` (arm64): `hello` must print
  `Hello, Windows!` and `selftest` `windows selftest ok: <cpu>`, or
  `msvc selftest ok: <cpu>` for the MSVC ABI.

The repository owner accepted Microsoft's licenses for this CI only. The
variables are set in the jobs that build the MSVC examples, never in a committed
`.bazelrc`.

`.github/workflows/multi-toolchain.yml` does the same for
`examples/multi_toolchain`: a build job on an x86_64 runner builds the
linux aarch64 binary that `cc_target_binary` picks (clang, by target
name) and a run job on `ubuntu-24.04-arm` executes it and requires the
shared `cc_library`'s line in its output.
