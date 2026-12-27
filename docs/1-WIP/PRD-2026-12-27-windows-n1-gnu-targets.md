# Windows GNU targets - PRD

**Date**: 2026-12-27
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - A `cc.target` for `@platforms//os:windows` with a `*-windows-gnu` triple produces correctly named Windows outputs (`.exe`, `.dll`). A new example cross-builds them with llvm-mingw's clang, and CI runs them on Windows x86_64 and arm64.

## Summary

A `cc.target` for `@platforms//os:windows` with a `*-windows-gnu` triple produces correctly named Windows outputs (`.exe`, `.dll`). A new example cross-builds them with llvm-mingw's clang, and CI runs them on Windows x86_64 and arm64.

## Background

The developer asked on 2026-12-26 for parity with hermetic-llvm, reimplemented here without depending on its `llvm` module, with Windows supported and tested. The generated toolchains pass no `artifact_name_patterns`, so Windows outputs do not get Windows names. Windows targets come first because Windows hosts (n2) and the MSVC ABI (n4) both need that naming.

## Proposed Changes

### What's Changing

- Targets whose `target_compatible_with` holds `@platforms//os:windows` name executables `<name>.exe` and shared libraries `<name>.dll`.
- A `windows_gnu` example builds x86_64 and arm64 Windows programs from Linux and macOS hosts with llvm-mingw.
- CI executes those programs on Windows runners.

### What's Staying the Same

- No tag or attribute changes. Targets for other systems produce the same files as before.
- Windows is not a supported build host in this change.

## Impact Analysis

### Technical Impact

- `cc/private/artifacts.bzl` (new): `artifact_name_patterns(target_compatible_with)`: the pattern names for a target, empty for non-Windows targets.
- `cc/private/hub_repo.bzl`: Declares the `cc_artifact_name_pattern` targets and attaches them.
- `examples/windows_gnu/` (new): llvm-mingw 20261215 for Linux x86_64/aarch64 and macOS hosts; `hello` and `selftest` for both architectures.
- `tests/checks/pe_machine.sh` (new): Checks the PE machine type of a produced file.
- `.github/workflows/cross-host.yml`: Builds on Linux and macOS, runs on `windows-latest` and `windows-11-arm`.

### User Impact

- No breaking change; existing declarations keep working unmodified.

## Implementation Plan

- Milestone 1: Windows targets get `.exe` and `.dll` names
- Milestone 2: `examples/windows_gnu` builds for x86_64 and arm64 on Linux
- Milestone 3: the cross-built programs run on both Windows runners

## Acceptance Criteria

- [ ] A `cc_binary` for a Windows target is named `<name>.exe`, and a shared library `<name>.dll`
- [ ] The example's programs have PE machine types x86_64 (0x8664) and arm64 (0xaa64)
- [ ] Programs cross-built on Linux and on macOS run on `windows-latest` and `windows-11-arm`
- [ ] Every existing example still passes

## References

- [Toolchains](../features/toolchains.md) - supported hosts, families and API sections
