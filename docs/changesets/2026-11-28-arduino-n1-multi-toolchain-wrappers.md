# Per-target platforms, the `//cc:toolchain` flag and `cc_target_binary`/`cc_target_test` in the hub

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/private/hub_repo.bzl`, `cc/BUILD.bazel`, `cc/defs.bzl`, `cc/extensions.bzl`, `MODULE.bazel`, `examples/multi_toolchain/`, `.github/workflows/multi-toolchain.yml`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`, `docs/architecture.md`, `README.md`

The hub generator (`cc/private/hub_repo.bzl`) renders, per `cc.target`, a
`platform()` named after the target and a `config_setting` pair on the
`@bazel_cc_hermetic//cc:toolchain` string flag (the empty default and the
target's name), combined per target into a `selects.config_setting_group` of
`match_any`; every generated `toolchain()` carries its target's group as its
`target_settings`, so a named target excludes every other toolchain while
the unset flag keeps resolution unchanged. The hub also renders a
`targets.bzl` with the known target names. `cc/defs.bzl` gains
`cc_target_binary` and `cc_target_test` — a transition on the target's
platform plus the flag, then the shared symlink-and-forward implementation —
loading `targets.bzl` through the module's own `use_repo` of its hub; an
unknown `target` is reported by the rule implementation (a `fail()` inside a
transition aborts the analysis of every dependent target, so no analysis
test could assert on it). `examples/multi_toolchain` drives nine tests over
three toolchains in one workspace; `.github/workflows/multi-toolchain.yml`
builds the linux aarch64 binary on x86_64 and runs it on
`ubuntu-24.04-arm`, and the example joins the Linux-only exclusion list of
`.github/workflows/ci-macos.yml`.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-which-compiler-fixture-opt.md` — the `which_compiler` fixture is optimized out of the binary at `-O2` → fix the fixture (main reads the marker through a volatile pointer; tests untouched) (`/green` row 3)
