# Windows GNU targets: .exe and .dll names, and cross-builds with llvm-mingw

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

A `cc.target` with `@platforms//os:windows` now produces files with Windows
names: executables are `<name>.exe` and shared libraries `<name>.dll`.
`platform_binary`, `cc_target_binary` and `cc_target_test` keep the `.exe`
extension on their own output.

An llvm-mingw archive works as a `clang`-family compiler for
`<arch>-w64-windows-gnu` triples, with no sysroot. The new example
[`examples/windows_gnu`](../../examples/windows_gnu) builds C and C++ programs
and a DLL for Windows x86_64 and arm64 from Linux and macOS hosts, and CI runs
the programs on Windows x86_64 and arm64.

Targets for other systems keep their file names. Windows is not a build host.
