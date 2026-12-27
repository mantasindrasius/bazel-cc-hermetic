# Microsoft's compiler (cl.exe)

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/private/msvc_compiler.bzl`, `cc/private/msvc.bzl`, `cc/private/families.bzl`, `cc/private/hub_repo.bzl`, `cc/private/archive_repo.bzl`, `cc/extensions.bzl`, `tests/msvc_compiler_test.sh`, `tests/header_change_test.sh`, `tests/fixtures/`, `examples/windows_msvc_cl/`, `.github/workflows/`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

The `msvc` family runs Microsoft's compiler from a repository that this module
puts together from the packages of Visual Studio's installer. `cc.compiler` names
no archive for it.

**Decisions & Trade-offs:**

- The packages are pinned in this module, not declared by users: they only fit
  together, and with the runtime, in one version. An update changes all of them.
- A family of its own, not an option of `clang-cl`: a build must never swap one
  compiler for the other.
- The undocumented `/d1nodatetime` keeps dates out of the output. `/Brepro` alone
  turns `__DATE__` into `1`, which code that parses the date does not expect.
- Object files name their absolute path. No flag was found that removes it;
  linked files are not affected.
- `vctip.exe`, which sends usage data to Microsoft, is deleted.
- The repository owner accepted the license for the compiler in this
  repository's CI only.
