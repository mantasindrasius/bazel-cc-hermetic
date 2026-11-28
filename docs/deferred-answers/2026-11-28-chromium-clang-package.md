# 2026-11-28 — The clang example uses Chromium's prebuilt clang, not the official LLVM release

**Kind:** Product
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md` (PR #5, stack `#bzlmod` node 3/7)
**Asked by:** `/yolo-pr-stack` orchestrator, pass 2 of n3 — claude-opus-5-5
**Touches:** `examples/clang/MODULE.bazel`; n7 adds the macOS package of the same revision
**Status:** Awaiting review
**Decision:** a) Chromium's prebuilt clang package `clang-llvmorg-24-init-17044-gc3223914-69`

## Question

The design names "an official LLVM release" for `examples/clang`. The current one,
`LLVM-23.1.6-Linux-X64.tar.xz`, is 2.0 GB compressed (1.2 GB as `.tar.zst`) and several times
that extracted. The developer machine has about 16 GB free and runs two pipelines at once; CI
runners have about 14 GB. Which clang should the example pin?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | Chromium's prebuilt clang (`commondatastorage.googleapis.com/chromium-browser-clang/Linux_x64/clang-llvmorg-24-init-17044-gc3223914-69.tar.xz`, 59 MB, sha256 `dbe6c42a…1477`): `clang`, `clang++`, `ld.lld`, `wasm-ld`, `llvm-ar`, `llvm-strip`, `llvm-objcopy`, `llvm-nm`, `llvm-readelf`; a `Mac_arm64` build of the same revision exists | A pre-release LLVM 24 snapshot built by Chromium, not an LLVM release; no libc++ inside (C++ uses the sysroot's libstdc++). The clang family must not assume more tools than this set |
| b) | The official `LLVM-23.1.6-Linux-X64.tar.zst` (1.2 GB) | Matches the design text; slow CI, and local pipelines risk filling the disk |
| c) | An older, smaller official release | Old compiler; still hundreds of MB |

**Asker's pick:** a) — a pinned, content-addressed, 59 MB clang that has every tool the family
uses, on both hosts the stack tests.

## What was built on it

- `examples/clang/MODULE.bazel` (n3 red commit); the clang family's default tool paths (n3 green)
  use only tools present in this package.

## To override

- b)/c): change the `cc.archive(name = "clang", …)` URL, sha256 and `strip_prefix` in
  `examples/clang/MODULE.bazel` (and the macOS entry in n7). The family code does not change.
