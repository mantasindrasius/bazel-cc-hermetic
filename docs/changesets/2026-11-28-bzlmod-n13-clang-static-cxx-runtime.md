# clang with a static C++ runtime from the gcc 14 install — n13 of `#bzlmod`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/extensions.bzl`, `cc/private/families.bzl`, `cc/private/hub_repo.bzl`, `examples/clang/`, `tests/fixtures/gcc_install_dir_without_sysroot/`, `tests/fixtures/gcc_install_dir_not_clang/`, `docs/features/toolchains.md`, `README.md`

Added a public, validated `cc.target` API for a static C++ runtime that comes from a
second archive (node n13 of the `#bzlmod` stack, PR
[#22](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/22)). Two new target
attributes, both relative to the root of the target's `sysroot` archive:

- `sysroot_dir` — the directory passed to every action as `--sysroot`; empty means the
  archive root itself. It lets a sysroot archive be a whole toolchain tree (a
  crosstool-NG gcc archive) that carries its glibc sysroot as a subdirectory, so the
  tree around the sysroot stays nameable for the C++ runtime.
- `gcc_install_dir` — the gcc install (`lib/gcc/<triple>/<version>`) passed as clang's
  `--gcc-install-dir` on every compile and link action. It makes clang's driver resolve
  the gcc install's own surface — the crt objects, libgcc and the libstdc++ headers it
  derives from the install — from the archive instead of scanning host gcc
  installations. Only the clang family supports the flag; the clang family declares it
  and every other family rejects a target that sets it.

Both attributes require `sysroot`; the validations fail at module resolution with a
message naming the target (fixtures
`tests/fixtures/gcc_install_dir_without_sysroot` and
`tests/fixtures/gcc_install_dir_not_clang`). `sysroot_include_dirs`/`sysroot_lib_dirs`
alone could not express this: the gcc install and the libstdc++ headers sit next to,
not inside, the glibc sysroot, so a sysroot-relative path cannot name them while
`--sysroot` still points at the sysroot.

`examples/clang` declares the same crosstool-NG gcc 14 archive `examples/gcc` pins
(same URL and `sha256`, no new upstream dependency) as a second sysroot and builds
`//:hello_static` on a new `linux_x86_64_static` target selected by a local
`constraint_setting` — two clang toolchains match linux x86_64, and each target's
`target_compatible_with` carries its own constraint value. The binary links
`-static-libstdc++` against the archive's `libstdc++.a`, names no `libstdc++.so` in
its dynamic section (`//:static_cxx_runtime_test`) and reads no host path. clang
passes `crtbeginS.o`/`crtendS.o` as bare names and lld does not search `-L` for them,
which is what makes `--gcc-install-dir` — not directory flags alone — the carrying
mechanism.

The dynamic `linux_x86_64` target and its tests are unchanged.
