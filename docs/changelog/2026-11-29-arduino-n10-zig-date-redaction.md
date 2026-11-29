# The zig family redacts __DATE__/__TIME__/__TIMESTAMP__ like clang and gcc

**Date:** 2026-11-29
**Feature:** [Toolchains](../features/toolchains.md)

The zig compiler family gained default `args` that redact the date macros —
`-Wno-builtin-macro-redefined` plus `-D__DATE__="redacted"`,
`-D__TIME__="redacted"` and `-D__TIMESTAMP__="redacted"` — the same redaction
the clang and gcc families already carry. zig builds are now reproducible
across days, and sources that expand the macros compile in `-c opt`, where
zig's driver previously promoted `-Wdate-time` to an error. The zig example
pins the behaviour with a new `//:date_redacted_test`, and the arduino_lora
example dropped the consumer-side `copts` redaction it had carried for its
host-built RadioLib driver.

Delivered by PR #32 of the `#arduino` stack (node n10).
