# Changeset: clang with a static C++ runtime: a linux x86_64 target linking `-static-libstdc++` against the crosstool-NG gcc 14 runtime

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a clang target whose C++ runtime comes from a second archive (gcc 14 install), toolchain selection between two clang toolchains on one platform, possibly a `cc/` rendering fix

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — `tests/run_examples.sh clang` green on main before the red edits
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · static target + 2 failing tests (commit 2)
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 2/2 green @ HEAD of pr-13-bzlmod
  - [x] Milestone 1: the gcc 14 archive and the `linux_x86_64_static` target resolve
  - [x] Milestone 2: `hello_static` links statically against libstdc++; tests green; todo record deleted
  - [x] Acceptance: `//:static_cxx_runtime_test`
  - [x] Acceptance: `//:hello_static_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [x] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — clang with a static C++ runtime from a gcc install
  - [ ] `docs/changesets/2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n13-clang-static-cxx-runtime-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **13 of 13** · #pending
**Branch**: `pr-13-bzlmod` · **Base**: `main` (repointed after #21 squash-merged; the orchestrator's cascade restacked this branch — recorded 2026-11-28 during green)
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: It proves the clang family's `static_cxx_flags` rendering; it needs a sysroot with `libstdc++.a`, which only becomes nameable with n11.

### Owned API surface

- `examples/clang`: a `gcc14_x86_64` archive (the **same** URL and sha256 as `examples/gcc` — tttapa/toolchains 1.4.0 `x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz`, no new upstream dependency), a target `linux_x86_64_static` (clang, `static_cxx_runtime = True`), a local `constraint_setting` to select it, `//:hello_static` and `//:static_cxx_runtime_test`
- any `cc/` fix the rendering needs (green's choice, no host fallback)

### Green wave

**Wave:** 2 of 2 (tail nodes; n1–n10 delivered)
**Node:** n13 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — alone in its wave
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4, n10      n3 → n5, n7, n9      n4 → n6, n8      n5 → n7      n11 → n13      (n12: none)

### Greenable independently?

**no — blocked by n11** (`pr-11-bzlmod`): the gcc 14 runtime's directories are named with `sysroot_include_dirs` / `sysroot_lib_dirs`, unless green proves `--gcc-install-dir` alone suffices.

### Trunk-merge safety

**When this PR merges alone:** The existing `linux_x86_64` target and its tests are unchanged; the new target is selected only through its own platform.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `sysroot_include_dirs`, `sysroot_lib_dirs`, empty-dir survival | n11 | stubs (red) or finished — green waits for n11's green | uses them for the gcc 14 tree |
| `static_cxx_runtime`, clang `static_cxx_flags` | n2/n3 (merged) | finished | tests them |

**Greenable independently?** **no — blocked by n11** (`pr-11-bzlmod`): the gcc 14 runtime's directories are named with `sysroot_include_dirs` / `sysroot_lib_dirs`, unless green proves `--gcc-install-dir` alone suffices.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/clang/MODULE.bazel` | `gcc14_sysroot` archive (whole toolchain tree), `linux_x86_64_static` target with `sysroot_dir`, `gcc_install_dir`, `sysroot_include_dirs` |
| `examples/clang/BUILD.bazel` | constraint, platform, `hello_static`, `static_cxx_runtime_test` (red commit) |
| `cc/extensions.bzl` | `sysroot_dir` and `gcc_install_dir` target attributes, validated (`gcc_install_dir` needs a sysroot and a family that knows the flag) |
| `cc/private/families.bzl` | clang family declares `gcc_install_dir = True` |
| `cc/private/hub_repo.bzl` | renders `--sysroot` into a sysroot-archive subdirectory and `--gcc-install-dir` as a `cc_args` with the install directory as data |
| `tests/fixtures/gcc_install_dir_without_sysroot`, `tests/fixtures/gcc_install_dir_not_clang` | the new validations, as error fixtures |
| `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md` | deleted (closed) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md](./PRD-2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md)
- Deferred answer: `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` (decision a: one boolean)

## Summary

Prove the clang family's static C++ runtime: a clang target in `examples/clang` links `-static-libstdc++` against the gcc 14 runtime of the crosstool-NG archive `examples/gcc` already pins, and the binary runs with no `libstdc++.so` in its dynamic section.

## Background

The developer answered the `#bzlmod` open-records gate on 2026-11-28: continue all three open todo records ("let's fix those issues even if something is being retired"). This node closes `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md`: the Debian sysroot has no `libstdc++.a`, so `static_cxx_runtime = True` was never exercised for clang.

## Scope

In: `examples/clang` static target and test, the gcc 14 archive reused, any rendering fix. Out: libc++ static builds, a `{sysroot}` placeholder API, other families.

## Technical Changes

### State A (Current)

- `examples/clang` sets `static_cxx_runtime = False`; the clang `static_cxx_flags = ["-static-libstdc++"]` rendering (`hub_repo.bzl` `_static_cxx_args_lines`) is untested.
- The gcc 14 archive (glibc sysroot + `libstdc++.a`) is pinned only in `examples/gcc`.

### State B (Target)

- `//:hello_static` (clang, `linux_x86_64_static`) links `-static-libstdc++` against the gcc 14 runtime; it runs and prints its greeting.
- `//:static_cxx_runtime_test` (`tests/checks/no_dynamic_cxx_runtime.sh`) passes: no `libstdc++.so` NEEDED.

### Delta (What's Changing)

#### `examples/clang`
- Archive, target, constraint, platform, binary, test.

#### `cc/private/*`
- Only if needed.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh clang`**Before:** (commit 2, red) `tests/run_examples.sh clang` → exit 1. Toolchain resolution selects `@cc_toolchains//:linux_x86_64_static_linux_x86_64` for `//:linux_x86_64_static`, and the compile fails: `src/main.cc:1:10: fatal error: 'iostream' file not found` — the libstdc++ headers (`x86_64-bionic-linux-gnu/include/c++/14.4.0`) and gcc's runtime objects (`lib/gcc/x86_64-bionic-linux-gnu/14.4.0`) sit next to the sysroot, outside it. The dynamic tests (`//:hello_test`, `//:sysroot_glibc_version_test`, `//:no_host_paths_test`, `//:linux_x86_64_elf_test`) still pass.

Layout facts for green (the archive as `examples/gcc` extracts it, `x-tools/x86_64-bionic-linux-gnu/`): `x86_64-bionic-linux-gnu/sysroot/lib/libstdc++.a` (in the sysroot), `x86_64-bionic-linux-gnu/include/c++/14.4.0/` (headers), `lib/gcc/x86_64-bionic-linux-gnu/14.4.0/` (crtbegin.o, libgcc.a). The red declares `gcc14_sysroot` with the sysroot strip prefix; green may change the archive declaration(s) — same URL and sha256 only.
**After:** `//:static_cxx_runtime_test` and every existing clang test pass.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh clang`; if `cc/` changes, every example at wrap.

## Acceptance Tests

- **sh_test**: `//:static_cxx_runtime_test` — `hello_static` names no `libstdc++.so` in its dynamic section
- **cc_test**: `//:hello_static_test` — the static clang build runs (C++ strings and iostream)

## Technical Debt & Production Readiness

- None planned.

## Decisions & Trade-offs

- **Reuse the gcc 14 archive** pinned by `examples/gcc` (same URL + sha256): no new upstream dependency; it carries a glibc sysroot and `libstdc++.a`.
- **Route is green's choice** — `--gcc-install-dir` and/or n11's sysroot-relative dirs — with no host fallback (`AGENTS.md`).
- **A local constraint selects the toolchain**, as `examples/cross_host` does, since two clang toolchains match linux x86_64.

### Green route (decided 2026-11-28, `#yolo`)

`--gcc-install-dir` carries it; a no-`cc/`-change route does not exist:

- clang passes `crtbeginS.o`/`crtendS.o` as bare names and lld does not search `-L` for them (verified empirically), so the gcc install must be resolvable by the driver — `--gcc-install-dir` is the supported mechanism.
- The install (`lib/gcc/<triple>/<version>`) and the libstdc++ headers (`<triple>/include/c++/14.4.0`) sit next to the glibc sysroot inside the archive, so `sysroot_include_dirs`/`sysroot_lib_dirs` alone (relative to the sysroot archive) cannot name them — until the sysroot archive is declared as the whole toolchain tree and `--sysroot` points at the sysroot subdirectory.
- Hence two target attributes, both relative to the sysroot archive root: `sysroot_dir` (what `--sysroot` points at) and `gcc_install_dir` (clang family only). The libstdc++ headers still go through `sysroot_include_dirs`, which also puts them into the compile action's inputs — the include paths clang derives from the install dir climb out of the install subdirectory.

The target keeps `triple = "x86_64-linux-gnu"`; `--gcc-install-dir` needs no triple matching.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)

### Change Validation (/validate-changes)

**Last Synced with Code**: 2026-11-29 (via /validate-changes in /pr-wrap)

**Verdict:** ✅ Implementation matches plan — `/pr-stack-rebase` ran (rebased onto
origin/main `846de3b`, leak check passed: `origin/main..HEAD` is this PR's 5 commits only;
pushed `--force-with-lease`), every changeset item implemented, owned surface complete,
inherited symbols untouched, diff limited to this PR's files, no unplanned deletions (the
one deletion is the changeset-named closed todo record).

**Verification (wrap step 2):** buildifier not installed (not installed); `bazel --nohome_rc
build //...` ✅; `bazel --nohome_rc test //...` ✅ (11 tests); `BAZEL_STARTUP_OPTS=--nohome_rc
tests/extension_errors_test.sh` ✅ (5 fixtures, including the two new `gcc_install_dir_*`);
`tests/run_examples.sh` over all 14 examples ✅ one at a time, `bazel --nohome_rc clean
--expunge` in each after it passed. Spot check: `//:hello_static` names no `libstdc++.so`
in its dynamic section (only libm/libgcc_s/libc/ld-linux) and its strings name no host path.
