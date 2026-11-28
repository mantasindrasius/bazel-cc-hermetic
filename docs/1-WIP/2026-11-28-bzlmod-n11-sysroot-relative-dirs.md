# Changeset: Sysroot-relative include and library directories, and empty directories kept in archive filesets

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — two `cc/private` files and the `cc.target` schema, one example; new attributes, no change to existing semantics

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — base `pr-10-bzlmod` (#12) CI green
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · stub + 3 failing acceptance tests (commit 2)
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 3/3 green @ 6e65f5c
  - [x] Milestone 1: `sysroot_include_dirs` / `sysroot_lib_dirs` in the extension and the hub (commit 6e65f5c)
  - [x] Milestone 2: empty directories kept in archive repos (commit 6e65f5c)
  - [x] Milestone 3: `examples/wasi` green sandboxed; todo record deleted (commit 6e65f5c)
  - [x] Acceptance: `examples/wasi` on `sysroot_include_dirs` — all 4 tests pass in `test //...` and `test -c opt //...`
  - [x] Acceptance: `//:sysroot_empty_anchor_test` — passes sandboxed
  - [x] Acceptance: extension error: sysroot dirs without a sysroot — `tests/extension_errors_test.sh`: all 3 fixtures ok
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — the two attributes and the empty-directory rule
  - [ ] `docs/architecture.md` — archive fileset and sysroot-relative dirs
  - [ ] `docs/changesets/2026-11-28-bzlmod-n11-sysroot-relative-dirs.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n11-sysroot-relative-dirs-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **11 of 13** · #pending
**Branch**: `pr-11-bzlmod` · **Base**: `main` (n1–n10 merged; #11 and #12 landed 2026-11-28)
**Successor**: `pr-12-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: It changes the shared `cc/` API surface (new target attributes, the archive fileset); every other tail node is an example or CI change, so it leads.

### Owned API surface

- `cc.target` attributes `sysroot_include_dirs` and `sysroot_lib_dirs` (`cc/extensions.bzl`), rendered by `cc/private/hub_repo.bzl` against the target's **sysroot** archive (the `_sysroot_repo_label` variant for the host)
- empty directories survive in the archive repo's `:root` fileset (`cc/private/archive_repo.bzl` — a placeholder file per empty directory, or an equivalent the green stage picks)
- `examples/wasi`: the libc++ headers come from the separate `wasi_sysroot` archive; `//:sysroot_empty_anchor_test`

### Green wave

**Wave:** 1 of 2 (tail nodes; n1–n10 delivered)
**Node:** n11 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n12
**Blocks:** n13 (it may use `sysroot_lib_dirs` / `sysroot_include_dirs` for the gcc14 sysroot)

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4, n10      n3 → n5, n7, n9      n4 → n6, n8      n5 → n7      n11 → n13      (n12: none)

### Greenable independently?

**yes** — it needs only `cc/` code that is on `main` (n2, n3, n5 merged). Wave 1.

### Trunk-merge safety

**When this PR merges alone:** Existing `include_dirs`/`lib_dirs` keep their compiler-archive meaning, so no example changes behaviour; the new attributes default to empty. Placeholder files add files to `:root` only where a directory was empty.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc.target`, hub rendering, `_dir_args_lines` | n2/n3 (merged) | finished | adds two attributes next to `include_dirs`/`lib_dirs` |
| `examples/wasi` | n5 (merged) | finished | switches its include source |

**Greenable independently?** **yes** — it needs only `cc/` code that is on `main` (n2, n3, n5 merged). Wave 1.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/extensions.bzl` | `sysroot_include_dirs`, `sysroot_lib_dirs` on `cc.target`; error when set without `sysroot` |
| `cc/private/hub_repo.bzl` | render the new dirs against the sysroot archive |
| `cc/private/archive_repo.bzl` | keep empty directories |
| `examples/wasi/{MODULE,BUILD}.bazel` | headers from `wasi_sysroot`; anchor test |
| `tests/extension_errors_test.sh` | sysroot dirs without a sysroot fail clearly |
| `docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md` | deleted (closed) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n11-sysroot-relative-dirs.md](./PRD-2026-11-28-bzlmod-n11-sysroot-relative-dirs.md)
- Feature doc: [Toolchains](../features/toolchains.md)

## Summary

A target can name include and library directories inside its **sysroot** archive (`sysroot_include_dirs`, `sysroot_lib_dirs`), and archive repositories keep empty directories, so clang's `<sysroot>/include/c++/v1` anchor survives in sandboxed actions. `examples/wasi` then takes its libc++ headers from the separate wasi-sysroot it declares.

## Background

The developer answered the `#bzlmod` open-records gate on 2026-11-28: continue all three open todo records ("let's fix those issues even if something is being retired"). This node closes `docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md`: `include_dirs`/`lib_dirs` resolve only against the compiler archive, and the archive's `glob(["**"])` drops empty directories, so the wasi-sysroot's empty `include/c++/v1` vanishes in the sandbox.

## Scope

In: two new `cc.target` attributes, empty-directory survival in archive repos, `examples/wasi`, an extension-error case. Out: changing `include_dirs`/`lib_dirs` semantics; a `{sysroot}` placeholder in copts/linkopts.

## Technical Changes

### State A (Current)

- `_dir_args_lines(tname, hostsuffix, repo, t)` makes `subdirectory(parent = "@<compiler repo>//:root")` for every `include_dirs`/`lib_dirs` entry (`cc/private/hub_repo.bzl:256`).
- The archive BUILD's `directory(name = "root", srcs = glob(["**"]))` lists files only; empty directories do not exist in sandboxes.
- `examples/wasi` names `share/wasi-sysroot/include/wasm32-wasip1/noeh/c++/v1` inside the **compiler** archive.

### State B (Target)

- `sysroot_include_dirs`/`sysroot_lib_dirs` render `-isystem`/`-L` args whose `subdirectory` parent is `@<sysroot repo for host>//:root`.
- Every empty directory of an archive is kept (it holds a generated placeholder file), so `<sysroot>/include/c++/v1` exists in the sandbox.
- `examples/wasi` sets `sysroot_include_dirs = ["include/wasm32-wasip1/noeh/c++/v1"]` and no compiler-archive `include_dirs`; all its tests pass sandboxed.

### Delta (What's Changing)

#### `cc/extensions.bzl`
- Two attributes; `fail` when set on a target with no `sysroot`.

#### `cc/private/hub_repo.bzl`
- Render the new dirs with the sysroot repo as parent.

#### `cc/private/archive_repo.bzl`
- Find empty directories at fetch time and write a placeholder into each.

#### `examples/wasi`
- Headers from `wasi_sysroot`; `//:sysroot_empty_anchor_test`.

## Verification

**Method:** V1-fail→pass — acceptance tests in `examples/wasi` and `tests/extension_errors_test.sh`
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh wasi`; `tests/extension_errors_test.sh`
**Before:** (commit 2, red)
- `tests/extension_errors_test.sh` → `FAIL sysroot_dirs_without_sysroot` — the stub's `sysroot_include_dirs and sysroot_lib_dirs are not implemented yet` instead of the expected `sets sysroot_include_dirs but declares no sysroot`.
- `tests/run_examples.sh wasi` → exit 1: `Error in fail: cc: target 'wasm32_wasip1': sysroot_include_dirs and sysroot_lib_dirs are not implemented yet`.
- `//:sysroot_empty_anchor_test` probed alone with the old `include_dirs` (stub bypassed): `FAIL: …/cc_archive_wasi_sysroot_any/include/c++/v1 (empty in the release) is missing from the runfiles` — the empty-directory gap, not a test fault.
**After:** both pass.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh wasi` and `tests/extension_errors_test.sh`; the change touches shared `cc/` rules, so wrap runs `tests/run_examples.sh` for every example.

## Acceptance Tests

- **extension**: `examples/wasi` loads with `sysroot_include_dirs` and every existing wasm test passes sandboxed (`//:hello_wasm_test` and the rest)
- **sh_test**: `//:sysroot_empty_anchor_test` — `include/c++/v1` of the `wasi_sysroot` archive exists in the test's runfiles
- **extension error**: `sysroot_include_dirs` on a target with no `sysroot` fails with a message naming the target (`tests/extension_errors_test.sh`)

## Technical Debt & Production Readiness

- None planned; the todo record this node closes is deleted at green.

## Decisions & Trade-offs

- **New attributes, not a meaning change** (developer gate answer, orchestrator's API pick): `include_dirs` keeps resolving against the compiler archive, so no consumer changes behaviour.
- **Placeholder files** are the default way to keep empty directories; green may pick an equivalent if it proves the anchor in the sandbox.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
