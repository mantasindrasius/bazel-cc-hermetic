# Changeset: zig on Windows hosts

**Date**: 2026-12-27
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new launcher tool built from source, changes to how the hub wires zig, and CI on two Windows architectures

## Workflow

- [wf 1] ✅ 2026-12-27 `/plan-red` Plan — PRD, changeset, initial discovery · PRD + this file + discovery (1739b82)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
- [wf 2] ✅ 2026-12-27 `/plan-red` Red — acceptance and failing tests, committed · tests/zig_launcher_test.sh (launcher does not build) and the zig case of tests/windows_hosts_test.sh failing — commit 2
  - [x] Create failing acceptance tests
  - [x] Run acceptance tests (verify they fail)
  - [x] TDD Red — write failing unit/integration tests
- [wf 3] ⏳ 2026-12-27 `/green` Green — implement until every red test passes ·
  - [x] Milestone 1: the launcher builds, and its rewrites match the `sh` launchers'
  - [ ] Milestone 2: `examples/zig` passes on `windows-latest`
  - [ ] Milestone 3: `examples/zig` passes on `windows-11-arm`
  - [x] Acceptance: The launcher passes the subcommand first and forwards every other argument unchanged, including ones with spaces and quotes
  - [x] Acceptance: It drops `-pie`, `-Wl,-pie`, `-Wl,-S` and `-Wl,--strip-debug` on links, and normalizes `ar` flags, as the `sh` launchers do
  - [ ] Acceptance: `examples/zig` passes on both Windows runners
  - [x] Acceptance: No action of a Windows zig build runs a shell
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — supported hosts, families and acceptance criteria
  - [ ] `docs/architecture.md` — the sections named in Architecture Update
  - [ ] `README.md` — user-facing API and requirements

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-12-27-windows-n3-zig-initial-discovery.md).

## Prerequisites

### Open Deferred Answers

| Record | Verdict | Disposition | Outcome |
|---|---|---|---|
| `docs/deferred-answers/2026-11-28-zig-strip-debug-flag-drop.md` | ⚠ During | Awaiting review. The Windows launcher copies that decision (drop the flag); if the developer overrides it, both launchers change | ➖ Unchanged — the launcher drops the same flags; the record stays open |

## Affected Files and Docs

- `cc/private/launcher/launcher.zig` (new) — The launcher: subcommand, cache and library environment, and the flag rewrites the `sh` launchers do.
- `cc/private/zig_launcher.bzl` (new) — `zig_launcher`: compiles it with no shell involved.
- `cc/private/hub_repo.bzl`, `cc/extensions.bzl` — Use the launchers on Windows hosts and lift n2's rejection.
- `examples/zig` — Windows host variants; joins the Windows CI job.
- **Docs**: [toolchains.md](../features/toolchains.md), [architecture.md](../architecture.md), `README.md`

## Related Feature Documentation

- [Toolchains](../features/toolchains.md)
- [PRD](./PRD-2026-12-27-windows-n3-zig.md)

## Summary

The `zig` family works on Windows hosts. Where Linux and macOS use generated `sh` launchers, Windows uses a small native launcher that Bazel builds with the archive's own zig.

## Background

zig needs its subcommand (`cc`, `c++`, `ar`) as the first argument, cache directories in the environment, and some Bazel flags rewritten. `sh` launchers do that today, and Windows cannot run them.

## Stack Context

- **Stack:** `#windows` — Windows as a target and a host. Position **3 of 5**, node **n3**
- **PR:** #57 — https://github.com/mantasindrasius/bazel-cc-hermetic/pull/57
- **Kind:** Feature · **Workflow:** feature preset; pass 2 is stubs plus failing tests
- **Branch:** `pr-3-windows-zig` · **Base:** `pr-2-windows-hosts`
- **Successor branch:** `pr-4-windows-msvc`
- **Owned API surface:** the `zig_launcher` rule in `cc/private/zig_launcher.bzl`; `cc/private/launcher/launcher.zig`
- **Greenable independently?** no — needs n2 green first: a zig toolchain cannot be registered for a Windows host without it

### Green wave

- **Wave:** 3 of 4 · **Node:** n3
- **Concurrent with:** n4
- **Blocks:** nothing

    n1 → n2, n4      n2 → n3, n4      n4 → n5
    line: n1 · n2 · n3, n4 · n5      (· = wave boundary; bottom of the stack on the left)

### Trunk-merge safety

Safe alone: only zig on Windows hosts uses the new launcher.

## Inherited Dependencies — do not implement here

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| Windows keys in `HOSTS`, `host_executable()` | n2 | must be implemented by n2 first | uses them; does not add hosts |
| `artifact_name_patterns()` | n1 | must be implemented by n1 first | relies on it for `.exe` names |

**Greenable independently?** no — needs n2 green first: a zig toolchain cannot be registered for a Windows host without it.

## Scope

- The `zig` family accepts Windows hosts, x86_64 and arm64.
- Out of scope: zig on Linux and macOS keeps its `sh` launchers; No tag or attribute changes.

## Technical Changes

### State A (Current)

- `cc/private/archive_repo.bzl` writes one `sh` launcher per zig tool.
- A Windows zig archive is rejected at module resolution (n2).

### State B (Target)

- `cc/private/zig_launcher.bzl` builds `launcher.zig` with the archive's zig in a Bazel action, one executable per tool role.
- The hub's zig `cc_tool`s use those executables on Windows hosts.

### Delta (What's Changing)

#### `cc/private/launcher/launcher.zig` (new)
- The launcher: subcommand, cache and library environment, and the flag rewrites the `sh` launchers do.

#### `cc/private/zig_launcher.bzl` (new)
- `zig_launcher`: compiles it with no shell involved.

#### `cc/private/hub_repo.bzl`, `cc/extensions.bzl`
- Use the launchers on Windows hosts and lift n2's rejection.

#### `examples/zig`
- Windows host variants; joins the Windows CI job.

### Architecture Update

- **Doc:** `docs/architecture.md` — the generated repositories, hub, families and CI sections
- **Update:** describe State B above where it changes those sections

## Verification

**Method:** V1, fail→pass — unit tests for the owned API, plus programs built by the example and run on Windows
**Command:** `bazel test //cc/private/tests/... && tests/zig_launcher_test.sh`
**Before:** red: `zig_launcher` is a stub, so no launcher builds
**After:** both pass, and the zig example passes in the Windows jobs of `ci.yml`

The commands above run on Linux. Only CI can prove the Windows part: the jobs run on a ready PR, or on
a draft after a `#forcebuild` comment.

## Decisions & Trade-offs

- **A native launcher rather than a `.bat` file.** Batch files have a shorter command-line limit and re-parse quotes and `%`, which breaks real compile lines.
- **Built in a Bazel action, not while fetching**, so it runs on the exec platform and works with remote execution.
- **Linux and macOS keep `sh` launchers** in this change, so their behaviour cannot regress. Moving them over later would leave one implementation.

- **One zig cache per copy of zig, as in the `sh` launchers**: zig processes of different copies deadlock on a shared cache.
- **The example also builds Windows programs with zig**, so its host tests have a toolchain on a Windows machine and run there instead of being skipped.

## Testing Plan

- Unit tests of the owned API under `cc/private/tests/`
- The acceptance tests below, on the hosts each one names

## Acceptance Tests

- The launcher passes the subcommand first and forwards every other argument unchanged, including ones with spaces and quotes
- It drops `-pie`, `-Wl,-pie`, `-Wl,-S` and `-Wl,--strip-debug` on links, and normalizes `ar` flags, as the `sh` launchers do
- `examples/zig` passes on both Windows runners
- No action of a Windows zig build runs a shell
