# The macOS hosts — macOS archives in the zig, clang and wasi examples, and a macOS CI workflow

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/zig/`, `examples/clang/`, `examples/wasi/`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`

Proved the second host platform: the zig, clang and wasi examples build and
their tests pass on a macOS arm64 (`macos-latest`) runner. Each example
declares a macOS arm64 compiler archive — zig 0.17.1 `aarch64-macos`
(`75f1bc7a…dd8d`), Chromium's prebuilt clang `Mac_arm64` package of the same
revision (`27f5e31c…99bc4`), wasi-sdk 34 `arm64-macos`
(`9c593981…49e9`) — all pinned by `sha256`; the wasi example additionally
pins a macOS arm64 wasmtime v51.0.0 (`61dd882b…93dc`) and picks the
wasmtime per host with a `config_setting` on `@platforms//os:macos`
(`WASMTIME_DATA`/`WASMTIME_ARG` selects). Host selection by exec
constraints — not `rctx.os` — needed a real second host to prove itself,
and got one: only the archive variant for the current host is fetched.

Targets whose toolchain has no macOS variant are marked incompatible rather
than failing: `examples/clang`'s `:greeting` (and its tests) now declare
`target_compatible_with` for linux x86_64 and are skipped on a macOS host.
What must hold on every host is cross-built through `platform_binary`:
`examples/clang` gained a `linux_x86_64` platform and a
`linux_x86_64_elf_test` that builds `hello` for linux x86_64 on the macOS
host too and checks its ELF `e_machine` is 62.

A separate workflow file, `.github/workflows/ci-macos.yml`, runs the
examples on macOS: a `discover macOS examples` job lists every
`examples/*/MODULE.bazel` minus the Linux-only examples (`gcc`,
`arduino_esp32`) and feeds one `example (<name>, macos-latest)` check per
example. This node never edited n2's `ci.yml`, which keeps running the
examples on Linux. macOS targets (Mach-O) stay out of scope — the Apple SDK
is not hermetic (design decision 3); macOS x86_64 hosts are declared but
untested in CI (`docs/todo/2026-11-28-macos-x86-64-hosts-untested.md`).

**Verification:** V1-fail→pass on the GitHub Actions `macos-latest` runner
only (no local macOS host) — the checks `example (zig, macos-latest)`,
`example (clang, macos-latest)` and `example (wasi, macos-latest)` green on
the PR head SHA, plus Linux: `bazel --nohome_rc build //...` and
`BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh zig clang wasi` green
locally.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
