# Arduino .ino sketches build like the Arduino IDE builds them - PRD

**Date**: 2026-11-29
**PRD Type**: New feature

## Affected Features

- **Primary Feature**: [Arduino](../features/arduino.md) - change: `.ino` sketches (`arduino_sketch`, `.ino` in `arduino_project.srcs`)

## Summary

A sketch written for the Arduino IDE (`blink.ino`, maybe with more `.ino` tabs) builds unchanged.
`arduino_project(srcs = ["blink.ino", "helpers.ino"])` accepts `.ino` files, and a public
`arduino_sketch(name, srcs, main)` rule turns `.ino` files into one generated `.cpp` for plain
`cc_binary` users. The conversion does what the Arduino builder does: main `.ino` first, the others
alphabetically, `#include <Arduino.h>` prepended, prototypes for functions used before their
definition, `#line` directives so compiler errors point at the `.ino` lines.

## Background

Issue #13 requirement 6 ("accept `.ino` sources … or document that sketches must be `.cpp`"); the
developer chose `.ino` support (`#issue-sweep` interview, 2026-11-29). The other requirements of #13
shipped in the `#arduino` stack.

## Proposed Changes

### What's Changing

- `arduino_sketch(name, srcs, main = None)` in `//arduino:defs.bzl` — output `<name>.cpp`. `main` defaults to the `srcs` entry named `<name>.ino`, else the first.
- `arduino_project`: `.ino` entries of `srcs` go through an internal `arduino_sketch` (`main` = `<name>.ino` if present); other entries pass through unchanged.
- A Go converter `//arduino/sketch` (+ `cmd/ino_to_cpp`), no ctags and no new dependency.

### What's Staying the Same

- `.cpp`/`.c`/`.S`/`.h` sources build exactly as before; `arduino_project` without `.ino` files creates the same targets.

## Impact Analysis

### Technical Impact

New Go package and rule under `arduino/`; `arduino_project` gains the `.ino` split.

### User Impact

IDE sketches migrate without renaming to `.cpp` or hand-writing prototypes.

## Implementation Plan

1. Pass 2 of `#issue-sweep` writes the stubs and failing tests listed in the changeset.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] Golden tests: two `.ino` files merge in Arduino order with `#include <Arduino.h>`, prototypes and `#line` directives
- [ ] A function already declared, a `static` function, a function with default arguments and a function inside a namespace/class are handled as specified in the changeset
- [ ] `examples/arduino_stm32`: an `.ino` sketch (two tabs, a function called before its definition) runs in QEMU and prints its UART line
- [ ] `examples/arduino_stm32`: `arduino_project` with `.ino` `srcs` builds its ELF for the STM32 target

## References

### Affected Features (Complete List)

- [Arduino](../features/arduino.md) - change: `.ino` sketches

### Related Documentation

- Changeset: [2026-11-29-issue-sweep-n3-ino-sketches.md](./2026-11-29-issue-sweep-n3-ino-sketches.md)
- Issue: https://github.com/mantasindrasius/bazel-cc-hermetic/issues/13
