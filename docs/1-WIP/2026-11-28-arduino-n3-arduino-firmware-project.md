# Changeset: `arduino_firmware` and the thin `arduino_project` macro — flashable `.bin`, `bazel run` upload and OTA

**Date**: 2026-11-28
**Status**: 🚧 In Progress
**Type**: Feature
**Behaviour**: adds
**Complexity**: 4 — two public rules and a macro, a hermetic esptool per host, and an OTA client in the Go tool

## Workflow

- [wf 1] ✅ 2026-11-28 `/plan-pr-stack` Plan — PRD, changeset, initial discovery · PRD + this file — `cf2ca22` (commit 1)
  - [x] Record initial discovery
  - [x] Cross-check docs/todo/ and docs/code-issues/
  - [x] Create/update PRD documentation
  - [x] Create changeset
  - [x] Build and baseline healthy (Step 7) — root `bazel build //...` passes (n1 + n2 stubs inherited)
- [wf 2] ✅ 2026-11-28 `/plan-pr-stack` Red — acceptance and failing tests, committed · OTA + parttool go_tests and the image/layout/project tests in `examples/arduino_esp32` and `examples/multi_toolchain`, failing on the stubs — commit 2
  - [x] Failing tests written and failing for the right reason
  - [x] Tests committed with the changeset
- [wf 3] ✅ 2026-11-28 `/green #glm` Green — implement until every red test passes · 10/10 `//arduino/...`, `examples/arduino_esp32` 8/8 in both modes, `examples/multi_toolchain` 12/12 tests in both modes and the `--force_pic` mode with the non-PIC esp32 sketch family excluded, `build //...` green — resumed onto the rebased base `6c18d35` after the supervisor answered the 0b halt
  - [x] Milestone 1: esptool per host
  - [x] Milestone 2: `arduino_firmware`
  - [x] Milestone 3: OTA client + runnable upload/OTA rules
  - [x] Milestone 4: `arduino_project` macro; examples/arduino_esp32 uses it
  - [x] Acceptance: `//:firmware_image_test`
  - [x] Acceptance: `//:firmware_layout_test`
  - [x] Acceptance: `//arduino/ota:ota_test`
  - [x] Acceptance: `//:project_targets_test` (examples/arduino_esp32)
  - [x] Acceptance: `//arduino/parttool:parttool_test`
  - [x] Acceptance: `examples/multi_toolchain` `//:shared_esp32_elf_test`, `//:shared_esp32_links_shared_test`, `//:shared_esp32_image_test`
  - [x] Deviations the rebase surfaced, both test-fixture fixes with the implementation proven by the sibling tests: `lib/shared.cc` uses `snprintf`, not `std::snprintf` (the xtensa gcc 5.2.0's libstdc++ over newlib does not lift C99 names into std), and `//:shared_esp32_image_test` checks the app at 0x10000 like `arduino_esp32`'s `firmware_image_test`; `run_examples.modes` excludes the non-PIC esp32 sketch family from the `--force_pic` mode (the 1.0.6 core's prebuilt ESP-IDF libraries are not PIC), as `arduino_esp32`'s modes file already documents
- [wf 4] ⬜ `/pr-wrap #glm` Wrap — validate, clean up, verification, docs, then open the PR ready ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — firmware, project, upload, OTA
  - [ ] `docs/changesets/2026-11-28-arduino-n3-arduino-firmware-project.md` — write the history entry

## Initial Discovery

Full codebase exploration that grounded this plan: [initial-discovery.md](./2026-11-28-arduino-n3-arduino-firmware-project-initial-discovery.md).

State A below is distilled from that file. Do not duplicate grep traces or file dumps here.

## Stack Context

**Stack**: Arduino board support and multi-toolchain wrappers (issue #13) · slug **`#arduino`** — this PR is **3 of 5** · [#17](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/17)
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
- OTA client in Go (`arduino/ota`, espota protocol, with `arduino/ota/cmd/arduino_ota`), no Python
- `arduino/firmware.bzl` (re-exported by `//arduino:defs.bzl`): the rules and the macro; `merge`/`eboot` attributes and a `<name>_app` (app-only image, for OTA)
- `arduino/parttool` (Go replacement for `gen_esp32part.py`, `arduino/parttool/cmd/gen_esp32part`), golden partition tables made by the 1.0.6 core's own script
- `tests/checks/esp_image.sh` (ESP image header/segments/checksum, POSIX `od`/`awk`)
- `examples/multi_toolchain`: the ESP32 sketch that uses the workspace's shared `//lib:shared` through `arduino_project` (developer request: one `cc_library` across host, ARM, WASI and Arduino)

### Green wave

**Wave:** 2 of 3
**Node:** n3 — this PR's position in the stack, the identity the rest of this section uses
**Concurrent with:** none — this node is alone in its wave
**Blocks:** n4, n5 (their sketches use `arduino_project`)

Real dependency edges, as opposed to the branch line:

    n1 → n3      n2 → n4, n5      n3 → n4, n5

### Greenable independently?

**no — blocked by n1** (`pr-1-arduino`): `arduino_project` builds its ELF with `cc_target_binary`.

**Tree correction (green step 0b, 2026-11-28):** the wave plan said `cc_target_binary` is
"finished when this node starts green", but `origin/pr-2-arduino` — the base this node rebases
onto — was cut from `pr-1-arduino` before n1's green landed: `cc/defs.bzl` there still carried
the `TODO(pr-1)` stubs. The tree wins; the wave line above was wrong. Green proceeded on the
given base (everything n3 owns is implemented and `//arduino/...` was green), and the row halted ⛔
on the acceptance tests that need the predecessor's behaviour — recorded in
`docs/deferred-answers/2026-11-28-arduino-n3-base-predates-n1-green.md`. The supervisor answered:
n1 is merged into main (`6318583`) and the base was rebased to `6c18d35` (n2's own commits on
main), so this node rebased onto it and resumed — nothing built on a wrong pick.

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
**Before:** recorded 2026-11-28 (commit 2): `bazel test //arduino/ota/... //arduino/parttool/...` — 2/2 FAILED on the `Upload`/`FromCSV` stubs (`not implemented`); `examples/arduino_esp32` and `examples/multi_toolchain` fail at loading on the `arduino_project` stub (`Error in fail: not implemented`, `TODO(pr-3)`).
**After:** image checks and the OTA protocol test pass; a real upload is documented, not run in CI.

## Testing Plan

### Testing Strategy

**The PR's tests** (`AGENTS.md` § Toolchain): `.bin` byte checks (ESP image magic `0xE9`, segment count, checksum byte); OTA `go_test` against an in-process fake device; analysis test that `arduino_project` creates its four targets.

## Acceptance Tests

- **sh_test**: the `.bin` of the 1.0.6 sketch starts with ESP image magic `0xE9` and has a valid header (`examples/arduino_esp32` `//:firmware_image_test`)
- **sh_test**: the merged ESP32 image places bootloader, partitions, `boot_app0` and app at their offsets (`//:firmware_layout_test`)
- **go_test**: OTA client completes the espota handshake and transfer with a fake device, incl. password auth (`//arduino/ota:ota_test`)
- **sh_test**: `arduino_project` creates `<name>`, `<name>_elf`, `<name>_app`, `<name>_upload`, `<name>_ota` and the upload/OTA launchers are executable (`examples/arduino_esp32` `//:project_targets_test`)
- **go_test**: the Go `gen_esp32part` reproduces the 1.0.6 script's partition tables (`//arduino/parttool:parttool_test`)
- **sh_test**: in `examples/multi_toolchain`, the ESP32 sketch built through `arduino_project` links the workspace's shared `//lib:shared` (Xtensa ELF `//:shared_esp32_elf_test`, the library's report string in it `//:shared_esp32_links_shared_test`, a valid image `//:shared_esp32_image_test`)

## Technical Debt & Production Readiness

- Real flashing is not tested in CI.

## Decisions & Trade-offs

- **Go `parttool` instead of Python `gen_esp32part.py`**, and **OTA in Go**: no Python on any host.
- **ESP8266 image**: esp8266's own `elf2bin.py` is Python; esptool's `elf2image --chip esp8266` writes irom0 as a separate file instead of inside the image at 0x1000, so green assembles elf2bin.py's layout from esptool's outputs (n5's layout test checks it).
- **The ESP32 sketch in `examples/multi_toolchain`** (developer request 2026-11-28): the same `//lib:shared` as the host, aarch64 and WASI builds; the core BUILD there is a copy of `examples/arduino_esp32`'s hand-written 1.0.6 one (generated cores come with n4/n5).
- **OTA in Go**, not espota.py: no Python on any host.
- **esptool standalone binaries** (v5.7.0) per host instead of Python esptool.

## Deferred Answers

- `docs/deferred-answers/2026-11-28-arduino-n3-base-predates-n1-green.md` — the base branch
  predates n1's green; green proceeded on it and the row halts on the tests that need
  `cc_target_binary`'s real behaviour (Technical).

## References

- Design: `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md`
- rules_cc rule-based toolchain API: `@rules_cc//cc/toolchains` (rules_cc `docs/toolchain_api.md`)
