# The zig family redacts __DATE__/__TIME__/__TIMESTAMP__ like clang and gcc - PRD

**Date**: 2026-11-29
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - change: zig date redaction

## Summary

The zig family gets the same default `args` as clang and gcc: `-Wno-builtin-macro-redefined -D__DATE__="redacted" -D__TIME__="redacted" -D__TIMESTAMP__="redacted"`. zig builds become reproducible, opt builds of sources that expand these macros compile, and arduino_lora drops its local workaround.

## Background

Found by n6 (`docs/code-issues/2026-11-28-zig-family-no-date-redaction.md`): zig embeds the real date, and zig 0.17.1 promotes `-Wdate-time` to an error at `-O2`. The developer chose to close it (gate, 2026-11-29).

## Proposed Changes

### What's Changing

- the zig family's default `args` in `cc/private/families.bzl` (date redaction, matching clang/gcc)

### What's Staying the Same

- Existing callers and families behave as before

## Impact Analysis

### Technical Impact

One family entry in cc/

### User Impact

zig builds are reproducible

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-29-arduino-n10-zig-date-redaction.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `examples/zig` `//:date_redacted_test` — the zig-built `date_probe` prints `redacted redacted` (both modes)
- [ ] `examples/arduino_lora` passes in both modes without its `copts` redaction

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - change: zig date redaction

### Related Documentation

- Changeset: [2026-11-29-arduino-n10-zig-date-redaction.md](./2026-11-29-arduino-n10-zig-date-redaction.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
