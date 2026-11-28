# Changeset: `arduino_firmware` and the thin `arduino_project` macro — flashable `.bin`, `bazel run` upload and OTA

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — two public rules and a macro, a hermetic esptool per host, and an OTA client in the Go tool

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
  - [ ] Milestone 1: esptool per host
  - [ ] Milestone 2: `arduino_firmware`
  - [ ] Milestone 3: OTA client + runnable upload/OTA rules
  - [ ] Milestone 4: `arduino_project` macro; examples/arduino_esp32 uses it
  - [ ] Acceptance: `//:firmware_image_test`
  - [ ] Acceptance: `//:firmware_layout_test`
  - [ ] Acceptance: `//arduino/ota:ota_test`
  - [ ] Acceptance: `//arduino:project_targets_test`
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — firmware, project, upload, OTA
  - [ ] `docs/changesets/2026-11-28-arduino-n3-arduino-firmware-project.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n3-arduino-firmware-project-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **3 of 5** · #pending
**Branch**: `pr-3-arduino` · **Base**: `pr-2-arduino`
**Successor**: `pr-4-arduino`. This PR's own GitHub URL is recorded here after submit.
**Kind**: feature · behaviour-adds — the `Type` from the header
**Workflow**: preset `feature` · planned by `/plan-pr-stack` (run by `/yolo-pr-stack #glm`, issue #13) · pass-2 = stubs + failing acceptance tests (`/plan-red` steps 7–9) — the rows themselves are this changeset's `## Workflow`

Why the boundary falls here: The developer's "thin wrappers": everything Arduino-specific a user writes is `arduino_project`, which expands to ordinary targets (`cc_target_binary`, `arduino_firmware`, runnable upload/OTA).

### Owned API surface

- `//arduino:defs.bzl`: `arduino_firmware(name, binary, core, …)` — ESP32: `esptool elf2image` + merge with partitions `.bin`, bootloader and `boot_app0`; ESP8266: `elf2bin`; outputs `.bin`
- `arduino_project(name, srcs, core, target, libraries = [], deps = [], …)` — thin macro: `<name>_elf` (`cc_target_binary`), `<name>` (`arduino_firmware`), `<name>_upload` and `<name>_ota` (runnable)
- `arduino_upload` / `arduino_ota` runnable rules: `bazel run :x_upload -- --port <dev>`, `bazel run :x_ota -- --host <ip> [--port] [--password]`
- esptool v5.7.0 standalone binaries per host (linux-x86_64, macos-aarch64, macos-x86_64) as a module extension or archive repos
- OTA client in the Go tool (`arduino/ota`, espota protocol), no Python

### Green wave

**Wave:** 2 of 3
**Node:** n3 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** n4, n5 (their sketches use `arduino_project`)

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**no — blocked by n1** (`pr-1-arduino`): `arduino_project` builds its ELF with `cc_target_binary`.

### Trunk-merge safety

**When this PR merges alone:** Additive rules; `examples/arduino_esp32` gains a firmware/upload target and stays green.

## Inherited Dependencies — do not implement here

Symbols this PR builds on that a **predecessor owns**. They arrive as stubs or as finished code depending on the predecessor's state; implementing them here would collide with the PR that owns them.

| Symbol / module | Owned by | State during this PR's green | What this PR does |
|---|---|---|---|
| `cc_target_binary`, per-target platforms | n1 | finished when this node starts green (wave order) | uses them |
| Go toolchain setup (rules_go) | n2 | finished or in progress | reuses it for the OTA client |

**Greenable independently?** **no — blocked by n1** (`pr-1-arduino`): `arduino_project` builds its ELF with `cc_target_binary`.

## Affected Files and Docs

| File | Change |
|---|---|
| `arduino/defs.bzl`, `arduino/private/**` | firmware, project, upload, OTA |
| `arduino/ota/**` | Go OTA client + test |
| `MODULE.bazel` | esptool archives |
| `examples/arduino_esp32/` | `arduino_project` target + `.bin` tests |

## Related Feature Documentation

- Issue: [#13 Arduino board support](https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13) — requirements; plan approved in the #arduino interview, 2026-11-28
- Toolchain design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
- PRD: [PRD-2026-11-28-arduino-n3-arduino-firmware-project.md](./PRD-2026-11-28-arduino-n3-arduino-firmware-project.md)

## Summary

Make Arduino builds flashable: `arduino_firmware` turns a sketch ELF into a `.bin` with a hermetic esptool, and the thin `arduino_project` macro gives a user one target that expands to the ELF, the image and runnable upload/OTA targets.

## Background

Issue #13 requirement 4 and the developer's thin-wrapper direction.

## Scope

In: the rules, the macro, esptool per host, the OTA client, `examples/arduino_esp32` firmware. Out: running an upload in CI (documented only).

## Technical Changes

### State A (Current)

- An ELF is the end product (`examples/arduino_esp32`); no image, no upload.

### State B (Target)

- `arduino_project(name = "blink", …)` yields `:blink` (`.bin`), `:blink_elf`, `:blink_upload`, `:blink_ota`.

### Delta (What's Changing)

#### `arduino/`
- **API**: `arduino_firmware`, `arduino_project`, `arduino_upload`, `arduino_ota`; OTA client.

## Verification

**Method:** V1-fail→pass
**Command:** `bazel test //arduino/...` and `tests/run_examples.sh arduino_esp32`
**Before:** recorded in pass 2 (commit 2).
**After:** image checks and the OTA protocol test pass; a real upload is documented, not run in CI.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `.bin` byte checks (ESP image magic `0xE9`, segment count, checksum byte); OTA `go_test` against an in-process fake device; analysis test that `arduino_project` creates its four targets.

## Acceptance Tests

- **sh_test**: the `.bin` of the 1.0.6 sketch starts with ESP image magic `0xE9` and has a valid header (`examples/arduino_esp32` `//:firmware_image_test`)
- **sh_test**: the merged ESP32 image places bootloader, partitions, `boot_app0` and app at their offsets (`//:firmware_layout_test`)
- **go_test**: OTA client completes the espota handshake and transfer with a fake device, incl. password auth (`//arduino/ota:ota_test`)
- **analysis test**: `arduino_project` creates `<name>`, `<name>_elf`, `<name>_upload`, `<name>_ota` and the upload targets are executable (`//arduino:project_targets_test`)

## Technical Debt & Production Readiness

- Real flashing is not tested in CI.

## Decisions & Trade-offs

- **OTA in Go**, not espota.py: no Python on any host.
- **esptool standalone binaries** (v5.7.0) per host instead of Python esptool.

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
