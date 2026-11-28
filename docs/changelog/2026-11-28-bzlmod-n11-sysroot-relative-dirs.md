# Sysroot-relative include and library directories, and empty directories kept in archives

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

A `cc.target` can name include and library directories inside its sysroot
archive (`sysroot_include_dirs`, `sysroot_lib_dirs`, passed as
`-isystem`/`-L`) while `include_dirs`/`lib_dirs` keep resolving against the
compiler archive, and archive repositories keep every empty directory of the
archive with a placeholder file so it survives in action sandboxes —
clang's WASI driver needs `<sysroot>/include/c++/v1` to exist even though
the wasi-sysroot release ships it empty. `examples/wasi` takes its libc++
headers from the wasi-sysroot archive it declares and pins the anchor with
`//:sysroot_empty_anchor_test`. Setting a sysroot-relative directory on a
target without a `sysroot` fails at module resolution with a message naming
the target.
