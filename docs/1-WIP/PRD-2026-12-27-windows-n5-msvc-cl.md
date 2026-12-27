# Microsoft's compiler (cl.exe) - PRD

**Date**: 2026-12-27
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - A new `msvc` family builds with Microsoft's own compiler (`cl.exe`, `link.exe`, `lib.exe`) on Windows hosts. The compiler is a pinned download, never an installed Visual Studio.

## Summary

A new `msvc` family builds with Microsoft's own compiler (`cl.exe`, `link.exe`, `lib.exe`) on Windows hosts. The compiler is a pinned download, never an installed Visual Studio.

## Background

The developer asked on 2026-12-27 for the native Windows compiler in addition to clang for the MSVC ABI (n4). Some code compiles only with `cl.exe`, and some teams must ship with Microsoft's compiler.

## Proposed Changes

### What's Changing

- An `msvc` family whose tools are `cl.exe`, `link.exe` and `lib.exe`, for `x86_64-pc-windows-msvc` and `aarch64-pc-windows-msvc` triples.
- A pinned download of Microsoft's compiler packages, gated by a license opt-in like n4's.

### What's Staying the Same

- Linux and macOS hosts: `cl.exe` is a Windows program. Those hosts keep `clang-cl` (n4).
- No detection or use of an installed Visual Studio: that would be a host compiler.
- The `zig`, `clang`, `gcc` and `clang-cl` families are unchanged.

## Acceptance Criteria

- [ ] C and C++ programs build with `cl.exe` for x86_64 on `windows-latest` and for arm64 on `windows-11-arm`, and run there
- [ ] The programs report `_MSC_VER` without `__clang__`, so a clang build cannot pass as this one
- [ ] Builds pass although Visual Studio on the runner is hidden from the toolchain, and no action reads its files
- [ ] Without the license opt-in the build fails and names the variable to set; other targets still build
- [ ] Editing an included header rebuilds its users
- [ ] On a Linux or macOS host an `msvc` target is reported as having no toolchain, never built with another compiler

## References

- [Toolchains](../features/toolchains.md) - supported hosts, families and API sections
