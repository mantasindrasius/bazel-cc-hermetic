# Generic hermetic C++ toolchains (cc extension, zig) - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - new: the `cc` module extension, families, features, `platform_binary`

## Summary

Consumers declare compiler archives and targets in `MODULE.bazel`; the module registers hermetic rule-based C++ toolchains for them. zig is the first family.

## Background

No existing project gives one API for any compiler archive (design § Intent). The rule-based API in rules_cc 0.2.x is the supported way to define toolchains; the extension generates it so users declare data, not toolchain rules.

## Proposed Changes

### What's Changing

- New public API: `cc` extension (`archive`, `compiler`, `target`), `platform_binary`.
- New: zig family; toolchain features `fastbuild`/`dbg`/`opt`, PIC, static C++ runtime, `freestanding`.
- New: `examples/zig`, `README.md`.

### What's Staying the Same

- Nothing to keep: the old WORKSPACE macros were removed in n1.

## Impact Analysis

### Technical Impact

- `cc/` package; generated repos; `rules_cc` rule-based API.
- CI on GitHub Actions (Linux).

### User Impact

- Consumers add `bazel_dep(name = "bazel_cc_hermetic")` and the extension calls; only the root module may declare toolchains.
- No migration: there were no consumers of the old macros.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n2-cc-extension-zig.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A root module declares zig and gets working host, cross and freestanding toolchains ([Toolchains](../features/toolchains.md))
- [ ] Non-root use and bad names fail with clear messages
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - new: the `cc` module extension, families, features, `platform_binary`

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n2-cc-extension-zig.md](./2026-11-28-bzlmod-n2-cc-extension-zig.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
