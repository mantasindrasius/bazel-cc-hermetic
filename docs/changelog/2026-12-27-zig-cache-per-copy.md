# Builds with more than one zig archive no longer hang

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

A build that used several `zig` archives, or two workspaces that built with zig
at the same time, could hang forever: the zig processes waited for each other's
locks in the shared `zig-cache` folder. Each copy of zig on disk now has its own
folder below `${TMPDIR:-/tmp}/zig-cache`.

The first build after the update fills the new cache again. Folders of deleted
copies stay until the temporary directory is cleaned.
