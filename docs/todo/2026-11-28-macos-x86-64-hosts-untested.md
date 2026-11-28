# 2026-11-28 — macOS x86_64 hosts are declared but never tested in CI

**Category:** Deferred scope
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n7-macos-hosts.md` (PR #9, stack `#bzlmod` node 7/10)
**Touches:** `.github/workflows/ci-macos.yml`, the examples' macOS `x86_64` archive entries
**Consent:** recorded deferred answer — none; out of planned scope (the changeset's Scope says "In: macOS archives in three examples, macOS CI", arm64 only)
**Status:** Open

## What is left

The `cc.archive` API accepts `host = "macos-x86_64"` and every example could
declare an x86_64-macOS archive variant, but no CI job runs on a macOS x86_64
runner, so such a configuration is unproven. Only macOS arm64
(`macos-latest`, aarch64) is exercised, by the `example (<name>, macos-latest)`
checks of `.github/workflows/ci-macos.yml`.

## Why it could not be done now

GitHub-hosted `macos-latest` runners are arm64; an x86_64 macOS check would
need either a `macos-13` runner (deprecated, aging) or self-hosted
infrastructure — a CI-infrastructure decision, outside this node's scope of
proving the second host platform.

## What was done instead

macOS arm64 is proven end to end for the zig, clang and wasi examples
(PR #9's `example (<name>, macos-latest)` checks). The x86_64 host stays a
declared-but-untested capability, like it was before this node.

## What would close it

A CI check on a macOS x86_64 runner (e.g. a `macos-13` matrix entry or a
self-hosted runner) running `tests/run_examples.sh` for the examples that
carry `macos-x86_64` archives.
