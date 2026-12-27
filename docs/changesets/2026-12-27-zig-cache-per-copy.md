# One zig cache folder per copy of zig

**Date:** 2026-12-27
**Type:** Bug fix
**Files:** `cc/private/families.bzl`, `tests/zig_cache_test.sh`, `.github/workflows/ci.yml`, `docs/architecture.md`, `README.md`

`library_module` builds with three zig archives. On CI its job hung: Bazel uses
`processwrapper-sandbox` there, so every action shares `/tmp/zig-cache`. With an
empty cache, three zig 0.17.1 processes from three copies deadlocked on file
locks in two of two direct runs; three processes from one copy finished in two
of two. Under `linux-sandbox` each action has a private `/tmp`, which hides it.

The launcher names the cache folder after the inode of the zig binary.

**Decisions & Trade-offs:**

- The inode, not the path: a sandboxed action sees the binary under a different
  path each time, and an absolute path written into the launcher would make its
  content, an action input, differ between machines.
- One folder per copy, not per action: an action would build libc++ again.
