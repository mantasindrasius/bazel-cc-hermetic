# 2026-11-28 — The gcc example uses a crosstool-NG toolchain from GitHub, not bootlin

**Kind:** Product
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n4-gcc-family.md` (PR #6, stack `#bzlmod` node 4/7)
**Asked by:** `/yolo-pr-stack` orchestrator, pass 2 of n4 — claude-opus-5-5
**Touches:** `examples/gcc/MODULE.bazel`
**Status:** Awaiting review
**Decision:** a) `tttapa/toolchains` 1.4.0 `x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz`

## Question

The design names bootlin's x86-64 glibc toolchain. On 2026-11-28 `toolchains.bootlin.com` reset
every HTTPS connection from the developer machine and answered HTTP with 503, three tries in a row;
`mirror.bazel.build` has no copy (404). n4's green must run locally. Which gcc should the example pin?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | `github.com/tttapa/toolchains/releases/download/1.4.0/x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz` (129 MB, sha256 `3707fbcc…b44c`, GitHub's own digest): crosstool-NG gcc 14, prefix `x86_64-bionic-linux-gnu-`, Ubuntu bionic sysroot (glibc 2.27) and `libstdc++.a` inside | Same shape as bootlin (prefixed gcc + its own sysroot); hosted on GitHub, which every machine in this run reaches |
| b) | Keep bootlin and retry later | n4's pipeline would halt if bootlin is still down when it starts |
| c) | conda-forge gcc packages | Compiler, sysroot and libstdc++ come in separate packages; does not fit one compiler archive |

**Asker's pick:** a).

## What was built on it

- `examples/gcc/MODULE.bazel` and `src/sysroot_glibc_version_test.cc` (expects glibc 2.27).

## To override

- b): change the archive URL/sha256/`strip_prefix`/`tool_prefix` and the expected glibc minor
  version in `src/sysroot_glibc_version_test.cc`.
