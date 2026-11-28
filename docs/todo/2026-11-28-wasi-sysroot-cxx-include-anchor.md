# 2026-11-28 — A separate sysroot's C++ include layout is unreachable from target attributes

**Category:** Future enhancement
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n5-wasi-example.md` (PR #7, stack `#bzlmod` node 5/7)
**Touches:** `cc/private/hub_repo.bzl` (`_dir_args_lines`), `cc/private/archive_repo.bzl`, `cc/extensions.bzl` (`cc.target`), `examples/wasi/`
**Consent:** n/a — future enhancement
**Status:** Open
**Progress:** 2026-11-28, PR #7 (stack `#bzlmod` 5/7) wrap — disposition: follow-up PR, off `main` after the stack lands. The fix touches only n3-owned `cc/` API surface (`_dir_args_lines` resolving against the sysroot archive, empty-directory survival in the archive fileset); no `#bzlmod` node plans a `cc/` change, and `examples/wasi` already works through target attributes.

## What is left

Two related gaps, found while greening `examples/wasi`:

1. `cc.target`'s `include_dirs` and `lib_dirs` resolve only against the
   **compiler's** archive (`cc/private/hub_repo.bzl`, `_dir_args_lines` is
   called with the compiler's repo label), never against the target's
   `sysroot` archive. A target whose sysroot keeps its headers or libraries
   in a non-default layout cannot name those directories.
2. Bazel does not materialize **empty directories** into action sandboxes,
   and the sysroot archive's `:root` filegroup globs files only
   (`cc/private/archive_repo.bzl`, `glob(["**"])`). clang's WASI driver emits
   no C++ include path at all unless `<sysroot>/include/c++/v1` exists —
   which the wasi-sysroot release keeps deliberately empty (its libc++
   headers live in the `eh`/`noeh` multiarch trees). Inside a sandboxed
   action the anchor directory vanishes and every C++ compile fails with
   `iostream: file not found`, while the same compile succeeds unsandboxed.

## Why it could not be done now

This node planned no `cc/` change: WASI was scoped as an example on top of
n3's clang family, and a change there is a plan change for n3. The routes
around both gaps stayed inside the example's own files (next section), so
nothing blocks the example. Fixing the gaps properly means either teaching
`_dir_args_lines` to resolve `include_dirs`/`lib_dirs` against the sysroot
archive when the target declares one, or making archive repositories keep
empty directories alive (a placeholder file, or a `directory`-rule-level
fix) — both are n3-owned API surface.

## What was done instead

`examples/wasi` works entirely through target attributes: the target's
`include_dirs` names the same release's libc++ include directory shipped
inside the wasi-sdk compiler archive (`share/wasi-sysroot/include/wasm32-wasip1/noeh/c++/v1`,
byte-identical to the separate wasi-sysroot's copy — `diff -rq` clean), which
materializes fine because it is non-empty; `static_cxx_runtime = False`
(WASI ships only static libraries, the family's `-static-libstdc++` is a
no-op warning there) and `cxxopts = ["-fno-exceptions"]` (the noeh libc++
the driver links defines no `__cxa_throw`; at `-O2` the inlined
`std::string` throw path would not link). No `cc/` file was touched.

## When it becomes possible

A decision that the API should cover sysroot-relative include/lib layouts —
then `cc/private/hub_repo.bzl` (resolve the dirs against the sysroot
archive) and `cc/private/archive_repo.bzl` (keep empty directories in the
generated fileset) change together, and `examples/wasi` can source its libc++
headers from the separate wasi-sysroot it already declares.
