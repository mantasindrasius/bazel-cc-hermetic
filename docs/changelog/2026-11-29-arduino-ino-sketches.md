# Arduino .ino sketches build like the Arduino IDE builds them

**Date:** 2026-11-29
**Feature:** Arduino — `.ino` sketches (`arduino_sketch`, `.ino` in `arduino_project.srcs`)

A sketch written for the Arduino IDE (`blink.ino`, maybe with more `.ino`
tabs) built unchanged. `arduino_project` accepts `.ino` entries in `srcs` —
they are split out into an internal sketch whose generated `.cpp` joins the
other sources — and the public `arduino_sketch(name, srcs, main = None)` rule
turns `.ino` files into one generated `<name>.cpp` for plain `cc_binary`
users. The conversion does what the Arduino builder does: the main `.ino`
first, the others sorted by base name, `#include <Arduino.h>` prepended,
prototypes for the functions defined at file scope (a function already
declared, one with a default argument, a template, a method or a function in
a namespace gets none, as with the builder), and `#line` directives so
compiler errors point at the `.ino` lines. The scanner is a Go scanner beside
`board_gen` and `prelink` — no ctags and no new dependency. `.cpp`/`.c`/`.S`
/`.h` sources build exactly as before.

Proof: `examples/arduino_stm32` builds an `.ino` sketch of two tabs whose
functions are called before their definitions — QEMU prints its UART line
(`ino_qemu_uart_test`), and `arduino_project` with `.ino` `srcs` links an ARM
ELF (`sketch_ino_elf_machine_test`); `arduino_esp32_2x` stays green.
