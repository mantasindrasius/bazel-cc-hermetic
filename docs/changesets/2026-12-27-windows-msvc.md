# MSVC ABI targets

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/private/msvc.bzl`, `cc/private/families.bzl`, `cc/private/hub_repo.bzl`, `cc/private/archive_repo.bzl`, `cc/extensions.bzl`, `MODULE.bazel`, `tests/msvc_license_test.sh`, `tests/windows_hosts_test.sh`, `examples/windows_msvc/`, `.github/workflows/`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

The `clang-cl` family runs clang in `cl.exe` mode, `lld-link` and `llvm-lib`. Its
arguments are in the generated repository `@cc_msvc`, which exists only once the
user has accepted Microsoft's licenses.

**Decisions & Trade-offs:**

- `windows_support` downloads Microsoft's files. Writing a downloader was the
  alternative. Its API may change, so its version is pinned.
- This module checks both licenses, because `windows_support` 0.5.0 checks only
  the Visual Studio one.
- `lld-link` is called directly, so no driver adds flags or looks for an
  installed Visual Studio.
- Debug builds use the release C runtime: the debug one cannot be redistributed.
- Attributes that have no meaning for the MSVC ABI are rejected, not ignored.
- The C++ standard library is Microsoft's. A libc++ built from source is later
  work.
