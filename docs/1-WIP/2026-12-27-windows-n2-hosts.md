# Changeset: Windows hosts

**Date**: 2026-12-27
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 5 — public `host` values, a rewrite of the repository rule's file handling, three examples and CI on two Windows architectures

## Workflow

- [wf 1] ✅ 2026-12-27 `/plan-red` Plan — PRD, changeset, initial discovery · PRD + this file + discovery (73ea7b4)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
- [wf 2] ✅ 2026-12-27 `/plan-red` Red — acceptance and failing tests, committed · 2 of 4 unit tests and all 4 cases of tests/windows_hosts_test.sh failing — commit 2
  - [x] Create failing acceptance tests
  - [x] Run acceptance tests (verify they fail)
  - [x] TDD Red — write failing unit/integration tests
- [wf 3] ⏳ 2026-12-27 `/green` Green — implement until every red test passes ·
  - [x] Milestone 1: Windows host keys and `.exe` tool paths
  - [x] Milestone 2: the repository rule runs no POSIX tool, and `tests/archive_repo_test.sh` still passes
  - [ ] Milestone 3: the clang, wasi and arm-gcc examples pass on `windows-latest`
  - [ ] Milestone 4: the clang and wasi examples pass on `windows-11-arm`
  - [x] Acceptance: An archive declared with a Windows host registers a toolchain that only runs on that host
  - [x] Acceptance: `bin/clang` resolves to `bin/clang.exe` on Windows hosts and is unchanged elsewhere
  - [x] Acceptance: Fetching and pruning an archive runs no `find`, `rm` or `chmod`
  - [ ] Acceptance: The clang and wasi examples pass on both Windows runners, and arm-gcc on x86_64
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts, families and acceptance criteria
  - [ ] `docs/architecture.md` — the sections named in Architecture Update
  - [ ] `README.md` — user-facing API and requirements

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-12-27-windows-n2-hosts-initial-discovery.md).

## Affected Files and Docs

- `cc/private/hosts.bzl` — Windows keys, their constraints, and `host_executable(path, host)`.
- `cc/private/archive_repo.bzl` — No subprocesses for listing, deleting or finding empty directories.
- `cc/extensions.bzl` — Resolves tool paths per host; rejects `zig` on a Windows host until it is supported.
- `examples/windows_gnu`, `examples/wasi`, `examples/stm32_cube` — Windows host variants of their archives.
- `.github/workflows/ci.yml` — A Windows examples job on `windows-latest` and `windows-11-arm`.
- **Docs**: [toolchains.md](../features/toolchains.md), [architecture.md](../architecture.md), `README.md`

## Related Feature Documentation

- [Toolchains](../features/toolchains.md)
- [PRD](./PRD-2026-12-27-windows-n2-hosts.md)

## Summary

`cc.archive` accepts `host = "windows-x86_64"` and `"windows-aarch64"`. The repository rule works without POSIX tools, tool paths resolve to `.exe`, and CI runs clang, wasi-sdk and arm-gcc examples on Windows.

## Background

`cc.archive` accepts only Linux and macOS hosts. The repository rule runs `find`, `rm` and `chmod`, which a Windows machine does not provide, and family tool paths have no `.exe`.

## Stack Context

- **Stack:** `#windows` — Windows as a target and a host. Position **2 of 4**, node **n2**
- **PR:** #55 — https://github.com/mantasindrasius/bazel-cc-hermetic/pull/55
- **Kind:** Feature · **Workflow:** feature preset; pass 2 is stubs plus failing tests
- **Branch:** `pr-2-windows-hosts` · **Base:** `pr-1-windows-gnu-targets`
- **Successor branch:** `pr-3-windows-zig`
- **Owned API surface:** the Windows keys in `HOSTS` and `HOST_EXEC_COMPATIBLE_WITH`; `host_executable()` in `cc/private/hosts.bzl`; the POSIX-free `cc/private/archive_repo.bzl`; the Windows job of `ci.yml`
- **Greenable independently?** no — needs n1 green first: native Windows builds need its `.exe` names

### Green wave

- **Wave:** 2 of 3 · **Node:** n2
- **Concurrent with:** none
- **Blocks:** n3 (the zig launcher needs a Windows host), n4 (native MSVC builds need a Windows host)

    n1 → n2, n4      n2 → n3, n4
    line: n1 · n2 · n3, n4      (· = wave boundary; bottom of the stack on the left)

### Trunk-merge safety

Safe alone: the new host values are opt-in. The repository-rule rewrite touches every host, so the archive tests and every example must pass.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `artifact_name_patterns()` | n1 | must be implemented by n1 first | relies on it for native Windows output names; does not implement it |

**Greenable independently?** no — needs n1 green first: native Windows builds need its `.exe` names.

## Scope

- Two new `host` values: `windows-x86_64` and `windows-aarch64`.
- Family tool paths, and `tools` overrides without an extension, resolve to `.exe` in a Windows archive.
- The `clang` and `gcc` families build natively on Windows.
- Out of scope: Linux and macOS declarations and outputs are unchanged; The `zig` family on Windows hosts is not part of this change; it fails at module resolution with a clear message.

## Technical Changes

### State A (Current)

- `HOSTS` in `cc/private/hosts.bzl` lists four hosts.
- `cc/private/archive_repo.bzl` calls `find`, `rm -rf` and `chmod`.

### State B (Target)

- `HOSTS` lists six, each with its exec constraints.
- The repository rule lists, prunes and marks files through the repository context API on every host.

### Delta (What's Changing)

#### `cc/private/hosts.bzl`
- Windows keys, their constraints, and `host_executable(path, host)`.

#### `cc/private/archive_repo.bzl`
- No subprocesses for listing, deleting or finding empty directories.

#### `cc/extensions.bzl`
- Resolves tool paths per host; rejects `zig` on a Windows host until it is supported.

#### `examples/windows_gnu`, `examples/wasi`, `examples/stm32_cube`
- Windows host variants of their archives.

#### `.github/workflows/ci.yml`
- A Windows examples job on `windows-latest` and `windows-11-arm`.

### Architecture Update

- **Doc:** `docs/architecture.md` — the generated repositories, hub, families and CI sections
- **Update:** describe State B above where it changes those sections

## Verification

**Method:** V1, fail→pass — unit tests for the owned API, plus programs built by the example and run on Windows
**Command:** `bazel test //cc/private/tests/... && tests/archive_repo_test.sh`
**Before:** red: the Windows host keys are missing and `host_executable` is a stub
**After:** both pass, and the Windows jobs in `ci.yml` pass on both architectures

The commands above run on Linux. Only CI can prove the Windows part: the jobs run on a ready PR, or on
a draft after a `#forcebuild` comment.

## Decisions & Trade-offs

- **One implementation for all hosts**, not a Windows branch: the existing archive tests then cover the code Windows runs. Listing through the context API must not follow directory symlinks into loops, which `find` did not do.
- **The new listing was compared with the old one on real archives**: the trees of Chromium clang (461 entries), a Debian sysroot (20,355) and the gcc 14 toolchain (4,626) are identical.
- **The STM32 example's emulator tests stay Linux and macOS only.** On Windows its ELF tests prove the compiler; running QEMU there is not part of this change.
- **arm-gcc runs on Windows x86_64 only.** xPack's 15.2.1 release was checked for win32-x64; no arm64 Windows archive was found.
- **The tests keep using `sh_test`.** GitHub's Windows runners provide Git Bash. The toolchain itself must not need a shell.

## Testing Plan

- Unit tests of the owned API under `cc/private/tests/`
- The acceptance tests below, on the hosts each one names

## Acceptance Tests

- An archive declared with a Windows host registers a toolchain that only runs on that host
- `bin/clang` resolves to `bin/clang.exe` on Windows hosts and is unchanged elsewhere
- Fetching and pruning an archive runs no `find`, `rm` or `chmod`
- The clang and wasi examples pass on both Windows runners, and arm-gcc on x86_64
