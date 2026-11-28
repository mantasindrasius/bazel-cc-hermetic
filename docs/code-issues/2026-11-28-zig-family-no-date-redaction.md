# 2026-11-28 — The zig family applies no date redaction; zig's own driver rejects `__DATE__` in opt

**Category:** Bug (reproducibility gap)
**Source:** `docs/1-WIP/2026-11-28-arduino-n6-arduino-lora-radiolib.md` (PR #23, stack `#arduino` node 6/6), found while greening `examples/arduino_lora`
**Touches:** `cc/private/families.bzl` (zig family: add `args`), possibly `cc/private/hub_repo.bzl` (`_family_args_lines` docstring)
**Consent:** n/a — predecessor-owned surface (`cc/` is n1's, merged); this node may not touch it
**Status:** Open
**Progress:** wrap of PR #23 (2026-11-28): stays open, decided without review — the fix is a `cc/`-owning change (a follow-up off `main`, not a stack node; `arduino_library` consumers keep the consumer-side `copts` until then). The plan is the *When it becomes possible* section below.

## What is wrong

The clang and gcc families carry default `args` that redact the date macros
(`-Wno-builtin-macro-redefined -D__DATE__="redacted" -D__TIME__="redacted"
-D__TIMESTAMP__="redacted"`, `cc/private/families.bzl:51-59` and `:90-99`) so builds are
reproducible across days. The **zig family defines no `args` at all** —
`_family_args_lines`'s docstring even states "the zig family needs none — its launchers and
the per-target `-target` carry everything" (`cc/private/hub_repo.bzl:190-196`).

Consequence: a zig-compiled translation unit that expands `__DATE__`/`__TIME__` embeds the
real wall-clock date, so the binary is not reproducible across days — the very thing the
redaction exists to prevent. And zig 0.17.1's driver promotes `-Wdate-time` to an **error**
when optimizing (`-O2`), so such a TU does not even compile in opt mode:

```
external/+http_archive+radiolib/src/Module.cpp:47:41: error: expansion of date or time
macro is not reproducible [-Werror,-Wdate-time]
```

(`radiolib_host_test -c opt`, RadioLib's `RADIOLIB_INFO` macro.) In fastbuild the same code
compiles, which is why the gap stayed invisible until an opt-mode build of third-party
sources hit it.

## Why it could not be done now

`cc/` is n1's (`pr-1-multi-toolchain-wrappers`, merged) — this node's scope is the
`examples/arduino_lora` example, and touching the shared family table here would be an
unplanned `cc/` change inside an example PR. No other zig example compiles sources that
expand the date macros, so nothing else is currently blocked.

## What was done instead

The consumer side of `examples/arduino_lora` applies the same redaction the toolchain would:
`radiolib.BUILD`'s `:radiolib_host` gets
`copts = ["-Wno-builtin-macro-redefined", -D__DATE__="redacted", -D__TIME__="redacted",
-D__TIMESTAMP__="redacted"]`. Every consumer of a zig-built third-party library whose
sources expand the date macros needs the same copts until this is fixed.

## When it becomes possible

Any `cc/`-owning change: give the zig family the same default `args` the clang/gcc families
have (zig's clang frontend accepts all four flags), and correct the `_family_args_lines`
docstring that claims the family needs none. Every zig-built target then compiles
date-expanding sources reproducibly in opt without per-target copts; the consumer copts in
`examples/arduino_lora/radiolib.BUILD` can be removed then.
