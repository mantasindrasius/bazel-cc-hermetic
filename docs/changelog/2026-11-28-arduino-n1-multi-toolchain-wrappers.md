# Pick a toolchain by `cc.target` name — `cc_target_binary` and `cc_target_test`

**Date:** 2026-11-28
**Feature:** [Toolchains](../features/toolchains.md)

A module can now mix toolchains in one workspace and choose one per binary
by naming its `cc.target` (node n1 of the `#arduino` stack, PR
[#14](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/14)). The
`cc` extension generates, per `cc.target`, a `platform()`
(`@cc_toolchains//:<target>`, the target's `target_compatible_with`) and
selection state on the new `@bazel_cc_hermetic//cc:toolchain` string flag:
every generated `toolchain()` carries `target_settings` that match when the
flag is empty — default resolution is unchanged — or equals that target's
name, so a named target excludes every other toolchain, including ones that
match the same platform. Two thin wrapper rules build with exactly the
named target's toolchain: `cc_target_binary(name, target, binary)` and
`cc_target_test(name, target, test)`; an unknown `target` fails at analysis
with a message naming the target and the declared targets.

[`examples/multi_toolchain`](../../examples/multi_toolchain) proves it:
zig (host and linux aarch64), Chromium clang (linux aarch64) and wasi-sdk
registered together, two toolchains matching linux aarch64 and the target
name alone picking between them, a freestanding wasm32 module by name, and
one `cc_library` built by three toolchains (host zig, aarch64 clang, WASI
wasi-sdk) with every run printing the same line — the aarch64 binary built
and executed by CI on GitHub's arm64 runner
(`.github/workflows/multi-toolchain.yml`).
