# The `cc` module extension, rule-based toolchain generation, the zig family and `examples/zig`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/`, `examples/zig/`, `tests/`, `.github/workflows/ci.yml`, `README.md`, `docs/features/toolchains.md`, `docs/architecture.md`

Added the public `cc` module extension (`archive`/`compiler`/`target` tag
classes, root-module-only, with validation messages that name the offending
tag), one generated `cc_archive` repository per `(archive, host)` and the
`@cc_toolchains` hub with rule-based toolchains per `(target, host)`, the
zig family with its POSIX `sh` launchers, the shared toolchain features
(compilation modes, PIC, static C++ runtime, freestanding), the
`platform_binary` rule, `examples/zig`, the example/fixture test scripts,
Linux CI and the `README.md` API reference.

**Decided without review** (green-phase notes, deviated from the design sketch; listed here and in the PR body):

- **Launcher `ar` flag normalization** — the zig `ar` launcher rewrites the llvm-libtool-darwin style flags Bazel passes for apple targets (`-D -no_warning_for_no_symbols -static -o <archive>`) into the llvm-ar style `rcsD <archive> <objects>` zig understands, instead of shaping Bazel's archiver flags from the toolchain.
- **Dropping `-pie`** — the zig `cxx` launcher filters out the `-pie`/`-Wl,-pie` link flags Bazel's force-PIC feature passes, which zig's driver rejects, instead of disabling the legacy PIC feature.
- **Relative `ZIG_LIB_DIR`** — the launcher sets `ZIG_LIB_DIR` relative to itself (`$(dirname "$0")/lib`) so zig's emitted include paths stay exec-root-relative and match the archive's allowlisted directories, instead of an absolute path into the external repository.
- **`platform_binary` symlink** — `platform_binary` emits a symlink to the transitioned binary's executable as its own executable output (Bazel requires an executable rule to create its own executable), rather than returning the input binary's file directly.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` — a sysroot may lack `libstdc++.a`, so how should the C++ runtime be linked? → added the `static_cxx_runtime` attribute to `cc.target` (default `True`; n3 sets `False` for the Debian sysroot) (asker)
