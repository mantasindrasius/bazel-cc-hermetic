# Changeset: Move the Arduino framework support to bazel_arduino_framework

**Date**: 2026-11-29
**Status**: 🚧 In Progress
**Type**: Architecture Change
**Behaviour**: changes
**Complexity**: 4 — `bazel_dep` removals (`rules_go`, `gazelle`), public API removed (`//arduino`), six examples and CI matrices

## Workflow

- [wf 1] ✅ 2026-11-29 `/plan-red` Plan — PRD, changeset, initial discovery · this file + PRD + discovery
- [wf 2] ➖ `/plan-red` Red — a removal adds no behaviour to test first; the surviving contract is proven by the existing root tests and the examples in `## Verification` ·
- [wf 3] ⬜ `/green` Green — remove the Arduino code and its wiring #glm ·
  - [ ] Delete `arduino/`, `examples/arduino_*`, `tests/fixtures/arduino_image_format_without_objcopy/`, `go.mod`, `go.sum`
  - [ ] Delete the moved deferred-work records (9 in `docs/deferred-answers/`, 1 in `docs/todo/`; list in the discovery companion)
  - [ ] `MODULE.bazel`: drop `rules_go`, `gazelle`, `go_sdk`, `go_deps`, the `esptool_*` repos; regenerate `MODULE.bazel.lock`
  - [ ] `.github/workflows/ci.yml`, `ci-macos.yml`: drop the Arduino comments and the `arduino` example group
  - [ ] `cc/private/hub_repo.bzl` comments: the `objcopy_<target>` aliases and `FAMILIES_WITH_OBJCOPY` serve rules outside this module (e.g. `bazel_arduino_framework`); no code change
  - [ ] `AGENTS.md`: shared code is `cc/` only; example `bazel test //arduino/...` replaced
  - [ ] `.gitignore`, `.bazelignore`: `.worktrees/`
  - [ ] Acceptance: `bazel build //...` and `bazel test //...` pass
  - [ ] Acceptance: `tests/run_examples.sh esp_idf` and `tests/run_examples.sh stm32_cube` pass (the hub objcopy and shared checks paths)
  - [ ] Acceptance: `tests/extension_errors_test.sh` passes
- [wf 4] ⬜ `/pr-wrap` Wrap — validate, clean up, verification, docs, then open the PR ready #glm ·
  - [ ] Verification executed — result recorded
  - [ ] `docs/features/arduino.md` — delete; `docs/features/toolchains.md`, `README.md`, `docs/architecture.md` — Arduino sections become one pointer to https://github.com/mantasindrasius/bazel-arduino-framework
  - [ ] PRD applied, changelog entry, changeset history entry

## Initial Discovery

See [2026-11-29-move-arduino-out-initial-discovery.md](2026-11-29-move-arduino-out-initial-discovery.md).

## Summary

The Arduino framework support leaves this module for
[`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework). Its history
was carried there with `git filter-repo`; that module pins this one with `git_override` at
`5960394`. This PR removes the code and the wiring here.

## Technical Changes

### State A (Current)

`//arduino` (rules, Go tools, esptool selector), six `examples/arduino_*` workspaces, an Arduino
error fixture, `rules_go`/`gazelle`/Go deps/esptool in `MODULE.bazel`, Arduino CI jobs, Arduino docs.

### State B (Target)

No `arduino` package, no Go, no esptool. The `cc` hub keeps the generic `objcopy_<target>`
aliases and `targets.bzl` (`TARGET_FAMILIES`, `FAMILIES_WITH_OBJCOPY`), and `tests/checks` stays
public — `bazel_arduino_framework` uses both. Docs point Arduino users to the new module.

### Delta (What's Changing)

Deletions listed under `[wf 3]`; `MODULE.bazel` loses two `bazel_dep`s and four repo
declarations; CI loses the `arduino` group; docs lose the Arduino feature doc.

## Verification

**V2 — the surviving contract still holds.** Before (on `5960394`) and after, the same commands pass:

- `bazel build //...` and `bazel test //...` at the root
- `tests/run_examples.sh esp_idf` (xtensa gcc, `tests/checks/esp_image.sh`) and
  `tests/run_examples.sh stm32_cube` (Cortex-M objcopy path)
- `tests/extension_errors_test.sh`
- `git grep -n -e '//arduino' -e 'rules_go' -e esptool -- ':!docs/changelog' ':!docs/changesets'` → only pointers to the new module

The full example suite runs in CI on the ready PR. The new repo's CI proves the moved code builds
against this module.

## Decisions & Trade-offs

- **The hub's objcopy aliases stay.** They are generic (any rule that runs the target toolchain's
  objcopy); removing them would force the new module to reach into hub internals.
- **`tests/checks` stays here** and is referenced cross-module: non-Arduino examples use it too.
- **Pin, not track:** the new module pins this module's commit; a hub change here needs a pin bump
  there.
