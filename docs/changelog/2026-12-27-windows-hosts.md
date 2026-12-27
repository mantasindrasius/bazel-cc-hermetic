# Windows build hosts for the clang and gcc families

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

`cc.archive` accepts `host = "windows-x86_64"` and `"windows-aarch64"`, so a
Windows machine can build with a pinned compiler archive. The tools of such an
archive resolve to `.exe` files; `cc.compiler` needs no change.

Fetching an archive no longer runs `find`, `rm` or `chmod` on any host.

The `zig` family does not run on Windows yet and fails with a message that
names the family and the host. The examples `windows_gnu`, `wasi` and
`stm32_cube` have Windows archives. Existing declarations work unchanged.
