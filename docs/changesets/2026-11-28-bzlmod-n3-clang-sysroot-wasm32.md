# The clang family, sysroots and `examples/clang` (linux x86_64 + wasm32)

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/private/families.bzl`, `cc/private/archive_repo.bzl`, `cc/private/hub_repo.bzl`, `examples/clang/`, `.github/workflows/ci.yml`, `README.md`, `docs/features/toolchains.md`, `docs/architecture.md`

Added the clang family row to the family table (tools `bin/clang`,
`bin/clang++`, `bin/llvm-ar`, `bin/llvm-strip`, `bin/llvm-objcopy`; family
default args `-no-canonical-prefixes`, `-Wno-builtin-macro-redefined`, date
redaction; `-fuse-ld=lld` at link) and wired `cc.target(sysroot = ...)`:
the target's sysroot repository now resolves by the sysroot archive's own
host variants (the compiler's host first, then the any-host variant — n2's
rendering assumed the compiler's suffix, which breaks for a host-less
sysroot archive), the sysroot root is passed as `--sysroot`, and the
sysroot's files join the tools' data. The archive repository also puts the
archive's `bin/` into the tools' data, so clang's driver resolves lld itself
(`ld.lld` on ELF, `wasm-ld` on a wasm triple) and the linker needs no family
entry. An archive file whose name Bazel cannot use as a target name (the
Debian sysroot ships systemd's `…\x2d…` unit names) is scanned out of the
generated globs instead of failing analysis. Added `examples/clang` with
four acceptance tests (`hello_test`, `sysroot_glibc_version_test`,
`no_host_paths_test`, `wasm32_module_test`) and moved CI to one check per
example workspace (`discover examples` matrix), a dedicated `extension
errors` check, least privilege, cancelled superseded runs, a pinned and
checksum-verified Bazelisk, and a repository-cache-only cache.

**Known gap:** the clang family's `static_cxx_runtime = True` rendering
(`-static-libstdc++`) is untested — no available sysroot has `libstdc++.a`,
so the example sets `False` everywhere. Recorded in
`docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (Product) — which clang should `examples/clang` pin? → Chromium's prebuilt clang package `clang-llvmorg-24-init-17044-gc3223914-69` (59 MB) instead of the 2 GB official LLVM release (asker)
