# Changeset: ESP-IDF on the gcc family: Espressif's xtensa gcc 14 and `examples/esp_idf` with the prebuilt ESP-IDF 5 libraries

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a second xtensa toolchain (gcc 14.4, dynconfig) and a full ESP-IDF link with 152 prebuilt libraries and generated linker scripts (row-4: more than one toolchain or platform); plus the opt-in `{archive_root}` compiler-env placeholder in `cc/`

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `204320c` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes on this branch
- [wf 2] ✅ 2026-11-28 `/add-to-pr-stack` Red — acceptance and failing tests, committed · 3 ELF tests + the `idf.BUILD` stub + the IDF-5 compile check in `main/app_main.c` — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ `/green #glm` Green — implement until every red test passes · resumed after the supervisor's review, closed 2026-11-28
  - Result (2026-11-28, `#yolo`): resumed after the supervisor's review — question 1 refined to
    "repin both archives to the arduino-esp32 3.3.13 pair (ESP-IDF 5.x)", question 2 answered with
    the opt-in `{archive_root}` placeholder for `cc.compiler(env = …)`. Implemented on the picks:
    the pins and the regenerated `idf.BUILD` (from the 3.3.13 package's `flags/*`), the
    `{archive_root}` placeholder in `cc/private/hub_repo.bzl` (documented in `cc/extensions.bzl`),
    and the one `-u esp_log_write` anchor the pick needed (see `## Decisions & Trade-offs`).
    `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh esp_idf` exits 0 — 3/3 tests in both
    `fastbuild` and `-c opt`; `tests/run_examples.sh zig clang gcc arduino_esp32 wasi` all green
    after the `cc/` change; root `bazel --nohome_rc build //...` passes. First-halt history (the
    4.0.0 package was esp-idf v6.1.1; the 15.2.0/4.0.0 probe linked a full ELF with 2/3 tests
    under `--action_env=GCC_EXEC_PREFIX=…`) is in the two deferred-answer records.
  - [x] Milestone 1: the gcc 14.4 toolchain declared with the gcc family (Red commit 2's `MODULE.bazel`, repinned to the 3.3.13 pair under the supervisor's review)
  - [x] Milestone 2: `idf.BUILD` — headers, defines and flags from `esp32-libs/flags/*`, the prebuilt libraries and linker scripts (generated from the 3.3.13 package's `flags/*`; the generator stays in `tmp/`, uncommitted)
  - [x] Milestone 3: the IDF app links into a full ELF (`//:app_esp32` — `app_main`, `call_start_cpu0`, `esp_log_write` all defined; e_machine 94; non-zero entry)
  - [x] Milestone 4: `examples/esp_idf` green; macOS CI excludes it (the exclusion sits in `.github/workflows/ci-macos.yml` via the rebased n7)
  - [x] Acceptance: `//:app_elf_machine_test` — passed in both modes
  - [x] Acceptance: `//:app_symbols_test` — passed in both modes (with the `-u esp_log_write` anchor; see Decisions)
  - [x] Acceptance: `//:app_entry_test` — passed in both modes
  - [x] Acceptance: `main/app_main.c` compiles against ESP-IDF 5 (`_Static_assert(ESP_IDF_VERSION_MAJOR == 5)`) — the 3.3.13 package's headers say 5.5
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — add the ESP-IDF example
  - [ ] `docs/changesets/2026-11-28-bzlmod-n8-esp-idf-example.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-bzlmod-n8-esp-idf-example-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Bazel 9 + bzlmod generic hermetic C++ toolchains · slug **`#bzlmod`** — this PR is **8 of 8** · [#10](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/10)
**Branch**: `pr-8-bzlmod` · **Base**: `pr-7-bzlmod`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: ESP-IDF is a target SDK proven by an example on the gcc family, with no `cc/` change — the same seam as n6 (Arduino ESP32), which it does not depend on.

### Owned API surface

- `examples/esp_idf/` — Espressif's `xtensa-esp-elf` gcc 14.4.0 (`esp-14.4.0_20261030`) as a `gcc`-family compiler with `tool_prefix = "xtensa-esp32-elf-"` and the `{archive_root}` `GCC_EXEC_PREFIX` env; the prebuilt ESP-IDF 5 libraries for esp32 (`esp32-libs` 3.3.13 from arduino-esp32's release, used without Arduino) as an `http_archive` with the example's own `build_file`; an IDF app (`app_main`, FreeRTOS task, `esp_log`); ELF tests
- `cc/private/hub_repo.bzl` — the opt-in `{archive_root}` placeholder for `cc.compiler(env = …)` values (owned surface, supervisor-answered)

### Green wave

**Wave:** 4 of 5
**Node:** n8 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n5, n6
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n2      n2 → n3, n4      n3 → n5, n7      n4 → n6, n8      n5 → n7

### Greenable independently?

**no — blocked by n4** (`pr-4-bzlmod`, merged as #6): the toolchain uses the gcc family and `tool_prefix`. n4 is already in `main`, so in practice this node can start as soon as it is planned.

### Trunk-merge safety

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; the one shared change is the opt-in `{archive_root}` placeholder in `cc/private/hub_repo.bzl`, inert for every compiler that does not set it (zig, clang, gcc, arduino_esp32 and wasi examples re-run green on this branch). On Linux CI the new example becomes its own check, `example (esp_idf)`; macOS CI skips it (Linux-only archive in this node).

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| gcc family, `tool_prefix` | n4 (#6, merged) | finished | uses them |
| `platform_binary`, `freestanding`, extension core | n2 (#3, merged) | finished | uses them |

**Greenable independently?** **no — blocked by n4** (`pr-4-bzlmod`, merged as #6): the toolchain uses the gcc family and `tool_prefix`. n4 is already in `main`, so in practice this node can start as soon as it is planned.

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/esp_idf/**` | new |
| `cc/private/hub_repo.bzl` | the opt-in `{archive_root}` placeholder for `cc.compiler(env = …)` values |
| `cc/extensions.bzl` | the placeholder documented on the compiler's `env` attribute |
| `.github/workflows/ci-macos.yml` | skip `esp_idf` on macOS (one word in the exclusion list) |

## Related Feature Documentation

- Design (approved 2026-11-28): [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-bzlmod-n8-esp-idf-example.md](./PRD-2026-11-28-bzlmod-n8-esp-idf-example.md)

## Summary

Prove ESP-IDF support without Arduino: Espressif's current xtensa gcc builds an IDF app (`app_main`, a FreeRTOS task, `ESP_LOGI`) against the ESP-IDF 5 headers and links it with Espressif's prebuilt ESP-IDF libraries and linker scripts for esp32 into a complete ELF.

## Background

The developer asked for ESP-IDF support with an example (2026-11-28, `/add-to-pr-stack`). Of the three ways (prebuilt IDF libraries, building IDF from source, wrapping idf.py), they chose the prebuilt libraries: one PR, hermetic, no Python environment.

## Scope

In: `examples/esp_idf`, the macOS CI exclusion. Out: building ESP-IDF from source, `sdkconfig` changes (the prebuilt `qio_qspi` config is used as shipped), flashing, other chips (esp32s2/s3/c3), any `cc/` change.

## Technical Changes

### State A (Current)

After n7: ESP32 is supported only through the Arduino core 1.0.6 with gcc 5.2.0 (n6). No ESP-IDF 5 support, no current Espressif toolchain.

### State B (Target)

- `examples/esp_idf` builds a pure ESP-IDF app with gcc 14 and links it with the prebuilt IDF libraries into an Xtensa ELF.
- Linux CI shows the check `example (esp_idf)`.

### Delta (What's Changing)

#### `examples/esp_idf`
- **Tests**: see Acceptance Tests.

#### `.github/workflows/ci-macos.yml`
- `esp_idf` added to the Linux-only exclusion list.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh esp_idf`
**Before:** recorded 2026-11-28 (commit 2), `bazel --nohome_rc test //...` in `examples/esp_idf` on this branch: fails at module extension evaluation (this branch's lineage still carries the pre-merge extension stub from n2's red commit until `/green` step 0 rebases it onto the stack, where n2 and n4 are merged). After that rebase, the failure is this node's own: `@esp_idf//:idf` is an empty `cc_library` stub (`idf.BUILD`, `TODO(pr-8)`), so `esp_log.h` is not found and nothing links.
**After:** exits 0 (default mode and `-c opt`).

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh esp_idf` (modes: `test //...`, `test -c opt //...` — no `--force_pic`).

## Acceptance Tests

- **sh_test**: the app ELF has `e_machine` = 94 (Xtensa) (`//:app_elf_machine_test`)
- **sh_test**: the ELF's symbol table defines `app_main`, the IDF start-up `call_start_cpu0` and `esp_log_write` — the app is linked with the IDF libraries (`//:app_symbols_test`; `tests/elf_symbols.sh` reads `.symtab`, the fixed version from n6)
- **sh_test**: ELF32 executable with a non-zero entry point (`//:app_entry_test`)
- **compile check**: `main/app_main.c` has `_Static_assert(ESP_IDF_VERSION_MAJOR == 5, …)` from `esp_idf_version.h`, so `//:app_esp32` only builds against ESP-IDF 5 headers

## Technical Debt & Production Readiness

- Only esp32 (not s2/s3/c3) and only the shipped `qio_qspi` sdkconfig.
- The esp32-libs package is published with arduino-esp32 releases; ESP-IDF's own releases do not ship prebuilt libraries.

## Decisions & Trade-offs

- **Prebuilt IDF libraries** (developer's choice, 2026-11-28).
- **Toolchain** `xtensa-esp-elf-14.4.0_20261030-x86_64-linux-gnu.tar.gz` (sha256 `d7b9ee77…dd8c`, arduino-esp32 3.3.13's own toolchain — supervisor's refined pick): `xtensa-esp32-elf-*` dynconfig compilers pick the esp32 configuration (`lib/xtensa_esp32.so`), so `tool_prefix = "xtensa-esp32-elf-"` needs no new API; the dynconfig resolves its install prefix absolutely, so the compiler declares `env = {"GCC_EXEC_PREFIX": "{archive_root}/lib/gcc/"}` through the new `{archive_root}` placeholder.
- **IDF libraries** `esp32-libs-3.3.13.zip` (sha256 `5c560afd…230e`, arduino-esp32 3.3.13, esp-idf v5.5.6 — supervisor's refined pick): `ld/*.ld`, 148 `lib/*.a` plus the `bt`, `phy` and `rtc` archives the package ships in `ld/`, the `qio_qspi/libspi_flash.a` flash-mode variant, `include/`, `qio_qspi/include/sdkconfig.h`, `flags/{defines,includes,c_flags,cpp_flags,ld_flags,ld_scripts,ld_libs}` — the BUILD file's lists are generated from these files' content (`tmp/gen_idf_build.py`).
- **Wave 4 at the tail**: the line no longer is the waves concatenated (n8, wave 4, sits after n7, wave 5). It blocks nothing, so the order costs nothing.

## Deferred Answers

- `docs/deferred-answers/2026-11-28-esp-idf-generation-idf5-vs-idf6.md` — Product: the pinned `esp32-libs-4.0.0` is esp-idf v6.1.1 but the Red tests require ESP-IDF 5 (`_Static_assert`, `esp_log_write`); refined by the supervisor to the 3.3.13 pair (both archives), now built on.
- `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` — Technical: the esp gcc dynconfig resolves its prefix absolutely, so every compile fails Bazel's absolute-path hermeticity check; answered by the supervisor with the opt-in `{archive_root}` placeholder for `cc.compiler(env = …)` (implemented in `cc/private/hub_repo.bzl`), now built on.

- **`{archive_root}` compiler-env placeholder** (supervisor-answered): `cc.compiler(env = …)` values may use `{archive_root}`, rendered in `cc/private/hub_repo.bzl` as a `cc_args` whose `env` substitutes the archive repo's root directory label — the same mechanism the `--sysroot` args use — so no generated repository path is ever hardcoded. Opt-in and inert for every compiler that does not set it; test-backed: `tests/run_examples.sh zig clang gcc arduino_esp32 wasi` all re-ran green on this branch after the `cc/` change, and `main`'s `bazel build //...` passes. The esp dynconfig compilers need it: they resolve their own install prefix absolutely, which puts machine-specific absolute paths into every depfile.
- **`-u esp_log_write` anchor** (decided here, one line in `idf.BUILD`): in the ESP-IDF 5.5 log component the `ESP_LOGx` macros call the `esp_log` entry (`log.c.obj`) and no longer reference the compatibility entry `esp_log_write` (`log_write.c.obj`), so archive selection drops it and the Red symbol test — which pins the linked IDF log library via its shipped API surface — cannot pass. The anchor keeps `esp_log_write` in the link the same way the package's own `flags/ld_flags` anchors keep their components' entry points (`-u esp_libc_include_heap_impl`, …). It still fails without the IDF libraries: the symbol must come out of the linked `liblog.a`.

## Implementation Progress

**Last Synced with Code**: 2026-11-28 (via /validate-changes)

All changeset items implemented: `examples/esp_idf/**` (toolchain, `idf.BUILD`, app, 3 ELF sh_tests), the opt-in `{archive_root}` placeholder in `cc/private/hub_repo.bzl` + documented in `cc/extensions.bzl`, the `esp_idf` macOS CI exclusion. No `TODO(pr-8)` stubs left; no unplanned deletions; diff limited to this PR's files.

## Change Validation (/validate-changes)

- Status: ✅ Implementation matches plan (pr-8-bzlmod, PR #10 of stack #bzlmod) — 2026-11-28
- Risk level: Low
- `/pr-stack-rebase`: ran (rebased onto wrapped n7, `14ca5e1`, with `--onto`; leaked old-n7 commits removed by the rebase, not by deletion); leak check passed — `origin/pr-7-bzlmod..HEAD` is this PR's 4 commits only; rebased state force-with-lease-pushed.
- Deletion safety: no deleted files, no unplanned removals; inherited symbols (`tool_prefix`, `platform_binary`, `freestanding`, extension core) still present at HEAD.
- Build: root `bazel --nohome_rc build //...` ✅; `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh` (all examples — the diff touches `cc/`) ✅ — arduino_esp32, clang, esp_idf, gcc, wasi, zig all pass.
- buildifier: not installed on this machine — formatting not re-run (recorded as deferred debt, none needed: generated + hand-written Starlark follows the existing style).

### From /validate-changes (Code Quality)

None — no findings above Info level.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
