# nRF52840 firmware with nrfx - PRD

**Date**: 2026-11-28
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - add: nRF52 example

## Summary

A consumer can build nRF52840 firmware from nrfx and test it in Renode.

## Background

The developer chose nrfx + CMSIS as the native nRF52 stack now, and Zephyr as a later node (2026-11-28).

## Proposed Changes

### What's Changing

- An nRF52 example

### What's Staying the Same

- The `cc` extension API

## Impact Analysis

### Technical Impact

New archives only.

### User Impact

A new example to copy.

## Implementation Plan

1. Pass 2 of `#cortexm` writes the failing acceptance tests listed in the changeset `2026-11-28-cortexm-n2-nrf52-nrfx.md`.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] The firmware prints its line in Renode in CI

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - add: nRF52 example

### Related Documentation

- Changeset: [2026-11-28-cortexm-n2-nrf52-nrfx.md](./2026-11-28-cortexm-n2-nrf52-nrfx.md)
