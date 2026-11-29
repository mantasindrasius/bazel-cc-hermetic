# Changeset: arduino_project builds non-ESP boards: an image-format choice (ESP image, plain .bin/.hex, none)

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 2 — one macro and one rule in arduino/firmware.bzl, two examples switch to the macro

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — base pr-8-arduino: #28/#29 CI green (41/41, 44/44)
- [wf 2] ✅ 2026-11-29 `/plan-pr-stack` Red — acceptance and failing tests, committed · both examples fail at loading on the `image_format` stub
  - [x] Failing tests written and failing for the right reason — `arduino_project: image_format = "bin"/"hex" is not implemented yet` (tmp logs)
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-29 `/green #glm` Green — implement until every red test passes · 2/2 acceptance green @ 77c3f2b
  - [x] Milestone 1: `image_format` and the objcopy image rule — `arduino_objcopy_image` + the hub's `objcopy_<target>` aliases (`77c3f2b`); `//arduino/...` 14/14
  - [x] Milestone 2: arduino_stm32 and arduino_nrf52 use the macro (the Red commit switched them); todo record deleted
  - [x] Acceptance: `//:sketch_bin_test` (arduino_stm32) — PASSED; `sketch.bin` word 0 = the initial SP (0x20020000), word 1 = the Thumb reset handler (0x08019ef1)
  - [x] Acceptance: `//:sketch_hex_test` (arduino_nrf52) — PASSED; first data record at 0x00026000
  - [x] Acceptance: ESP examples unchanged — arduino_esp32 8/8, arduino_esp32_2x 4/4, arduino_esp8266 5/5, arduino_lora 5/5, multi_toolchain pass; full `run_examples.sh` suites (test, test -c opt, build --force_pic) for both switched examples
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — `image_format`
  - [ ] `docs/changesets/2026-11-29-arduino-n9-arduino-project-image-formats.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-29-arduino-n9-arduino-project-image-formats-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **9 of 11** · #pending
**Branch**: `pr-9-arduino` · **Base**: `pr-8-arduino`
**Successor**: `pr-10-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The macro gap was found by n7/n8 and recorded as a todo; closing it is one rule change plus the two call sites.

### Owned API surface

- `arduino_project(..., image_format = "esp" | "bin" | "hex" | "none")` in `arduino/firmware.bzl` (default `"esp"`, today's behaviour)
- a `arduino_objcopy_image` rule (or an `image_format` attr on `arduino_firmware`) that runs the target toolchain's objcopy
- `examples/arduino_stm32` and `examples/arduino_nrf52` use the macro

### Green wave

**Wave:** 4 of 4
**Node:** n9 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n10, n11
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n7 (#28) → n8 (#29), n9      n8 (#29) → n9, n11      n10 → (none; needs only main)
    (n1–n6 merged into main)

### Greenable independently?

**no — blocked by n7 (#28) and n8 (#29)**: the two examples it switches to the macro arrive with them. Both are green and approved.

### Trunk-merge safety

**When this PR merges alone:** The ESP examples' targets are unchanged (default `image_format = "esp"`); their tests are the proof.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `arduino_project`, `arduino_firmware` | n3 (#17, merged) | finished | extends them |
| `examples/arduino_stm32` | n7 (#28) | finished (approved) | switches it to the macro |
| `examples/arduino_nrf52` | n8 (#29) | finished (approved) | switches it to the macro |

**Greenable independently?** **no — blocked by n7 (#28) and n8 (#29)**: the two examples it switches to the macro arrive with them. Both are green and approved.

## Prerequisites

Cross-check (`/add-to-pr-stack` Step 2b) of `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` on `pr-8-arduino` (the stack tail) and `main`:

| Record | Verdict | Outcome |
|---|---|---|
| `docs/todo/2026-11-28-arduino-project-esp-image-only.md` (on `pr-7-arduino`) | **closed by this node** | ✅ **Resolved** — `arduino_project(image_format = "bin"/"hex"/"none")` and `arduino_objcopy_image` in `77c3f2b`; both examples on the macro; record deleted with this row's commit |
| `docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` (on `main`, from #23) | **not related — n10** | ➖ **Unchanged** — this change touched no compiler family code |
| `docs/code-issues/2026-11-28-stm32-renode-uart-timeout-under-load.md` (on `pr-8-arduino`) | **not related — n11** | ➖ **Unchanged** — untouched |
| `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md` | not related — closed by #bzlmod n13 (#22) | ➖ **Unchanged** — untouched |
| `docs/deferred-answers/*` (Awaiting review / supervisor) | not related — no open answer touches this node's files | ➖ **Unchanged** — untouched |

The developer chose **continue** for these three records at the `#arduino` open-records gate (2026-11-29); each closes in its own node. No restructure prerequisite.

## Affected Files and Docs

| File | Change |
|---|---|
| `arduino/firmware.bzl` | image-format choice |
| `examples/arduino_stm32/BUILD.bazel` | macro instead of the hand expansion; `:sketch_bin_test` |
| `examples/arduino_nrf52/BUILD.bazel` | macro instead of the hand expansion; `:sketch_hex_test` |
| `docs/todo/2026-11-28-arduino-project-esp-image-only.md` | deleted at green |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-29-arduino-n9-arduino-project-image-formats.md](./PRD-2026-11-29-arduino-n9-arduino-project-image-formats.md)

## Summary

`arduino_project` gains `image_format`: `esp` (today's esptool image, the default), `bin` / `hex` (objcopy from the target's own toolchain), or `none` (no image targets). STM32duino and Adafruit nRF52 use the macro instead of a hand-written expansion.

## Background

n7 (STM32duino) and n8 (Adafruit nRF52) expanded `arduino_project` by hand, because its `arduino_firmware` builds only ESP images (`docs/todo/2026-11-28-arduino-project-esp-image-only.md`). The developer chose to close it (gate, 2026-11-29).

## Scope

In: the macro, the objcopy image rule, the two examples. Out: upload for non-ESP boards (no `_upload`/`_ota` targets are created for `bin`/`hex`/`none`).

## Technical Changes

### State A (Current)

- `arduino_project` always creates `arduino_firmware` targets, which accept only `chip = esp32|esp8266`.
- `examples/arduino_stm32` and `examples/arduino_nrf52` repeat the macro's `_sketch`/`_elf` targets by hand.

### State B (Target)

- `arduino_project(image_format = "bin")` on the STM32 example creates `:sketch_sketch`, `:sketch_elf` and `:sketch` (= `sketch.bin`, raw flash bytes whose first word is the initial stack pointer); `"hex"` on the nRF52 example creates `sketch.hex`; `"none"` creates only `_sketch`/`_elf`.
- ESP examples: unchanged targets and outputs.

### Delta (What's Changing)

#### `arduino/firmware.bzl`
- `image_format` on `arduino_project`; the objcopy image rule.

#### `examples/arduino_stm32`, `examples/arduino_nrf52`
- The macro replaces the hand expansion; one image test each.

## Verification

**Method:** V1-fail→pass
**Command:** `BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh arduino_stm32` and `… arduino_nrf52`, plus `arduino_esp32`, `arduino_esp32_2x`, `arduino_esp8266`, `arduino_lora` unchanged
**Before:** red commit: both examples fail at loading on the `image_format` stub (`not implemented`).
**After:** all pass; ESP examples' tests unchanged.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): The two switched examples, the four ESP examples (unchanged behaviour), and `bazel test //arduino/...` (CI does not run the root module).

## Acceptance Tests

- **sh_test**: `examples/arduino_stm32` `//:sketch_bin_test` — `sketch.bin` exists, is non-empty, and its first 4 bytes equal the ELF's initial stack pointer (the vector table at 0x08000000)
- **sh_test**: `examples/arduino_nrf52` `//:sketch_hex_test` — `sketch.hex` is Intel HEX whose first data record addresses the application start (0x00026000)
- **existing**: the ESP examples' tests pass unchanged

## Technical Debt & Production Readiness

- No upload targets for non-ESP boards (out of scope).

## Decisions & Trade-offs

- **Default stays `esp`**: existing callers are unchanged.
- **objcopy from the target toolchain** (the `cc.target`'s own tool), never a host objcopy.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
