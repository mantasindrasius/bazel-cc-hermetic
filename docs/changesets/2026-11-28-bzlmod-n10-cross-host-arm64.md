# The cross-host example — zig, clang and gcc build linux aarch64 on x86_64, executed on arm64

**Date:** 2026-11-28
**Type:** Infra
**Files:** `examples/cross_host/`, `.github/workflows/cross-host.yml`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`, `docs/architecture.md`

Proved cross-host execution end to end (node n10 of the `#bzlmod` stack,
PR [#12](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/12)):
`examples/cross_host` builds `hello` and a `selftest` for linux aarch64 on
an x86_64 host with three toolchains — zig 0.17.1 (`aarch64-linux-gnu.2.28`,
a glibc 2.28 floor that keeps the binaries runnable on the CI runner and
older arm64 hosts), Chromium's prebuilt clang
(`clang-llvmorg-24-init-17044-gc3223914-69`) against Chromium's Debian
bullseye arm64 sysroot (dynamic C++ runtime — the sysroot ships no
`libstdc++.a`, so the target sets `static_cxx_runtime = False`), and
crosstool-NG gcc 14 (`aarch64-rpi3-linux-gnu`, generic ARMv8-A, its glibc
2.27 sysroot and static `libstdc++.a` inside the compiler archive). Three
toolchains target one platform, so the example also shows how to select
among them: a local, public `constraint_setting` `//:compiler` with one
`constraint_value` per toolchain — public because the generated toolchains
in `@cc_toolchains` reference them — carried in each target's
`target_compatible_with` and resolved by one value per `platform()`.

The `selftest` exercises the C++ runtime (strings, containers, exceptions,
the statically linked libc++ for zig and gcc), checks `uname` at run time
and verifies at compile time that the compiler that built it is the one its
target declared. Six local `sh_test`s check each binary's ELF machine type
(183, aarch64); CI goes further: `.github/workflows/cross-host.yml` builds
the six binaries on an x86_64 runner and uploads them as one artifact, and
a second job executes them on GitHub's arm64 runner (`ubuntu-24.04-arm`,
free for public repositories) — one step per toolchain, so a failure names
the toolchain that broke. Until this change the stack only checked the ELF
header of cross-built binaries (`examples/zig`); no CI job ever executed
one. `examples/cross_host` is excluded from the macOS workflow (its
compiler archives are Linux-x86_64-only).

No `cc/` change: zig already cross-built aarch64 (`examples/zig`); this
node adds the proof that the result runs (verification method V1 —
local characterization tests green before and after, plus the two new CI
execution checks).

**Deferred answers** — decided under `#yolo`, awaiting review at wrap
(records opened by earlier nodes of the `#bzlmod` stack; all still open):

- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` — which prebuilt clang package the clang example uses → a) Chromium's `clang-llvmorg-24-init-17044-gc3223914-69` (n3)
- `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` — the esp gcc 15 dynconfig resolves its install prefix absolutely → a) opt-in `{archive_root}` placeholder for `cc.compiler(env = …)` (n8)
- `docs/deferred-answers/2026-11-28-esp-idf-generation-idf5-vs-idf6.md` — which ESP-IDF generation the esp_idf example uses → c) the arduino-esp32 3.3.13 pair, esp-idf 5.x (n8)
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` — where the gcc example's compiler archive comes from → a) `tttapa/toolchains` 1.4.0 (n4)
- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` — the coder machine's `~/.home.bazelrc` breaks local verification → a) run local verification with `bazel --nohome_rc`, change nothing in the repo (n1)
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` — `bazel query //...` cannot print `//:MODULE.bazel` → a) record the actual After (n1)
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` — how a target opts out of the static C++ runtime → a) `static_cxx_runtime = True` on `cc.target`, `False` where the sysroot lacks `libstdc++.a` (n2; used by this node's clang target)
