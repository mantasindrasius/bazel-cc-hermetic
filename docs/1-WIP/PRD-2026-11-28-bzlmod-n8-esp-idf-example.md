# ESP-IDF example - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: ESP-IDF recipe (prebuilt IDF 5 libraries, gcc 15)

## Summary

A pure ESP-IDF app builds and links hermetically with Espressif's current toolchain.

## Background

The developer asked for ESP-IDF support with an example (2026-11-28, `/add-to-pr-stack`). Of the three ways (prebuilt IDF libraries, building IDF from source, wrapping idf.py), they chose the prebuilt libraries: one PR, hermetic, no Python environment.

## Proposed Changes

### What's Changing

- New `examples/esp_idf`.

### What's Staying the Same

- The `cc` API.

## Impact Analysis

### Technical Impact

- Example workspace only; one macOS CI exclusion.

### User Impact

- Consumers have a working ESP-IDF recipe.

## Implementation Plan

1. Pass 2 of `#bzlmod` writes the failing acceptance tests listed in the changeset `2026-11-28-bzlmod-n8-esp-idf-example.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] An IDF app links into an Xtensa ELF ([Toolchains](../features/toolchains.md))
- [ ] Every acceptance test in the changeset passes

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: ESP-IDF recipe (prebuilt IDF 5 libraries, gcc 15)

### Related Documentation

- Changeset: [2026-11-28-bzlmod-n8-esp-idf-example.md](./2026-11-28-bzlmod-n8-esp-idf-example.md)
- Design: [bzlmod modernization design](../superpowers/specs/2026-11-28-bzlmod-modernization-design.md)
