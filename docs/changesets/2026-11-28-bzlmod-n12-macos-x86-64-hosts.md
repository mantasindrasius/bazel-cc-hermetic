# The macOS x86_64 hosts — x86_64 macOS archives in the zig, clang and wasi examples, and a `macos-15-intel` CI runner

**Date:** 2026-11-28
**Type:** Infra
**Files:** `examples/zig/`, `examples/clang/`, `examples/wasi/`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`, `docs/architecture.md`

Proved the third host platform: the zig, clang and wasi examples build and
their tests pass on a macOS x86_64 (`macos-15-intel`) runner, next to the
existing arm64 `macos-latest` checks. Each example declares a macOS x86_64
compiler archive — zig 0.17.1 `zig-x86_64-macos`, Chromium's prebuilt clang
`Mac/` package of the same revision as the arm64 one, wasi-sdk 34
`x86_64-macos` — all pinned by `sha256`; the wasi example additionally pins
an x86_64 macOS wasmtime v51.0.0 and picks the wasmtime runner per host with
a new `:macos_host_x86_64` `config_setting` on `@platforms//os:macos` +
`@platforms//cpu:x86_64` (the plain `:macos_host` setting is arm64 and stays
first in select order for it). Host selection by exec constraints (n2) made
this a data-only change: no `cc/` rule edits, CI-only proof.

`ci-macos.yml`'s example job became a two-entry `runner` matrix
(`macos-latest`, `macos-15-intel`), so every non-Linux-only example gets one
`example (<name>, <runner>)` check per runner with no workflow edit per
example. The check names change for the arm64 jobs too
(`example (<name>, macos-latest)` — previously the name carried no runner).

This node closes the todo
`docs/todo/2026-11-28-macos-x86-64-hosts-untested.md` ("macos-x86_64 is a
declared host but no CI job ran on one") — its record was `git rm`'d, closed
by this change. macOS targets (Mach-O) stay out of scope — the Apple SDK is
not hermetic (design decision 3).

**Decision:** GitHub retires its Intel macOS runner images (`macos-15-intel`
is the last, supported until August 2027); the developer chose at the
open-records gate (2026-11-28) to cover x86_64 macOS anyway — "let's fix
those issues even if something is being retired". When the images go, the
check needs a self-hosted runner or removal.

**Verification:** V1-fail→pass on the GitHub Actions `macos-15-intel` runner
only (no local macOS host) — the checks `example (zig, macos-15-intel)`,
`example (clang, macos-15-intel)` and `example (wasi, macos-15-intel)` green
on the PR head SHA, plus all 32 CI checks green on the re-based head; Linux:
`BAZEL_STARTUP_OPTS=--nohome_rc tests/run_examples.sh zig clang wasi` green
locally (one at a time, each example's output base expunged after its run).

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

No question arose in this node's run; the open records predate it, from
stack nodes n1–n7, and stay awaiting review — see the n7 entry
([`2026-11-28-bzlmod-n7-macos-hosts.md`](./2026-11-28-bzlmod-n7-macos-hosts.md))
for the list.
