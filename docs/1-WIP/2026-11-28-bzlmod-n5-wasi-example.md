# Changeset: `examples/wasi`: wasi-sdk builds WASI modules that run in wasmtime

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — one example workspace with a new archive kind (wasi-sdk + wasi-sysroot), no change to `cc/`

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `c4cff16` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; examples red on n2's stubs (inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 3 tests in `examples/wasi`, red (blocked on n2's stub, then on n3's clang family) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #yolo` Green — implement until every red test passes · 3/3 green — commit 3
  - [x] Milestone 1: wasi-sdk + wasi-sysroot archives and the `wasm32-wasip1` target
  - [x] Milestone 2: wasmtime test harness
  - [x] Milestone 3: `examples/wasi` green
  - [x] Acceptance: `//:hello_c_wasi_test`
  - [x] Acceptance: `//:hello_cxx_wasi_test`
  - [x] Acceptance: `//:wasi_imports_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — add the WASI example
  - [ ] `docs/changesets/2026-11-28-bzlmod-n5-wasi-example.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n5-wasi-example-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **5 of 7** · [#7](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/7)
**Branch**: `pr-5-bzlmod` · **Base**: `pr-4-bzlmod`
**Successor**: `pr-6-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: WASI is a target, not a family: it is proven by an example on top of the clang family, with no API change.

### Owned API surface

- `examples/wasi/` (wasi-sdk compiler archive, separate wasi-sysroot archive as `sysroot`, a `wasmtime` `http_archive` used only by tests)

### Green wave

**Wave:** 4 of 5
**Node:** n5 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n6
**Blocks:** n7 (adds a macOS wasi-sdk archive to this example)

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n3** (`pr-3-bzlmod`): wasi-sdk is a clang distribution; the example needs the clang family and sysroot wiring.

### Trunk-merge safety

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; no shared code changes.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| clang family, sysroot wiring | n3 | finished when this node starts green | uses them |
| `platform_binary`, extension core | n2 | finished | uses them |

**Greenable independently?** **no — blocked by n3** (`pr-3-bzlmod`): wasi-sdk is a clang distribution; the example needs the clang family and sysroot wiring.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/wasi/**` | new |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n5-wasi-example.md](./PRD-2026-11-28-bzlmod-n5-wasi-example.md)

## Summary

Prove WASI support: wasi-sdk (clang) with its wasi-sysroot builds C and C++ modules for `wasm32-wasip1`, and the tests run them in a pinned wasmtime.

## Background

Running the module is a stronger proof than checking magic bytes; wasi-sdk is the reference WASI toolchain.

## Scope

In: `examples/wasi`. Out: any `cc/` change (if one is needed, that is a plan change for n3).

## Technical Changes

### State A (Current)

After n3: clang family and sysroots exist; no WASI example.

### State B (Target)

- `examples/wasi` builds `wasm32-wasip1` modules with wasi-sdk and runs them in wasmtime.

### Delta (What's Changing)

#### `examples/wasi`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh wasi`
**Before:** recorded 2026-11-28 in pass 2 (commit 2), `bazel --nohome_rc test //...` in `examples/wasi`: fails at module extension evaluation (`Error in fail: not implemented`, n2's stub — inherited; this node waits on n3, wave 4). With n2 and n3 green, any remaining failure is this node's own: the WASI target wiring (sysroot `wasm32-wasip1` include/lib layout) — no `cc/` change is planned here; if one is needed, it is a plan change for n3, not an edit in this node.
**After:** exits 0.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh wasi`.

## Acceptance Tests

- **sh_test**: a C module run by wasmtime prints `Hello, WASI` and exits 0 (`//:hello_c_wasi_test`)
- **sh_test**: a C++ module (iostream, libc++ from the wasi-sysroot) run by wasmtime prints `Hello, WASI C++` and exits 0 (`//:hello_cxx_wasi_test`)
- **sh_test**: the module starts with `\0asm` v1 and imports from `wasi_snapshot_preview1` (`//:wasi_imports_test`)

## Technical Debt & Production Readiness

- none known.

## Decisions & Trade-offs

- **Pinned archives**: wasi-sdk 34 (`wasi-sdk-34.0-x86_64-linux.tar.gz`, sha256 `b761e3a0…b2c4`), wasi-sysroot 34 (`9d813544…a2be`), wasmtime v51.0.0 (`a1802067…2d32`), digests from GitHub's release API.
- **`run_examples.modes`** drops the `--force_pic` mode: a wasm module is not a PIE.
- **`@platforms//os:wasi`** for the target and the platform.
- **Separate wasi-sysroot archive** as `sysroot`, so no new API for a sysroot inside the compiler archive.
- **Green finding — the libc++ include anchor** (`docs/todo/2026-11-28-wasi-sysroot-cxx-include-anchor.md`): the wasi-sysroot keeps `include/c++/v1` empty (headers live in the `eh`/`noeh` multiarch trees) and Bazel drops empty directories from action sandboxes, so clang's WASI driver emits no C++ include path in a sandboxed compile (`iostream: file not found`; unsandboxed the same command compiles). `cc.target`'s `include_dirs` reach only the compiler's archive, so the target names the same release's libc++ directory shipped inside the wasi-sdk archive (`share/wasi-sysroot/include/wasm32-wasip1/noeh/c++/v1`, byte-identical to the separate sysroot's copy) instead of a `cc/` change reaching into the sysroot.
- **Green finding — noeh, not exceptions**: the driver links the noeh libc++, which defines no `__cxa_throw`; at `-O2` the inlined `std::string` throw path breaks the link. The target compiles `-fno-exceptions` (matching the linked library) and sets `static_cxx_runtime = False` (WASI ships only static libraries; the family's `-static-libstdc++` is a no-op warning there).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
