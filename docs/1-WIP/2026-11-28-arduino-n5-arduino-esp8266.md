# Changeset: `examples/arduino_esp8266` — esp8266 3.0.2 on xtensa-lx106 with a generated core, WiFi and PubSubClient, flashable image

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — a new gcc toolchain (lx106) on two hosts, linker-script prelink generation, a generated core, firmware via `elf2bin`

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [ ] Build and baseline healthy (Step 7)
- [wf 2] ⬜ `/plan-pr-stack` Red — acceptance and failing tests, committed ·
  - [ ] Failing tests written and failing for the right reason
  - [ ] Tests committed with the changeset
- [wf 3] ⬜ `/green #glm` Green — implement until every red test passes ·
  - [ ] Milestone 1: archives (core 3.0.2, lx106 toolchain, both hosts)
  - [ ] Milestone 2: prelink support in `board_gen`; generated core BUILD checked in
  - [ ] Milestone 3: sketch via `arduino_project`
  - [ ] Milestone 4: green
  - [ ] Acceptance: `//:sketch_elf_test`
  - [ ] Acceptance: `//:firmware_image_test`
  - [ ] Acceptance: `//:prelink_ld_test`
  - [ ] Acceptance: `//:generated_core_up_to_date_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — ESP8266 recipe
  - [ ] `docs/changesets/2026-11-28-arduino-n5-arduino-esp8266.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n5-arduino-esp8266-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **5 of 5** · #pending
**Branch**: `pr-5-arduino` · **Base**: `pr-4-arduino`
**Successor**: `none — top of stack`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The issue's second acceptance example: ESP8266, whose core needs a prelink step (`.ld.h` → `.ld`) the generator must express.

### Owned API surface

- `examples/arduino_esp8266/`: esp8266 3.0.2 core, `xtensa-lx106-elf` 3.0.4-gcc10.3 (both hosts), the generated core BUILD incl. the prelink linker-script generation, a WiFi + PubSubClient sketch via `arduino_project` (ESP8266 `elf2bin` path)
- any `board_gen` extension the prelink recipe needs (a `genrule` in the generated BUILD)

### Green wave

**Wave:** 3 of 3
**Node:** n5 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** n4
**Blocks:** nothing

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**no — blocked by n2 and n3** (generator, `arduino_project`).

### Trunk-merge safety

**When this PR merges alone:** A new example only; CI gains `example (arduino_esp8266)`.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `board_gen`, `arduino_library` | n2 | finished when this node starts green | uses / extends for prelink |
| `arduino_project` (ESP8266 `elf2bin`) | n3 | finished | uses it |

**Greenable independently?** **no — blocked by n2 and n3** (generator, `arduino_project`).

## Affected Files and Docs

| File | Change |
|---|---|
| `examples/arduino_esp8266/**` | new |
| `arduino/board_gen` | prelink recipe support, if needed |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)


## Summary

Build an ESP8266 sketch with WiFi and PubSubClient on esp8266 3.0.2 / lx106 into a flashable image, with a generated core BUILD that includes the linker-script prelink step.

## Background

Issue #13 requirement 3 and acceptance (woodstalk's mqtt_touch_relay).

## Scope

In: the example, both hosts, prelink support in the generator. Out: OTA in CI.

## Technical Changes

### State A (Current)

- No ESP8266 support.

### State B (Target)

- `examples/arduino_esp8266` produces a `.bin` from a generated core.

### Delta (What's Changing)

#### `examples/arduino_esp8266`
- **Tests**: see Acceptance Tests.

## Verification

**Method:** V1-fail→pass
**Command:** `tests/run_examples.sh arduino_esp8266`
**Before:** recorded in pass 2 (commit 2).
**After:** exits 0.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `tests/run_examples.sh arduino_esp8266`.

## Acceptance Tests

- **sh_test**: the sketch ELF is Xtensa and defines `_Z5setupv`, `_Z4loopv` and a WiFi + PubSubClient symbol (`//:sketch_elf_test`)
- **sh_test**: the `.bin` has a valid ESP8266 image header (magic `0xE9`) (`//:firmware_image_test`)
- **sh_test**: the generated `eagle.app.v6.common.ld` is produced from the core's `.ld.h` (`//:prelink_ld_test`)
- **sh_test**: re-running `board_gen` reproduces the checked-in core BUILD (`//:generated_core_up_to_date_test`)

## Technical Debt & Production Readiness

- Only `esp8266_nodemcu`-style boards tested.

## Decisions & Trade-offs

- **Pins** from the esp8266 3.0.2 package index, chosen in pass 2.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
