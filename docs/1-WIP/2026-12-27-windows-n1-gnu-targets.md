# Changeset: Windows GNU targets

**Date**: 2026-12-27
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — hub toolchain rendering, a new compiler archive (llvm-mingw), a new example and a cross-host CI job on two Windows architectures

## Workflow

- [wf 1] ✅ 2026-12-27 `/plan-red` Plan — PRD, changeset, initial discovery · PRD + this file + discovery (ff5744c)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
- [wf 2] ✅ 2026-12-27 `/plan-red` Red — acceptance and failing tests, committed · 2 of 3 unit tests and all 9 example tests failing — commit 2
  - [x] Create failing acceptance tests
  - [x] Run acceptance tests (verify they fail)
  - [x] TDD Red — write failing unit/integration tests
- [wf 3] ⏳ 2026-12-27 `/green` Green — implement until every red test passes ·
  - [x] Milestone 1: Windows targets get `.exe` and `.dll` names
  - [x] Milestone 2: `examples/windows_gnu` builds for x86_64 and arm64 on Linux
  - [ ] Milestone 3: the cross-built programs run on both Windows runners
  - [x] Acceptance: A `cc_binary` for a Windows target is named `<name>.exe`, and a shared library `<name>.dll`
  - [x] Acceptance: The example's programs have PE machine types x86_64 (0x8664) and arm64 (0xaa64)
  - [ ] Acceptance: Programs cross-built on Linux and on macOS run on `windows-latest` and `windows-11-arm`
  - [ ] Acceptance: Every existing example still passes
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts, families and acceptance criteria
  - [ ] `docs/architecture.md` — the sections named in Architecture Update
  - [ ] `README.md` — user-facing API and requirements

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-12-27-windows-n1-gnu-targets-initial-discovery.md).

## Affected Files and Docs

- `cc/private/artifacts.bzl` (new) — `artifact_name_patterns(target_compatible_with)`: the pattern names for a target, empty for non-Windows targets.
- `cc/private/mingw.bzl` (new) — `mingw_arch(triple)` and the names of a MinGW-w64 archive's per-architecture directories.
- `cc/private/archive_repo.bzl` — One filegroup per MinGW-w64 architecture.
- `cc/defs.bzl` — `platform_binary`, `cc_target_binary` and `cc_target_test` keep the `.exe` extension of the file they wrap.
- `cc/private/hub_repo.bzl` — Declares the `cc_artifact_name_pattern` targets and attaches them.
- `examples/windows_gnu/` (new) — llvm-mingw 20261215 for Linux x86_64/aarch64 and macOS hosts; `hello` and `selftest` for both architectures.
- `tests/checks/pe_machine.sh` (new) — Checks the PE machine type of a produced file.
- `.github/workflows/cross-host.yml` — Builds on Linux and macOS, runs on `windows-latest` and `windows-11-arm`.
- **Docs**: [toolchains.md](../features/toolchains.md), [architecture.md](../architecture.md), `README.md`

## Related Feature Documentation

- [Toolchains](../features/toolchains.md)
- [PRD](./PRD-2026-12-27-windows-n1-gnu-targets.md)

## Summary

A `cc.target` for `@platforms//os:windows` with a `*-windows-gnu` triple produces correctly named Windows outputs (`.exe`, `.dll`). A new example cross-builds them with llvm-mingw's clang, and CI runs them on Windows x86_64 and arm64.

## Background

The developer asked on 2026-12-26 for parity with hermetic-llvm, reimplemented here without depending on its `llvm` module, with Windows supported and tested. The generated toolchains pass no `artifact_name_patterns`, so Windows outputs do not get Windows names. Windows targets come first because Windows hosts (n2) and the MSVC ABI (n4) both need that naming.

## Stack Context

- **Stack:** `#windows` — Windows as a target and a host. Position **1 of 4**, node **n1**
- **PR:** #54 — https://github.com/mantasindrasius/bazel-cc-hermetic/pull/54
- **Kind:** Feature · **Workflow:** feature preset; pass 2 is stubs plus failing tests
- **Branch:** `pr-1-windows-gnu-targets` · **Base:** `main`
- **Successor branch:** `pr-2-windows-hosts`
- **Owned API surface:** `artifact_name_patterns()` in `cc/private/artifacts.bzl`; `examples/windows_gnu`; `tests/checks/pe_machine.sh`; the Windows jobs of `cross-host.yml`
- **Greenable independently?** yes

### Green wave

- **Wave:** 1 of 3 · **Node:** n1
- **Concurrent with:** none
- **Blocks:** n2 (native Windows builds need the output names), n4 (MSVC targets need the same names)

    n1 → n2, n4      n2 → n3, n4
    line: n1 · n2 · n3, n4      (· = wave boundary; bottom of the stack on the left)

### Trunk-merge safety

Safe alone: only targets with `@platforms//os:windows` change, and no existing example declares one.

## Scope

- Targets whose `target_compatible_with` holds `@platforms//os:windows` name executables `<name>.exe` and shared libraries `<name>.dll`.
- A `windows_gnu` example builds x86_64 and arm64 Windows programs from Linux and macOS hosts with llvm-mingw.
- CI executes those programs on Windows runners.
- Out of scope: No tag or attribute changes. Targets for other systems produce the same files as before; Windows is not a supported build host in this change.

## Technical Changes

### State A (Current)

- `cc/private/hub_repo.bzl` renders `cc_toolchain` with no `artifact_name_patterns`.
- No example or CI job builds a Windows program.

### State B (Target)

- `cc/private/artifacts.bzl` maps a target's constraints to the patterns its toolchain needs; the hub declares and attaches them.
- `examples/windows_gnu` and two jobs in `cross-host.yml` prove the programs run.

### Delta (What's Changing)

#### `cc/private/artifacts.bzl` (new)
- `artifact_name_patterns(target_compatible_with)`: the pattern names for a target, empty for non-Windows targets.

#### `cc/private/mingw.bzl` (new), `cc/private/archive_repo.bzl`
- Each archive repository has a filegroup per MinGW-w64 architecture (`<arch>-w64-mingw32/{include,lib}`), empty where the archive has none.

#### `cc/defs.bzl`
- The executable of `platform_binary`, `cc_target_binary` and `cc_target_test` is `<name>.exe` when the wrapped file is an `.exe`.

#### `cc/private/hub_repo.bzl`
- Adds a MinGW-w64 target's own filegroup to its compile and link actions.
- Declares the `cc_artifact_name_pattern` targets and attaches them.

#### `examples/windows_gnu/` (new)
- llvm-mingw 20261215 for Linux x86_64/aarch64 and macOS hosts; `hello` and `selftest` for both architectures.

#### `tests/checks/pe_machine.sh` (new)
- Checks the PE machine type of a produced file.

#### `.github/workflows/cross-host.yml`
- Builds on Linux and macOS, runs on `windows-latest` and `windows-11-arm`.

### Architecture Update

- **Doc:** `docs/architecture.md` — the generated repositories, hub, families and CI sections
- **Update:** describe State B above where it changes those sections

## Verification

**Method:** V1, fail→pass — unit tests for the owned API, plus programs built by the example and run on Windows
**Command:** `bazel test //cc/private/tests/... && tests/run_examples.sh windows_gnu`
**Before:** red: `artifact_name_patterns` is a stub and the example's Windows programs do not build
**After:** both pass; the `cross-host` Windows run jobs print the selftest line on x86_64 and arm64

The commands above run on Linux. Only CI can prove the Windows part: the jobs run on a ready PR, or on
a draft after a `#forcebuild` comment.

## Decisions & Trade-offs

- **llvm-mingw as the example's compiler.** It publishes Linux, macOS and Windows hosts for x86_64 and arm64, and carries its own MinGW headers and runtimes, so n2 and n4 can reuse it. Checked by hand on Linux x86_64: its clang links a C++ program into a PE file.
- **CI jobs extend `cross-host.yml`** instead of adding a workflow: `#forcebuild` dispatches workflows by name, and GitHub only dispatches a workflow file that already exists on `main`.
- **MinGW files are inputs per target, not per archive.** llvm-mingw keeps headers and runtimes in `<arch>-w64-mingw32/` and repeats the headers for every architecture. As inputs of the whole compiler they came to 22,524 files per compile and the example's critical path was 40 s; with only the target's own directory it is 2.5 s. Archives without such directories are unchanged.
- **`tests/exe_names.sh` was corrected during implementation**: `$(rootpath)` of an executable target names the wrapper, not the linked program. The test still checks both names.

## Testing Plan

- Unit tests of the owned API under `cc/private/tests/`
- The acceptance tests below, on the hosts each one names

## Acceptance Tests

- A `cc_binary` for a Windows target is named `<name>.exe`, and a shared library `<name>.dll`
- The example's programs have PE machine types x86_64 (0x8664) and arm64 (0xaa64)
- Programs cross-built on Linux and on macOS run on `windows-latest` and `windows-11-arm`
- Every existing example still passes
