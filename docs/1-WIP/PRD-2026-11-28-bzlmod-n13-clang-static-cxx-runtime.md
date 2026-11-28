# clang static C++ runtime - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: clang with a static C++ runtime

## Summary

clang targets can link the C++ runtime statically from a gcc install archive, and a test proves it.

## Background

The developer answered the `#bzlmod` open-records gate on 2026-11-28: continue all three open todo records ("let's fix those issues even if something is being retired"). This node closes `docs/todo/2026-11-28-clang-static-cxx-runtime-untested.md`: the Debian sysroot has no `libstdc++.a`, so `static_cxx_runtime = True` was never exercised for clang.

## Proposed Changes

### What's Changing

- A static clang target in `examples/clang`.

### What's Staying the Same

- The dynamic `linux_x86_64` target.

## Impact Analysis

### Technical Impact

`examples/clang`; `cc/private` only if needed.

### User Impact

Consumers see a working recipe for fully static C++ runtimes with clang.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] `//:static_cxx_runtime_test` passes
- [ ] `//:hello_static_test` passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: clang with a static C++ runtime

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md](./2026-11-28-bzlmod-n13-clang-static-cxx-runtime.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
