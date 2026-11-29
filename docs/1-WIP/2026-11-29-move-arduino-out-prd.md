# Arduino framework support moves to bazel_arduino_framework - PRD

**Date**: 2026-11-29 · **Status**: 🚧 In Progress

## Affected Features

- [Arduino](../features/arduino.md) — removed from this module
- [Toolchains](../features/toolchains.md) — links to the new module

## Summary

The Arduino rules (`arduino_project`, `arduino_firmware`, `arduino_library`, `board_gen`, the image,
OTA and upload rules) leave `bazel_cc_hermetic` and live in their own module,
[`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework), which uses
this module for its C/C++ toolchains.

## Background

`bazel_cc_hermetic` turns compiler archives into hermetic toolchains. The Arduino support is a
framework on top of those toolchains: it brings a Go tool chain (`rules_go`, `gazelle`), esptool
binaries and six slow example workspaces that every consumer of the toolchain rules pays for.

## Proposed Changes

### What's Changing

- `@bazel_cc_hermetic//arduino` is gone. Consumers change `@bazel_cc_hermetic//arduino:defs.bzl` to
  `@bazel_arduino_framework//arduino:defs.bzl` and add `bazel_dep(name = "bazel_arduino_framework")`.
- This module no longer depends on `rules_go` and `gazelle`, and no longer fetches esptool.

### What's Staying the Same

- The `cc` extension and its hub, including the `objcopy_<target>` aliases and `targets.bzl`
  (`FAMILIES_WITH_OBJCOPY`), which `bazel_arduino_framework` reads.
- `tests/checks/*.sh`, public, used by both modules.

## Impact Analysis

### Technical Impact

Smaller dependency graph for the root module; CI drops the six `arduino_*` example jobs.

### User Impact

A breaking label move for Arduino users; no change for toolchain-only users.

## Implementation Plan

One PR here (remove), the new repo's `main` (add). See the changeset.

## Acceptance Criteria

- `git grep -n arduino/` finds no build file or `.bzl` file in this repo that loads `//arduino`.
- `bazel build //...` and `bazel test //...` pass; `esp_idf` and `stm32_cube` pass.
- The new repo's CI builds its Arduino examples against this module.

## References

### Affected Features (Complete List)

`docs/features/arduino.md`, `docs/features/toolchains.md`

### Related Documentation

`docs/architecture.md`, `README.md`
