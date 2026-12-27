# 2026-12-27 — Long link commands of the GNU-style families on Windows hosts

**Category:** Future enhancement
**Source:** PR #58 (found while building the `clang-cl` family)
**Touches:** `cc/private/hub_repo.bzl` (`_toolchain_lines`), `cc/private/launcher/launcher.zig`
**Status:** Open

## What

Windows limits a command line to 32,767 characters. The `clang`, `gcc` and `zig` toolchains do not
set `supports_param_files`, so Bazel passes a long link command as it is and it cannot start on a
Windows host. Linking some hundreds of object files directly into one program reaches the limit.
The `clang-cl` family sets it (`examples/windows_msvc`'s `long_link`).

## Why it was not done

It was found in a PR that leaves those families unchanged, and setting the attribute is not enough:

- The zig launchers filter arguments (`-pie`, `-Wl,-S`, the libtool-style `ar` flags) that Bazel
  would then put into the file, where the launchers do not look.
- The attribute also changes long link commands on Linux and macOS hosts.

## What would close it

`supports_param_files` and the matching quoting feature for the toolchains of Windows hosts, launchers
that filter the arguments inside a parameter file, and a `long_link` program in `examples/windows_gnu`
and `examples/zig`.
