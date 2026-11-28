# The clang family, sysroot support and `examples/clang`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

Added the clang family: a compiler over an LLVM/clang archive runs the
archive's binaries directly (`clang`, `clang++`, `llvm-ar`, `llvm-strip`,
`llvm-objcopy`) with clang's default args (`-no-canonical-prefixes`,
`-Wno-builtin-macro-redefined`, date redaction) and links through
`-fuse-ld=lld` — the driver picks the lld flavour that matches the target
(`ld.lld` on ELF, `wasm-ld` on a wasm triple) from the archive's `bin/`.
Made `cc.target(sysroot = ...)` real: the sysroot archive's root is passed
as `--sysroot`, its headers and libraries are used instead of the host's,
and its files join the tools' inputs so they download with the toolchain.
Added `examples/clang`, which proves both: a linux x86_64 binary built
against a Debian sysroot (its glibc, not the host's) and a freestanding
wasm32 module, both with the same prebuilt clang. Extended Linux CI to one
check per example workspace, discovered from `examples/*/MODULE.bazel`, plus
a dedicated `extension errors` check.

**Known gap:** the clang family's `static_cxx_runtime = True` rendering
(`-static-libstdc++`) is untested — the example's Debian sysroot ships no
`libstdc++.a`, so every target sets `False`. Recorded in
`docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` — which clang should `examples/clang` pin? → Chromium's prebuilt clang package `clang-llvmorg-24-init-17044-gc3223914-69` (59 MB) instead of the 2 GB official LLVM release (asker)
