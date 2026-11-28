# Changeset: The `cc` module extension, rule-based toolchain generation, the zig family and `examples/zig`

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 5 — new public module-extension API, rule-based toolchain generation, several platforms (linux x86_64/aarch64, macOS aarch64, wasm32 via zig), a new example workspace and CI (several row-4 signals at once)

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `44ee51f` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — `bazel build //...` passes on n1's Bazel 9 module
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · 8 example tests + 2 fixtures failing on `fail("not implemented")` — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 10/10 green @ `eac8f17` — `tests/extension_errors_test.sh` and `tests/run_examples.sh zig` (default, `-c opt`, `--force_pic`) exit 0; root `bazel build //...` green
  - [x] Milestone 1: `cc.archive`/`cc.compiler`/`cc.target` tags with validation (root only, names, hosts, duplicates)
  - [x] Milestone 2: archive repo rule per `(archive, host)`; hub `@cc_toolchains` with `toolchain()` per `(target, host)`
  - [x] Milestone 3: rule-based generation (`cc_tool`, `cc_tool_map`, `cc_args`, `cc_toolchain`) + shared features (modes, PIC, static runtime, freestanding)
  - [x] Milestone 4: zig family + POSIX `sh` launcher
  - [x] Milestone 5: `platform_binary`
  - [x] Milestone 6: Linux CI (`.github/workflows/ci.yml`: `tests/extension_errors_test.sh`, then `tests/run_examples.sh`) and `README.md` — the two scripts, the checks and the fixtures are already in the red commit
  - [x] Acceptance: `//:hello_test`
  - [x] Acceptance: `//:hello_c_test`
  - [x] Acceptance: `//:compilation_mode_test`
  - [x] Acceptance: `//:static_cxx_runtime_test`
  - [x] Acceptance: `//:no_host_paths_test`
  - [x] Acceptance: `//:linux_aarch64_elf_test`
  - [x] Acceptance: `//:macos_aarch64_macho_test`
  - [x] Acceptance: `//:wasm32_freestanding_test`
  - [x] Acceptance: fixture `non_root_module`
  - [x] Acceptance: fixture `unknown_archive`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — create from the PRD (API, families, features, `platform_binary`)
  - [ ] `docs/architecture.md` — create: generated repos, hub, families, launcher
  - [ ] `docs/changesets/2026-11-28-bzlmod-n2-cc-extension-zig.md` — write the history entry
  - [ ] `docs/changelog/2026-11-28-cc-extension.md` — changelog entry from the PRD

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n2-cc-extension-zig-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **2 of 7** · [#3](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/3)
**Branch**: `pr-2-bzlmod` · **Base**: `pr-1-bzlmod`
**Successor**: `pr-3-bzlmod`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The extension core cannot be proven without one real compiler family and one example; zig is the smallest self-contained family (one archive, its own libc for every target), so the core and zig ship together.

### Owned API surface

- `//cc:extensions.bzl` — the `cc` module extension with tag classes `archive`, `compiler`, `target`
  - `cc.archive(name, host, urls, sha256, strip_prefix, type)` — `host` ∈ `linux-x86_64`, `linux-aarch64`, `macos-x86_64`, `macos-aarch64`, or `""` (any host)
  - `cc.compiler(name, archive, family, tools = {}, env = {})` — `family` ∈ the families registered in `cc/private/families.bzl`
  - `cc.target(name, compiler, triple, target_compatible_with, sysroot = "", copts = [], cxxopts = [], linkopts = [], include_dirs = [], lib_dirs = [], freestanding = False, static_cxx_runtime = True)` — `static_cxx_runtime` added in pass 2 (deferred answer `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md`)
  - validation `fail()`s: tags in a non-root module; unknown archive/compiler/sysroot name; unknown host key; duplicate `(name, host)`; a compiler with no archive
- the generated repos: one per `(archive, host)` (`:all_files` + exported tool files) and the hub `@cc_toolchains` with one `toolchain()` per `(target, host)`, `exec_compatible_with` = host constraints, `target_compatible_with` = target constraints
- `cc/private/families.bzl` — the family table; this node adds **zig** only (tools, default args, the POSIX `sh` launcher that sets `ZIG_LOCAL_CACHE_DIR`/`ZIG_GLOBAL_CACHE_DIR` to `${TMPDIR:-/tmp}/zig-cache` and runs `exec <zig> <cc|c++|ar> "$@"`)
- the shared toolchain features: `fastbuild`/`dbg`/`opt`, PIC, static C++ runtime, `freestanding` (no startfiles, no default libs)
- `//cc:defs.bzl` — `platform_binary(name, binary, platform)`: transition on `//command_line_option:platforms`, returns the file, executable when the input is
- `examples/zig/` (module, `.bazelversion`, `.bazelrc`, platforms, sources, tests)
- `tests/run_examples.sh` (env `BAZEL_STARTUP_OPTS`, per-example `run_examples.modes`) and `tests/extension_errors_test.sh` + their fixtures under `tests/fixtures/` — written in the red commit
- `tests/checks/*.sh` — byte-level checks of produced binaries, exported for every example (`@bazel_cc_hermetic//tests/checks:<name>.sh`) — written in the red commit
- `.bazelignore` (`examples`, `tests/fixtures`) — written in the red commit
- `.github/workflows/ci.yml` (Linux job: extension error tests, then `tests/run_examples.sh`)
- `README.md` (the public API)

### Green wave

**Wave:** 2 of 5
**Node:** n2 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** n3 (clang family needs the extension core and the generated hub), n4 (gcc family needs the same)

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6      n5 → n7

### Greenable independently?

**no — blocked by n1** (`pr-1-bzlmod`): every test here needs a Bazel 9 module with the `rules_cc` dependency, which n1 creates.

### Trunk-merge safety

**When this PR merges alone:** `bazel build //...` in the root module still succeeds (it now also builds `//cc/...` `bzl_library` targets); `tests/run_examples.sh` (only `zig` exists) and `tests/extension_errors_test.sh` pass. Nothing earlier depends on what this node adds.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `MODULE.bazel` with `rules_cc`, `platforms`, `bazel_skylib`, `rules_shell` | n1 | finished when this node starts green (wave order) | adds nothing to it except, if needed, a `bzl_library`-only dependency; does not re-pin n1's versions |
| .bazelrc `BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` | n1 | finished | relies on it; repeats it in `examples/zig/.bazelrc` |

**Greenable independently?** **no — blocked by n1** (`pr-1-bzlmod`): every test here needs a Bazel 9 module with the `rules_cc` dependency, which n1 creates.

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/BUILD.bazel`, `cc/extensions.bzl`, `cc/defs.bzl` | new — public API |
| `cc/private/*.bzl`, `cc/private/BUILD.bazel` | new — repo rules, hub generator, families, features, transition |
| `examples/zig/{MODULE.bazel,.bazelversion,.bazelrc,BUILD.bazel}` + sources + `tests/*.sh` | new |
| `tests/run_examples.sh`, `tests/extension_errors_test.sh`, `tests/fixtures/{non_root_module,unknown_archive}/**` | new |
| `.github/workflows/ci.yml` | new |
| `README.md` | new |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n2-cc-extension-zig.md](./PRD-2026-11-28-bzlmod-n2-cc-extension-zig.md)

## Summary

Add the public `cc` module extension that turns declared compiler archives and targets into registered rule-based C++ toolchains, the zig family, the `platform_binary` rule, and `examples/zig`, which proves host builds, cross builds (linux aarch64, macOS aarch64), freestanding wasm32, compilation modes and a static C++ runtime with no host compiler present.

## Background

No existing project gives one API for any compiler archive (design § Intent). The rule-based API in rules_cc 0.2.x is the supported way to define toolchains; the extension generates it so users declare data, not toolchain rules.

## Scope

In: the extension, the generated repos and hub, the zig family, the shared features, `platform_binary`, `examples/zig`, the two test scripts, Linux CI, README. Out: clang/gcc families (n3, n4), sysroot use in an example (n3), macOS hosts in CI (n7).

## Technical Changes

### State A (Current)

After n1: an empty Bazel 9 module with `rules_cc`, `platforms`, `bazel_skylib`, `rules_shell`. No `cc/` package, no examples, no CI, no README.

### State B (Target)

- A consumer writes in its `MODULE.bazel`:
  ```starlark
  cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
  cc.archive(name = "zig", host = "linux-x86_64", urls = [...], sha256 = "...", strip_prefix = "...")
  cc.compiler(name = "zig", archive = "zig", family = "zig")
  cc.target(name = "linux_x86_64", compiler = "zig", triple = "x86_64-linux-gnu.2.28",
            target_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"])
  use_repo(cc, "cc_toolchains")
  register_toolchains("@cc_toolchains//:all")
  ```
- Bazel resolves one generated toolchain per `(target, host)`; only the current host's archive downloads (lazy fetch).
- `cc_binary`/`cc_library`/`cc_test` build with zig for the host and, through `platform_binary`, for other targets in the same `bazel test //...`.
- Non-root use and bad names fail at module resolution with a message naming the problem.

### Delta (What's Changing)

#### `cc/extensions.bzl`
- **API**: new `cc` extension with `archive`/`compiler`/`target` tags.

#### `cc/private/`
- **Implementation**: archive repo rule (Labels, never `external/` paths), hub generator emitting `cc_tool`/`cc_tool_map`/`cc_args`/`cc_toolchain`/`toolchain`, zig family + launcher, features.

#### `cc/defs.bzl`
- **API**: `platform_binary`.

#### `examples/zig`
- **Tests**: see Acceptance Tests.

#### `tests/`, `.github/workflows/ci.yml`, `README.md`
- Example runner, error-fixture runner, Linux CI, user docs.

## Verification

**Method:** V1-fail→pass — acceptance tests in `examples/zig` and the extension error fixtures
**Command:** `tests/extension_errors_test.sh && tests/run_examples.sh zig`
**Before:** recorded 2026-11-28 in pass 2 (commit 2), `BAZEL_STARTUP_OPTS=--nohome_rc`:

```
$ (cd examples/zig && bazel test //...)
ERROR: …/external/bazel_cc_hermetic+/cc/extensions.bzl:47:9: Traceback (most recent call last):
		fail("not implemented")  # TODO(pr-2): implement
Error in fail: not implemented
ERROR: Analysis of target '//:static_cxx_runtime_test' failed; build aborted: error evaluating module extension @@bazel_cc_hermetic+//cc:extensions.bzl%cc
                                                                 exit 1 — every example target fails
$ tests/extension_errors_test.sh
FAIL non_root_module: error does not contain 'only the root module'   (Error in fail: not implemented)
FAIL unknown_archive: error does not contain 'missing_archive'         (Error in fail: not implemented)
                                                                 exit 1
```

Each failure is attributable to this PR's stubs (`cc/extensions.bzl`, `cc/defs.bzl`); n1 is green.
**After:** both scripts exit 0; every target listed under Acceptance Tests passes in the default mode and in `-c opt`, and `bazel build --force_pic //...` succeeds in `examples/zig`.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh zig` (runs `bazel test //...` in `examples/zig` with the default mode, then `-c opt`, then `bazel build --force_pic //...`) and `tests/extension_errors_test.sh` (runs `bazel mod graph` in each fixture under `tests/fixtures/`, expects a non-zero exit and the named message). Checks of produced binaries are `sh_test`s that read bytes with `od`/`grep -a` (portable to macOS).

## Acceptance Tests

- **cc_test**: C++ (iostream + a `cc_library` dep) builds and runs on the linux x86_64 host with zig (`//:hello_test`, examples/zig/BUILD.bazel)
- **cc_test**: C program builds and runs (`//:hello_c_test`)
- **cc_test**: `NDEBUG` is defined exactly when `$(COMPILATION_MODE)` is `opt` (`//:compilation_mode_test`, env `MODE=$(COMPILATION_MODE)`)
- **sh_test**: the host test binary names no `libstdc++.so`/`libc++.so` in its dynamic section — static C++ runtime (`//:static_cxx_runtime_test`)
- **sh_test**: no host path (`/usr/include`, `/usr/lib/gcc`, `/usr/lib/x86_64-linux-gnu`) appears in the host binary (`//:no_host_paths_test`)
- **sh_test**: `platform_binary` for linux aarch64 is an ELF with `e_machine` = 183 (`//:linux_aarch64_elf_test`)
- **sh_test**: `platform_binary` for macOS aarch64 is a Mach-O 64 (`cf fa ed fe`) with cputype ARM64 (`//:macos_aarch64_macho_test`)
- **sh_test**: `platform_binary` for wasm32 freestanding starts with `\0asm` version 1 and exports `add` (`//:wasm32_freestanding_test`)
- **fixture**: a non-root module using `cc` tags fails with a message containing `only the root module` (`tests/fixtures/non_root_module`)
- **fixture**: a compiler naming a missing archive fails with a message naming the archive (`tests/fixtures/unknown_archive`)

## Technical Debt & Production Readiness

- Windows hosts are not supported (the zig launcher is POSIX `sh`).
- The zig cache sits outside the sandbox (`${TMPDIR:-/tmp}/zig-cache`), as in `hermetic_cc_toolchain`.

## Decisions & Trade-offs

- **Shared checks live in the module** (`tests/checks/`), exported for the examples, so every example uses the same byte-level checks instead of copies.
- **`static_cxx_runtime` attribute** (deferred answer, Product): default true keeps design decision 2; a sysroot without `libstdc++.a` (n3) opts out per target.
- **Local runs on this machine pass `BAZEL_STARTUP_OPTS=--nohome_rc`** (deferred answer `2026-11-28-home-bazelrc-config-coder.md`); the scripts take it from the environment and the repo stays unchanged.
- **Complexity 5 kept as one node** (user accepted 2026-11-28): the core cannot be proven without one family and one example.
- **zig first**: one archive covers host, cross and freestanding targets with no sysroot.
- **Root module only** (design decision 1).
- **`freestanding` is a target attribute owned here**, so n3 (wasm32) and n6 (ESP32) use it without changing this API.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
