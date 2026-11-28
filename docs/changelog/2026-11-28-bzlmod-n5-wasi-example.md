# The WASI example — `examples/wasi`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

Added `examples/wasi`, which proves WASI support end to end: wasi-sdk (a
clang-family compiler) with the separate wasi-sysroot archive builds C and
C++ modules for `wasm32-wasip1`, and the tests run them in a pinned
wasmtime. The `wasm32_wasip1` target declares `sysroot = "wasi_sysroot"`
and needs three attributes on top of it: `include_dirs` naming the libc++
include directory shipped inside the wasi-sdk archive
(`share/wasi-sysroot/include/wasm32-wasip1/noeh/c++/v1` — the sysroot's own
`include/c++/v1` anchor is deliberately empty and Bazel drops empty
directories from action sandboxes, so clang's WASI driver emits no C++
include path without it), `cxxopts = ["-fno-exceptions"]` (the noeh libc++
the driver links defines no `__cxa_throw`), and `static_cxx_runtime =
False` (WASI ships only static libraries, so the clang family's
`-static-libstdc++` is a no-op warning there). Three acceptance tests: the
C module and the C++ module each print their expected line under wasmtime,
and a module check verifies the output starts with `\0asm` v1 and imports
from `wasi_snapshot_preview1`. No `cc/` API changed; the layout gap behind
the `include_dirs` workaround is recorded in
`docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
