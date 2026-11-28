# The gcc family, `tool_prefix` and `examples/gcc`

**Date:** 2026-11-28
**Type:** Feature
**Files:** `cc/extensions.bzl`, `cc/private/families.bzl`, `cc/private/archive_repo.bzl`, `cc/private/hub_repo.bzl`, `examples/gcc/`, `README.md`, `docs/features/toolchains.md`, `docs/architecture.md`

Added the gcc family row to the family table (tools `bin/{prefix}gcc`,
`bin/{prefix}g++`, `bin/{prefix}ar`, `bin/{prefix}strip`,
`bin/{prefix}objcopy`; family default args `-no-canonical-prefixes`,
`-fno-canonical-system-headers`, date redaction; `-static-libstdc++
-static-libgcc` for a target that asks for the static C++ runtime). A gcc
toolchain names every tool after its target triplet, so the new
`cc.target(tool_prefix = "")` attribute names the tools inside the archive
(empty means the target's triple; families whose tools are not named after
the target reject it), and the `{prefix}` placeholder in a family's tool
paths — in family defaults and in `cc.compiler(tools)` overrides alike — is
formatted with it. The hub renders one `cc_tool`/`cc_tool_map` per
`(target, host)` for such a prefixed family, generates no `-target` flag
(the driver's name selects the target), and runs a gcc tool with the whole
archive as its data (the headers live under the target directory and the
sysroot the archive carries); the archive repository globs its `libexec/`
(cc1, cc1plus, collect2) into the compiler files and its `tools` attribute
now carries a list of paths per role — one per distinct target prefix.
Added `examples/gcc` with five acceptance tests (`hello_test`,
`sysroot_glibc_version_test`, `compilation_mode_test`,
`static_cxx_runtime_test`, `no_host_paths_test`) over a crosstool-NG gcc 14
whose bionic sysroot (glibc 2.27) and `libstdc++.a` ship inside the
compiler archive.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:

- `docs/deferred-answers/2026-11-28-gcc-toolchain-source.md` (Product) — which gcc should `examples/gcc` pin? → crosstool-NG gcc 14 from `tttapa/toolchains` 1.4.0 (`x-tools-x86_64-bionic-linux-gnu-gcc14.tar.xz`) instead of the unreachable bootlin toolchain (asker)
