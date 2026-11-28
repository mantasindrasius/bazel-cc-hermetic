# Changeset: Conformance example — multi-target, multi-compiler, flag propagation and order, includes; zig keeps the symbol table in fastbuild

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Bug Fix
**Behaviour**: changes
**Complexity**: 4 — one example workspace with two compilers and three targets across 14 tests, and a fix in the zig family's link handling (row-4: more than one toolchain or platform)

## Workflow

- [wf 1] ✅ 2026-11-28 `/add-to-pr-stack` Plan — changeset (PRD only when user-visible), initial discovery · this file — `0128fc7` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation — none: the user-visible delta (symbol table kept) goes to the feature doc at wrap
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; suite probed against `origin/main`
- [wf 2] ✅ 2026-11-28 `/add-to-pr-stack` Red — reproduction test, committed · `//:keeps_symbol_table_test` red for the defect (`no symbol table (stripped?)`), 13 characterization tests green against `main` — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — fix until the reproduction passes · 14/14 green, see Result
  - Result (2026-11-28): the defect is zig's driver, not the link args: with `-Wl,-S` (Bazel's
    fastbuild strip-debug flag under the default `--strip=sometimes`) zig's cc driver emits lld's
    strip-all `-s` — the same for `-Wl,--strip-debug` — so the whole symbol table disappears; driven
    directly, zig's own `ld.lld` handles `-S`/`--strip-debug` correctly (debug sections gone,
    `.symtab` kept). zig offers no strip-debug-only path through the driver (`zig objcopy
    --strip-debug` is unimplemented for ELF, and no spelling reaches lld undisguised), so the fix
    drops the strip-debug flag in the zig family's cxx launcher preamble (same normalization the
    family already does for `-pie`): `cc/private/families.bzl`, the `cxx` preamble of
    `FAMILIES["zig"]`. The binary keeps `.symtab` and its debug sections — see Decisions.
    Verified: post-rebase red re-confirmed (fastbuild 13/14, `//:keeps_symbol_table_test` FAILED
    with `no symbol table (stripped?)`; `-c opt` and `-c dbg` 14/14) → after the fix,
    `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh conformance` exits 0 in all five
    `run_examples.modes` (fastbuild 14/14, opt 14/14, dbg 14/14, `--force_pic` build, command-line
    flags 2/2), `tests/run_examples.sh zig` and `... clang` still pass, root
    `bazel --nohome_rc build //...` passes. Clang and gcc families untouched.
  - [x] Milestone 1: fix the zig family so `-Wl,-S` keeps the symbol table — dropped in the cxx launcher preamble, `cc/private/families.bzl`
  - [x] Milestone 2: `tests/run_examples.sh conformance` green in every mode; `zig` and `clang` examples still green
  - [x] Acceptance: `//:keeps_symbol_table_test` (reproduction) — passes in fastbuild (and in opt/dbg, where it already did)
  - [x] Acceptance: the 13 characterization tests stay green in every mode
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — a conformance section: which aspects are guaranteed and where they are tested
  - [ ] `docs/changesets/2026-11-28-bzlmod-n9-conformance-example.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n9-conformance-example-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **9 of 10** · [#11](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/11)
**Branch**: `pr-9-bzlmod` · **Base**: `main` (restacked by GitHub after n1–n8 merged; the changeset originally named `pr-8-bzlmod`)
**Successor**: n10 — [#12](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/12), based on this branch
**Kind**: bug fix · behaviour-changes — the `Type` from the header
**Workflow**: preset `bugfix` · planned by `/add-to-pr-stack` (in the `/yolo-pr-stack #glm` run) · pass-2 = the reproduction test, red for the defect, with the characterization tests — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A conformance suite over the API every node built, plus the one defect it found. Tests that already pass are characterization; the one red test is a reproduction, so the node is a bug fix.

### Owned API surface

- `examples/conformance/` — zig (linux x86_64, linux aarch64) and Chromium clang (wasm32) in one module; 14 tests, one aspect each; `run_examples.modes` with fastbuild, opt, dbg, `--force_pic` and a command-line-flags mode
- the fix in the zig family (`cc/private`, merged n2 code now in `main`): a fastbuild link under Bazel's default `--strip=sometimes` keeps the symbol table

### Green wave

**Wave:** 4 of 5
**Node:** n9 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n5, n6, n8
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7, n9      n4 → n6, n8      n5 → n7

### Greenable independently?

**no — blocked by n2 and n3** (both merged, as #3 and #5): the suite uses the zig and clang families. Both are in `main`, so in practice it can start as soon as it is planned.

### Trunk-merge safety

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; the zig fix keeps `examples/zig` green (its tests do not depend on stripping). Linux CI gets the check `example (conformance)`; macOS CI runs it too unless n7 excludes it (zig and clang have macOS archives only after n7 — so this node adds `conformance` to the macOS exclusion list; n7's follow-up can enable it).

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| zig family, extension core, `platform_binary` | n2 (#3, merged) | finished | uses them; fixes the zig strip handling |
| clang family | n3 (#5, merged) | finished | uses it as the second compiler |

**Greenable independently?** **no — blocked by n2 and n3** (both merged, as #3 and #5): the suite uses the zig and clang families. Both are in `main`, so in practice it can start as soon as it is planned.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/conformance/**` | new |
| `cc/private/*` (zig family) | keep `.symtab` when Bazel asks for `-Wl,-S` (strip debug info only) |
| `.github/workflows/ci-macos.yml` | exclude `conformance` (Linux-only archives in this node) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- Feature doc: [Toolchains](../features/toolchains.md)

## Summary

Add `examples/conformance`, one test per aspect of the toolchain API (multi-target, a second compiler, per-target copts/cxxopts/linkopts/include_dirs, rule copts/defines/local_defines/strip_include_prefix, flag order, command-line flags, compilation modes, exec-configuration tools, `select()` on the target platform), and fix the defect it found: a zig-built binary loses its symbol table in fastbuild.

## Background

The developer asked to enrich the examples for multi-target setups, compiler flag propagation, copts, includes and similar, so that every aspect is in the picture and tested (2026-11-28, `/add-to-pr-stack`). A probe of the suite against `main` (n1–n4 merged) found 13 of 14 tests already green and one defect.

## Scope

In: `examples/conformance`, the zig strip fix, the macOS CI exclusion. Out: running the suite with every family (zig and clang cover the shared code paths; gcc-specific paths are in `examples/gcc`), Windows, shared libraries.

## Technical Changes

### State A (Current)

- Flags, includes, multi-target and multi-compiler behaviour are exercised only incidentally by the per-family examples.
- **Defect**: in fastbuild, Bazel's default `--strip=sometimes` adds `-Wl,-S` (strip debug information only); with the zig family the linked binary has no `.symtab` at all (`tests/elf_symbols.sh`: `no symbol table (stripped?)`). gcc keeps it (n6's ESP32 ELF has one).

### State B (Target)

- `examples/conformance` pins each aspect with its own test.
- A zig fastbuild binary keeps its symbol table; only debug information is stripped.

### Delta (What's Changing)

#### `examples/conformance`
- **Tests**: see Acceptance Tests.

#### zig family (`cc/private`)
- **Fix**: `-Wl,-S` keeps the symbol table (zig treats it as strip-all today).

#### `.github/workflows/ci-macos.yml`
- `conformance` added to the exclusion list.

## Verification

**Method:** V1 — one reproduction (fail→pass) and 13 characterization tests (green before, green after)
**Command:** `tests/run_examples.sh conformance` (modes: fastbuild, `-c opt`, `-c dbg`, `--force_pic` build, command-line flags)
**Before:** probe against `origin/main` (n1–n4 merged), 2026-11-28: fastbuild 13/14 — `//:keeps_symbol_table_test` FAILED (`no symbol table (stripped?): …/linkopt_main`); `-c opt` 14/14; `-c dbg` 14/14; `--force_pic` build OK; command-line flags mode 2/2.
**After:** every mode green, `//:keeps_symbol_table_test` included.

The 13 characterization tests would fail if a target's flags leaked into another target, `cxxopts` reached C, rule flags came before toolchain or target flags, command-line flags reached the wrong language, an exec tool or `select()` were built for the wrong platform, or the second compiler were not used.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh conformance`.

## Acceptance Tests

- **reproduction**: a zig fastbuild binary keeps `main` in `.symtab` (`//:keeps_symbol_table_test`)
- **characterization**: per-target `copts`, `cxxopts` (`-std=c++20`), `include_dirs` reach C++; no other target's flags (`//:target_flags_cxx_test`)
- **characterization**: per-target `copts` and `include_dirs` reach C, `cxxopts` do not (`//:target_flags_c_test`)
- **characterization**: per-target `linkopts` reach the link (`-Wl,-u` pulls an unreferenced archive member in) (`//:target_linkopts_test`)
- **characterization**: a second target of the same compiler gets only its own flags; ELF aarch64 (`//:aarch64_target_test`)
- **characterization**: a second compiler (clang 24) builds the wasm32 target with its own flags (`//:second_compiler_test`)
- **characterization**: `cc_library` `copts` private, `defines` propagate, `local_defines` do not, `strip_include_prefix` works (`//:rule_flags_test`)
- **characterization**: order toolchain < target < rule: rule `-UNDEBUG` beats opt's `-DNDEBUG`, rule `CONF_ORDER=2` beats the target's 1 (`//:flag_order_test`)
- **characterization**: `--copt`/`--cxxopt`/`--conlyopt` reach the right languages (`//:cmdline_flags_cxx_test`, `//:cmdline_flags_c_test`)
- **characterization**: `NDEBUG` exactly in opt, across fastbuild/dbg/opt (`//:compilation_mode_test`)
- **characterization**: a `cc_binary` built in the exec configuration runs in a genrule (`//:exec_tool_test`)
- **characterization**: `select()` on `@platforms//cpu` picks per platform, host and through `platform_binary` (`//:arch_host_test`, `//:arch_select_test`)

## Technical Debt & Production Readiness

- The suite runs zig and clang; gcc-family flag paths are covered by `examples/gcc` only.
- macOS CI excludes the example until macOS archives are added to it (n7 pattern).

## Decisions & Trade-offs

- **Aspects chosen by the planner** (the developer asked for "all the possible aspects"): the 13 listed under Acceptance Tests; each is one test with a compile-time or byte-level assertion.
- **Kind: Bug Fix** — 13 of 14 tests already pass (characterization); the red one reproduces a defect, so the bugfix preset applies.
- **zig's linker has no `--defsym`**, so the linkopt test forces an archive member in with `-Wl,-u` and checks for its string.
- **The strip fix drops `-Wl,-S` rather than translating it** (decided 2026-11-28, `#yolo`): zig's cc driver maps every strip-flavored linker flag — `-Wl,-S` and `-Wl,--strip-debug` alike — to lld's strip-all `-s`, and nothing in the zig archive expresses "strip debug only" (`zig objcopy --strip-debug` is unimplemented for ELF; no flag spelling reaches lld undisguised; zig's own `ld.lld` subcommand handles `-S` correctly but is unreachable without bypassing the driver, which owns the crt/libc wiring). The launcher therefore drops the flag: the fastbuild binary keeps `.symtab` **and** its debug sections, where clang/gcc strip the debug sections. The acceptance contract (symbol table kept) is met; the size cost of unstripped debug info in fastbuild is the deviation, documented in the preamble comment in `cc/private/families.bzl`. If zig ever grows a driver-level strip-debug, the drop can become a translation.
- **No PRD**: the user-visible delta is the stripping fix, documented through the feature doc at wrap.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
