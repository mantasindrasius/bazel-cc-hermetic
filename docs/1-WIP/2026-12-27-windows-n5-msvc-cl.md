# Changeset: Microsoft's compiler (cl.exe)

**Date**: 2026-12-27
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 5 — a licensed multi-package compiler download, header tracking without `.d` files, and tests that only run on Windows

## Workflow

- [wf 1] ✅ 2026-12-27 `/plan-red` Plan — PRD, changeset, initial discovery · PRD + this file + discovery (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
- [wf 2] ✅ 2026-12-27 `/plan-red` Red — acceptance and failing tests, committed · 3 unit tests, 2 error fixtures and 3 cases of tests/msvc_compiler_test.sh failing — commit 2
  - [x] Resolve the package names, versions and sha256 values from Microsoft's package list (in CI)
  - [x] Record the developer's answer on the compiler's license for this repo's CI
  - [x] Create failing acceptance tests
  - [x] Run acceptance tests (verify they fail)
  - [x] TDD Red — write failing unit/integration tests
- [wf 3] ⬜ `/green` Green — implement until every red test passes ·
  - [ ] Milestone 1: the pinned compiler repository, with the license opt-in
  - [ ] Milestone 2: C and C++ programs build and run on `windows-latest`
  - [ ] Milestone 3: header dependencies are tracked
  - [ ] Milestone 4: the same on `windows-11-arm`
  - [ ] Acceptance: C and C++ programs build with `cl.exe` for x86_64 on `windows-latest` and for arm64 on `windows-11-arm`, and run there
  - [ ] Acceptance: The programs report `_MSC_VER` without `__clang__`, so a clang build cannot pass as this one
  - [ ] Acceptance: Builds pass although Visual Studio on the runner is hidden from the toolchain, and no action reads its files
  - [ ] Acceptance: Without the license opt-in the build fails and names the variable to set; other targets still build
  - [ ] Acceptance: Editing an included header rebuilds its users
  - [ ] Acceptance: On a Linux or macOS host an `msvc` target is reported as having no toolchain, never built with another compiler
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts, families and acceptance criteria
  - [ ] `docs/architecture.md` — the sections named in Architecture Update
  - [ ] `README.md` — user-facing API and requirements

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-12-27-windows-n5-msvc-cl-initial-discovery.md).

## Affected Files and Docs

- `cc/private/msvc_compiler.bzl` (new) — the repository rule that downloads the pinned compiler packages after the opt-in.
- `cc/private/families.bzl` — the `msvc` family.
- `cc/extensions.bzl` — how a module declares the compiler packages.
- `examples/windows_msvc_cl/` (new) — C and C++ programs for x86_64 and arm64.
- `.github/workflows/ci.yml` — the example on both Windows runners.
- **Docs**: [toolchains.md](../features/toolchains.md), [architecture.md](../architecture.md), `README.md`

## Related Feature Documentation

- [Toolchains](../features/toolchains.md)
- [PRD](./PRD-2026-12-27-windows-n5-msvc-cl.md)

## Summary

A new `msvc` family builds with Microsoft's own compiler (`cl.exe`, `link.exe`, `lib.exe`) on Windows hosts. The compiler is a pinned download, never an installed Visual Studio.

## Background

The developer asked on 2026-12-27 for the native Windows compiler in addition to clang for the MSVC ABI (n4). Some code compiles only with `cl.exe`, and some teams must ship with Microsoft's compiler.

## Stack Context

- **Stack:** `#windows` — Windows as a target and a host. Position **5 of 5**, node **n5**
- **PR:** #59 — https://github.com/mantasindrasius/bazel-cc-hermetic/pull/59
- **Kind:** Feature · **Workflow:** feature preset; the Red row is a separate, later commit
- **Branch:** `pr-5-windows-msvc-cl` · **Base:** `pr-4-windows-msvc`
- **Successor branch:** none — top of stack
- **Owned API surface:** the `msvc` entry in `FAMILIES`; `cc/private/msvc_compiler.bzl` and the tag that declares it; `examples/windows_msvc_cl`
- **Greenable independently?** no — needs n4 (CL-dialect arguments, Microsoft's runtime and SDK) green first

### Green wave

- **Wave:** 4 of 4 · **Node:** n5
- **Concurrent with:** none
- **Blocks:** nothing

    n1 → n2, n4      n2 → n3, n4      n4 → n5
    line: n1 · n2 · n3, n4 · n5      (· = wave boundary; bottom of the stack on the left)

### Trunk-merge safety

Safe alone: the family is opt-in, and nothing is downloaded from Microsoft unless a module declares the compiler and sets the opt-in.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `msvc_toolchain_lines()` | n4 | must be implemented by n4 first | reuses it; adds only what differs between `clang-cl` and `cl.exe` |
| `@msvc_runtime`, `@windows_sdk` wiring | n4 | must be implemented by n4 first | uses the same headers and libraries |
| Windows keys in `HOSTS`, `host_executable()` | n2 | must be implemented by n2 first | uses them |
| `artifact_name_patterns()` | n1 | implemented | relies on it |

## Scope

- An `msvc` family whose tools are `cl.exe`, `link.exe` and `lib.exe`, for `x86_64-pc-windows-msvc` and `aarch64-pc-windows-msvc` triples.
- A pinned download of Microsoft's compiler packages, gated by a license opt-in like n4's.
- Out of scope: Linux and macOS hosts: `cl.exe` is a Windows program. Those hosts keep `clang-cl` (n4). No detection or use of an installed Visual Studio: that would be a host compiler. The `zig`, `clang`, `gcc` and `clang-cl` families are unchanged.

## Technical Changes

### State A (Current)

- After n4, the MSVC ABI is built by clang. No family runs Microsoft's compiler.

### State B (Target)

- A repository rule downloads the pinned compiler packages into one repository, after the user opts in.
- The `msvc` family runs `cl.exe`, `link.exe` and `lib.exe` from it, with n4's CL-dialect arguments, runtime and SDK, on Windows hosts only.

### Architecture Update

- **Doc:** `docs/architecture.md` — the generated repositories, families and CI sections
- **Update:** describe State B above where it changes those sections

## Verification

**Method:** V1, fail→pass — unit tests for the owned API, plus programs built and run on Windows
**Command:** `bazel test //cc/private/tests/...`; on Windows also `tests/run_examples.sh windows_msvc_cl`
**Before:** recorded by the Red row
**After:** both pass, and the example's jobs pass on `windows-latest` and `windows-11-arm`

`cl.exe` runs only on Windows, so only CI can prove the example: on a ready PR, or on a draft after a
`#forcebuild` comment.

## Decisions & Trade-offs

- **A pinned download, not an installed Visual Studio.** The repo forbids host compilers. An installed one also differs per machine.
- **A separate family from `clang-cl`.** They share a flag dialect but not a compiler, a linker or hosts, and a build must never swap one for the other.
- **The developer accepted the Visual Studio license for the compiler packages in this repo's CI** (2026-12-27), separately from the runtime and SDK. The opt-in is set only in the CI steps that need it, never in a committed `.bazelrc`, so every user still opts in themselves.
- **Packages, resolved in CI from the package list `windows_support` pins:** one compiler and one English message package for each pair of host and target CPU, all of toolset 14.50.35717, the pinned runtime's. A native arm64 compiler exists, so nothing runs under emulation.
- **Measured with the real compiler on both Windows runners:** it runs without an installed Visual Studio. `/Brepro` alone turns `__DATE__` into `1` and ignores `/D__DATE__=…`; with `/d1nodatetime` the redaction works. The flag is undocumented, which is acceptable because the compiler's version is pinned. Linked files are then identical in two directories. Object files still name their own absolute path.
- **`vctip.exe` is deleted from the download.** `cl.exe` starts it in the background; it is Microsoft's telemetry program. Compiling works without it.
- **No `cc.archive`.** Microsoft splits the compiler into packages that only fit together in one version, so the module pins them itself and `cc.compiler(family = "msvc")` names no archive.
- **Compiler and runtime versions must match.** Microsoft's C++ library may reject an older `cl.exe`, so both come from the same release.
- **Header tracking** uses Bazel's `parse_showincludes` feature, which reads the headers from `/showIncludes` instead of a `.d` file.

## Testing Plan

- Unit tests of the owned API under `cc/private/tests/`
- The acceptance tests below, on the hosts each one names

## Acceptance Tests

- C and C++ programs build with `cl.exe` for x86_64 on `windows-latest` and for arm64 on `windows-11-arm`, and run there
- The programs report `_MSC_VER` without `__clang__`, so a clang build cannot pass as this one
- Builds pass although Visual Studio on the runner is hidden from the toolchain, and no action reads its files
- Without the license opt-in the build fails and names the variable to set; other targets still build
- Editing an included header rebuilds its users
- On a Linux or macOS host an `msvc` target is reported as having no toolchain, never built with another compiler
