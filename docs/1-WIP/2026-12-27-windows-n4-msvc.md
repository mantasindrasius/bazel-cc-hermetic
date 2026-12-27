# Changeset: MSVC ABI targets

**Date**: 2026-12-27
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 5 — a new compiler family with its own flag dialect, a new `bazel_dep`, a licensed SDK, and CI on two Windows architectures plus cross-builds

## Workflow

- [wf 1] ✅ 2026-12-27 `/plan-red` Plan — PRD, changeset, initial discovery · PRD + this file + discovery (2e36fa7)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
- [wf 2] ✅ 2026-12-27 `/plan-red` Red — acceptance and failing tests, committed · 3 of 3 unit tests, examples/windows_msvc (no clang-cl family) and tests/msvc_license_test.sh failing — commit 2
  - [x] Create failing acceptance tests
  - [x] Run acceptance tests (verify they fail)
  - [x] TDD Red — write failing unit/integration tests
- [wf 3] ⏳ 2026-12-27 `/green` Green — implement until every red test passes ·
  - [ ] Milestone 1: C programs cross-build from Linux for both architectures
  - [ ] Milestone 2: C++ with Microsoft's STL, static and dynamic CRT, `dbg` and `opt`
  - [ ] Milestone 3: cross-built programs run on both Windows runners
  - [ ] Milestone 4: native builds pass on both Windows runners
  - [ ] Acceptance: C and C++ programs build for both MSVC triples from Linux, macOS and Windows hosts, and run on Windows
  - [ ] Acceptance: The dynamic and the static C runtime can both be selected
  - [x] Acceptance: Without the license opt-ins, a `clang-cl` build fails with a message naming them, and other targets still build
  - [ ] Acceptance: No GNU-style flag reaches `lld-link`
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts, families and acceptance criteria
  - [ ] `docs/architecture.md` — the sections named in Architecture Update
  - [ ] `README.md` — user-facing API and requirements

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-12-27-windows-n4-msvc-initial-discovery.md).

## Affected Files and Docs

- `cc/private/families.bzl` — The `clang-cl` family.
- `cc/private/msvc.bzl` (new) — `msvc_toolchain_lines()`: the CL-dialect arguments and features.
- `cc/private/hub_repo.bzl` — Selects the dialect per family; attaches the Microsoft files.
- `MODULE.bazel` — `bazel_dep(name = "windows_support", version = "0.5.0")`.
- `examples/windows_msvc/` (new) — C and C++ programs for both architectures.
- `cross-host.yml`, `ci.yml` — MSVC cross-builds and native builds, with both license opt-ins set for these jobs only.
- **Docs**: [toolchains.md](../features/toolchains.md), [architecture.md](../architecture.md), `README.md`

## Related Feature Documentation

- [Toolchains](../features/toolchains.md)
- [PRD](./PRD-2026-12-27-windows-n4-msvc.md)

## Summary

A new `clang-cl` family builds for the MSVC ABI with clang, `lld-link` and Microsoft's C runtime and Windows SDK, from Linux, macOS and Windows hosts.

## Background

Much Windows software and most prebuilt libraries use the MSVC ABI, which MinGW C++ objects cannot link with. It needs a different driver dialect, a different linker and Microsoft's own headers and libraries.

## Stack Context

- **Stack:** `#windows` — Windows as a target and a host. Position **4 of 5**, node **n4**
- **PR:** #58 — https://github.com/mantasindrasius/bazel-cc-hermetic/pull/58
- **Kind:** Feature · **Workflow:** feature preset; pass 2 is stubs plus failing tests
- **Branch:** `pr-4-windows-msvc` · **Base:** `pr-3-windows-zig`
- **Successor branch:** `pr-5-windows-msvc-cl`
- **Owned API surface:** the `clang-cl` entry in `FAMILIES`; `msvc_toolchain_lines()` in `cc/private/msvc.bzl`; `examples/windows_msvc`
- **Greenable independently?** no — needs n1 (output names) and n2 (native Windows hosts) green first

### Green wave

- **Wave:** 3 of 4 · **Node:** n4
- **Concurrent with:** n3
- **Blocks:** n5 (reuses this family's arguments, Microsoft's files and the license check)

    n1 → n2, n4      n2 → n3, n4      n4 → n5
    line: n1 · n2 · n3, n4 · n5      (· = wave boundary; bottom of the stack on the left)

### Trunk-merge safety

Safe alone: the family is opt-in, and `windows_support` fetches Microsoft's files only when a `clang-cl` target is built with the opt-ins set.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `artifact_name_patterns()` | n1 | must be implemented by n1 first | relies on it; adds only the `.lib`/`.obj` patterns MSVC needs, in `msvc.bzl` |
| Windows keys in `HOSTS`, `host_executable()` | n2 | must be implemented by n2 first | uses them; does not add hosts |
| `zig_launcher` | n3 | must be implemented by n3 first | does not use it |

**Greenable independently?** no — needs n1 (output names) and n2 (native Windows hosts) green first.

## Scope

- A `clang-cl` family for `x86_64-pc-windows-msvc` and `aarch64-pc-windows-msvc` triples.
- New module dependency `windows_support`, which downloads Microsoft's files after the user opts in to both licenses.
- Out of scope: The `zig`, `clang` and `gcc` families are unchanged; Consumers without a `clang-cl` target download nothing from Microsoft and accept nothing.

## Technical Changes

### State A (Current)

- Families: `zig`, `clang`, `gcc`, all with GNU-style flags.
- The hub's compilation-mode flags are GNU-style (`-O2`, `-Wl,--gc-sections`).

### State B (Target)

- `cc/private/msvc.bzl` holds the CL-dialect arguments: modes, includes, outputs, CRT choice and link flags.
- The hub uses them, `@msvc_runtime` and `@windows_sdk` for `clang-cl` targets only.

### Delta (What's Changing)

#### `cc/private/families.bzl`
- The `clang-cl` family.

#### `cc/private/msvc.bzl` (new)
- `msvc_toolchain_lines()`: the CL-dialect arguments and features.

#### `cc/private/hub_repo.bzl`
- Selects the dialect per family; attaches the Microsoft files.

#### `MODULE.bazel`
- `bazel_dep(name = "windows_support", version = "0.5.0")`.

#### `examples/windows_msvc/` (new)
- C and C++ programs for both architectures.

#### `cross-host.yml`, `ci.yml`
- MSVC cross-builds and native builds, with both license opt-ins set for these jobs only.

### Architecture Update

- **Doc:** `docs/architecture.md` — the generated repositories, hub, families and CI sections
- **Update:** describe State B above where it changes those sections

## Verification

**Method:** V1, fail→pass — unit tests for the owned API, plus programs built by the example and run on Windows
**Command:** `bazel test //cc/private/tests/... && tests/run_examples.sh windows_msvc`
**Before:** red: the `clang-cl` family is a stub, so the example does not build
**After:** both pass (with the user's own license opt-ins), and the MSVC jobs pass on both Windows runners

The commands above run on Linux. Only CI can prove the Windows part: the jobs run on a ready PR, or on
a draft after a `#forcebuild` comment.

## Decisions & Trade-offs

- **`windows_support` for Microsoft's files** (developer, 2026-12-27), over writing a downloader. It is Apache-2.0 and depends on `bazel_skylib`, `package_metadata` and `platforms`, not on `llvm`. It is published by the same GitHub organisation as hermetic-llvm, and its README warns that its API may change, so the version is pinned.
- **The developer accepted both Microsoft licenses for this repo's CI** (2026-12-27). The opt-ins are set only in the MSVC CI steps, never in a committed `.bazelrc`, so every user still opts in themselves.
- **llvm-mingw's clang with `--driver-mode=cl`.** It has no `clang-cl` binary, but it ships `lld-link` and `llvm-lib` and covers every host this stack supports. Checked by hand on Linux x86_64: it compiles, archives and links minimal C programs for both MSVC triples without the SDK.
- **C++ standard library: Microsoft's STL first.** libc++ built from source belongs to the later runtimes stack.
- **`static_cxx_runtime` selects the C runtime**: True (the default) links it statically (`/MT`), False uses its DLLs (`/MD`). No new attribute.
- **The example needs the license opt-ins**, so it is not in the macOS example check; `cross-host.yml` and the Linux job set them. On a developer machine it only runs after that developer opts in.
- **Complexity 5** because rules_cc 0.2.28 has no ready CL-dialect argument set that was found; the size of `msvc.bzl` is the main uncertainty.

- **This module checks both licenses itself.** `windows_support` 0.5.0 checks only the Visual Studio one and would download the Windows SDK without asking. The arguments therefore live in a repository of their own, `@cc_msvc`, which fails until both variables are set and is the only one that names Microsoft's files.
- **`lld-link` is called directly**, not through clang, so no driver adds flags or looks for an installed Visual Studio.
- **Debug builds use the release runtime** (`/MT`, `/MD`): Microsoft does not allow redistributing the debug one.
- **`sysroot`, `include_dirs`, `lib_dirs`, `gcc_install_dir` and `freestanding` are rejected** for this family instead of being ignored.

## Testing Plan

- Unit tests of the owned API under `cc/private/tests/`
- The acceptance tests below, on the hosts each one names

## Acceptance Tests

- C and C++ programs build for both MSVC triples from Linux, macOS and Windows hosts, and run on Windows
- The dynamic and the static C runtime can both be selected
- Without the license opt-ins, a `clang-cl` build fails with a message naming them, and other targets still build
- No GNU-style flag reaches `lld-link`
