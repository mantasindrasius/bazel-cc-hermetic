# The WASI example — `examples/wasi`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `examples/wasi/`, `README.md`, `docs/features/toolchains.md`

Added `examples/wasi` with three acceptance tests (`hello_c_wasi_test`,
`hello_cxx_wasi_test`, `wasi_imports_test`): wasi-sdk 34 (a clang-family
compiler, `wasi-sdk-34.0-x86_64-linux.tar.gz`) with the separate
wasi-sysroot 34 archive builds C and C++ modules for `wasm32-wasip1`, and
the tests run them in a pinned wasmtime v51.0.0 — the C and C++ modules
print their expected lines and exit 0, and the module check verifies the
`\0asm` v1 magic and `wasi_snapshot_preview1` imports. The target works
entirely through existing attributes: `sysroot = "wasi_sysroot"`,
`include_dirs` naming the libc++ include directory shipped inside the
wasi-sdk archive (`share/wasi-sysroot/include/wasm32-wasip1/noeh/c++/v1`,
byte-identical to the separate sysroot's copy — the sysroot's own
`include/c++/v1` anchor is empty and Bazel drops empty directories from
action sandboxes), `cxxopts = ["-fno-exceptions"]` (the noeh libc++ the
driver links defines no `__cxa_throw`) and `static_cxx_runtime = False`
(WASI ships only static libraries). `examples/wasi/run_examples.modes`
drops the `--force_pic` mode: a wasm module is not a PIE. No `cc/` file
changed; the sysroot include-layout gap the workaround routes around is
recorded in `docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md`
(follow-up off `main` after the stack lands).

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n4, and stay awaiting review:

- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` (Technical, n1) — `~/.bazelrc` sets `--config=coder`, undefined in this repo → run local verification with `bazel --nohome_rc`; change nothing in the repo
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` (Technical, n1) — `bazel query //...` cannot print `//:MODULE.bazel` → record the actual After
- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (Product, n2) — a sysroot may lack `libstdc++.a` → add the `static_cxx_runtime` target attribute
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product, n3) — which clang for `examples/clang` → Chromium's prebuilt clang package
- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product, n4) — which gcc for `examples/gcc` → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0
