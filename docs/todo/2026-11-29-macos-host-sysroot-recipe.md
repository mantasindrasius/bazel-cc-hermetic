# 2026-11-29 — A documented macOS-host sysroot recipe (a macOS SDK as `sysroot`)

**Category:** Future enhancement
**Source:** `docs/1-WIP/2026-11-29-cc-archive-names-keep.md` (PR #42, independent PR for issue #36)
**Touches:** `docs/features/toolchains.md`, possibly `examples/` (a macOS-SDK example)
**Consent:** n/a — future enhancement (the changeset's Scope placed the recipe outside this change)
**Status:** Open

## What is left

Document how a macOS SDK is used as a `cc.target`'s `sysroot` on a macOS host: because
`--sysroot` stops the driver from searching the host's default paths, the build needs the
SDK's own framework and library search flags spelled out — `-F/System/Library/Frameworks`
and `-L/usr/lib` inside the sysroot (as `sysroot_include_dirs`/`sysroot_lib_dirs` values
or through `linkopts`/`copts`). The recipe belongs in the toolchains feature doc, with a
worked `cc.target`.

## Why it could not be done now

Out of scope of issue #36, which asked for (1) archives whose file names hold glob
characters to load and (2) a way to prune a multi-GB SDK (`keep`). The recipe needs a
macOS host and a real SDK to verify against — a verification pass this PR's scope and
test environment do not include. Routes around it: documenting the flags unverified would
publish a recipe nobody has run; folding it into #22's `sysroot_dir` work would couple two
independent changes. Neither is correct here.

## What was done instead

PR #42 makes the SDK archive loadable (`usr/share/man/man1/[.1` no longer breaks the
generated BUILD) and prunable (`keep = ["System/Library/Frameworks", "usr/lib"]`), so the
remaining work is documentation and host verification only.

## When it becomes possible

A macOS-host verification pass, or the landing of #22's `sysroot_dir` if it covers part of
the recipe — re-check the overlap then.
