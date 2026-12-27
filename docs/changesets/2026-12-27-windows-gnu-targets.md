# Windows GNU targets: .exe and .dll names, and cross-builds with llvm-mingw

**Date:** 2026-12-27
**Type:** Feature
**Files:** `cc/private/artifacts.bzl`, `cc/private/mingw.bzl`, `cc/private/hub_repo.bzl`, `cc/private/archive_repo.bzl`, `cc/defs.bzl`, `cc/private/tests/`, `tests/checks/pe_machine.sh`, `examples/windows_gnu/`, `.github/workflows/cross-host.yml`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

The hub attaches `cc_artifact_name_pattern`s to the toolchains of every target
with `@platforms//os:windows`, and the shared symlink of `platform_binary` and
the `cc_target_*` wrappers keeps an `.exe` extension. Each archive repository
has a filegroup per MinGW-w64 architecture, and the hub makes a MinGW-w64
target's own group an input of its compile and link actions.

`cc/private/tests/` holds the first unit tests of the private Starlark
functions. `cross-host.yml` builds the example on Linux and macOS and runs the
programs on `windows-latest` and `windows-11-arm`.

**Decisions & Trade-offs:**

- llvm-mingw is the example's compiler: it publishes Linux, macOS and Windows
  archives for x86_64 and arm64 with its own headers and runtimes.
- MinGW files are inputs per target, not per compiler. As inputs of the whole
  compiler they came to 22,524 files per compile and the example's critical
  path was 40 s; per target it was 2.5 s.
- The Windows jobs extend `cross-host.yml` instead of adding a workflow:
  `#forcebuild` can only dispatch a workflow file that exists on `main`.
