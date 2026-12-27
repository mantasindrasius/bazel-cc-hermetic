# Windows build hosts

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/private/hosts.bzl`, `cc/private/archive_repo.bzl`, `cc/private/hub_repo.bzl`, `cc/extensions.bzl`, `cc/private/tests/hosts_test.bzl`, `tests/windows_hosts_test.sh`, `tests/archive_repo_test.sh`, `examples/windows_gnu/`, `examples/wasi/`, `examples/stm32_cube/`, `.github/workflows/ci.yml`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

`HOSTS` has two Windows keys with their exec constraints. `host_executable()`
adds `.exe` to the tool paths of a Windows archive. The archive rule lists,
prunes and writes files through the repository context instead of `find`, `rm`
and `chmod`. `ci.yml` runs three examples on Windows x86_64 and two on arm64.

**Decisions & Trade-offs:**

- One file-handling implementation for all hosts, not a Windows branch, so the
  archive tests on Linux cover the code Windows runs. The old and new trees of
  Chromium clang (461 entries), a Debian sysroot (20,355) and the gcc 14
  toolchain (4,626) are identical.
- arm-gcc runs on Windows x86_64 only: no arm64 archive of it was found.
- The STM32 emulator tests stay on Linux and macOS. On Windows the ELF tests
  prove the compiler.
- The tests keep using `sh_test`; GitHub's Windows runners have Git Bash.
