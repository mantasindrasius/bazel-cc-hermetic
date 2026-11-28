# The gcc family, `tool_prefix` and `examples/gcc`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

Added the gcc family: a compiler over a prefixed gcc toolchain archive
(crosstool-NG, bootlin, an ESP32 gcc, …) runs the archive's binaries
directly (`bin/{prefix}gcc`, `bin/{prefix}g++`, `bin/{prefix}ar`,
`bin/{prefix}strip`, `bin/{prefix}objcopy`) with gcc's default args
(`-no-canonical-prefixes`, `-fno-canonical-system-headers`, date redaction)
and links the C++ runtime statically with `-static-libstdc++
-static-libgcc` when the target asks for it. Because a gcc toolchain names
every tool after its target triplet, `cc.target` gained the `tool_prefix`
attribute — the prefix of the tools inside the archive, the target's triple
when empty — and the family resolves its tools per target. Added
`examples/gcc`, which proves it: a linux x86_64 binary built with
crosstool-NG gcc 14 whose sysroot (glibc 2.27) and `libstdc++.a` ship
inside the compiler archive — hermetic, with no host compiler, headers or
libc present.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` — which gcc should `examples/gcc` pin? → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0 (`x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz`) instead of the unreachable bootlin toolchain (asker)
