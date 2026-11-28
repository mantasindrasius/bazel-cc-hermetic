# Sysroot-relative include and library directories; archive repositories keep empty directories

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/extensions.bzl`, `cc/private/hub_repo.bzl`, `cc/private/archive_repo.bzl`, `examples/wasi/`, `tests/fixtures/sysroot_dirs_without_sysroot/`, `docs/features/toolchains.md`, `docs/architecture.md`

Added sysroot-relative directories to `cc.target` (node n11 of the `#bzlmod`
stack, PR [#20](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/20)):
`sysroot_include_dirs` and `sysroot_lib_dirs` name include and library
directories relative to the root of the target's **sysroot** archive and are
passed as `-isystem`/`-L`, where `include_dirs`/`lib_dirs` keep resolving
against the compiler's archive — no consumer changed behaviour, and the new
attributes default to empty. Setting either without a `sysroot` fails at
module resolution with a message naming the target
(`tests/fixtures/sysroot_dirs_without_sysroot/`).

Archive repositories also keep every empty directory of the extracted
archive: a placeholder file (`.bazel_cc_hermetic_empty_dir`) is written into
each at fetch time, so the directory survives the file-only globs of the
generated `directory()` targets and the action sandboxes the archive enters
— Bazel materializes only files into sandboxes, and a directory that ships
empty would vanish wherever the directory itself is what a tool looks for.
clang's WASI driver, for one, emits C++ include paths only when
`<sysroot>/include/c++/v1` exists, which the wasi-sysroot release keeps
deliberately empty; a placeholder inside an include path is inert to the
compiler.

`examples/wasi` then takes its libc++ headers from the wasi-sysroot archive
it declares — `sysroot_include_dirs =
["include/wasm32-wasip1/noeh/c++/v1"]`, no compiler-archive `include_dirs` —
instead of the byte-identical copy inside the wasi-sdk archive, and pins the
anchor with `//:sysroot_empty_anchor_test`, which checks that the sysroot
archive's empty `include/c++/v1` exists in a test's runfiles beside the
non-empty noeh libc++ include directory. This closes
`docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md` (the todo record
the `#bzlmod` open-records gate sent this node to fix).

Verification: `tests/run_examples.sh` in every example workspace (all
green, fastbuild and `-c opt`, plus the `--force_pic` mode the runner
adds), `tests/extension_errors_test.sh` (all fixtures, including the new
misuse one), and `bazel build //...` in the root module.
