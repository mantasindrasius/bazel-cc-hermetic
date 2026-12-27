# MSVC ABI targets - PRD

**Date**: 2026-12-27
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - A new `clang-cl` family builds for the MSVC ABI with clang, `lld-link` and Microsoft's C runtime and Windows SDK, from Linux, macOS and Windows hosts.

## Summary

A new `clang-cl` family builds for the MSVC ABI with clang, `lld-link` and Microsoft's C runtime and Windows SDK, from Linux, macOS and Windows hosts.

## Background

Much Windows software and most prebuilt libraries use the MSVC ABI, which MinGW C++ objects cannot link with. It needs a different driver dialect, a different linker and Microsoft's own headers and libraries.

## Proposed Changes

### What's Changing

- A `clang-cl` family for `x86_64-pc-windows-msvc` and `aarch64-pc-windows-msvc` triples.
- New module dependency `windows_support`, which downloads Microsoft's files after the user opts in to both licenses.

### What's Staying the Same

- The `zig`, `clang` and `gcc` families are unchanged.
- Consumers without a `clang-cl` target download nothing from Microsoft and accept nothing.

## Impact Analysis

### Technical Impact

- `cc/private/families.bzl`: The `clang-cl` family.
- `cc/private/msvc.bzl` (new): `msvc_toolchain_lines()`: the CL-dialect arguments and features.
- `cc/private/hub_repo.bzl`: Selects the dialect per family; attaches the Microsoft files.
- `MODULE.bazel`: `bazel_dep(name = "windows_support", version = "0.5.0")`.
- `examples/windows_msvc/` (new): C and C++ programs for both architectures.
- `cross-host.yml`, `ci.yml`: MSVC cross-builds and native builds, with both license opt-ins set for these jobs only.

### User Impact

- No breaking change; existing declarations keep working unmodified.

## Implementation Plan

- Milestone 1: C programs cross-build from Linux for both architectures
- Milestone 2: C++ with Microsoft's STL, static and dynamic CRT, `dbg` and `opt`
- Milestone 3: cross-built programs run on both Windows runners
- Milestone 4: native builds pass on both Windows runners

## Acceptance Criteria

- [ ] C and C++ programs build for both MSVC triples from Linux, macOS and Windows hosts, and run on Windows
- [ ] The dynamic and the static C runtime can both be selected
- [ ] Without the license opt-ins, a `clang-cl` build fails with a message naming them, and other targets still build
- [ ] No GNU-style flag reaches `lld-link`

## References

- [Toolchains](../features/toolchains.md) - supported hosts, families and API sections
