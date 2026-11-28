# Changeset: The clang family, sysroots, and `examples/clang` (linux x86_64 + wasm32)

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new compiler family and a sysroot archive, two target platforms (row-4: more than one toolchain or platform)

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `ee714cd` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes; `examples/zig` is red on n2's stubs (inherited, not this node's)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 4 tests in `examples/clang`, red (blocked on n2's extension stub, then on this node's missing `clang` family) — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 4/4 green @ `12bf9e2` — `tests/run_examples.sh clang` exits 0 in all three modes
  - [x] Milestone 1: clang family row
  - [x] Milestone 2: sysroot args and data
  - [x] Milestone 3: `examples/clang` green in all modes
  - [x] Acceptance: `//:hello_test`
  - [x] Acceptance: `//:sysroot_glibc_version_test`
  - [x] Acceptance: `//:no_host_paths_test`
  - [x] Acceptance: `//:wasm32_module_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/architecture.md` — add a `## CI checks` section: `.github/workflows/ci.yml` runs `extension errors` (the tag-validation fixtures) and one `example (<name>)` check per `examples/*/MODULE.bazel` workspace, listed by a `discover examples` job, so a new example becomes its own check with no workflow edit; least privilege (`contents: read`), superseded runs cancelled, Bazelisk v1.31.0 pinned and checksum-verified when the runner has no `bazel`, only the repository cache cached
  - [ ] CI checks `extension errors`, `discover examples`, `example (zig)`, `example (clang)` green on the head SHA
  - [ ] `docs/features/toolchains.md` — add the clang family and sysroots
  - [ ] `docs/changesets/2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n3-clang-sysroot-wasm32-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **3 of 7** · [#5](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/5)
**Branch**: `pr-3-bzlmod` · **Base**: `pr-2-bzlmod`
**Successor**: `pr-4-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: A family is the unit of extension: it adds a row to the family table and one example that proves it. The `sysroot` attribute is first needed by clang on Linux, so it lands here.

### Owned API surface

- the **clang** row in `cc/private/families.bzl` (tools: `bin/clang`, `bin/clang++`, link through `clang++ -fuse-ld=lld`, `bin/llvm-ar`, `bin/llvm-strip`, `bin/llvm-objcopy`; default args `--target=<triple>`, `-no-canonical-prefixes`, `-Wno-builtin-macro-redefined`, date redaction; static libc++/libstdc++)
- `sysroot` handling of `cc.target` (the attribute exists from n2; this node makes it pass `--sysroot=<archive root>` and adds the sysroot files to the tools' data)
- `examples/clang/`

### Green wave

**Wave:** 3 of 5
**Node:** n3 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n4
**Blocks:** n5 (wasi uses the clang family and `sysroot`), n7 (adds a macOS LLVM archive to this example)

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n2** (`pr-2-bzlmod`): the clang family plugs into the extension core and hub generator n2 implements.

### Trunk-merge safety

**When this PR merges alone:** `bazel build //...` in the root module and `tests/run_examples.sh zig clang` pass. The zig family and `examples/zig` are untouched.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc` extension, tags, validation, hub generator, features | n2 | finished when this node starts green | adds the clang family row and sysroot wiring only |
| `cc.target(sysroot = ...)` attribute (declared) | n2 | declared and validated | implements what it does for compilation and linking |
| `platform_binary`, `freestanding` | n2 | finished | uses them for wasm32 |

**Greenable independently?** **no — blocked by n2** (`pr-2-bzlmod`): the clang family plugs into the extension core and hub generator n2 implements.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/families.bzl` | clang row |
| `cc/private/*.bzl` | sysroot args + data |
| `examples/clang/**` | new |
| `.github/workflows/ci.yml` | one check per example (`discover examples` matrix), `extension errors` check, `permissions`, `concurrency`, pinned Bazelisk, repository-cache-only cache — developer request 2026-11-28 |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md](./PRD-2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md)

## Summary

Add the clang family and real sysroot support, proven by `examples/clang`: an official LLVM release builds a linux x86_64 binary against a Debian sysroot (not the host's glibc) and, with the same compiler, a freestanding wasm32 module.

## Background

The old repo had an LLVM archive only for macOS arm64, so wasm never built on Linux. clang is the most common hermetic compiler; one compiler with two targets proves the compiler/target split.

## Scope

In: clang family, sysroot wiring, `examples/clang` with a Linux and a wasm32 target. Out: macOS archives (n7), wasi (n5).

## Technical Changes

### State A (Current)

After n2: the extension supports the zig family only; `sysroot` is accepted and validated but no family uses it.

### State B (Target)

- `family = "clang"` works with an LLVM release archive.
- A target with `sysroot = "<archive>"` compiles and links against that sysroot's headers and libraries.
- `examples/clang` builds and runs a host test on linux x86_64 and builds a wasm32 module with the same compiler.

### Delta (What's Changing)

#### `cc/private/families.bzl`
- **API**: new `clang` family.

#### `cc/private/` (args generation)
- **Implementation**: `--sysroot`, sysroot files in tool data.

#### `examples/clang`
- **Tests**: see Acceptance Tests.

### Implementation notes (green, commit `12bf9e2`)

- The triple stays where n2 put it — a per-target `-target` arg. The family does not add a second
  `--target=`; the rest of the planned defaults (`-no-canonical-prefixes`,
  `-Wno-builtin-macro-redefined`, date redaction) are family `args`, and `-fuse-ld=lld` is family
  `link_args`.
- The linker needs no family entry: clang's driver resolves lld itself from the archive's `bin/`
  (`ld.lld` on ELF, `wasm-ld` on a wasm triple), so `archive_repo` now puts the archive's `bin/`
  into the tools' data.
- The target's sysroot repository resolves by the **sysroot archive's own** host variants (the
  compiler's host first, then the any-host variant) — n2's rendering assumed the compiler's suffix,
  which breaks for a host-less sysroot archive.
- `static_cxx_runtime = True` renders the family's `static_cxx_flags` (`-static-libstdc++`) at
  link; freestanding targets get none (`-nostdlib`). **Untested here** — no available sysroot has
  `libstdc++.a` (the deferred answer above); the example sets `False` everywhere.
- A file whose name Bazel cannot use as a target name (`"`, `:`, `\`, non-printables — the Debian
  sysroot ships systemd's `…\x2d…` unit names) is scanned out of the archive repo's generated
  globs instead of failing the analysis on files compilation never reads.

## Verification

**Method:** V1-fail→pass — acceptance tests in `examples/clang`
**Command:** `tests/run_examples.sh clang`
**Before:** recorded 2026-11-28 in pass 2 (commit 2), `bazel --nohome_rc test //...` in `examples/clang`:

```
Error in fail: not implemented
ERROR: Analysis of target '//:greeting' failed; build aborted: error evaluating module extension @@bazel_cc_hermetic+//cc:extensions.bzl%cc
```

Today the failure is n2's stub (inherited; this node is wave 3 and waits on n2). Once n2 is green,
the same command must fail on this node's own gap — `family = "clang"` unknown — and `/green`
re-verifies that before implementing (step 1).
**After:** `tests/run_examples.sh clang` exits 0 in all three modes it runs.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh clang`.

## Acceptance Tests

- **cc_test**: C++ hello with a `cc_library` dep builds and runs on linux x86_64 (`//:hello_test`)
- **cc_test**: `__GLIBC__`/`__GLIBC_MINOR__` equal the Debian sysroot's glibc, not the host's — proves the sysroot headers are used (`//:sysroot_glibc_version_test`)
- **sh_test**: no host path in the binary (`//:no_host_paths_test`)
- **sh_test**: `platform_binary` for wasm32 is `\0asm` v1 and exports `add` (`//:wasm32_module_test`)

## Technical Debt & Production Readiness

- The LLVM release archive is large; CI caches the repository cache.

## Decisions & Trade-offs

- **The per-example CI checks ship in this node** (developer request on 2026-11-28, after n2 had merged): the workflow change was written for n2 (#3) but #3 merged first, so it moved to the lowest open node, which merges next. The workflow file comes unchanged from that work; its doc paragraph is applied at this node's wrap (Wrap TODO).
- **Chromium's prebuilt clang** (59 MB) instead of the 2 GB official LLVM release — deferred answer `docs/deferred-answers/2026-11-28-chromium-clang-package.md`. The clang family uses only the tools in that package: `clang`, `clang++`, `ld.lld`, `wasm-ld`, `llvm-ar`, `llvm-strip`, `llvm-objcopy`, `llvm-nm`, `llvm-readelf`.
- **Chromium's Debian bullseye amd64 sysroot** (object `f851add7…934e`, 19 MB): glibc headers report 2.26 (Chromium patch), libstdc++ headers and `.so`, no `libstdc++.a` → `static_cxx_runtime = False` (deferred answer `2026-11-28-static-cxx-runtime-attribute.md`); no static-runtime test in this example.
- **Archives without an extension in the URL** use `type = "tar.xz"` (n2's `cc.archive` attribute).
- **Debian sysroot from Chromium's sysroot builds**: small, pinned, glibc older than any CI host, which makes the glibc-version test meaningful.
- **Host tests are linux-only** (`target_compatible_with`); macOS hosts come in n7 with the host test marked incompatible there (design decision 3).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
