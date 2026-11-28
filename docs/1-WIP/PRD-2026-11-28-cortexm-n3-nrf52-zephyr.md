# Zephyr on nRF52840 via an exported build - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: Zephyr

## Summary

A consumer can build a Zephyr app with Bazel from a checked-in export of Zephyr's configured build, and test it in Renode.

## Background

The developer chose 'both' for the nRF native stack: nrfx now and Zephyr as a separate node (2026-11-28).

## Proposed Changes

### What's Changing

- A Zephyr example and its generator

### What's Staying the Same

- The `cc` extension API

## Impact Analysis

### Technical Impact

New archives and a generator.

### User Impact

A new example to copy.

## Implementation Plan

1. Pass 2 of `#cortexm` writes the failing acceptance tests listed in the changeset `2026-11-28-cortexm-n3-nrf52-zephyr.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] The Zephyr app prints its line in Renode in CI
- [ ] The export is reproducible (`generated_up_to_date_test`)

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: Zephyr

### Related Documentation

- Changeset: [2026-11-28-cortexm-n3-nrf52-zephyr.md](./2026-11-28-cortexm-n3-nrf52-zephyr.md)
