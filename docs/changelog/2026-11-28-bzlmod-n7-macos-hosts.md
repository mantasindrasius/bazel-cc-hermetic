# macOS hosts for the examples

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

The examples build on a macOS arm64 host. The zig, clang and wasi examples
declare macOS arm64 compiler archives (pinned by `sha256`) and pass their
`tests/run_examples.sh` runs on the `macos-latest` CI runner, one check per
example in the new `.github/workflows/ci-macos.yml`; the gcc and
arduino_esp32 examples keep Linux-only compiler archives and are excluded
there. Only the archive variant for the current host is ever fetched.
Targets whose toolchain has no macOS variant are skipped as incompatible
(`target_compatible_with`), and a test's host tool that exists per host
(the wasmtime runner) is selected per host. macOS targets (Mach-O binaries)
remain unsupported — the Apple SDK is not hermetic.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
