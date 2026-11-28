# Changeset: ESP-IDF on the gcc family: Espressif's xtensa gcc 15 and `examples/esp_idf` with the prebuilt ESP-IDF 5 libraries

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a second xtensa toolchain (gcc 15, dynconfig wrappers) and a full ESP-IDF link with 174 prebuilt libraries and generated linker scripts (row-4: more than one toolchain or platform)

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
- [wf 3] ⛔ `/green #glm` Green — implement until every red test passes · halted: see Result below
  - Result (2026-11-28, `#yolo`): the red was verified and the implementation was written
    (`examples/esp_idf/idf.BUILD` from the package's `flags/*`; the compile flags on the `esp32`
    target in `MODULE.bazel`), but the row cannot close — two decisions it cannot make:
    (1) the pinned `esp32-libs-4.0.0` is **esp-idf v6.1.1**, while `main/app_main.c` asserts
    `ESP_IDF_VERSION_MAJOR == 5` and the symbol test expects the IDF-5 API `esp_log_write` —
    the archive must be repinned (arduino-esp32 3.3.x) or the tests re-blessed for IDF 6
    (`docs/deferred-answers/2026-11-28-esp-idf-generation-idf5-vs-idf6.md`);
    (2) the esp gcc 15 dynconfig resolves its prefix absolutely, so Bazel's hermeticity check
    rejects every compile until the toolchain can set a relative `GCC_EXEC_PREFIX` — a `cc/`
    change this node must not make
    (`docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md`).
    Probe evidence (not committed config): with `--action_env=GCC_EXEC_PREFIX=…/lib/gcc/` and the
    assert flipped locally the app links into a full Xtensa ELF — e_machine 94 ✅, non-zero entry
    ✅, `app_main`/`call_start_cpu0` defined ✅, 2/3 tests pass in both `fastbuild` and `-c opt`
    (`tmp/verify2.log`, `tmp/verify3.log`); only `esp_log_write` is missing (IDF 6 renamed it).
    Options: a) repin to IDF-5 esp32-libs + cc/ placeholder for compiler env (recommended), b) bless IDF 6 and change the two Red tests, c) accept a hardcoded repo path for the env (against AGENTS.md).
  - [x] Milestone 1: the gcc 15 toolchain declared with the gcc family (Red commit 2's `MODULE.bazel`)
  - [x] Milestone 2: `idf.BUILD` — headers, defines and flags from `esp32-libs/flags/*`, the prebuilt libraries and linker scripts (implemented and exercised by the probe link; regenerate from the repinned package when the version question is answered — `tmp/gen_idf_build.py`)
  - [ ] Milestone 3: the IDF app links into a full ELF — ⛔ achieved only under the probe (GCC_EXEC_PREFIX + local assert flip), not reproducible in the committed config until both questions are answered
  - [ ] Milestone 4: `examples/esp_idf` green; macOS CI excludes it — ⛔ blocked by milestone 3 (the macOS exclusion itself already sits in this branch's `ci-macos.yml` via the rebased n7)
  - [ ] Acceptance: `//:app_elf_machine_test` — ✅ under the probe (fastbuild and `-c opt`)
  - [ ] Acceptance: `//:app_symbols_test` — ⛔ `esp_log_write` is not defined in the IDF-6-built ELF (the IDF-5 API); needs the version question answered
  - [ ] Acceptance: `//:app_entry_test` — ✅ under the probe (fastbuild and `-c opt`)
  - [ ] Acceptance: `main/app_main.c` compiles against ESP-IDF 5 (`_Static_assert(ESP_IDF_VERSION_MAJOR == 5)`) — ⛔ the pinned archive's headers say 6; needs the version question answered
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

- `examples/esp_idf/` — Espressif's `xtensa-esp-elf` gcc 15.2.0 (`esp-15.2.0_20251204`) as a `gcc`-family compiler with `tool_prefix = "xtensa-esp32-elf-"`; the prebuilt ESP-IDF 5 libraries for esp32 (`esp32-libs` 4.0.0 from arduino-esp32's release, used without Arduino) as an `http_archive` with the example's own `build_file`; an IDF app (`app_main`, FreeRTOS task, `esp_log`); ELF tests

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

**When this PR merges alone:** `tests/run_examples.sh` passes for every example; no shared code changes. On Linux CI the new example becomes its own check, `example (esp_idf)`; macOS CI skips it (Linux-only archive in this node).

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

- `examples/esp_idf` builds a pure ESP-IDF app with gcc 15 and links it with the prebuilt IDF libraries into an Xtensa ELF.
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
- **Toolchain** `xtensa-esp-elf-15.2.0_20251204-x86_64-linux-gnu.tar.gz` (sha256 `25c88f84…9b38`, from the arduino-esp32 4.0.0 package index): ships `xtensa-esp32-elf-*` wrappers that pick the esp32 dynconfig (`lib/xtensa_esp32.so`), so `tool_prefix = "xtensa-esp32-elf-"` needs no new API.
- **IDF libraries** `esp32-libs-4.0.0.zip` (sha256 `2dd19392…d927`): `ld/*.ld`, 174 `lib*.a`, `include/`, `qio_qspi/include/sdkconfig.h`, `flags/{defines,includes,c_flags,cpp_flags,ld_flags,ld_scripts,ld_libs}` — the BUILD file reads its flags from these files' content, copied in at planning or read at load time.
- **Wave 4 at the tail**: the line no longer is the waves concatenated (n8, wave 4, sits after n7, wave 5). It blocks nothing, so the order costs nothing.

## Deferred Answers

- `docs/deferred-answers/2026-11-28-esp-idf-generation-idf5-vs-idf6.md` — Product: the pinned `esp32-libs-4.0.0` is esp-idf v6.1.1 but the Red tests require ESP-IDF 5 (`_Static_assert`, `esp_log_write`); repin to arduino-esp32 3.3.x or bless IDF 6.
- `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` — Technical: the esp gcc 15 dynconfig resolves its prefix absolutely, so every compile fails Bazel's absolute-path hermeticity check; the toolchain needs a relative `GCC_EXEC_PREFIX` via a minimal `cc/` change (compiler-env placeholder), which this node may not make.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
