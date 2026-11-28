# The `cc` module extension, rule-based toolchains, the zig family and `examples/zig`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

Added the public `cc` module extension: consumers declare compiler archives
(pinned by `sha256`, per host variant), compilers and target platforms in
their root `MODULE.bazel`, and the module generates registered rule-based C++
toolchains ([rules_cc](https://github.com/bazelbuild/rules_cc) 0.2.x
rule-based API) — one per `(target, host)`, with only the current host's
archive downloading. Added the zig family (the first compiler family), the
shared toolchain features (compilation modes, PIC, static C++ runtime,
freestanding), the `platform_binary` rule for building a binary for another
platform in the same build, and `examples/zig`, which proves host builds,
cross builds (linux aarch64, macOS aarch64), freestanding wasm32, compilation
modes and a static C++ runtime with no host compiler present. Added Linux CI
and the public API reference in `README.md`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` — a sysroot may lack `libstdc++.a`, so how should the C++ runtime be linked? → added the `static_cxx_runtime` attribute to `cc.target` (default `True` keeps the always-static design decision; n3 sets `False` for the Debian sysroot) (asker)
