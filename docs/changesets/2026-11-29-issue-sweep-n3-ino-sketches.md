# `.ino` sketches build through `arduino_sketch` and `arduino_project`

**Date:** 2026-11-29
**Type:** Feature
**Files:** `arduino/sketch/`, `arduino/sketch/cmd/ino_to_cpp/`, `arduino/sketch.bzl`, `arduino/defs.bzl`, `arduino/firmware.bzl`, `examples/arduino_stm32/`

The `.ino` files of an Arduino sketch build as the Arduino builder builds
them. The Go package `//arduino/sketch` merges a sketch's `.ino` files into
one C++ source — the main file first, the rest sorted by base name,
`#include <Arduino.h>` in front, prototypes for the functions the sketch
defines (a function already declared, one with a default argument, a
template, a method or a function inside a namespace/class/extern block gets
none; `static`/`inline` qualifiers are kept; comments, string and char
literals and preprocessor lines are ignored), `#line` directives mapping
compiler messages back to the `.ino` files. The CLI `ino_to_cpp` wraps it,
and the new `arduino_sketch` rule (re-exported from `//arduino:defs.bzl`)
runs the conversion as one Bazel action. `arduino_project` accepts `.ino`
entries in `srcs`: they are split out into an `<name>_ino` sketch (main file
`<name>.ino` when `srcs` carries it) whose generated `.cpp` joins the other
sources of `<name>_sketch`. Library auto-detection from `#include` is out of
scope — `deps` stay explicit. No ctags and no new dependency: the prototype
scanner is a Go scanner, and a function defined through unusual syntax (a
function pointer as return type, a macro that expands to a definition) may
get no prototype, as with the builder.

Proof: `examples/arduino_stm32` builds an `.ino` sketch of two tabs whose
functions are called before their definitions — QEMU prints
`arduino_stm32: hello from an .ino sketch` on USART2
(`ino_qemu_uart_test`), and `arduino_project` with `.ino` `srcs` links an
ARM ELF (`sketch_ino_elf_machine_test`, machine 40). `//arduino/sketch:sketch_test`
pins the merge order, prototypes and `#line` lines; `tests/run_examples.sh
arduino_esp32_2x` stays green.
