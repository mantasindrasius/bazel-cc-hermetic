# The zig family redacts __DATE__/__TIME__/__TIMESTAMP__ like clang and gcc

**Date:** 2026-11-29
**Type:** Feature
**Files:** `cc/private/families.bzl`, `cc/private/hub_repo.bzl`, `examples/zig/`, `examples/arduino_lora/radiolib.BUILD`

The zig family in `cc/private/families.bzl` gained default `args` redacting
the date macros (`-Wno-builtin-macro-redefined`,
`-D__DATE__="redacted"`, `-D__TIME__="redacted"`,
`-D__TIMESTAMP__="redacted"`), matching the clang and gcc families; zig
builds are reproducible across days and compile in `-c opt` without the
`-Wdate-time` error. The `_family_args_lines` docstring in
`cc/private/hub_repo.bzl` no longer claims zig needs no args.
`examples/zig` added `//:date_redacted_test`, which fails unless all three
macros expand to `redacted` in fastbuild and in opt;
`examples/arduino_lora/radiolib.BUILD` dropped its consumer-side redaction
`copts`.

Found by n6's gate; closed the code-issue record
`docs/code-issues/2026-11-28-zig-family-no-date-redaction.md` (deleted in
this PR).

Delivered by PR #32 of the `#arduino` stack (node n10).
