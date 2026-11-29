# Changeset: Each cc.target gets its own platform constraint, and generated Arduino cores carry it

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 3 — the hub generator in cc/ (a constraint setting, its values, platforms and toolchains), board_gen's renderer and its goldens, two examples
**Issue**: #34

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-red` Plan — PRD, changeset, initial discovery · commit 1
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/, docs/code-issues/ and docs/deferred-answers/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes on origin/main
- [wf 2] ✅ 2026-11-29 `/plan-red` Red — acceptance and failing tests, committed · commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · commit 3
  - [x] Milestone 1: hub `target` constraint on platforms and toolchains; `//:esp8266_platform_test` green
  - [x] Milestone 2: `board_gen --cc-target` writes the core's compatibility; goldens and checked-in cores regenerated with the tool; `//:core_user` skipped on the host
  - [x] Acceptance: `//:esp8266_platform_test` (multi_toolchain) — PASSED (with `//:esp32_platform_test`, the characterization)
  - [x] Acceptance: `//:core_user` skipped on the host (arduino_esp8266) — the example's `bazel test //...` passes 5/5; `core_user` is detected incompatible through the core's constraint (explicit request: "is incompatible and cannot be built")
  - [x] Acceptance: goldens + regenerated cores green — `//arduino/...` 14/14; the six examples' `generated_core_up_to_date_test`s pass with the recorded arguments (+ `--cc-target`)
  - Notes: the two deferred answers below record deviations the red tests forced; `tests/extension_errors_test.sh`, root `bazel test //...` and `bazel build //...`, multi_toolchain (14/14), arduino_esp32_2x (4/4) and zig (8/8, plain targets unbroken) all green
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/toolchains.md` — `@cc_toolchains//:target_<name>`; custom platforms add it
  - [ ] `docs/features/arduino.md` — generated cores carry their target's compatibility
  - [ ] `docs/architecture.md` — the hub's `target` constraint setting
  - [ ] `docs/changesets/2026-11-29-cc-target-constraint.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-cc-target-constraint-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Branch

**Branch**: `feat/cc-target-constraint` · **Base**: `main` — an independent PR (the developer, 2026-11-29: "it can be off-master if no deps on the open PRs"). It depends on no open PR (#31–#33) and on neither of the two sibling issue PRs; it merges alone in any order.

## Prerequisites

Cross-check of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `origin/main`:

| Record | Verdict |
|---|---|
| `docs/todo/*`, `docs/code-issues/*` | not related |
| `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` | related, not blocking — the generated core's shape; this adds one attribute to `:core` and regenerates with the tool |

## Affected Files and Docs

| File | Change |
|---|---|
| `cc/private/hub_repo.bzl` | `constraint_setting(name = "target")` (default value `target_any`), one `constraint_value(name = "target_<name>")` per `cc.target`; each generated `platform` carries its value, and each target's `toolchain()`s match it through their `target_settings` group |
| `cc/extensions.bzl` | rejects a `cc.target` named `any` (it would collide with the hub's `target_any` default value) |
| `arduino/boardgen/render.go`, `arduino/cmd/board_gen/main.go` | with `--cc-target <name>`, the generated `:core` (and `:core_headers`) carry `target_compatible_with = ["@cc_toolchains//:target_<name>"]` |
| `arduino/testdata/golden/*` | regenerated with the tool where a case passes `--cc-target` (`core_prelink_boardA.BUILD`); the golden README describes the new attribute |
| `examples/multi_toolchain/MODULE.bazel`, `BUILD.bazel`, `tests/` | a second xtensa target `esp8266` (lx106, the archive pinned in `examples/arduino_esp8266`, same URL + sha256); `//:esp8266_platform_test` |
| `examples/arduino_esp8266/BUILD.bazel`, `core.BUILD`, `MODULE.bazel` | `//:core_user` (a plain `cc_library` on `@esp8266_core//:core`, no hand-written compatibility); core regenerated; the zig host archives and host targets arduino_lora declares, so the host configuration resolves a toolchain and `core_user` is skipped as incompatible |
| `examples/arduino_esp32`, `examples/arduino_esp32_2x`, `examples/arduino_lora`, `examples/arduino_nrf52`, `examples/arduino_stm32` | generated cores regenerated with `--cc-target` added to their recorded arguments; `arduino_esp32`'s custom `esp32` platform adds `@cc_toolchains//:target_esp32` |

## Related Feature Documentation

- [Toolchains](../features/toolchains.md) — per-target platforms
- [Arduino](../features/arduino.md) — generated cores
- PRD: [PRD-2026-11-29-cc-target-constraint.md](./PRD-2026-11-29-cc-target-constraint.md)

## Summary

The hub gives every `cc.target` its own constraint value (`@cc_toolchains//:target_<name>`), on that target's `platform` and its toolchains, so two targets with the same cpu/os (esp32 and esp8266: both `cpu:xtensa` + `os:none`) resolve to their own toolchain under `--platforms`. A core generated by `board_gen --cc-target <name>` carries the value, so every library that depends on the core is skipped on other platforms instead of failing.

## Background

Issue #34, from migrating a module with ESP32 2.0.14 and ESP8266 3.0.2:
1. `bazel build --platforms=@cc_toolchains//:esp8266` resolves the **esp32** toolchain (first match) and fails inside the esp8266 core (`sys/pgmspace.h: No such file or directory` from `xtensa-esp32-elf-g++`).
2. A plain `cc_library` on `@esp8266_core//:core` is built for the host under `bazel build //...` and fails; each one needs `target_compatible_with` by hand, and then, because of (1), it cannot be built standalone either.

## Scope

In: the hub's per-target constraint (platform + toolchain), `board_gen --cc-target` writing it onto the core, the regenerated cores and goldens, the two example tests. Out: an `arduino_cc_library(core = …)` macro (the issue's alternative — not needed once the core carries the constraint).

## Technical Changes

### State A (Current)

- The hub's per-target `platform(name = "<target>")` has only the target's `target_compatible_with` (cpu/os); toolchains match by those plus the `//cc:toolchain` flag (`cc/private/hub_repo.bzl:497-545`). Two xtensa/none targets are indistinguishable by platform.
- `board_gen` already takes `--cc-target` (for prelink hooks, `arduino/cmd/board_gen/main.go:40`); the generated `:core` has no `target_compatible_with`.

### State B (Target)

- Hub: `constraint_setting(name = "target")` with the `default_constraint_value` `target_any`; `constraint_value(name = "target_<name>", constraint_setting = ":target")` per target; `platform(name = "<name>")` adds its value; each target's `toolchain()`s discriminate through their `target_settings` group, which gains a `config_setting` on the target's constraint value, while the group's flag-empty clause matches only platforms that name no target value at all (`target_any`). A hard `target_<name>` in the `toolchain()`s' `target_compatible_with` cannot work: the default `@platforms//host` platform carries no target value, so every plain host build would lose its toolchain (see the deferred answer). [Deviation recorded: `docs/deferred-answers/2026-11-29-cc-target-constraint-toolchain-side.md`]
- `board_gen --cc-target <name>` → the generated `:core` (and `:core_headers`, bundled libraries through their dep on it) carry `target_compatible_with = ["@cc_toolchains//:target_<name>"]`.
- `--platforms=@cc_toolchains//:esp8266` resolves the lx106 toolchain; a plain `cc_library` on a generated core is SKIPPED (incompatible) on the host — once the module registers a host toolchain, which Bazel requires before it even evaluates the dependency's incompatibility. [Deviation recorded: `docs/deferred-answers/2026-11-29-arduino-esp8266-host-toolchain.md`]

### Delta (What's Changing)

#### `cc/private/hub_repo.bzl`
- The `target` constraint setting and values; platforms and toolchains carry them.

#### `arduino/boardgen`
- `--cc-target` also writes the core's `target_compatible_with`.

#### examples
- multi_toolchain: a second xtensa target and the platform test; arduino_esp8266: `:core_user`; generated cores regenerated.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh multi_toolchain` and `… arduino_esp8266`
**Before:** red commit: `//:esp8266_platform_test` fails (the probe built for `@cc_toolchains//:esp8266` names `xtensa-esp32-elf-gcc`); in arduino_esp8266, `bazel test //...` fails building `//:core_user` for the host.
**After:** both examples pass; `//:core_user` is reported SKIPPED (incompatible) in the host build.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain — scoped; the full suite runs in CI on the ready PR): `bazel --nohome_rc test //arduino/...` (goldens) and `tests/extension_errors_test.sh` (hub), then the examples that exercise the change: multi_toolchain (platform resolution), arduino_esp8266 (core compatibility), and arduino_esp32_2x (a regenerated core still links).

## Acceptance Tests

- **sh_test**: `examples/multi_toolchain` `//:esp8266_platform_test` — the C++ toolchain resolved for `--platforms=@cc_toolchains//:esp8266` is the lx106 one (its compiler path names `xtensa-lx106-elf`), not esp32's
- **example**: `examples/arduino_esp8266`: `bazel test //...` passes with `//:core_user` (a plain `cc_library` on the generated core, no hand-written compatibility) skipped as incompatible on the host
- **existing**: `//arduino/...` goldens and the Arduino examples' tests pass with the regenerated cores

## Technical Debt & Production Readiness

- **Behaviour change for custom platforms carrying generated-core dependents:** a consumer whose `platform()` must accept libraries that depend on a core generated with `--cc-target <name>` adds `@cc_toolchains//:target_<name>` to its constraint values (or uses the hub's `@cc_toolchains//:<name>` platform) — otherwise the core is incompatible with it and its dependents are skipped. A custom platform of only cpu/os still matches every hub toolchain of its platform, exactly as before (the toolchains' discrimination is in `target_settings`, not a hard constraint). The `//cc:toolchain` flag keeps working as before.
- **Reserved target name `any`:** the hub's `target_any` default constraint value reserves the name; `cc.target(name = "any")` fails at extension evaluation with a message naming the collision.

## Decisions & Trade-offs

- **Value name `target_<name>`, not `<name>`**: the hub already declares `platform(name = "<name>")`; a constraint value of the same name would collide.
- **The target name reaches board_gen through the existing `--cc-target` flag** (today used for prelink hooks), recorded in each core's up-to-date test arguments; cores whose recorded arguments lack it get it added. One flag, one meaning: the cc.target this core is built for.
- **The hub repo name `@cc_toolchains` is spelled in the generated core**, as every example already names it; a module that renames the hub regenerates its core with a different label (a later `--hub` flag if anyone needs it).
- **Second xtensa target in multi_toolchain** reuses the lx106 archive pinned by examples/arduino_esp8266 (same URL and sha256, linux-x86_64 only — multi_toolchain is Linux-only in the macOS CI): no new upstream dependency.
- **The toolchain-side discrimination rides in `target_settings`, not `target_compatible_with`** — a hard constraint there breaks every plain host build (Bazel's default platform carries no target value); recorded as a deferred answer.
- **arduino_esp8266 gains the zig host archives and host targets arduino_lora already declares** — Bazel resolves toolchains before evaluating dependencies, so `//:core_user` can only be skipped as incompatible once the host configuration resolves a toolchain; the pins already exist in the repo; recorded as a deferred answer.

## Deferred Answers

| Record | Kind | Decision |
|---|---|---|
| `docs/deferred-answers/2026-11-29-cc-target-constraint-toolchain-side.md` | Technical | the `toolchain()`s discriminate through `target_settings`; a hard `target_<name>` in `target_compatible_with` breaks plain host builds |
| `docs/deferred-answers/2026-11-29-arduino-esp8266-host-toolchain.md` | Technical | arduino_esp8266 reuses the repo's zig pins and declares host targets, so `//:core_user` can be skipped as incompatible on the host |

## Prerequisites — Outcomes

| Record | Verdict | Disposition | Outcome |
|---|---|---|---|
| `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md` | related, not blocking | the generated core's shape; this adds one attribute to `:core` and regenerates with the tool | ➖ **Unchanged** — the record's decisions (the `sdk_libs` filegroup, the link group, raw ld scripts in `data`) are untouched; this change only appends the `target_compatible_with` attribute to the same generated shape, regenerated with the tool as the record requires. Record stays open (awaiting review) |

## References

- Issue: #34
- `cc/private/hub_repo.bzl` per-target selection (`:497-545`), `arduino/cmd/board_gen/main.go:40` (`--cc-target`)
