# zig on Windows hosts - PRD

**Date**: 2026-12-27
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - The `zig` family works on Windows hosts. Where Linux and macOS use generated `sh` launchers, Windows uses a small native launcher that Bazel builds with the archive's own zig.

## Summary

The `zig` family works on Windows hosts. Where Linux and macOS use generated `sh` launchers, Windows uses a small native launcher that Bazel builds with the archive's own zig.

## Background

zig needs its subcommand (`cc`, `c++`, `ar`) as the first argument, cache directories in the environment, and some Bazel flags rewritten. `sh` launchers do that today, and Windows cannot run them.

## Proposed Changes

### What's Changing

- The `zig` family accepts Windows hosts, x86_64 and arm64.

### What's Staying the Same

- zig on Linux and macOS keeps its `sh` launchers.
- No tag or attribute changes.

## Impact Analysis

### Technical Impact

- `cc/private/launcher/launcher.zig` (new): The launcher: subcommand, cache and library environment, and the flag rewrites the `sh` launchers do.
- `cc/private/zig_launcher.bzl` (new): `zig_launcher`: compiles it with no shell involved.
- `cc/private/hub_repo.bzl`, `cc/extensions.bzl`: Use the launchers on Windows hosts and lift n2's rejection.
- `examples/zig`: Windows host variants; joins the Windows CI job.

### User Impact

- No breaking change; existing declarations keep working unmodified.

## Implementation Plan

- Milestone 1: the launcher builds, and its rewrites match the `sh` launchers'
- Milestone 2: `examples/zig` passes on `windows-latest`
- Milestone 3: `examples/zig` passes on `windows-11-arm`

## Acceptance Criteria

- [ ] The launcher passes the subcommand first and forwards every other argument unchanged, including ones with spaces and quotes
- [ ] It drops `-pie`, `-Wl,-pie`, `-Wl,-S` and `-Wl,--strip-debug` on links, and normalizes `ar` flags, as the `sh` launchers do
- [ ] `examples/zig` passes on both Windows runners
- [ ] No action of a Windows zig build runs a shell

## References

- [Toolchains](../features/toolchains.md) - supported hosts, families and API sections
