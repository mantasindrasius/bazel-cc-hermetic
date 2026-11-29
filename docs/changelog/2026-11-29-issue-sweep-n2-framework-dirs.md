# cc.target sysroot_framework_dirs: Darwin framework includes resolve from a sysroot

**Date:** 2026-11-29
**Feature:** Toolchains — `cc.target(sysroot_framework_dirs = …)`

A macOS SDK used as a `cc.target`'s `sysroot` keeps its framework headers at
`System/Library/Frameworks/<Name>.framework/Headers`, and through the existing
`sysroot_include_dirs` (`-isystem`) an include like `<CoreFoundation/CFTimeZone.h>` does not
resolve — `--sysroot` stops the driver from searching the host's framework paths. The new
`sysroot_framework_dirs` attribute names framework directories relative to the sysroot archive's
root: each becomes `-iframework <dir>` on compile actions and `-F <dir>` on link actions, so
framework-using C/C++ code (grpc, protobuf, abseil) builds against a macOS SDK sysroot without
patching the archive or inventing symlinks. Setting the attribute without `sysroot` fails at
module resolution, naming the target.
