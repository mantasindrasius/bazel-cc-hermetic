# zig on Windows hosts

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/private/zig_launcher.bzl`, `cc/private/launcher/launcher.zig`, `cc/private/hub_repo.bzl`, `cc/extensions.bzl`, `tests/zig_launcher_test.sh`, `tests/windows_hosts_test.sh`, `examples/zig/`, `.github/workflows/ci.yml`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

The hub renders a `zig_launcher` per tool role for a Windows host. The rule
compiles `launcher.zig` with the archive's zig. The launcher passes the
subcommand, sets the cache and library folders and rewrites the same flags as
the `sh` launchers.

**Decisions & Trade-offs:**

- A native program, not a `.bat` file: batch files have a shorter command-line
  limit and parse quotes and `%` again.
- Built in an action, not while fetching, so it runs on the exec platform.
- Linux and macOS keep the `sh` launchers, so their behaviour cannot change.
  The cost is two implementations of the flag rewrites.
- The example builds Windows programs too. Without a Windows target its host
  tests would have no toolchain on a Windows machine.
