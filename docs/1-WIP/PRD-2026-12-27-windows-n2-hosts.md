# Windows hosts - PRD

**Date**: 2026-12-27
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - `cc.archive` accepts `host = "windows-x86_64"` and `"windows-aarch64"`. The repository rule works without POSIX tools, tool paths resolve to `.exe`, and CI runs clang, wasi-sdk and arm-gcc examples on Windows.

## Summary

`cc.archive` accepts `host = "windows-x86_64"` and `"windows-aarch64"`. The repository rule works without POSIX tools, tool paths resolve to `.exe`, and CI runs clang, wasi-sdk and arm-gcc examples on Windows.

## Background

`cc.archive` accepts only Linux and macOS hosts. The repository rule runs `find`, `rm` and `chmod`, which a Windows machine does not provide, and family tool paths have no `.exe`.

## Proposed Changes

### What's Changing

- Two new `host` values: `windows-x86_64` and `windows-aarch64`.
- Family tool paths, and `tools` overrides without an extension, resolve to `.exe` in a Windows archive.
- The `clang` and `gcc` families build natively on Windows.

### What's Staying the Same

- Linux and macOS declarations and outputs are unchanged.
- The `zig` family on Windows hosts is not part of this change; it fails at module resolution with a clear message.

## Impact Analysis

### Technical Impact

- `cc/private/hosts.bzl`: Windows keys, their constraints, and `host_executable(path, host)`.
- `cc/private/archive_repo.bzl`: No subprocesses for listing, deleting or finding empty directories.
- `cc/extensions.bzl`: Resolves tool paths per host; rejects `zig` on a Windows host until it is supported.
- `examples/windows_gnu`, `examples/wasi`, `examples/stm32_cube`: Windows host variants of their archives.
- `.github/workflows/ci.yml`: A Windows examples job on `windows-latest` and `windows-11-arm`.

### User Impact

- No breaking change; existing declarations keep working unmodified.

## Implementation Plan

- Milestone 1: Windows host keys and `.exe` tool paths
- Milestone 2: the repository rule runs no POSIX tool, and `tests/archive_repo_test.sh` still passes
- Milestone 3: the clang, wasi and arm-gcc examples pass on `windows-latest`
- Milestone 4: the clang and wasi examples pass on `windows-11-arm`

## Acceptance Criteria

- [ ] An archive declared with a Windows host registers a toolchain that only runs on that host
- [ ] `bin/clang` resolves to `bin/clang.exe` on Windows hosts and is unchanged elsewhere
- [ ] Fetching and pruning an archive runs no `find`, `rm` or `chmod`
- [ ] The clang and wasi examples pass on both Windows runners, and arm-gcc on x86_64

## References

- [Toolchains](../features/toolchains.md) - supported hosts, families and API sections
