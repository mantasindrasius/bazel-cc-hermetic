# The emscripten family

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/defs.bzl`, `cc/extensions.bzl`, `cc/private/families.bzl`, `cc/private/archive_repo.bzl`, `cc/private/hub_repo.bzl`, `examples/emscripten/`, `tests/fixtures/`

A family whose compilers are Python scripts. The archive repository writes a launcher
for each script and `emcc`'s configuration; the hub passes the `python` and `node`
archives in the environment.

**Decisions & Trade-offs:**

- `python` and `node` are archives the user declares, like the compiler: the module pins
  no version of its own and gets no new `bazel_dep`.
- Not the `emsdk` module from the Bazel registry: it brings `rules_python` and
  `rules_nodejs` and registers toolchains of its own, which the target selection of this
  module could not choose between.
- `cc_binary` puts the module into the JavaScript. The alternative, a `.wasm` file Bazel does
  not know, disappears without an error.
- Windows hosts are rejected with an error. They would need a native launcher, as zig has.
