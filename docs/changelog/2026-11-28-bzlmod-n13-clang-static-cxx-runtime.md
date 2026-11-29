# clang with a static C++ runtime from a gcc install

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

`cc.target` gained `sysroot_dir` and `gcc_install_dir`: a sysroot archive that is a
whole toolchain tree can carry its glibc sysroot as a subdirectory (`sysroot_dir`
points `--sysroot` at it) and name the gcc install whose crt objects, libgcc and
libstdc++ headers a static C++ link needs (`gcc_install_dir`, rendered as clang's
`--gcc-install-dir`; clang family only). Both are relative to the archive root and
validated at module resolution with messages naming the target.

[`examples/clang`](../../examples/clang) builds `//:hello_static` on a second linux
x86_64 target that links `-static-libstdc++` against the same crosstool-NG gcc 14
archive `examples/gcc` pins (same URL and `sha256`); its binary names no
`libstdc++.so` in its dynamic section and reads no host path. A local
`constraint_setting` selects between the two clang toolchains that match linux x86_64.
