# A stress test for the zig cache: concurrent Bazel servers

**Date:** 2026-12-31
**Type:** Test tooling
**Files:** `tools/stress/zig_cache_contention.sh`, `tools/stress/zig_cache_contention/MODULE.bazel.tmpl`, `tools/stress/README.md`, `docs/architecture.md`

A consumer saw `zig c++` links stall for 10 to 30 minutes at 0 % CPU when several
Bazel servers (separate output bases) built at once on macOS. It pinned
`c924475`, whose launcher sets both zig caches to the one folder
`${TMPDIR:-/tmp}/zig-cache`; every action of every server on the machine used it.
`eb9c0a2` (#54) had already changed the launcher to a folder per copy of zig,
named after the binary's inode, so this change adds no launcher change. It adds
the stress test that shows the difference and keeps it from coming back.

`tools/stress/zig_cache_contention.sh` starts N Bazel servers on N copies of a
workspace with M zig targets, from a cold zig cache and with no disk cache, and
reports every zig process tree that used no CPU for `STALL` seconds. Results
(macOS arm64, zig 0.17.1, N=4, M=20, `--jobs=16`) are in `tools/stress/README.md`:
at `644ae80` (the same shared folder as `c924475`) three of four servers stalled;
at `c06c5fc` two of two runs had no stall.

**Decisions & Trade-offs:**

- No new key. The folder per copy of zig (the inode) is one folder per output
  base in practice: each output base extracts its own copy of the archive. It is
  stable across actions and builds, so the cache stays warm; a folder per action
  would build libc++ again for every link.
- A manual tool, not a CI check: a run takes about 8 minutes of 12 cores and a
  stall is a lack of CPU time, which a loaded CI runner cannot tell from slowness.
- The script stops at shutting the servers down and leaves its scratch directory
  to the caller: deleting four output bases takes minutes, and a caller that
  runs it under a lock would hold the lock all that time.
- The measurement shows the stall, not its cause. The idle links held the shared
  cache open; the file lock itself was not observed.

**Stale caches** (macOS arm64, one C++ target, own `TMPDIR`):

- `bazel clean` keeps the external repositories, so the zig binary keeps its inode
  and the next build reuses the same cache folder: no new folder.
- A new output base (`clean --expunge`, a new worktree, a second workspace) extracts
  another copy of the archive with another inode, so it gets a folder of its own and
  starts cold. In the stress runs four output bases made four folders. The old folder
  stays in `$TMPDIR/zig-cache/`.
- A folder is 77 to 79 MiB after one small C++ target (zig builds libc++, libc++abi and
  compiler_rt into it once); the output base next to it was 423 MiB.
- Nothing in this repository removes the folders: only the operating system's cleaning of
  the temporary directory. No hardening was added, since the cost is bounded (one folder
  of that size per extracted copy) and the alternatives (a key from the output base's
  path, a cleanup in the launcher) put a machine path or a race into the launcher.
- Not measured: two copies on different filesystems can have the same inode number and
  would then share a folder, which is the old situation for those two.
