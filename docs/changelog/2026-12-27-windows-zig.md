# The zig family runs on Windows hosts

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

A `zig` compiler accepts `windows-x86_64` and `windows-aarch64` archives. No
tag or attribute changes, and Linux and macOS hosts keep their `sh` launchers.

On Windows each zig tool runs through a small program that the first build
compiles with the archive's own zig, so no shell is needed.

[`examples/zig`](../../examples/zig) has Windows archives and also builds
Windows programs, for x86_64 and arm64.
